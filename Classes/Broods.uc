// SPDX-License-Identifier: GPL-3.0-only
class Broods extends Info config(KFExtZedChain);

var config bool bEnabled, bPlayerKillsOnly, bRunSpawnMutators;
var config bool bParentClot, bParentCrawler, bParentGorefast, bParentStalker;
var config bool bParentBloat, bParentScrake, bParentFleshpound, bParentSiren, bParentHusk;
var config bool bRollAtSpawn, bKeepSuccessor;
var config int MaxGenerations, MaxChainedChildren;
var config string ParentScope, ChildRoutes;
var config float ChildChainChance;
var config string OffspringType;
var config float SpawnChance, SpawnRadius;
var config int MinimumWave, OffspringMin, OffspringMax, MaxBirthsPerWave, MaxLivingOffspring;
var KFGameType Game;
struct BroodMember
{
    var KFMonster Zed;
    var int Generation;
    var bool RolledAtSpawn, Selected;
};
var array<BroodMember> Members;
var bool Spawning;
var int BirthWave, WaveBirths, Births, SpawnedChildren, RejectedPositions;

static function FillPlayInfo(PlayInfo PI)
{
    Super.FillPlayInfo(PI);
    PI.AddSetting("Zed chain - Broods","bEnabled","Enable broods",0,0,"Check");
    PI.AddSetting("Zed chain - Broods","bParentClot","Parent: Clot",0,1,"Check");
    PI.AddSetting("Zed chain - Broods","bParentCrawler","Parent: Crawler",0,2,"Check");
    PI.AddSetting("Zed chain - Broods","bParentGorefast","Parent: Gorefast",0,3,"Check");
    PI.AddSetting("Zed chain - Broods","bParentStalker","Parent: Stalker",0,4,"Check");
    PI.AddSetting("Zed chain - Broods","bParentBloat","Parent: Bloat",0,5,"Check");
    PI.AddSetting("Zed chain - Broods","bParentScrake","Parent: Scrake",0,6,"Check");
    PI.AddSetting("Zed chain - Broods","bParentFleshpound","Parent: Fleshpound",0,7,"Check");
    PI.AddSetting("Zed chain - Broods","bParentSiren","Parent: Siren",0,8,"Check");
    PI.AddSetting("Zed chain - Broods","bParentHusk","Parent: Husk",0,9,"Check");
    PI.AddSetting("Zed chain - Broods","OffspringType","Offspring type",0,10,"Select","Clot;Clot;Crawler;Crawler;Gorefast;Gorefast;Stalker;Stalker;Bloat;Bloat;Scrake;Scrake;Fleshpound;Fleshpound;Siren;Siren;Husk;Husk");
    PI.AddSetting("Zed chain - Broods","MaxGenerations","Maximum brood generations",0,11,"Text","2;0:16");
    PI.AddSetting("Zed chain - Broods","SpawnChance","Birth chance (%)",0,12,"Text","6;0:100");
    PI.AddSetting("Zed chain - Broods","MinimumWave","First eligible wave",0,13,"Text","4;1:999");
    PI.AddSetting("Zed chain - Broods","bPlayerKillsOnly","Require a player kill",0,14,"Check");
    PI.AddSetting("Zed chain - Broods","OffspringMin","Minimum zeds per birth",0,15,"Text","3;0:32");
    PI.AddSetting("Zed chain - Broods","OffspringMax","Maximum zeds per birth",0,16,"Text","3;0:32");
    PI.AddSetting("Zed chain - Broods","SpawnRadius","Spawn radius (world units)",0,17,"Text","5;80:512");
    PI.AddSetting("Zed chain - Broods","MaxBirthsPerWave","Birth limit per wave (0: unlimited)",0,18,"Text","4;0:999");
    PI.AddSetting("Zed chain - Broods","MaxLivingOffspring","Living offspring limit",0,19,"Text","3;0:128");
    PI.AddSetting("Zed chain - Broods","bRunSpawnMutators","Run other mutators' spawn checks",0,20,"Check");
    PI.AddSetting("Zed chain - Broods","bRollAtSpawn","Roll when the parent spawns",0,21,"Check");
    PI.AddSetting("Zed chain - Broods","ParentScope","Eligible parents",0,22,"Select","Any;Any eligible zed;Chain;Chain members only;Unchained;Unchained zeds only");
    PI.AddSetting("Zed chain - Broods","ChildRoutes","Newborn routes",0,23,"Select","None;Ordinary offspring;Match;Start a matching route;Inherit;Inherit remaining stages");
    PI.AddSetting("Zed chain - Broods","ChildChainChance","Chance per child to chain (%)",0,24,"Text","6;0:100");
    PI.AddSetting("Zed chain - Broods","MaxChainedChildren","Maximum chained children per brood",0,25,"Text","2;0:32");
    PI.AddSetting("Zed chain - Broods","bKeepSuccessor","Keep the parent's normal successor",0,26,"Check");
}

