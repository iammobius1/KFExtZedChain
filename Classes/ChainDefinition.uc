// SPDX-License-Identifier: GPL-3.0-only
class ChainDefinition extends GameRules abstract config(KFExtZedChain);

var config bool bChainEnabled;
var config string Starter, Stage1, Stage2, Stage3, Stage4;
const Families="Clot;Clot;Crawler;Crawler;Gorefast;Gorefast;Stalker;Stalker;Scrake;Scrake;Fleshpound;Fleshpound;Bloat;Bloat;Siren;Siren;Husk;Husk";

static function DescribeRoute(PlayInfo PI, int Slot)
{
    local string Group, Choices;
    Group="Zed chain - Chain " $ Slot;
    Choices="End;End chain;" $ Families;
    PI.AddSetting(Group,"bChainEnabled","Enable this chain",0,0,"Check");
    PI.AddSetting(Group,"Starter","Starting zed",0,1,"Select",Families);
    PI.AddSetting(Group,"Stage1","First successor",0,2,"Select",Choices);
    PI.AddSetting(Group,"Stage2","Second successor",0,3,"Select",Choices);
    PI.AddSetting(Group,"Stage3","Third successor",0,4,"Select",Choices);
    PI.AddSetting(Group,"Stage4","Fourth successor",0,5,"Select",Choices);
}

static event string GetDescriptionText(string PropName)
{
    switch(PropName)
    {
        case "bChainEnabled": return "Allow this chain to start and advance after saving. A marked zed killed while its chain is disabled has no successor.";
        case "Starter": return "Naturally spawned family that can start this chain after saving. If multiple enabled chains match, one is chosen with equal odds after the single starter roll.";
        case "Stage1":
        case "Stage2":
        case "Stage3":
        case "Stage4": return "Spawn this family when the preceding zed dies. End chain skips this and all later slots. Existing chains keep their saved sequence. New chains use edits after saving.";
    }
    return Super.GetDescriptionText(PropName);
}

defaultproperties
{
    Starter="Clot"
    Stage1="Fleshpound"
    Stage2="End"
    Stage3="End"
    Stage4="End"
}
