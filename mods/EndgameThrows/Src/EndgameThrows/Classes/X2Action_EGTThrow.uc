// Let the normal fire tree own cover, targeting, damage reactions and interrupts.
// Play the donor's motion only. Its Sheath item, ammo and FireWeaponVolley are for a different weapon.
class X2Action_EGTThrow extends X2Action_Fire;

var XComGameState_EGTDrop Drop;
var EGTWeaponActor Prop;
var AnimNodeSequence Motion;
var bool OldNoNotifies, Released, Impacted, FinishedSignal;
var vector ReleasePoint, Destination, EndPoint;
var float TravelTime, ReleaseAt, Lift, PhaseTime, LastFrame;
var vector Blade, Pivot, StartCenter, EndCenter;
var rotator ReleaseGrip, Heading, Contact;
var int Turns, FlightFrames;

function Init()
{
    local XComGameState_EGTDrop D;
    super.Init();
    bUseAnimToSetNotifyTimer = false;
    foreach VisualizeGameState.IterateByClassType(class'XComGameState_EGTDrop', D)
    {
        if (D.OnGround && D.Weapon.ObjectID == AbilityContext.InputContext.ItemObject.ObjectID)
        {
            Drop = D;
            break;
        }
    }
}

// Read the effective animation so alternative sets and playback rates use the right frame.
static function float ReleaseTime(AnimSequence Sequence)
{
    local int Index;
    if (Sequence != none)
    {
        for (Index = 0; Index < Sequence.Notifies.Length; ++Index)
        {
            if (AnimNotify_FireWeaponVolley(Sequence.Notifies[Index].Notify) != none)
                return Sequence.Notifies[Index].Time;
        }
    }
    return 1.65;
}

// The Fusion Axe spins a separate two-bone projectile. These weapons have one
// bone, so rotate their real meshes about a point between grip and FX_Blade.
static function float FlightSeconds(float Distance)
{
    return FClamp(Distance / 1100.0, 0.62, 1.50);
}

static function int Revolutions(float Seconds)
{
    return Clamp(Round(Seconds * 3.0), 2, 4);
}

static function vector HeadOffset(name Family)
{
    return Family == 'Mjolnir' ? vect(9,0,20) : vect(13,0,26);
}

static function vector FlightSample(vector A, vector B, float T, float ArcHeight)
{
    local vector P;
    P = A + (B - A) * T;
    P.Z += 4.0 * ArcHeight * T * (1.0 - T);
    return P;
}

static function rotator SpinSample(rotator Facing, int TurnCount, float T)
{
    // Negative pitch tumbles the head forward. Align the head with the line of fire on contact.
    Facing.Pitch -= int((65536.0 * TurnCount + 11800.0) * T);
    return Facing;
}

static function float TossHeight(float T)
{
    T = FClamp(T, 0.0, 1.0);
    return 4.0 * 54.0 * T * (1.0 - T);
}

// Stop an early state sync from displaying a floor copy before the release.
function ReserveDrop()
{
    local EGTWeaponActor Pending;
    Pending = EGTWeaponActor(Drop.FindOrCreateVisualizer());
    if (Pending != none)
    {
        Pending.InThrow = true;
        Pending.Grounded = false;
        Pending.ShowLabel(false);
        Pending.Model.SetHidden(true);
    }
}

function DrawWeapon()
{
    if (Drop == none || Prop != none) return;
    Prop = EGTWeaponActor(Drop.FindOrCreateVisualizer());
    if (Prop == none) return;
    Prop.InThrow = true;
    Prop.SetLocation(UnitPawn.Location);
    Prop.BeginFlight();
    Blade = HeadOffset(Drop.Family);
    Pivot = Blade * 0.63;
}