static event string GetDescriptionText(string PropName)
{
    switch(PropName)
    {
        case "bEnabled": return "Applies after saving to subsequent eligible deaths. Disabling leaves existing offspring alive.";
        case "bParentClot":
        case "bParentCrawler":
        case "bParentGorefast":
        case "bParentStalker":
        case "bParentBloat":
        case "bParentScrake":
        case "bParentFleshpound":
        case "bParentSiren":
        case "bParentHusk": return "Allow this family to give birth when killed, including seasonal variants. Select any combination; selecting none disables births. All selected types share the chance and population limits. Applies after saving.";
        case "OffspringType": return "Regular stock zed family to spawn. Uses the current monster collection's seasonal variant or the standard variant if unsupported. Invalid INI values disable births; custom class names and bosses are not accepted. Applies to future births after saving.";
        case "MaxGenerations": return "1 permits births from the original generation only; 2 also lets their offspring give birth. 0 prevents births. A route change or successor never resets generation depth.";
        case "bRollAtSpawn": return "Roll once when the zed has spawned and its chain is known. A failed spawn roll is final even if you later switch back to death rolls. Zeds already alive get no retroactive spawn roll.";
        case "ParentScope": return "Use any eligible family, only active chain members, or only unchained zeds. Spawn rolls use membership after the route decision. Current eligibility and kill requirements are checked again at death.";
        case "ChildRoutes": return "Ordinary leaves children unmarked. Match uses an enabled route starting with the child's family. Inherit copies the parent's remaining stages; a parent without remaining stages gives no route.";
        case "ChildChainChance": return "Separate chance per successfully placed newborn. 100 attempts a route for every child until the per-brood or active chain limit. Natural starter chance and pack quotas are separate.";
        case "MaxChainedChildren": return "Limit how many newborns in one brood receive a route. 0 leaves all children ordinary. Also respects the active chain limit.";
        case "bKeepSuccessor": return "Keep the normal successor alongside the brood. When off, the brood replaces it if at least one child fits. If none fit, the normal successor is still attempted.";
        case "SpawnChance": return "One roll per eligible parent, at the selected time. 0 never selects; 100 always selects. Placement and population limits still apply at death.";
        case "MinimumWave": return "Displayed wave number, starting at 1. Trader time, boss waves and ended games never produce births. Applies after saving.";
        case "bPlayerKillsOnly": return "After saving, require a kill attributed to a player. Disable to also allow environmental and uncredited deaths during active waves.";
        case "OffspringMin":
        case "OffspringMax": return "Random inclusive brood size, applied at death after saving. Equal values give a fixed size; reversed bounds are sorted. 0 means no offspring. Space and population caps can reduce the actual number.";
        case "SpawnRadius": return "Maximum horizontal distance from the dead parent, after saving. Floor support and clearance use the selected offspring's size. Unsafe candidates are skipped; no distant fallback or retry queue.";
        case "MaxBirthsPerWave": return "Applies after saving. Counts births that produced at least one offspring. 0 is unlimited. Lowering the limit does not remove existing offspring.";
        case "MaxLivingOffspring": return "Applies after saving. Maximum living offspring from this mod across all types; 0 prevents births. The game's simultaneous-monster limit is also respected.";
        case "bRunSpawnMutators": return "Applies after saving. Enable standard AlwaysKeep/CheckReplacement spawn processing for newborn zeds; disable to keep them through AlwaysKeep. Does not disable other mods' damage, death or scanning effects, or simulate a natural spawn squad. Replacement mods must account for their own replacement actors.";
    }
    return Super.GetDescriptionText(PropName);
}

event PostBeginPlay()
{
    Super.PostBeginPlay();
    Game=KFGameType(Level.Game);
    BirthWave=-1;
    Disable('Tick');
    SetTimer(1,true);
}

function Prune()
{
    local int I;
    for(I=Members.Length-1;I>=0;I--)
        if(Members[I].Zed==None || Members[I].Zed.bDeleteMe) Members.Remove(I,1);
}

event Timer() { Prune(); }

