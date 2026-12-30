class MWAThrownProp extends Actor notplaceable;
var SkeletalMeshComponent Model;
var ParticleSystemComponent Trail;
function StartTrail()
{
    local ParticleSystem FX;
    FX=ParticleSystem(`CONTENT.RequestGameArchetype("dlc_2_fx_throwing_axe_cv.P_Axe_CV_Throw_Trail"));
    if (FX==none || Trail!=none) return;
    Trail=new(self) class'ParticleSystemComponent';
    Trail.bAutoActivate=false;
    Trail.SetTemplate(FX);
    Trail.SetScale(0.40);
    Trail.SetTickGroup(TG_EffectsUpdateWork);
    AttachComponent(Trail);
    Trail.ActivateSystem(true);
}
function EndFlight(bool Hit, vector AtPoint)
{
    local AkEvent Cue;
    if (Trail!=none)
    {
        Trail.DeactivateSystem();
        DetachComponent(Trail);
        Trail=none;
    }
    Model.SetHidden(true);
    SetLocation(AtPoint);
    if (Hit) Cue=AkEvent(`CONTENT.RequestGameArchetype("dlc_60_soundweapons.Hunter_Axe_CV_Impact"));
    else Cue=AkEvent(`CONTENT.RequestGameArchetype("dlc_60_soundweapons.Hunter_Axe_CV_Impact_Miss"));
    if (Cue!=none) PlayAkEvent(Cue);
}

defaultproperties
{
    Begin Object Class=SkeletalMeshComponent Name=FlightModel
        // Undo the stowed mesh's 180 degree flip and 14,3 offset around its grab point.
        Rotation=(Yaw=32768)
        Translation=(X=14.0,Y=3.0,Z=0.0)
        bUpdateSkelWhenNotRendered=true
        bForceUpdateAttachmentsInTick=true
        CollideActors=false
        BlockActors=false
        BlockZeroExtent=false
        BlockNonZeroExtent=false
        BlockRigidBody=false
        CastShadow=true
    End Object
    Model=FlightModel
    Components.Add(FlightModel)
    Physics=PHYS_None
    bCollideWorld=false
    bCollideActors=false
    bBlockActors=false
    bProjTarget=false
    bNoDelete=false
    bStatic=false
    LifeSpan=12
    RemoteRole=ROLE_None
}