// Flip above the open hand between the draw and the windup. End at the
// live socket, including the soldier's rotation and root motion.
function FollowHand(float Clock)
{
    local rotator Grip, Flip;
    local vector P, HandPivot;
    local float T;
    DrawWeapon();
    if (!UnitPawn.Mesh.GetSocketWorldLocationAndRotation('L_Hand', P, Grip))
    {
        P = UnitPawn.Location + vect(0,0,38) + vector(UnitPawn.Rotation) * 25;
        Grip = UnitPawn.Rotation;
    }
    T = FClamp((Clock - 0.53) / 0.51, 0.0, 1.0);
    if (T > 0.0 && T < 1.0)
    {
        HandPivot = P + (Pivot >> Grip);
        Flip.Pitch = -int(65536.0 * T);
        Grip = RTransform(Flip, Grip);
        P = HandPivot - (Pivot >> Grip);
        P.Z += TossHeight(T);
    }
    ReleasePoint = P;
    ReleaseGrip = Grip;
    if (Prop != none)
    {
        Prop.SetRotation(Grip);
        Prop.SetLocation(P);
    }
}

function ReleaseWeapon()
{
    local vector MissOffset, Chest;
    local rotator ChestRotation;
    local XComUnitPawn Victim;
    if (Released) return;
    Released = true;
    class'EGTPickupLightning'.static.PlayOn(UnitPawn);
    if (Prop != none) Prop.StartFlightArc();
    if (Drop != none) Destination = `XWORLD.GetPositionFromTileCoordinates(Drop.Landing);
    else Destination = TargetLocation;
    if (TargetUnit != none) Victim = TargetUnit.GetPawn();
    if (Victim != none)
    {
        Destination = Victim.Location + vect(0,0,22);
        if (Victim.Mesh != none && Victim.Mesh.GetSocketWorldLocationAndRotation('FX_Chest', Chest, ChestRotation))
            Destination = Chest;
    }
    if (!AbilityContext.IsResultContextHit())
    {
        MissOffset = Normal((Destination - ReleasePoint) cross vect(0,0,1));
        Destination += MissOffset * 65.0;
    }
    TravelTime = FlightSeconds(VSize(Destination - ReleasePoint));
    Lift = FClamp(VSize2D(Destination - ReleasePoint) * 0.085, 38.0, 106.0);
    Turns = Revolutions(TravelTime);
    Heading = Rotator(Destination - ReleasePoint);
    Contact = SpinSample(Heading, Turns, 1.0);
    StartCenter = ReleasePoint + (Pivot >> ReleaseGrip);
    EndCenter = Destination - ((Blade - Pivot) >> Contact);
    EndPoint = Destination;
    if (Drop != none && `XWORLD.GetFloorPositionForTile(Drop.Landing, EndPoint)) EndPoint.Z += 7.0;
    `log("EGT_RELEASE" @ AbilityContext.InputContext.ItemObject.ObjectID @ TravelTime @ Turns @ (Prop != none && Prop.Model.SkeletalMesh != none),true,'EndgameThrows');
}

function PresentFlight(float T)
{
    local vector P;
    local rotator R, Basis;
    if (Prop == none) return;
    // Blend the grip before adding full turns, keeping the spin continuous.
    Basis = RLerp(ReleaseGrip, Heading, FMin(1.0,T * 5.0), true);
    R = SpinSample(Basis, Turns, T);
    P = FlightSample(StartCenter, EndCenter, T, Lift) - (Pivot >> R);
    Prop.SetRotation(R);
    Prop.SetLocation(P);
}

function PresentLanding(float T)
{
    local rotator Flat, R;
    local vector P;
    if (Prop == none) return;
    Flat.Roll = 16384;
    Flat.Yaw = 7900;
    R = RLerp(Contact, Flat, T * (2.0 - T), true);
    P = FlightSample(EndCenter - (Pivot >> Contact), EndPoint, T * T, 9.0);
    Prop.SetRotation(R);
    Prop.SetLocation(P);
}

// Limit jumps under time dilation or a hitch. Every pass yields a visual frame.
static function float StepClock(float Previous, float Delta)
{
    return Previous + FClamp(Delta, 0.0, 0.045);
}

function AdvanceClock()
{
    PhaseTime = StepClock(PhaseTime, ExecutingTime - LastFrame);
    LastFrame = ExecutingTime;
}

static function bool ChargeOnHit(EAbilityHitResult Result)
{
    return class'XComGameStateContext_Ability'.static.IsHitResultHit(Result);
}

function Impact()
{
    if (Impacted) return;
    Impacted = true;
    `log("EGT_IMPACT" @ FlightFrames @ AbilityContext.ResultContext.HitResult,true,'EndgameThrows');
    if (Prop != none)
    {
        Prop.StopFlightArc();
        Prop.SetLocation(Destination - (Blade >> Contact));
    }
    if (ChargeOnHit(AbilityContext.ResultContext.HitResult))
    {
        if (Prop != none) Prop.Spark(true);
        if (TargetUnit != none)
            class'EGTPickupLightning'.static.PlayOn(TargetUnit.GetPawn());
    }
    // This signals an already-resolved hit or miss. It never applies a second damage effect.
    super.ProjectileNotifyHit(true, Destination);
}

