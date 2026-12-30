class EGTWeaponActor extends Actor notplaceable;

// Cosmetic only. This actor neither blocks paths nor owns a second inventory item.
var SkeletalMeshComponent Model;
var ParticleSystemComponent FlightArc, SpinTrail;
var bool InThrow;
var SkeletalMeshComponent SourceMesh;
var int ItemID, DropID, LabelRow;
var name Kind;
var bool Grounded, LabelShown;
var TTile ImpactTile, CurrentTile;

function bool BindMesh()
{
    local XGWeapon Visual;
    local SkeletalMeshComponent Equipped;
    local int Index;
    local SkeletalMesh Spare;
    local string MeshPath;
    Visual = XGWeapon(`XCOMHISTORY.GetVisualizer(ItemID));
    if (Visual != none && Visual.GetEntity() != none)
        Equipped = SkeletalMeshComponent(Visual.GetEntity().Mesh);
    // A utility item may have no active weapon entity while the soldier changes grip.
    if (Equipped == none || Equipped.SkeletalMesh == none)
    {
        if (Model.SkeletalMesh == none)
        {
            MeshPath = Kind == 'Mjolnir' ? "WeaponThor.Meshes.SM_MjolnirFF" : "WeaponThor.Meshes.SM_StormbreakerFF";
            Spare = SkeletalMesh(`CONTENT.RequestGameArchetype(MeshPath));
            if (Spare == none) return false;
            Model.SetSkeletalMesh(Spare);
        }
        SetHidden(false);
        Model.SetHidden(false);
        return true;
    }
    SetHidden(false);
    if (SourceMesh != Equipped)
    {
        SourceMesh = Equipped;
        Model.SetSkeletalMesh(Equipped.SkeletalMesh);
        Model.SetScale(Equipped.Scale);
        Model.SetScale3D(Equipped.Scale3D);
        for (Index = 0; Index < Equipped.GetNumElements(); ++Index)
            Model.SetMaterial(Index, Equipped.GetMaterial(Index));
    }
    Equipped.SetHidden(true);
    Model.SetHidden(false);
    return true;
}

