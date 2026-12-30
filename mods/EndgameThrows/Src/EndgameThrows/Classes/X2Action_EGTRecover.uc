class X2Action_EGTRecover extends X2Action;

var XComGameState_EGTDrop Drop;
var EGTWeaponActor Prop;
var vector StartPoint, EndPoint, P;
var rotator Orientation;
var float T, Duration;
var XGUnit Receiver;

function PlayPickupLightning()
{
    if (UnitPawn == none || Drop == none || Drop.OnGround || Drop.RecoveredBy <= 0) return;
    class'EGTPickupLightning'.static.PlayOn(UnitPawn);
}

function CompleteAction()
{
    if (Drop != none) Drop.SyncVisualizer();
    super.CompleteAction();
}

simulated state Executing
{
Begin:
    PlayPickupLightning();
    if (Drop != none) Prop = EGTWeaponActor(Drop.GetVisualizer());
    if (Prop != none)
    {
        Prop.BeginFlight();
        StartPoint = Prop.Location;
        EndPoint = UnitPawn.Location;
        Receiver = XGUnit(`XCOMHISTORY.GetVisualizer(Drop.Thrower.ObjectID));
        if (Receiver != none && Receiver.GetPawn() != none)
        {
            EndPoint = Receiver.GetPawn().Location;
            if (Prop.SourceMesh != none && VSize(Prop.SourceMesh.GetPosition() - EndPoint) < 160)
                EndPoint = Prop.SourceMesh.GetPosition();
        }
        Duration = FClamp(VSize(EndPoint - StartPoint) / 1650.0, 0.22, 0.75);
        Orientation = Rotator(EndPoint - StartPoint);
        while (ExecutingTime < Duration)
        {
            T = FClamp(ExecutingTime / Duration, 0.0, 1.0);
            P = StartPoint + (EndPoint - StartPoint) * T;
            P.Z += 320.0 * T * (1.0 - T);
            Orientation.Pitch = int(65536.0 * T);
            Prop.SetLocation(P);
            Prop.SetRotation(Orientation);
            Sleep(0.0);
        }
        Prop.SetLocation(EndPoint);
        Prop.Spark(false);
    }
    CompleteAction();
}
