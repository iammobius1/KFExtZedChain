class Rules extends GameRules config(KFExtZedChain);

var config bool bEnabled, bPlayerKillsOnly;
var config float SpawnChance;
var config int MinimumWave, EasyWaveOffset, NormalWaveOffset, HardWaveOffset;
var config int SuicidalWaveOffset, HellOnEarthWaveOffset;
var config int MaxPerPack, MaxActiveChains, MaxStartsPerWave;
var config string Stage1, Stage2, Stage3, Stage4;
var KFGameType Game;
struct Chain
{
    var KFMonster Current;
    var class<KFMonster> Stages[4];
    var int NextStage;
};
var array<Chain> Chains;
struct Candidate
{
    var KFMonster Zed;
    var int Wave, Cycle, Remaining;
    var bool Special;
};
var array<Candidate> Pending;
var bool SpawningSuccessor, HavePack;
var int PackWave, PackCycle, PackRemaining, PackStarts, StartsWave, WaveStarts;
var bool PackSpecial;
// Read-only diagnostic counters, not configuration.
var int EligibleClots, StartedChains, SpawnedSuccessors, CompletedChains, FailedSpawns;

static function FillPlayInfo(PlayInfo PI)
{
    local string Choices;
    Super.FillPlayInfo(PI);
    Choices="End;End chain;Clot;Clot;Gorefast;Gorefast;Bloat;Bloat;Scrake;Scrake;Fleshpound;Fleshpound;Crawler;Crawler;Stalker;Stalker;Siren;Siren;Husk;Husk";
    PI.AddSetting("Zed chain - Activation","bEnabled","Enabled",0,0,"Check");
    PI.AddSetting("Zed chain - Activation","SpawnChance","Starter chance (%)",0,1,"Text","6;0:100");
    PI.AddSetting("Zed chain - Activation","bPlayerKillsOnly","Require player-attributed kills",0,2,"Check");
    PI.AddSetting("Zed chain - Wave requirements","MinimumWave","Base minimum wave",0,0,"Text","4;1:999");
    PI.AddSetting("Zed chain - Wave requirements","EasyWaveOffset","Beginner wave offset",0,1,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","NormalWaveOffset","Normal wave offset",0,2,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","HardWaveOffset","Hard wave offset",0,3,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","SuicidalWaveOffset","Suicidal wave offset",0,4,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","HellOnEarthWaveOffset","Hell on Earth wave offset",0,5,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Population limits","MaxPerPack","Maximum starters per pack",0,0,"Text","4;0:999");
    PI.AddSetting("Zed chain - Population limits","MaxActiveChains","Maximum active chains",0,1,"Text","4;0:999");
    PI.AddSetting("Zed chain - Population limits","MaxStartsPerWave","Maximum starters per wave",0,2,"Text","4;0:999");
    PI.AddSetting("Zed chain - Spawn chain","Stage1","After clot",0,0,"Select",Choices);
    PI.AddSetting("Zed chain - Spawn chain","Stage2","Then spawn (2)",0,1,"Select",Choices);
    PI.AddSetting("Zed chain - Spawn chain","Stage3","Then spawn (3)",0,2,"Select",Choices);
    PI.AddSetting("Zed chain - Spawn chain","Stage4","Then spawn (4)",0,3,"Select",Choices);
}

static event string GetDescriptionText(string PropName)
{
    switch(PropName)
    {
        case "bEnabled": return "Changes apply after saving. Disabling stops new starters and further replacements; living zeds remain ordinary enemies.";
        case "SpawnChance": return "Independent percent chance per eligible naturally spawned clot, until a configured cap is reached. 0 disables new starters; 100 selects every eligible clot. Applies after saving.";
        case "MinimumWave": return "Displayed wave number, starting at 1. Required wave is base plus difficulty offset, clamped to at least 1. Boss waves are excluded. Applies to newly spawned clots after saving.";
        case "EasyWaveOffset":
        case "NormalWaveOffset":
        case "HardWaveOffset":
        case "SuicidalWaveOffset":
        case "HellOnEarthWaveOffset": return "Add this many waves to the base minimum; negative values allow earlier starters. Example: base 7 plus 2 starts on wave 9. Applies to newly spawned clots after saving.";
        case "MaxPerPack": return "Maximum selected clots in one stock spawn squad, including partial-spawn retries. 0 means unlimited. Applies after saving; lowering it does not cancel existing chains.";
        case "MaxActiveChains": return "Maximum simultaneously active chains. 0 means unlimited. Applies to new starters after saving; existing chains finish normally.";
        case "MaxStartsPerWave": return "Maximum starters selected during a wave. 0 means unlimited. Counts starters, not successor zeds. Applies after saving.";
        case "bPlayerKillsOnly": return "When enabled, environmental deaths and server cleanup kills end the chain. Player-attributed weapon and grenade kills advance it, including an already dead player's kill. Applies to subsequent deaths after saving.";
        case "Stage1":
        case "Stage2":
        case "Stage3":
        case "Stage4": return "Ordered successor type. The initial enemy is always a clot. End chain ignores this and later slots. Uses the server's monster collection for seasonal skins. Changes apply to new starters after saving; existing chains keep their sequence.";
    }
    return Super.GetDescriptionText(PropName);
}

event PostBeginPlay()
{
    Super.PostBeginPlay();
    Game=KFGameType(Level.Game);
    StartsWave=-1;
    SetTimer(1.0,true);
}

function int RequiredWave()
{
    local int Offset;
    if(Game.GameDifficulty>=7) Offset=default.HellOnEarthWaveOffset;
    else if(Game.GameDifficulty>=5) Offset=default.SuicidalWaveOffset;
    else if(Game.GameDifficulty>=4) Offset=default.HardWaveOffset;
    else if(Game.GameDifficulty>=2) Offset=default.NormalWaveOffset;
    else Offset=default.EasyWaveOffset;
    return Max(1,Clamp(default.MinimumWave,1,999)+Clamp(Offset,-999,999));
}

function class<KFMonster> ResolveStage(string Kind)
{
    local int Index;
    local class<KFMonster> T;
    switch(Caps(Kind))
    {
        case "CLOT": Index=0; break;
        case "CRAWLER": Index=1; break;
        case "GOREFAST": Index=2; break;
        case "STALKER": Index=3; break;
        case "SCRAKE": Index=4; break;
        case "FLESHPOUND": Index=5; break;
        case "BLOAT": Index=6; break;
        case "SIREN": Index=7; break;
        case "HUSK": Index=8; break;
        default: return None; // End or invalid manual configuration ends here.
    }
    if(Game.MonsterCollection!=None)
        T=class<KFMonster>(DynamicLoadObject(Game.MonsterCollection.default.MonsterClasses[Index].MClassName,class'Class',true));
    if(T==None)
        T=class<KFMonster>(DynamicLoadObject(class'KFMonstersCollection'.default.MonsterClasses[Index].MClassName,class'Class',true));
    return T;
}

function Prune()
{
    local int I;
    for(I=Chains.Length-1;I>=0;I--)
        if(Chains[I].Current==None || Chains[I].Current.bDeleteMe)
            Chains.Remove(I,1);
}

function ConsiderClot(KFMonster Z)
{
    local Candidate C;
    local int I;
    local bool InSquad;
    if(SpawningSuccessor || Game==None || !default.bEnabled || Z==None ||
       !Game.bWaveInProgress || Game.bGameEnded || Game.WaveNum>=Game.FinalWave ||
       Game.WaveNum+1<RequiredWave() || Game.LastZVol==None || !Game.LastZVol.Encompasses(Z)) return;
    // CheckReplacement runs synchronously inside SpawnInHere. These fields
    // identify the stock pending squad across retries, even if its volume changes.
    for(I=0;I<Game.NextSpawnSquad.Length;I++)
        if(Game.NextSpawnSquad[I]==Z.Class) InSquad=true;
    if(!InSquad) return;
    for(I=0;I<Pending.Length;I++) if(Pending[I].Zed==Z) return;
    C.Zed=Z; C.Wave=Game.WaveNum; C.Cycle=Game.SpecialListCounter;
    C.Remaining=Game.SquadsToUse.Length; C.Special=Game.bUsedSpecialSquad;
    Pending[Pending.Length]=C;
    Enable('Tick');
}

function Enroll(Candidate CandidateZed)
{
    local Chain C;
    local int I;
    if(!HavePack || PackWave!=CandidateZed.Wave || PackCycle!=CandidateZed.Cycle ||
       PackRemaining!=CandidateZed.Remaining || PackSpecial!=CandidateZed.Special)
    {
        HavePack=true; PackWave=CandidateZed.Wave; PackCycle=CandidateZed.Cycle;
        PackRemaining=CandidateZed.Remaining; PackSpecial=CandidateZed.Special; PackStarts=0;
    }
    if(StartsWave!=CandidateZed.Wave) { StartsWave=CandidateZed.Wave; WaveStarts=0; }
    Prune();
    for(I=0;I<Chains.Length;I++) if(Chains[I].Current==CandidateZed.Zed) return;
    EligibleClots++;
    if((default.MaxPerPack>0 && PackStarts>=default.MaxPerPack) ||
       (default.MaxStartsPerWave>0 && WaveStarts>=default.MaxStartsPerWave) ||
       (default.MaxActiveChains>0 && Chains.Length>=default.MaxActiveChains) ||
       FRand()*100>=FClamp(default.SpawnChance,0,100)) return;
    C.Stages[0]=ResolveStage(default.Stage1); C.Stages[1]=ResolveStage(default.Stage2);
    C.Stages[2]=ResolveStage(default.Stage3); C.Stages[3]=ResolveStage(default.Stage4);
    if(C.Stages[0]==None) return;
    C.Current=CandidateZed.Zed; C.NextStage=0; Chains[Chains.Length]=C;
    PackStarts++; WaveStarts++; StartedChains++;
}

function ConfirmSpawns(optional KFMonster Dying)
{
    local int I;
    // CheckReplacement precedes final spawn success. Failed Spawn attempts have
    // already been destroyed by the next engine tick and must not consume rolls.
    for(I=0;I<Pending.Length;I++)
        if(Pending[I].Zed!=None && !Pending[I].Zed.bDeleteMe && Pending[I].Zed.Controller!=None &&
           (Pending[I].Zed.Health>0 || Pending[I].Zed==Dying)) Enroll(Pending[I]);
    Pending.Length=0;
    Disable('Tick');
}

event Tick(float DeltaTime)
{
    ConfirmSpawns();
}

function ScoreKill(Controller Killer,Controller Killed)
{
    local int I, Index;
    local Chain C;
    local KFMonster Old, NewZed;
    local class<KFMonster> T;
    local vector Spot, Difference;
    if(Killed!=None) Old=KFMonster(Killed.Pawn);
    ConfirmSpawns(Old);
    Index=-1;
    for(I=0;I<Chains.Length;I++) if(Old!=None && Chains[I].Current==Old) { Index=I; break; }
    if(Index>=0)
    {
        C=Chains[Index]; Chains.Remove(Index,1);
        if(default.bEnabled && !Game.bGameEnded && Game.bWaveInProgress &&
           (!default.bPlayerKillsOnly || (PlayerController(Killer)!=None && Killer!=Killed)) && C.NextStage<4)
        {
            T=C.Stages[C.NextStage];
            if(T!=None)
            {
                // Keep the same ground position; larger zeds need a higher
                // cylinder center. Do not relocate a blocked spawn elsewhere.
                Spot=Old.Location;
                Spot.Z+=T.default.CollisionHeight-Old.CollisionHeight;
                Old.SetCollision(false,false,false);
                SpawningSuccessor=true;
                NewZed=Spawn(T,,,Spot,Old.Rotation);
                SpawningSuccessor=false;
                if(NewZed!=None)
                {
                    Difference=NewZed.Location-Spot;
                    if(VSize(Difference)>1.0 || NewZed.Controller==None)
                    {
                        if(NewZed.Controller!=None) NewZed.Controller.Destroy();
                        NewZed.Destroy(); NewZed=None;
                    }
                }
                if(NewZed!=None)
                {
                    Game.NumMonsters++; Game.WaveMonsters++; SpawnedSuccessors++;
                    KFGameReplicationInfo(Game.GameReplicationInfo).MaxMonsters=Max(0,Game.TotalMaxMonsters+Game.NumMonsters);
                    C.Current=NewZed; C.NextStage++;
                    Chains[Chains.Length]=C;
                    Log("KFEXT_CHAIN successor=" $ NewZed.Name $ " stage=" $ C.NextStage $ " location=" $ NewZed.Location $ " previous=" $ Old.Location $ " old_height=" $ Old.CollisionHeight $ " new_height=" $ NewZed.CollisionHeight);
                }
                else { FailedSpawns++; Log("KFEXT_CHAIN blocked successor at " $ Spot $ "; ending chain"); }
            }
            else CompletedChains++;
        }
        else if(C.NextStage>=4) CompletedChains++;
    }
    Super.ScoreKill(Killer,Killed);
}

event Timer()
{
    Prune();
    if(Game!=None && !Game.bWaveInProgress) Chains.Length=0;
}

defaultproperties
{
    RemoteRole=ROLE_None
    bEnabled=True
    bPlayerKillsOnly=True
    SpawnChance=1.0
    MinimumWave=7
    EasyWaveOffset=2
    NormalWaveOffset=1
    HardWaveOffset=0
    SuicidalWaveOffset=-1
    HellOnEarthWaveOffset=-2
    MaxPerPack=1
    MaxActiveChains=0
    MaxStartsPerWave=0
    Stage1="Gorefast"
    Stage2="Bloat"
    Stage3="Scrake"
    Stage4="Fleshpound"
}