function ShowLabel(bool Show)
{
    local UIWorldMessageMgr UI;
    local vector P;
    local string Key, Caption;
    local XComGameState_EGTDrop D;
    local XComGameState_Unit OwnerUnit;
    if (Show == LabelShown || `PRES == none) return;
    UI = `PRES.GetWorldMessenger();
    if (UI == none || !UI.bIsInited) return;
    Key = "EGT_ground_" $ DropID;
    if (Show)
    {
        P = Location;
        P.Z += 48.0 + 52.0 * LabelRow;
        Caption = Kind == 'Mjolnir' ? "Mjolnir" : "Stormbreaker";
        D = XComGameState_EGTDrop(`XCOMHISTORY.GetGameStateForObjectID(DropID));
        if (D != none) OwnerUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(D.Thrower.ObjectID));
        if (OwnerUnit != none && OwnerUnit.GetLastName() != "") Caption $= " (" $ OwnerUnit.GetLastName() $ ")";
        UI.Message(Caption, P,, eColor_Xcom, class'UIWorldMessageMgr'.const.FXS_MSG_BEHAVIOR_STEADY, Key, eTeam_XCom,,, -1);
    }
    else UI.RemoveMessage(Key);
    LabelShown = Show;
}

// A local-space ring follows the spinning head, with no emitter left on the ground.
function StartFlightArc()
{
    local ParticleSystem Ring, TrailFX;
    if (FlightArc != none || SpinTrail != none || Grounded) return;
    // Same moving contrail the Fusion Axe attaches to its unified projectile.
    TrailFX = ParticleSystem(`CONTENT.RequestGameArchetype("DLC_2_FX_Throwing_Axe_BM.P_Axe_BM_Throw_Trail"));
    if (TrailFX != none)
    {
        SpinTrail = new(self) class'ParticleSystemComponent';
        SpinTrail.bAutoActivate = false;
        SpinTrail.SetTemplate(TrailFX);
        SpinTrail.SetTickGroup(TG_EffectsUpdateWork);
        SpinTrail.SetScale(0.80);
        AttachComponent(SpinTrail);
        SpinTrail.ActivateSystem(true);
    }
    Ring = ParticleSystem(`CONTENT.RequestGameArchetype("FX_Gremlin_Capacitor_Discharge.P_Capacitor_Discharge_Charging"));
    if (Ring == none) return;
    FlightArc = new(self) class'ParticleSystemComponent';
    FlightArc.bAutoActivate = false;
    FlightArc.SetTemplate(Ring);
    FlightArc.SetAbsolute(false, false, false);
    FlightArc.SetTickGroup(TG_EffectsUpdateWork);
    FlightArc.SetScale(0.8);
    if (Model != none && Model.GetSocketByName('FX_Blade') != none)
        Model.AttachComponentToSocket(FlightArc, 'FX_Blade');
    else
        AttachComponent(FlightArc);
    FlightArc.ActivateSystem(true);
}

function StopFlightArc()
{
    if (SpinTrail != none)
    {
        SpinTrail.DeactivateSystem();
        DetachComponent(SpinTrail);
        SpinTrail = none;
    }
    if (FlightArc == none) return;
    FlightArc.DeactivateSystem();
    if (Model != none && Model.GetSocketByName('FX_Blade') != none)
        Model.DetachComponent(FlightArc);
    else
        DetachComponent(FlightArc);
    FlightArc = none;
}

function BeginFlight()
{
    StopFlightArc();
    ClearTimer(nameof(CheckGround));
    Grounded = false;
    ShowLabel(false);
    BindMesh();
}

function Spark(bool Impact)
{
    local ParticleSystem Lightning;
    local AkEvent Cue;
    Lightning = ParticleSystem(`CONTENT.RequestGameArchetype("FX_Gremlin_Capacitor_Discharge.P_Capacitor_Discharge_Burst"));
    if (Lightning != none) WorldInfo.MyEmitterPool.SpawnEmitter(Lightning, Location);
    if (Impact)
    {
        Cue = AkEvent(`CONTENT.RequestGameArchetype("SoundX2GremlinFX.Capacitor_Discharge"));
        if (Cue != none) PlayAkEvent(Cue);
    }
}

function CheckGround()
{
    local vector P;
    local TTile FloorTile;
    local rotator Flat;
    local int Row;
    if (!Grounded) return;
    BindMesh();
    if (!class'XComGameState_EGTDrop'.static.GroundBelow(ImpactTile, FloorTile)) return;
    Row = class'XComGameState_EGTDrop'.static.StackIndex(DropID, FloorTile);
    if (LabelShown && LabelRow == Row && CurrentTile.Z == FloorTile.Z && CurrentTile.X == FloorTile.X && CurrentTile.Y == FloorTile.Y) return;
    ShowLabel(false);
    CurrentTile = FloorTile;
    LabelRow = Row;
    if (!`XWORLD.GetFloorPositionForTile(FloorTile, P)) P = `XWORLD.GetPositionFromTileCoordinates(FloorTile);
    // Local Y is the thin dimension of both measured meshes. Lie flat with a small gap.
    P.Z += 7.0;
    P.Y += (Row % 2 == 0) ? -14.0 : 14.0;
    P.X += ((Row / 2) % 2 == 0) ? -5.0 : 12.0;
    P.Z += 2.0 * Row;
    Flat.Roll = 16384;
    Flat.Yaw = (Row % 2 == 0) ? 7900 : -7900;
    SetRotation(Flat);
    SetLocation(P);
    ShowLabel(true);
}

function Settle(TTile Tile)
{
    StopFlightArc();
    InThrow = false;
    ImpactTile = Tile;
    Grounded = true;
    CheckGround();
    SetTimer(0.35, true, nameof(CheckGround));
}

function TakeBack()
{
    local XGWeapon Visual;
    StopFlightArc();
    ClearTimer(nameof(CheckGround));
    Grounded = false;
    InThrow = false;
    ShowLabel(false);
    Model.SetHidden(true);
    if (SourceMesh != none) SourceMesh.SetHidden(false);
    Visual = XGWeapon(`XCOMHISTORY.GetVisualizer(ItemID));
    if (Visual != none && Visual.GetEntity() != none && Visual.GetEntity().Mesh != none)
        Visual.GetEntity().Mesh.SetHidden(false);
    SourceMesh = none;
}

defaultproperties
{
    Begin Object Class=SkeletalMeshComponent Name=DropModel
        HiddenGame=true
        bUpdateSkelWhenNotRendered=true
        bForceUpdateAttachmentsInTick=true
        CollideActors=false
        BlockActors=false
        BlockZeroExtent=false
        BlockNonZeroExtent=false
        BlockRigidBody=false
        CastShadow=true
    End Object
    Model=DropModel
    Components.Add(DropModel)
    Physics=PHYS_None
    bCollideWorld=false
    bCollideActors=false
    bBlockActors=false
    bProjTarget=false
    bNoDelete=false
    bStatic=false
    RemoteRole=ROLE_None
}
