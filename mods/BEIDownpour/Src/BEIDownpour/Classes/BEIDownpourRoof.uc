class BEIDownpourRoof extends Object config(BEIDownpourDressing);
struct DPRoofSpec
{
    var string MeshKey;
    var vector CenterWS;
    var float SurfaceZ;
};
struct DPRoofLink
{
    var string DressKey;
    var int SectionID;
    var vector SpawnWS;
};
struct DPObservedRoof
{
    var XComTileFracLevelActor Roof;
    var int Candidates;
    var bool bAbsent;
};
struct DPObservedItem
{
    var StaticMeshComponent Decoration;
    var PointLightComponent Pool;
    var int SectionID;
    var bool bOurs;
};
var config bool bEnabled;
var config bool bDiagnostics;
var config string TargetPlot;
var config array<DPRoofSpec> Sections;
var config array<DPRoofLink> Links;
var transient array<DPObservedRoof> SupportState;
var transient array<DPObservedItem> Items;
var transient bool bStarted;
var transient ParticleSystemComponent ShopSquall;
var transient DynamicSMActor_Spawnable SquallHost;
function bool BindSquall(ParticleSystem PS, vector OriginWS, rotator RotationWS, float FXScale)
{
    local ParticleSystemComponent C;
    if (SquallHost == none || SquallHost.bDeleteMe || ShopSquall != none || PS == none)
        return false;
    C = new(SquallHost) class'ParticleSystemComponent';
    if (C == none)
        return false;
    C.bAutoActivate = false;
    C.SetAbsolute(true, true, true);
    C.SetTranslation(OriginWS);
    C.SetRotation(RotationWS);
    if (FXScale > 0.0)
        C.SetScale(FXScale);
    C.SetTemplate(PS);
    SquallHost.AttachComponent(C);
    C.ActivateSystem(true);
    ShopSquall = C;
    if (bDiagnostics)
        `log("[DP_Snow] bound=" $ C.Template $ " origin=" $ OriginWS $ " active=" $ C.bIsActive, , 'BEIDownpourDress');
    return true;
}
static function bool InArmory(vector LensWS)
{
    if (LensWS.X > 7876.0 && LensWS.X < 10556.0
        && LensWS.Y > 2056.0 && LensWS.Y < 2552.0
        && LensWS.Z >= 272.0 && LensWS.Z < 472.0)
        return true;
    return LensWS.X > 8064.0 && LensWS.X < 10368.0
        && LensWS.Y > 960.0 && LensWS.Y < 3648.0
        && LensWS.Z >= 272.0 && LensWS.Z < 512.0;
}
function PollSquall()
{
    local PlayerController PC;
    local vector LensWS;
    local bool bInside;
    if (ShopSquall == none || SquallHost == none || SquallHost.bDeleteMe)
        return;
    PC = SquallHost.WorldInfo.GetALocalPlayerController();
    if (PC != none && PC.PlayerCamera != none)
    {
        LensWS = PC.PlayerCamera.CameraCache.POV.Location;
        bInside = InArmory(LensWS);
    }
    if (ShopSquall.HiddenGame == bInside)
        return;
    ShopSquall.SetHidden(bInside);
    if (bDiagnostics)
        `log("[DP_Snow] hidden=" $ ShopSquall.HiddenGame $ " lens=" $ LensWS $ " active=" $ ShopSquall.bIsActive, , 'BEIDownpourDress');
}
static function BEIDownpourRoof BeginWatch(WorldInfo WI, DynamicSMActor_Spawnable MarkerHost, string PlotId)
{
    local BEIDownpourRoof Watch;
    if (!default.bEnabled || MarkerHost == none || !(PlotId ~= default.TargetPlot)
        || default.Sections.Length == 0 || default.Links.Length == 0)
        return none;
    Watch = new class'BEIDownpourRoof';
    Watch.SquallHost = MarkerHost;
    Watch.BindRoofs(WI);
    return Watch;
}
function BindRoofs(WorldInfo WI)
{
    local XComTileFracLevelActor R;
    local XComTileFracMeshComponent C;
    local int I, N;
    local string MeshId;
    SupportState.Length = Sections.Length;
    foreach WI.AllActors(class'XComTileFracLevelActor', R)
    {
        C = R.TileFracMeshComponent;
        if (C == none || C.StaticMesh == none || R.bDeleteMe)
            continue;
        MeshId = string(C.StaticMesh.Name);
        for (I=0; I<Sections.Length; ++I)
        {
            if (!(MeshId ~= Sections[I].MeshKey) || VSize(C.Bounds.Origin - Sections[I].CenterWS) > 8.0)
                continue;
            SupportState[I].Candidates = SupportState[I].Candidates + 1;
            SupportState[I].Roof = R;
        }
    }
    for (I=0; I<SupportState.Length; ++I)
    {
        if (SupportState[I].Candidates == 1)
            ++N;
        else
        {
            SupportState[I].Roof = none;
            `log("[DP_Roof] HOLD section=" $ I $ " candidates=" $ SupportState[I].Candidates, , 'BEIDownpourDress');
        }
    }
    `log("[DP_Roof] matched=" $ N $ "/" $ Sections.Length, , 'BEIDownpourDress');
}
function Track(string DressKey, vector SpawnWS, StaticMeshComponent Decoration, PointLightComponent Pool)
{
    local int I, K;
    local DPObservedItem Item;
    I = Links.Find('DressKey', DressKey);
    if (I == INDEX_NONE)
        return;
    K = Links[I].SectionID;
    if (K < 0 || K >= SupportState.Length || SupportState[K].Roof == none || VSize(SpawnWS - Links[I].SpawnWS) > 1.0)
    {
        `log("[DP_Roof] HOLD skipped=" $ DressKey $ " section=" $ K $ " at=" $ SpawnWS, , 'BEIDownpourDress');
        return;
    }
    Item.Decoration = Decoration;
    Item.Pool = Pool;
    Item.SectionID = K;
    Items.AddItem(Item);
}
function StartWatching(DynamicSMActor_Spawnable MarkerHost)
{
    `log("[DP_Roof] tracked=" $ Items.Length $ "/" $ Links.Length, , 'BEIDownpourDress');
    if ((Items.Length == 0 && ShopSquall == none) || MarkerHost == none || bStarted)
        return;
    bStarted = true;
    PollRoofs();
    MarkerHost.SetTimer(0.10, true, 'PollRoofs', self);
}
static function bool MissingSurface(bool ActorOff, bool MeshOff, bool BuildingOff, bool FloorOff,
                                    bool FullCut, float CutZ, float MaskZ, float TopZ)
{
    return ActorOff || MeshOff || BuildingOff || FloorOff || (FullCut && CutZ > 0.0 && MaskZ > 0.0 && CutZ <= TopZ - 2.0 && MaskZ <= TopZ - 2.0);
}
function bool RoofAbsent(XComTileFracLevelActor R, float TopZ)
{
    local XComFloorComponent FC;
    local XComTileFracMeshComponent C;
    local float CD, CO, OM, PM;
    local bool FloorOff, FullCut;
    if (R == none)
        return false;
    C = R.TileFracMeshComponent;
    if (C == none)
        return false;
    FC = R.FloorComponent;
    if (FC != none)
    {
        FloorOff = FC.CurrentVisSettings.bHidden || FC.CurrentVisSettings.bToggleHidden
            || FC.CurrentVisSettings.bPeripheryHidden || FC.CurrentVisSettings.bTrackHidden;
        FullCut = FC.CurrentVisSettings.bCutdown;
        if (FullCut)
            R.GetPrimitiveVisHeight(CD, CO, OM, PM);
    }
    return MissingSurface(R.bHidden, C.HiddenGame, C.bHiddenByBuildingVisibility, FloorOff, FullCut, CD, OM, TopZ);
}
function PollRoofs()
{
    local int I, K;
    local bool bOff, bChanged;
    local StaticMeshComponent D;
    local PointLightComponent L;
    PollSquall();
    for (I=0; I<SupportState.Length; ++I)
    {
        bOff = RoofAbsent(SupportState[I].Roof, Sections[I].SurfaceZ);
        if (bOff == SupportState[I].bAbsent)
            continue;
        SupportState[I].bAbsent = bOff;
        bChanged = true;
        if (bDiagnostics)
            `log("[DP_Roof] section=" $ I $ " absent=" $ bOff $ " actor=" $ SupportState[I].Roof, , 'BEIDownpourDress');
    }
    if (!bChanged)
        return;
    for (I=0; I<Items.Length; ++I)
    {
        K = Items[I].SectionID;
        bOff = SupportState[K].bAbsent;
        if (Items[I].bOurs == bOff)
            continue;
        D = Items[I].Decoration;
        L = Items[I].Pool;
        if (D != none)
        {
            if (bOff && D.HiddenGame)
                continue;
            D.SetHidden(bOff);
        }
        else if (L != none)
        {
            if (bOff && !L.bEnabled)
                continue;
            L.SetEnabled(!bOff);
        }
        Items[I].bOurs = bOff;
    }
}