function bool CombatWave()
{
    return default.bEnabled && Game!=None && !Game.bGameEnded && Game.bWaveInProgress &&
        Game.WaveNum<Game.FinalWave && Game.WaveNum+1>=Clamp(default.MinimumWave,1,999);
}

function bool Eligible(KFMonster Z, int Depth, bool Chained)
{
    return CombatWave() && Depth<Clamp(default.MaxGenerations,0,16) && ParentEnabled(Z) &&
        (default.ParentScope~="Any" || ((default.ParentScope~="Chain") && Chained) ||
         ((default.ParentScope~="Unchained") && !Chained));
}

function Observe(KFMonster Z, int Depth, bool Chained)
{
    local BroodMember M;
    M.RolledAtSpawn=CombatWave() && default.bRollAtSpawn && ParentEnabled(Z);
    if(Depth==0 && !M.RolledAtSpawn) return;
    M.Zed=Z;
    M.Generation=Depth;
    M.Selected=M.RolledAtSpawn && Eligible(Z,Depth,Chained) &&
        FRand()*100<FClamp(default.SpawnChance,0,100);
    Members[Members.Length]=M;
}

function bool MayGiveBirth(KFMonster Z, bool Chained, bool PlayerKill, out int Depth)
{
    local int I;
    local BroodMember M;
    for(I=0;I<Members.Length;I++)
        if(Members[I].Zed==Z)
        {
            M=Members[I];
            Members.Remove(I,1);
            break;
        }
    Depth=M.Generation;
    if(!Eligible(Z,Depth,Chained) || (default.bPlayerKillsOnly && !PlayerKill)) return false;
    if(BirthWave!=Game.WaveNum) { BirthWave=Game.WaveNum; WaveBirths=0; }
    if(default.MaxBirthsPerWave>0 && WaveBirths>=Clamp(default.MaxBirthsPerWave,0,999)) return false;
    if(M.RolledAtSpawn) return M.Selected;
    return !default.bRollAtSpawn && FRand()*100<FClamp(default.SpawnChance,0,100);
}

function int LivingDescendants()
{
    local int I, Count;
    for(I=0;I<Members.Length;I++)
        if(Members[I].Generation>0 && Members[I].Zed!=None && Members[I].Zed.Health>0) Count++;
    return Count;
}

function bool ParentEnabled(KFMonster Z)
{
    if(ZombieClot(Z)!=None) return default.bParentClot;
    if(ZombieCrawler(Z)!=None) return default.bParentCrawler;
    if(ZombieGorefast(Z)!=None) return default.bParentGorefast;
    if(ZombieStalker(Z)!=None) return default.bParentStalker;
    if(ZombieBloat(Z)!=None) return default.bParentBloat;
    if(ZombieScrake(Z)!=None) return default.bParentScrake;
    if(ZombieFleshpound(Z)!=None) return default.bParentFleshpound;
    if(ZombieSiren(Z)!=None) return default.bParentSiren;
    if(ZombieHusk(Z)!=None) return default.bParentHusk;
    return false;
}

function bool SafeFloor(KFMonster Mother, class<KFMonster> T, vector Candidate, out vector Spot)
{
    local vector Feet, Hit, Normal, Start, End, Extent, Offset;
    local Actor Surface;
    local PhysicsVolume Volume;
    local int I;
    Feet=Mother.Location; Feet.Z-=Mother.CollisionHeight;
    Candidate.Z=Feet.Z;
    // Support the center and cylinder edges; do not place across ledges or gaps.
    for(I=0;I<5;I++)
    {
        Offset=vect(0,0,0);
        if(I==1) Offset.X=T.default.CollisionRadius;
        if(I==2) Offset.X=-T.default.CollisionRadius;
        if(I==3) Offset.Y=T.default.CollisionRadius;
        if(I==4) Offset.Y=-T.default.CollisionRadius;
        Start=Candidate+Offset+vect(0,0,48);
        End=Candidate+Offset-vect(0,0,48);
        Surface=Trace(Hit,Normal,End,Start,false);
        if(Surface==None || Normal.Z<0.75 || Abs(Hit.Z-Feet.Z)>40) return false;
        if(I==0) { Spot=Candidate; Spot.Z=Hit.Z+T.default.CollisionHeight+2; }
        else if(Abs(Hit.Z-(Spot.Z-T.default.CollisionHeight-2))>12) return false;
    }
    Volume=Level.GetPhysicsVolume(Spot);
    if(Volume==None || Volume.bPainCausing || Volume.DamagePerSec>0 || Volume.bWaterVolume ||
       Spot.Z-T.default.CollisionHeight<=Level.KillZ) return false;
    Volume=Level.GetPhysicsVolume(Spot-vect(0,0,1)*T.default.CollisionHeight);
    if(Volume==None || Volume.bPainCausing || Volume.DamagePerSec>0 || Volume.bWaterVolume) return false;
    Start=Feet; Start.Z+=T.default.CollisionHeight+2;
    Extent.X=T.default.CollisionRadius;
    Extent.Y=Extent.X; Extent.Z=T.default.CollisionHeight-1;
    // Swept clearance from the corpse prevents births through nearby walls.
    if(Trace(Hit,Normal,Spot,Start,false,Extent)!=None) return false;
    return true;
}

