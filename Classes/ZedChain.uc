// Independent server-only mutator; no custom replicated actor classes.
class ZedChain extends Mutator;
var Rules ChainRules;

static function FillPlayInfo(PlayInfo PI)
{
    Super.FillPlayInfo(PI);
    class'Rules'.static.FillPlayInfo(PI);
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
    Description="Selected zeds start configurable chains of stock enemies. Optional overhead flare."
}
