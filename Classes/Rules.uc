class Rules extends ChainDefinition config(KFExtZedChain);

var config bool bEnabled, bPlayerKillsOnly;
var config float SpawnChance;
var config int MinimumWave, EasyWaveOffset, NormalWaveOffset, HardWaveOffset;
var config int SuicidalWaveOffset, HellOnEarthWaveOffset;
var config int MaxPerPack, MaxActiveChains, MaxStartsPerWave;
var config bool bShowFlare;
var config byte MarkerStyle;
var config int ChainCount;
var class<ChainDefinition> ExtraRoutes[7];
var class<KFMonster> StockFamilies[9];
var KFGameType Game;
var Broods BroodRules;
struct Chain
{
    var KFMonster Current;
    var Actor Marker;
    var byte Style;
    var int Slot;
    var class<KFMonster> Stages[4];
    var int NextStage;
};
var array<Chain> Chains;
struct Candidate
{
    var KFMonster Zed;
    var int Wave, Cycle, Remaining;
    var bool Special, NaturalStarter;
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
    PI.AddSetting("Zed chain - Activation","bEnabled","Enable chains",0,0,"Check");
    PI.AddSetting("Zed chain - Activation","SpawnChance","Starter chance (%)",0,1,"Text","6;0:100");
    PI.AddSetting("Zed chain - Activation","bPlayerKillsOnly","Require player-attributed kills",0,2,"Check");
    PI.AddSetting("Zed chain - Activation","bShowFlare","Show marker above chain zeds",0,3,"Check");
    PI.AddSetting("Zed chain - Activation","MarkerStyle","Chain marker style",0,5,"Select","0;Trader arrow (3D);1;Soft flare;2;Smoke and sparks");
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
        case "bShowFlare": return "Mark every living member of an enabled chain, including its last zed. Updates within one second after saving.";
        case "MarkerStyle": return "Preview with mutate chainmarker arrow, flare or sparks. Smoke and sparks emits a puff every second. Sparks use High client detail. Saving changes active markers within one second.";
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
    BroodRules=Spawn(class'Broods',Self);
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

function class<KFMonster> ResolveStage(string Kind, optional bool StockOnly)
{
    local int Index;
    local class<KFMonster> T;
    Index=FamilyIndex(Kind);
    if(Index<0) return None;
    if(Game.MonsterCollection!=None && Index<Game.MonsterCollection.default.MonsterClasses.Length)
        T=class<KFMonster>(DynamicLoadObject(Game.MonsterCollection.default.MonsterClasses[Index].MClassName,class'Class',true));
    if(T==None || !ClassIsChildOf(T,StockFamilies[Index]) || (StockOnly && Left(string(T),7)!="KFChar."))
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

function Actor MakeMarker(Actor Parent,vector Where,byte Style,optional bool PrivatePreview)
{
    local KFTacLightCorona M;
    local plane Bounds;
    if(Style==2) return Spawn(class'SmokeMarker',Parent,,Where);
    M=Spawn(class'KFTacLightCorona',Parent,,Where,rot(-16384,0,0));
    if(M==None) return None;
    M.bOnlyRelevantToOwner=PrivatePreview;
    if(Style==1)
    {
        M.Texture=Texture'Icebreaker_T.Coronas.SoftFlare';
        M.Style=STY_Additive;
        M.SetDrawScale(56.0/Max(1,M.Texture.MaterialUSize()));
    }
    else
    {
        // Use the actual mesh the stock HUD draws for the trader direction.
        M.SetStaticMesh(class'KFShopDirectionPointer'.default.StaticMesh);
        M.SetDrawType(DT_StaticMesh);
        M.SetDrawScale(1);
        Bounds=M.GetRenderBoundingSphere();
        if(Bounds.W>0) M.SetDrawScale(23.0/Bounds.W);
    }
    M.bUpdateSimulatedPosition=true;
    M.NetUpdateFrequency=20;
    M.bHidden=false;
    return M;
}

function PreviewMarker(PlayerController Viewer,byte Style)
{
    local Actor M;
    local vector Eye,Ahead,Hit,Normal;
    if(Viewer==None || Viewer.Pawn==None) return;
    foreach Viewer.ChildActors(class'Actor',M)
        if(M.Tag=='ZedChainPreview' && !M.bDeleteMe) { Viewer.ClientMessage("Wait for the current marker preview to finish."); return; }
    Eye=Viewer.Pawn.Location+vect(0,0,1)*Viewer.Pawn.BaseEyeHeight;
    Ahead=Eye+vector(Viewer.Rotation)*240;
    if(Trace(Hit,Normal,Ahead,Eye,false)!=None) Ahead=Hit+Normal*26;
    if(VSize(Ahead-Eye)<70) { Viewer.ClientMessage("Face an open space to preview the chain marker."); return; }
    M=MakeMarker(Viewer,Ahead,Style,true);
    if(M==None) { Viewer.ClientMessage("Could not place the chain marker."); return; }
    M.Tag='ZedChainPreview';
    M.LifeSpan=6;
    Viewer.ClientMessage("Chain marker preview: six seconds in front of you.");
}

function UpdateMarker(out Chain C)
{
    local vector Offset;
    local byte Style;
    if(default.MarkerStyle<=2) Style=default.MarkerStyle;
    if(!default.bShowFlare || !RouteEnabled(C.Slot))
    {
        if(C.Marker!=None) C.Marker.Destroy();
        C.Marker=None;
        return;
    }
    if(C.Marker!=None && C.Style!=Style)
    {
        C.Marker.Destroy();
        C.Marker=None;
    }
    if(C.Marker!=None || C.Current==None || C.Current.Health<=0) return;
    Offset.Z=C.Current.CollisionHeight+28;
    C.Style=Style;
    C.Marker=MakeMarker(C.Current,C.Current.Location+Offset,Style);
    if(C.Marker!=None) Enable('Tick');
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
    if(SpawningSuccessor || BroodRules.Spawning || Game==None || Z==None ||
       !Game.bWaveInProgress || Game.bGameEnded || Game.WaveNum>=Game.FinalWave) return;
    if(default.bEnabled && Game.WaveNum+1>=RequiredWave() && Game.LastZVol!=None && Game.LastZVol.Encompasses(Z))
    {
        for(I=0;I<Game.NextSpawnSquad.Length;I++)
            if(Game.NextSpawnSquad[I]==Z.Class) InSquad=true;
    }
    if(!InSquad && !(BroodRules.CombatWave() && class'Broods'.default.bRollAtSpawn && BroodRules.ParentEnabled(Z))) return;
    C.NaturalStarter=InSquad;
    for(I=0;I<Pending.Length;I++) if(Pending[I].Zed==Z) return;
    C.Zed=Z; C.Wave=Game.WaveNum; C.Cycle=Game.SpecialListCounter;
    C.Remaining=Game.SquadsToUse.Length; C.Special=Game.bUsedSpecialSquad;
    Pending[Pending.Length]=C;
    Enable('Tick');
}

function bool LoadRoute(out Chain C)
{
    local class<ChainDefinition> R;
    if(C.Slot==0) return false;
    R=Route(C.Slot);
    C.Stages[0]=ResolveStage(R.default.Stage1); C.Stages[1]=ResolveStage(R.default.Stage2);
    C.Stages[2]=ResolveStage(R.default.Stage3); C.Stages[3]=ResolveStage(R.default.Stage4);
    return C.Stages[0]!=None;
}

function Track(KFMonster Z, Chain C)
{
    C.Current=Z;
    UpdateMarker(C);
    Chains[Chains.Length]=C;
}

function bool Enroll(Candidate CandidateZed)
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
    for(I=0;I<Chains.Length;I++) if(Chains[I].Current==CandidateZed.Zed) return true;
    C.Slot=PickRoute(CandidateZed.Zed);
    if(C.Slot==0) return false;
    if(ZombieClot(CandidateZed.Zed)!=None) EligibleClots++;
    if((default.MaxPerPack>0 && PackStarts>=default.MaxPerPack) ||
       (default.MaxStartsPerWave>0 && WaveStarts>=default.MaxStartsPerWave) ||
       (default.MaxActiveChains>0 && Chains.Length>=default.MaxActiveChains) ||
       FRand()*100>=FClamp(default.SpawnChance,0,100)) return false;
    if(!LoadRoute(C)) return false;
    Track(CandidateZed.Zed,C);
    PackStarts++; WaveStarts++; StartedChains++;
    return true;
}

function ConfirmSpawns(optional KFMonster Dying)
{
    local int I;
    local bool Chained;
    local Candidate C;
    for(I=0;I<Pending.Length;I++)
    {
        C=Pending[I];
        if(Dying!=None && C.Zed!=Dying) continue;
        Pending.Remove(I,1);
        I--;
        if(C.Zed==None || C.Zed.bDeleteMe || C.Zed.Controller==None ||
           (C.Zed.Health<=0 && C.Zed!=Dying)) continue;
        Chained=C.NaturalStarter && Enroll(C);
        BroodRules.Observe(C.Zed,0,Chained);
    }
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
            {
                if(SmokeMarker(Chains[I].Marker)!=None) SmokeMarker(Chains[I].Marker).Follow(Where);
                else Chains[I].Marker.SetLocation(Where);
            }
        }
    }
    if(!HasMarkers) Disable('Tick');
}