function bool SafeChild(KFMonster Z, vector Spot, KFMonster Mother)
{
    if(Z==None || Z.bDeleteMe || Z.Health<=0 || Z.Controller==None) return false;
    if(VSize(Z.Location-Spot)>1 || Z.Region.Zone==None || Z.PhysicsVolume==None) return false;
    if(Z.Location.Z-Z.CollisionHeight<=Z.Region.Zone.KillZ ||
       Z.PhysicsVolume.bPainCausing || Z.PhysicsVolume.DamagePerSec>0 || Z.PhysicsVolume.bWaterVolume) return false;
    return Z.Controller.PointReachable(Mother.Location);
}

function GiveBirth(KFMonster Mother, class<KFMonster> T, out array<KFMonster> Newborns)
{
    local KFMonster Child;
    local Controller C;
    local int Low, High, Wanted, Made, Attempt, Attempts;
    local vector Candidate, Spot;
    local rotator Direction;
    local float Radius, InnerRadius, Phase;
    local bool Collide, BlockActors, BlockPlayers;
    if(T==None) return;
    Low=Clamp(Min(default.OffspringMin,default.OffspringMax),0,32);
    High=Clamp(Max(default.OffspringMin,default.OffspringMax),0,32);
    Wanted=Low+Rand(High-Low+1);
    Wanted=Min(Wanted,Clamp(default.MaxLivingOffspring,0,128)-LivingDescendants());
    // Invasion.Killed has already removed the mother from NumMonsters.
    Wanted=Min(Wanted,Max(0,Game.MaxMonsters-Game.NumMonsters));
    if(Wanted<=0) return;
    Radius=FClamp(default.SpawnRadius,80,512);
    InnerRadius=FMin(Radius,T.default.CollisionRadius*2+8);
    Phase=FRand()*65536;
    Attempts=Min(256,Wanted*12);
    Collide=Mother.bCollideActors; BlockActors=Mother.bBlockActors; BlockPlayers=Mother.bBlockPlayers;
    Mother.SetCollision(false,false,false);
    for(Attempt=0;Attempt<Attempts && Made<Wanted;Attempt++)
    {
        Direction.Yaw=int(Phase)+Attempt*25033;
        Candidate=Mother.Location+vector(Direction)*(InnerRadius+
            (Radius-InnerRadius)*(Attempt%12)/11);
        if(!SafeFloor(Mother,T,Candidate,Spot)) { RejectedPositions++; continue; }
        Spawning=true;
        Child=Spawn(T,Self,,Spot,Direction);
        Spawning=false;
        if(!SafeChild(Child,Spot,Mother))
        {
            if(Child!=None)
            { C=Child.Controller; Child.Destroy(); if(C!=None) C.Destroy(); }
            RejectedPositions++; continue;
        }
        Game.NumMonsters++; Game.WaveMonsters++;
        Newborns[Newborns.Length]=Child;
        Made++; SpawnedChildren++;
    }
    Mother.SetCollision(Collide,BlockActors,BlockPlayers);
    if(Made>0)
    {
        Births++; WaveBirths++;
        KFGameReplicationInfo(Game.GameReplicationInfo).MaxMonsters=Max(0,Game.TotalMaxMonsters+Game.NumMonsters);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
    bEnabled=False
    bPlayerKillsOnly=True
    bRunSpawnMutators=False
    bParentBloat=True
    OffspringType="Clot"
    MaxGenerations=1
    ParentScope="Any"
    ChildRoutes="None"
    ChildChainChance=100
    MaxChainedChildren=32
    bKeepSuccessor=True
    SpawnChance=10
    MinimumWave=3
    OffspringMin=10
    OffspringMax=10
    SpawnRadius=256
    MaxBirthsPerWave=3
    MaxLivingOffspring=30
}
