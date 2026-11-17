class Rules extends ChainDefinition config(KFExtZedChain);

var config bool bEnabled, bPlayerKillsOnly;
var config float SpawnChance;
var config int MinimumWave, EasyWaveOffset, NormalWaveOffset, HardWaveOffset;
var config int SuicidalWaveOffset, HellOnEarthWaveOffset;
var config int MaxPerPack, MaxActiveChains, MaxStartsPerWave;
var config bool bShowFlare;
var config int ChainCount;
var class<ChainDefinition> ExtraRoutes[7];
var class<KFMonster> StockFamilies[9];
var KFGameType Game;
struct Chain
{
    var KFMonster Current;
    var KFTacLightCorona Marker;
    var int Slot;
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
var float NextMarkerUpdate;
// Read-only diagnostic counters, not configuration.
var int EligibleClots, StartedChains, SpawnedSuccessors, CompletedChains, FailedSpawns;

static function FillPlayInfo(PlayInfo PI)
{
    local int I;
    Super.FillPlayInfo(PI);
    PI.AddSetting("Zed chain - Activation","bEnabled","Enabled",0,0,"Check");
    PI.AddSetting("Zed chain - Activation","SpawnChance","Starter chance (%)",0,1,"Text","6;0:100");
    PI.AddSetting("Zed chain - Activation","bPlayerKillsOnly","Require player-attributed kills",0,2,"Check");
    PI.AddSetting("Zed chain - Activation","bShowFlare","Show flare above chain zeds",0,3,"Check");
    PI.AddSetting("Zed chain - Activation","ChainCount","Number of chain slots",0,4,"Text","1;1:8");
    PI.AddSetting("Zed chain - Wave requirements","MinimumWave","Base minimum wave",0,0,"Text","4;1:999");
    PI.AddSetting("Zed chain - Wave requirements","EasyWaveOffset","Beginner wave offset",0,1,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","NormalWaveOffset","Normal wave offset",0,2,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","HardWaveOffset","Hard wave offset",0,3,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","SuicidalWaveOffset","Suicidal wave offset",0,4,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Wave requirements","HellOnEarthWaveOffset","Hell on Earth wave offset",0,5,"Text","4;-999:999");
    PI.AddSetting("Zed chain - Population limits","MaxPerPack","Maximum starters per pack",0,0,"Text","4;0:999");
    PI.AddSetting("Zed chain - Population limits","MaxActiveChains","Maximum active chains",0,1,"Text","4;0:999");
    PI.AddSetting("Zed chain - Population limits","MaxStartsPerWave","Maximum starters per wave",0,2,"Text","4;0:999");
    // Slot 1 stays on Rules so existing Stage1..Stage4 INI values retain their meaning.
    DescribeRoute(PI,1);
    for(I=2;I<=Clamp(default.ChainCount,1,8);I++)
    {
        PI.AddClass(default.ExtraRoutes[I-2]);
        DescribeRoute(PI,I);
        PI.PopClass();
    }
}

static event string GetDescriptionText(string PropName)
{
    switch(PropName)
    {
        case "bEnabled": return "Changes apply after saving. Disabling stops new starters and further replacements; living zeds remain ordinary enemies.";
        case "bShowFlare": return "Show a harmless flare above every living member of an enabled chain, including its last zed. Existing markers update within one second after saving.";
        case "ChainCount": return "Use 1 to 8 chain pages. Refresh the configuration menu after saving. Slots above the count are disabled; raising it restores their settings.";
        case "SpawnChance": return "One roll per eligible naturally spawned zed, shared by matching chains. 0 disables new starters; 100 selects every eligible spawn within the caps. Applies after saving.";
        case "MinimumWave": return "Displayed wave number, starting at 1. Required wave is base plus difficulty offset, clamped to at least 1. Boss waves are excluded. Applies to new starters after saving.";
        case "EasyWaveOffset":
        case "NormalWaveOffset":
        case "HardWaveOffset":
        case "SuicidalWaveOffset":
        case "HellOnEarthWaveOffset": return "Add this many waves to the base minimum; negative values allow earlier starters. Example: base 7 plus 2 starts on wave 9. Applies to new starters after saving.";
        case "MaxPerPack": return "Maximum starters across all chains in one stock spawn squad, including partial-spawn retries. 0 means unlimited. Applies after saving; lowering it does not cancel existing chains.";
        case "MaxActiveChains": return "Maximum simultaneously active chains. 0 means unlimited. Applies to new starters after saving; existing chains finish normally.";
        case "MaxStartsPerWave": return "Maximum starters selected during a wave. 0 means unlimited. Counts starters, not successor zeds. Applies after saving.";
        case "bPlayerKillsOnly": return "When enabled, environmental deaths and server cleanup kills end the chain. Player-attributed weapon and grenade kills advance it, including an already dead player's kill. Applies to subsequent deaths after saving.";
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

static function int FamilyIndex(string Kind)
{
    local int Index;
    for(Index=0;Index<ArrayCount(default.StockFamilies);Index++)
        if(Kind~=Mid(string(default.StockFamilies[Index].Name),6)) return Index;
    return -1;
}

function class<KFMonster> ResolveStage(string Kind)
{
    local int Index;
    local class<KFMonster> T;
    Index=FamilyIndex(Kind);
    if(Index<0) return None;
    if(Game.MonsterCollection!=None && Index<Game.MonsterCollection.default.MonsterClasses.Length)
        T=class<KFMonster>(DynamicLoadObject(Game.MonsterCollection.default.MonsterClasses[Index].MClassName,class'Class',true));
    if(T==None || !ClassIsChildOf(T,StockFamilies[Index]))
        T=class<KFMonster>(DynamicLoadObject(class'KFMonstersCollection'.default.MonsterClasses[Index].MClassName,class'Class',true));
    return T;
}

static function class<ChainDefinition> Route(int Slot)
{
    if(Slot<1 || Slot>Clamp(default.ChainCount,1,8)) return None;
    if(Slot==1) return class'Rules';
    return default.ExtraRoutes[Slot-2];
}

function int PickRoute(KFMonster Z)
{
    local class<ChainDefinition> R;
    local int I, Index, Chosen, Matches;
    for(I=1;I<=Clamp(default.ChainCount,1,8);I++)
    {
        R=Route(I);
        if(!R.default.bChainEnabled) continue;
        Index=FamilyIndex(R.default.Starter);
        if(Index<0 || !ClassIsChildOf(Z.Class,StockFamilies[Index]) || FamilyIndex(R.default.Stage1)<0) continue;
        Matches++;
        if(Rand(Matches)==0) Chosen=I;
    }
    return Chosen;
}

static function bool RouteEnabled(int Slot)
{
    local class<ChainDefinition> R;
    R=Route(Slot);
    return default.bEnabled && R!=None && R.default.bChainEnabled;
}

function UpdateMarker(out Chain C)
{
    local vector Offset;
    if(!default.bShowFlare || !RouteEnabled(C.Slot))
    {
        if(C.Marker!=None) C.Marker.Destroy();
        C.Marker=None;
        return;
    }
    if(C.Marker!=None || C.Current==None || C.Current.Health<=0) return;
    Offset.Z=C.Current.CollisionHeight+28;
    C.Marker=Spawn(class'KFTacLightCorona',C.Current,,C.Current.Location+Offset);
    if(C.Marker==None) return;
    C.Marker.Texture=Texture'Icebreaker_T.Coronas.SoftFlare';
    C.Marker.Style=STY_Additive;
    C.Marker.SetDrawScale(32.0/Max(1,C.Marker.Texture.MaterialUSize()));
    // A stock hard-attached sprite can remain at the world origin on a client
    // that receives it in the same update as its stationary base pawn.
    C.Marker.bUpdateSimulatedPosition=true;
    C.Marker.NetUpdateFrequency=20;
    C.Marker.bHidden=false;
    Enable('Tick');
}

function Prune(optional bool ClearAll)
{
    local int I;
    for(I=Chains.Length-1;I>=0;I--)
        if(ClearAll || Chains[I].Current==None || Chains[I].Current.bDeleteMe)
        {
            if(Chains[I].Marker!=None) Chains[I].Marker.Destroy();
            Chains.Remove(I,1);
        }
}

function ConsiderSpawn(KFMonster Z)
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
    local class<ChainDefinition> R;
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
    C.Slot=PickRoute(CandidateZed.Zed);
    if(C.Slot==0) return;
    if(ZombieClot(CandidateZed.Zed)!=None) EligibleClots++;
    if((default.MaxPerPack>0 && PackStarts>=default.MaxPerPack) ||
       (default.MaxStartsPerWave>0 && WaveStarts>=default.MaxStartsPerWave) ||
       (default.MaxActiveChains>0 && Chains.Length>=default.MaxActiveChains) ||
       FRand()*100>=FClamp(default.SpawnChance,0,100)) return;
    R=Route(C.Slot);
    C.Stages[0]=ResolveStage(R.default.Stage1); C.Stages[1]=ResolveStage(R.default.Stage2);
    C.Stages[2]=ResolveStage(R.default.Stage3); C.Stages[3]=ResolveStage(R.default.Stage4);
    if(C.Stages[0]==None) return;
    C.Current=CandidateZed.Zed; UpdateMarker(C); Chains[Chains.Length]=C;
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
}

event Tick(float DeltaTime)
{
    local int I;
    local bool HasMarkers;
    local vector Where;
    if(Pending.Length>0) ConfirmSpawns();
    if(default.bShowFlare && Chains.Length>0)
    {
        if(Level.TimeSeconds<NextMarkerUpdate) return;
        NextMarkerUpdate=Level.TimeSeconds+0.05;
        for(I=0;I<Chains.Length;I++)
        {
            if(Chains[I].Marker==None || Chains[I].Current==None) continue;
            HasMarkers=true;
            Where=Chains[I].Current.Location;
            Where.Z+=Chains[I].Current.CollisionHeight+28;
            if(VSizeSquared(Where-Chains[I].Marker.Location)>1)
                Chains[I].Marker.SetLocation(Where);
        }
    }
    if(!HasMarkers) Disable('Tick');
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
        if(C.Marker!=None) C.Marker.Destroy();
        C.Marker=None;
        if(RouteEnabled(C.Slot) && !Game.bGameEnded && Game.bWaveInProgress &&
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
                    UpdateMarker(C);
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
    local int I;
    Prune(Game!=None && (!Game.bWaveInProgress || Game.bGameEnded));
    for(I=0;I<Chains.Length;I++) UpdateMarker(Chains[I]);
}

event Destroyed()
{
    Prune(true);
    Super.Destroyed();
}

defaultproperties
{
    RemoteRole=ROLE_None
    bEnabled=True
    bChainEnabled=True
    ChainCount=2
    ExtraRoutes(0)=class'Chain2'
    ExtraRoutes(1)=class'Chain3'
    ExtraRoutes(2)=class'Chain4'
    ExtraRoutes(3)=class'Chain5'
    ExtraRoutes(4)=class'Chain6'
    ExtraRoutes(5)=class'Chain7'
    ExtraRoutes(6)=class'Chain8'
    StockFamilies(0)=class'ZombieClot'
    StockFamilies(1)=class'ZombieCrawler'
    StockFamilies(2)=class'ZombieGorefast'
    StockFamilies(3)=class'ZombieStalker'
    StockFamilies(4)=class'ZombieScrake'
    StockFamilies(5)=class'ZombieFleshpound'
    StockFamilies(6)=class'ZombieBloat'
    StockFamilies(7)=class'ZombieSiren'
    StockFamilies(8)=class'ZombieHusk'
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