function bool HasNext(Chain C)
{
    return RouteEnabled(C.Slot) && C.NextStage<4 && C.Stages[C.NextStage]!=None;
}

function SpawnSuccessor(KFMonster Old, Chain C, int Depth)
{
    local class<KFMonster> T;
    local vector Spot;
    local KFMonster Z;

    T=C.Stages[C.NextStage];
    Spot=Old.Location;
    Spot.Z+=T.default.CollisionHeight-Old.CollisionHeight;
    Old.SetCollision(false,false,false);
    SpawningSuccessor=true;
    Z=Spawn(T,,,Spot,Old.Rotation);
    SpawningSuccessor=false;
    if(Z!=None && (VSize(Z.Location-Spot)>1 || Z.Controller==None))
    {
        if(Z.Controller!=None) Z.Controller.Destroy();
        Z.Destroy();
        Z=None;
    }
    if(Z==None)
    {
        FailedSpawns++;
        Log("KFEXT_CHAIN blocked successor at " $ Spot $ "; ending chain");
        return;
    }
    Game.NumMonsters++; Game.WaveMonsters++; SpawnedSuccessors++;
    KFGameReplicationInfo(Game.GameReplicationInfo).MaxMonsters=Max(0,Game.TotalMaxMonsters+Game.NumMonsters);
    C.NextStage++;
    Track(Z,C);
    BroodRules.Observe(Z,Depth,true);
    Log("KFEXT_CHAIN successor=" $ Z.Name $ " stage=" $ C.NextStage $ " location=" $ Z.Location $ " previous=" $ Old.Location $ " old_height=" $ Old.CollisionHeight $ " new_height=" $ Z.CollisionHeight);
}

