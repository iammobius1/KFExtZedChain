// Each client renders the stock breaker-box smoke and spark particles locally.
class SmokeMarker extends Info;

var Breaker_Damaged_OneOff CurrentBurst, PreviousBurst;

event PostBeginPlay()
{
    Super.PostBeginPlay();
    Pulse();
    SetTimer(1.0,true);
}

function Pulse()
{
    if(PreviousBurst!=None) PreviousBurst.Destroy();
    PreviousBurst=CurrentBurst;
    CurrentBurst=Spawn(class'Breaker_Damaged_OneOff',Owner,,Location,rot(0,0,0));
    if(CurrentBurst!=None)
    {
        CurrentBurst.bOnlyRelevantToOwner=(PlayerController(Owner)!=None);
        CurrentBurst.NetUpdateFrequency=20;
    }
}

event Timer()
{
    if(Owner==None || Owner.bDeleteMe) Destroy();
    else Pulse();
}

function Follow(vector Where)
{
    SetLocation(Where);
    if(CurrentBurst!=None) CurrentBurst.SetLocation(Where);
    if(PreviousBurst!=None) PreviousBurst.SetLocation(Where);
}

event Destroyed()
{
    if(CurrentBurst!=None) CurrentBurst.Destroy();
    if(PreviousBurst!=None) PreviousBurst.Destroy();
    Super.Destroyed();
}

defaultproperties
{
    RemoteRole=ROLE_None
    bGameRelevant=True
}
