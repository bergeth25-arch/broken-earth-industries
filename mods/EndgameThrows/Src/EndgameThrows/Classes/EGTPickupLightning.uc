// Transient cosmetic charge shared by release, confirmed impact and recovery.
class EGTPickupLightning extends Actor notplaceable;

var XComUnitPawn Picker;
var SkeletalMeshComponent Rig;
var array<ParticleSystemComponent> Arcs;

static function PlayOn(XComUnitPawn Soldier)
{
    local EGTPickupLightning Pulse;
    if (Soldier == none || Soldier.bDeleteMe || Soldier.Mesh == none) return;
    Pulse = `XCOMGAME.Spawn(class'EGTPickupLightning',Soldier,,Soldier.Location,,,true);
    if (Pulse != none) Pulse.Charge(Soldier);
}

function AddArc(string Path, name Mount, float Size, bool UseSocket)
{
    local ParticleSystem TemplateFX;
    local ParticleSystemComponent Arc;
    local bool SocketFound;

    if (Picker == none || Picker.bDeleteMe || Rig == none || Picker.Mesh != Rig) return;
    SocketFound = UseSocket && Rig.GetSocketByName(Mount) != none;
    if (!SocketFound && Rig.MatchRefBone(Mount) == INDEX_NONE)
    {
        if (!UseSocket) return;
        Mount = 'Ribcage';
        if (Rig.MatchRefBone(Mount) == INDEX_NONE) Mount = Rig.GetBoneName(0);
        if (Mount == '') return;
    }
    TemplateFX = ParticleSystem(`CONTENT.RequestGameArchetype(Path));
    if (TemplateFX == none) return;

    // Never stop a soldier's existing focus effect or reuse an emitter pool component.
    Arc = new(Picker) class'ParticleSystemComponent';
    Arc.bAutoActivate = false;
    Arc.SetTemplate(TemplateFX);
    // The stock radial arcs sample the moving ribcage through this actor parameter.
    Arc.SetActorParameter('BoneSocketActor', Picker);
    Arc.SetAbsolute(false, false, false);
    Arc.SetTickGroup(TG_EffectsUpdateWork);
    Arc.SetScale(Size * Picker.PerkEffectScale);
    if (SocketFound) Rig.AttachComponentToSocket(Arc, Mount);
    else Rig.AttachComponent(Arc, Mount);
    Arcs.AddItem(Arc);
    Arc.ActivateSystem(true);
}

function Charge(XComUnitPawn Soldier)
{
    if (Soldier == none || Soldier.Mesh == none) return;
    Picker = Soldier;
    Rig = Soldier.Mesh;
    // Start immediately, then add the sustained field after the flash.
    AddArc("FX_Gremlin_Revival_Protocol.P_Revival_Target", 'FX_Chest', 1.0, true);
    SetTimer(0.15, false, nameof(ChargedField));
    SetTimer(1.95, false, nameof(FadeField));
}

function ChargedField()
{
    local string Ring;
    Ring = "FX_Gremlin_Capacitor_Discharge.P_Capacitor_Discharge_Charging";
    AddArc(Ring, 'LForearm', 0.65, false);
    AddArc(Ring, 'RForearm', 0.65, false);
    // The focus system samples a specific bone. Use a second ring on non-human rigs.
    if (Rig != none && Rig.MatchRefBone('Ribcage') != INDEX_NONE)
        AddArc("FX_Templar_Focus.P_Focus_Lv3", 'FX_Chest', 1.0, true);
    else
        AddArc(Ring, 'FX_Chest', 1.15, true);
}

function FadeField()
{
    local ParticleSystemComponent Arc;
    foreach Arcs(Arc)
        if (Arc != none) Arc.DeactivateSystem();
}

event Destroyed()
{
    local ParticleSystemComponent Arc;
    ClearTimer(nameof(ChargedField));
    ClearTimer(nameof(FadeField));
    FadeField();
    foreach Arcs(Arc)
        if (Arc != none && Rig != none && Picker != none && !Picker.bDeleteMe)
            Rig.DetachComponent(Arc);
    Arcs.Length = 0;
    Rig = none;
    Picker = none;
    super.Destroyed();
}

defaultproperties
{
    LifeSpan=2.55
    Physics=PHYS_None
    bCollideWorld=false
    bCollideActors=false
    bBlockActors=false
    bProjTarget=false
    bNoDelete=false
    bStatic=false
    RemoteRole=ROLE_None
}