function bool AssignChildRoute(KFMonster Child, Chain Parent, bool CanInherit, int Assigned)
{
    local Chain C;
    if(!default.bEnabled || Assigned>=Clamp(class'Broods'.default.MaxChainedChildren,0,32) ||
       (default.MaxActiveChains>0 && Chains.Length>=default.MaxActiveChains)) return false;
    if(class'Broods'.default.ChildRoutes~="Inherit")
    {
        if(!CanInherit) return false;
        C=Parent;
    }
    else if(class'Broods'.default.ChildRoutes~="Match")
    {
        if(Game.WaveNum+1<RequiredWave()) return false;
        C.Slot=PickRoute(Child);
        if(!LoadRoute(C)) return false;
    }
    else return false;
    if(FRand()*100>=FClamp(class'Broods'.default.ChildChainChance,0,100)) return false;
    Track(Child,C);
    return true;
}

function HandleDeath(KFMonster Old, bool PlayerKill)
{
    local Chain Parent;
    local array<KFMonster> Newborns;
    local int I, Depth, Assigned;
    local bool Chained, Advance, Birth, ChildChained;

    ConfirmSpawns(Old);
    for(I=0;I<Chains.Length;I++)
        if(Chains[I].Current==Old)
        {
            Parent=Chains[I]; Chains.Remove(I,1);
            if(Parent.Marker!=None) Parent.Marker.Destroy();
            Parent.Marker=None;
            Chained=RouteEnabled(Parent.Slot);
            break;
        }
    Advance=Chained && (!default.bPlayerKillsOnly || PlayerKill) && Game.bWaveInProgress && !Game.bGameEnded && HasNext(Parent);
    if(Chained && !HasNext(Parent)) CompletedChains++;
    Birth=BroodRules.MayGiveBirth(Old,Chained,PlayerKill,Depth);
    if(Advance && (!Birth || class'Broods'.default.bKeepSuccessor))
        SpawnSuccessor(Old,Parent,Depth);
    if(!Birth) return;
    BroodRules.GiveBirth(Old,ResolveStage(class'Broods'.default.OffspringType,true),Newborns);
    if(Advance && !class'Broods'.default.bKeepSuccessor && Newborns.Length==0)
        SpawnSuccessor(Old,Parent,Depth);
    for(I=0;I<Newborns.Length;I++)
    {
        ChildChained=AssignChildRoute(Newborns[I],Parent,Advance,Assigned);
        if(ChildChained) Assigned++;
        BroodRules.Observe(Newborns[I],Depth+1,ChildChained);
    }
}

function ScoreKill(Controller Killer,Controller Killed)
{
    if(Killed!=None && KFMonster(Killed.Pawn)!=None && Game!=None)
        HandleDeath(KFMonster(Killed.Pawn),PlayerController(Killer)!=None && Killer!=Killed);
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
    if(BroodRules!=None) BroodRules.Destroy();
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
