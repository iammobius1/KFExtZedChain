// Independent server-only mutator; no custom replicated actor classes.
class ZedChain extends Mutator;
var Rules ChainRules;

static function FillPlayInfo(PlayInfo PI)
{
    Super.FillPlayInfo(PI);
    class'Rules'.static.FillPlayInfo(PI);
    PI.PopClass();
    class'Broods'.static.FillPlayInfo(PI);
    PI.PopClass();
}

function PostBeginPlay()
{
    Super.PostBeginPlay();
    // A client must resolve the replicated stock mesh/texture even on maps
    // that never reference these two packages themselves.
    AddToPackageMap("DebugObjects");
    AddToPackageMap("Icebreaker_T");
    foreach DynamicActors(class'Rules',ChainRules) break;
    if(ChainRules==None)
    {
        ChainRules=Spawn(class'Rules');
        if(Level.Game.GameRulesModifiers==None) Level.Game.GameRulesModifiers=ChainRules;
        else Level.Game.GameRulesModifiers.AddGameRules(ChainRules);
    }
}

function Mutate(string Command,PlayerController Sender)
{
    local byte Style;
    if(Command~="chainmarker arrow" || Command~="chainmarker flare" || Command~="chainmarker sparks")
    {
        if(Command~="chainmarker flare") Style=1;
        else if(Command~="chainmarker sparks") Style=2;
        if(ChainRules!=None) ChainRules.PreviewMarker(Sender,Style);
        return;
    }
    Super.Mutate(Command,Sender);
}

function bool AlwaysKeep(Actor Other)
{
    if(ChainRules!=None && ChainRules.BroodRules!=None && ChainRules.BroodRules.Spawning &&
       Other.Owner==ChainRules.BroodRules && KFMonster(Other)!=None && !class'Broods'.default.bRunSpawnMutators)
        return true;
    return Super.AlwaysKeep(Other);
}

function bool CheckReplacement(Actor Other,out byte bSuperRelevant)
{
    if(ChainRules!=None && KFMonster(Other)!=None)
        ChainRules.ConsiderSpawn(KFMonster(Other));
    return true;
}

defaultproperties
{
    RemoteRole=ROLE_None
    bAlwaysRelevant=False
    FriendlyName="Zed chain"
    Description="Configurable zed chains and broods. Offspring can start or inherit routes."
}