function CompleteAction()
{
    if (Motion != none) Motion.bNoNotifies = OldNoNotifies;
    // Forced skips still need a single hit notification and a valid floor item.
    if (!Released)
    {
        FollowHand(1.65);
        ReleaseWeapon();
    }
    Impact();
    if (Prop != none) Prop.InThrow = false;
    if (Drop != none) Drop.SyncVisualizer();
    if (!FinishedSignal)
    {
        FinishedSignal = true;
        `XEVENTMGR.TriggerEvent('Visualizer_AnimationFinished', self, self);
    }
    UnitPawn.ProjectileOverwriteAim = false;
    super.CompleteAction();
}

simulated state Executing
{
Begin:
    Unit.CurrentFireAction = self;
    VisualizationMgr.SetInterruptionSloMoFactor(Unit, 1.0);
    UnitPawn.EnableRMA(true, true);
    UnitPawn.EnableRMAInteractPhysics(true);
    AnimParams.AnimName = 'NO_AxeThrow_BM';
    if (!UnitPawn.GetAnimTreeController().CanPlayAnimation(AnimParams.AnimName))
        AnimParams.AnimName = 'NO_AxeThrow_CV';
    if (UnitPawn.GetAnimTreeController().CanPlayAnimation(AnimParams.AnimName))
        Motion = UnitPawn.GetAnimTreeController().PlayFullBodyDynamicAnim(AnimParams);
    ReleaseAt = 1.65;
    if (Motion != none)
    {
        // Do not fire the stock Axe volley or move its paired sheath item.
        OldNoNotifies = Motion.bNoNotifies;
        Motion.bNoNotifies = true;
        ReleaseAt = ReleaseTime(Motion.AnimSeq);
    }
    // Drive the moving mesh from the latent action itself. A blocking FinishAnim
    // must not consume the complete release and flight interval.
    if (Drop != none) ReserveDrop();
    LastFrame = ExecutingTime;
    PhaseTime = 0;
    while (PhaseTime < ReleaseAt && !IsTimedOut())
    {
        if (PhaseTime >= 0.30) FollowHand(PhaseTime);
        Sleep(0.0);
        if (Motion != none && Motion.bPlaying && ExecutingTime < 2.7)
            PhaseTime = FMax(PhaseTime, Motion.CurrentTime);
        else
            PhaseTime = StepClock(PhaseTime, ExecutingTime - LastFrame);
        LastFrame = ExecutingTime;
    }
    FollowHand(ReleaseAt);
    ReleaseWeapon();
    PhaseTime = 0;
    LastFrame = ExecutingTime;
    while (PhaseTime < TravelTime && !IsTimedOut())
    {
        PresentFlight(PhaseTime / TravelTime);
        ++FlightFrames;
        Sleep(0.0);
        AdvanceClock();
    }
    PresentFlight(1.0);
    Impact();
    PhaseTime = 0;
    LastFrame = ExecutingTime;
    while (PhaseTime < 0.32 && !IsTimedOut())
    {
        PresentLanding(PhaseTime / 0.32);
        Sleep(0.0);
        AdvanceClock();
    }
    if (Prop != none && Drop != none) Prop.Settle(Drop.Landing);
    if (Motion != none)
    {
        if (Motion.bPlaying && !IsTimedOut()) FinishAnim(Motion);
        Motion.bNoNotifies = OldNoNotifies;
        Motion = none;
    }
    CompleteAction();
}
