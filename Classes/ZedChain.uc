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
    foreach DynamicActors(class'Rules',ChainRules) break;
    if(ChainRules==None)
    {
        ChainRules=Spawn(class'Rules');
        if(Level.Game.GameRulesModifiers==None) Level.Game.GameRulesModifiers=ChainRules;
        else Level.Game.GameRulesModifiers.AddGameRules(ChainRules);
    }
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
