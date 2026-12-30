class X2Action_MWAThrow extends X2Action_Fire;

// Cosmetic only. The ability resolves hit, miss, ammo and damage once.
var MWAThrownProp Prop;
var AnimNodeSequence Motion;
var bool OldNoNotifies, Released, Impacted, FinishedSignal;
var vector ReleasePoint, Destination, Blade, Pivot, StartCenter, EndCenter;
var float TravelTime, ReleaseAt, Lift, PhaseTime, LastFrame;
var rotator ReleaseGrip, Heading, Contact;
var int Turns;
function Init()
{
    super.Init();
    bUseAnimToSetNotifyTimer = false;
}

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

static function float FlightSeconds(float Distance)
{
    return FClamp(Distance / 1140.0, 0.34, 1.36);
}
static function int Revolutions(float Seconds)
{
    return Clamp(Round(Seconds * 3.9), 1, 5);
}
// 64 units/m. Height above the straight chord is g * time squared / 8.
static function float ArcRise(float Seconds)
{
    return 78.48 * Seconds * Seconds;
}

static function vector FlightSample(vector A, vector B, float T, float ArcHeight)
{
    local vector P;
    P = A + (B - A) * T;
    P.Z += 4.0 * ArcHeight * T * (1.0 - T);
    return P;
}

static function vector EdgePoint()
{
    return vect(9.1292,0,10.0509);
}
static function vector BalancePoint()
{
    // Estimate including pinned scales and lightened tang. Keeper space.
    return vect(2.80,0,6.30);
}
static function rotator SpinSample(rotator Facing, int TurnCount, float T)
{
    local rotator Edge;
    Edge = Rotator(EdgePoint() - BalancePoint());
    Facing.Pitch -= int((65536.0 * TurnCount + Edge.Pitch) * T);
    return Facing;
}
function DrawWeapon()
{
    local XComWeapon Source;
    local SkeletalMeshComponent Equipped;
    if (Prop != none) return;
    if (WeaponVisualizer != none) Source = WeaponVisualizer.GetEntity();
    if (Source != none) Equipped = SkeletalMeshComponent(Source.Mesh);
    Prop = UnitPawn.Spawn(class'MWAThrownProp',UnitPawn,,UnitPawn.Location);
    if (Prop == none) return;
    if (Equipped != none && Equipped.SkeletalMesh != none && Equipped.SkeletalMesh.Name == 'SK_Flight')
        Prop.Model.SetSkeletalMesh(Equipped.SkeletalMesh);
    else
        Prop.Model.SetSkeletalMesh(SkeletalMesh(`CONTENT.RequestGameArchetype("MWA_Models.SK_Flight")));
    if (Equipped != none && Equipped.SkeletalMesh != none && Equipped.SkeletalMesh.Name == 'SK_Flight')
        Equipped.SetHidden(true);
    Prop.Model.SetHidden(false);
}
function FollowHand()
{
    DrawWeapon();
    if (!UnitPawn.Mesh.GetSocketWorldLocationAndRotation('L_Hand', ReleasePoint, ReleaseGrip))
    {
        ReleasePoint = UnitPawn.Location + vect(0,0,38) + vector(UnitPawn.Rotation) * 25;
        ReleaseGrip = UnitPawn.Rotation;
    }
    if (Prop != none)
    {
        Prop.SetRotation(ReleaseGrip);
        Prop.SetLocation(ReleasePoint);
    }
}
function ReleaseWeapon()
{
    local vector MissOffset, Chest;
    local rotator ChestRotation;
    local XComUnitPawn Victim;
    if (Released) return;
    Released = true;
    Blade = EdgePoint();
    Pivot = BalancePoint();
    Destination = TargetLocation;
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
    Lift = ArcRise(TravelTime);
    Turns = Revolutions(TravelTime);
    Heading = Rotator(Destination - ReleasePoint);
    Contact = SpinSample(Heading, Turns, 1.0);
    StartCenter = ReleasePoint + (Pivot >> ReleaseGrip);
    EndCenter = Destination - ((Blade - Pivot) >> Contact);
    if (Prop != none) Prop.StartTrail();
    `log("MWA_RELEASE" @ AbilityContext.InputContext.ItemObject.ObjectID @ TravelTime @ Turns @ Lift);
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
static function float StepClock(float Previous, float Delta)
{
    return Previous + FClamp(Delta, 0.0, 0.045);
}

function AdvanceClock()
{
    PhaseTime = StepClock(PhaseTime, ExecutingTime - LastFrame);
    LastFrame = ExecutingTime;
}
function Impact()
{
    if (Impacted) return;
    Impacted = true;
    if (Prop != none) Prop.EndFlight(AbilityContext.IsResultContextHit(), Destination);
    super.ProjectileNotifyHit(true, Destination);
}
function CompleteAction()
{
    if (Motion != none) Motion.bNoNotifies = OldNoNotifies;
    if (!Released)
    {
        FollowHand();
        ReleaseWeapon();
    }
    Impact();
    if (Prop != none)
    {
        Prop.Destroy();
        Prop = none;
    }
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
    AnimParams.AnimName = 'NO_AxeThrow_CV';
    if (!UnitPawn.GetAnimTreeController().CanPlayAnimation(AnimParams.AnimName))
        AnimParams.AnimName = 'NO_AxeThrow_BM';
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
    
    LastFrame = ExecutingTime;
    PhaseTime = 0;
    while (PhaseTime < ReleaseAt && !IsTimedOut())
    {
        if (PhaseTime >= 0.30) FollowHand();
        Sleep(0.0);
        if (Motion != none && Motion.bPlaying && ExecutingTime < 2.7)
            PhaseTime = FMax(PhaseTime, Motion.CurrentTime);
        else
            PhaseTime = StepClock(PhaseTime, ExecutingTime - LastFrame);
        LastFrame = ExecutingTime;
    }
    FollowHand();
    ReleaseWeapon();
    PhaseTime = 0;
    LastFrame = ExecutingTime;
    while (PhaseTime < TravelTime && !IsTimedOut())
    {
        PresentFlight(PhaseTime / TravelTime);
        
        Sleep(0.0);
        AdvanceClock();
    }
    PresentFlight(1.0);
    Impact();
    if (Motion != none)
    {
        if (Motion.bPlaying && !IsTimedOut()) FinishAnim(Motion);
        Motion.bNoNotifies = OldNoNotifies;
        Motion = none;
    }
    CompleteAction();
}


