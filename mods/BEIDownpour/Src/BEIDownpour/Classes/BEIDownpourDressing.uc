class BEIDownpourDressing extends Object config(BEIDownpourDressing);
struct BEIDownpourEntry
{
    var string Plot;
    var string Kind;
    var string Asset;
    var float X, Y, ZOffset;
    var int Pitch, Yaw, Roll;
    var float Scale;
    var color LightColor;
    var float Brightness, Radius, Cone;
    var float Width, Height;
    var string Tag;
    var float MinZ;
    var float HitBelow;
};
var config bool bDressingEnabled;
var config bool bLogEntries;
var config array<string> DressPlots;
var config array<BEIDownpourEntry> Entries;
var config bool bKeepLoadedAssets;
var config array<string> AlwaysKeepAssets;
var config bool bKeepSelfTest;
var config bool bDumpTileMap;
var config bool bCoverEnabled;
var array<Object> KeptAssets;
var bool bAlwaysKept;
var bool bSelfTestRan;
var string SelfTestPlot;
static function BEIDownpourDressing KeepHost()
{
    return BEIDownpourDressing(class'XComEngine'.static.GetClassDefaultObject(class'BEIDownpourDressing'));
}
static function string PackageOf(string Asset)
{
    local int i;
    i = InStr(Asset, ".");
    if (i <= 0)
        return "";
    return Caps(Left(Asset, i));
}
static function KeepAlways()
{
    local BEIDownpourDressing Host;
    local Object O;
    local int i, nOk, nFail;
    if (default.bAlwaysKept)
        return;
    Host = KeepHost();
    if (Host == none)
        return;
    Host.bAlwaysKept = true;
    if (!default.bKeepLoadedAssets || default.AlwaysKeepAssets.Length == 0)
    {
        `log("[BEIDownpourDress] KEEP always: off (enabled " $ default.bKeepLoadedAssets $ ", listed " $ default.AlwaysKeepAssets.Length $ ")", , 'BEIDownpourDress');
        return;
    }
    for (i = 0; i < default.AlwaysKeepAssets.Length; i++)
    {
        O = DynamicLoadObject(default.AlwaysKeepAssets[i], class'Object', true);
        if (O != none)
        {
            Host.KeptAssets.AddItem(O);
            nOk++;
        }
        else
        {
            nFail++;
            `log("[BEIDownpourDress] KEEP FAILED always asset=" $ default.AlwaysKeepAssets[i], , 'BEIDownpourDress');
        }
    }
    `log("[BEIDownpourDress] KEEP always: held " $ nOk $ " of " $ default.AlwaysKeepAssets.Length $ ", failed " $ nFail, , 'BEIDownpourDress');
}
static function PlotAssets(string Plot, out array<string> Assets)
{
    local int i;
    local string A;
    for (i = 0; i < default.Entries.Length; i++)
    {
        if (!(default.Entries[i].Plot ~= Plot))
            continue;
        A = Caps(default.Entries[i].Asset);
        if (A != "" && Assets.Find(A) == INDEX_NONE)
            Assets.AddItem(A);
    }
}
static function StartSelfTest(WorldInfo WI, string Plot)
{
    local BEIDownpourDressing Host, T;
    local DynamicSMActor_Spawnable H;
    local array<string> Assets;
    local int i, nOk, nNone;
    Host = KeepHost();
    if (Host != none)
        Host.bSelfTestRan = true;
    H = SpawnHost(WI, vect(0,0,-4096), rot(0,0,0), 'BEIDownpourDressSelfTest');
    if (H == none)
        return;
    PlotAssets(Plot, Assets);
    for (i = 0; i < Assets.Length; i++)
    {
        if (DynamicLoadObject(Assets[i], class'Object', true) != none)
            nOk++;
        else
            nNone++;
    }
    T = new class'BEIDownpourDressing';
    T.SelfTestPlot = Plot;
    WI.ForceGarbageCollection(true);
    H.SetTimer(10.0, false, 'SelfTestProbe', T);
    `log("[BEIDownpourDress] SELFTEST first pass plot=" $ Plot $ " keep=" $ default.bKeepLoadedAssets $ " held=" $ default.KeptAssets.Length $ ": " $ Assets.Length $ " assets, ok " $ nOk $ ", none " $ nNone $ "; GC forced, second pass in 10 s", , 'BEIDownpourDress');
}
function SelfTestProbe()
{
    local array<string> Assets, Bad;
    local string P, BadList;
    local int i, nOk, nNone;
    PlotAssets(SelfTestPlot, Assets);
    for (i = 0; i < Assets.Length; i++)
    {
        if (DynamicLoadObject(Assets[i], class'Object', true) != none)
            nOk++;
        else
        {
            nNone++;
            P = PackageOf(Assets[i]);
            if (Bad.Find(P) == INDEX_NONE)
                Bad.AddItem(P);
        }
    }
    for (i = 0; i < Bad.Length; i++)
        BadList = BadList $ " " $ Bad[i];
    `log("[BEIDownpourDress] SELFTEST second pass plot=" $ SelfTestPlot $ " keep=" $ default.bKeepLoadedAssets $ " after GC: " $ Assets.Length $ " assets, ok " $ nOk $ ", none " $ nNone $ ", packages with none:" $ BadList, , 'BEIDownpourDress');
    Apply();
}
static function string GetPlotName()
{
    local XComGameState_BattleData BattleData;
    BattleData = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
    if (BattleData == none)
        return "";
    return BattleData.MapData.PlotMapName;
}
static function bool IsDressPlot(string Plot)
{
    local int i;
    for (i = 0; i < default.DressPlots.Length; i++)
    {
        if (default.DressPlots[i] ~= Plot)
            return true;
    }
    return false;
}
static function bool AlreadyDressed(WorldInfo WI)
{
    local DynamicSMActor_Spawnable A;
    foreach WI.DynamicActors(class'DynamicSMActor_Spawnable', A)
    {
        if (A.Tag == 'BEIDownpourMarker')
            return true;
    }
    return false;
}
static function DynamicSMActor_Spawnable SpawnHost(WorldInfo WI, vector Loc, rotator Rot, name InTag)
{
    local DynamicSMActor_Spawnable H;
    H = WI.Spawn(class'DynamicSMActor_Spawnable', , InTag, Loc, Rot, , true);
    if (H == none)
        return none;
    H.SetCollision(false, false);
    H.SetCollisionType(COLLIDE_NoCollision);
    if (H.StaticMeshComponent != none)
    {
        H.StaticMeshComponent.SetActorCollision(false, false);
        H.StaticMeshComponent.SetBlockRigidBody(false);
    }
    return H;
}
static function Apply()
{
    local DynamicSMActor_Spawnable MarkerHost;
    local BEIDownpourRoof Watch;
    local WorldInfo WI;
    local XComWorldData World;
    local string Plot;
    local int i, nE, nL, nD, nP, nF, nC, nS, nK, r;
    local bool bLastCover, bSubmitted;
    local XComGameState CoverState;
    local array<XComGameState_Destructible> CStates;
    local array<rotator> CRots;
    local XComDestructibleActor DA;
    local BEIDownpourEntry E;
    local vector Loc;
    local rotator Rot;
    local bool bOk;
    if (!default.bDressingEnabled)
        return;
    Plot = GetPlotName();
    if (Plot == "" || !IsDressPlot(Plot))
        return;
    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return;
    if (AlreadyDressed(WI))
    {
        `log("[BEIDownpourDress] plot=" $ Plot $ " already dressed, skip", , 'BEIDownpourDress');
        return;
    }
    KeepAlways();
    if (default.bKeepSelfTest && !default.bSelfTestRan)
    {
        StartSelfTest(WI, Plot);
        return;
    }
    MarkerHost = SpawnHost(WI, vect(0,0,-4096), rot(0,0,0), 'BEIDownpourMarker');
    Watch = class'BEIDownpourRoof'.static.BeginWatch(WI, MarkerHost, Plot);
    World = `XWORLD;
    for (i = 0; i < default.Entries.Length; i++)
    {
        E = default.Entries[i];
        if (!(E.Plot ~= Plot))
            continue;
        Loc.X = E.X;
        Loc.Y = E.Y;
        Rot.Pitch = E.Pitch;
        Rot.Yaw = E.Yaw;
        Rot.Roll = E.Roll;
        if (E.Kind ~= "RoofProp")
        {
            if (TraceRoof(WI, E, Loc))
            {
                if (DoProp(WI, E, Loc, Rot, Watch)) nP++;
                else { nF++; `log("[BEIDownpourDress] FAILED RoofProp tag=" $ E.Tag $ " asset=" $ E.Asset, , 'BEIDownpourDress'); }
                if (default.bLogEntries)
                    `log("[BEIDownpourDress] ok RoofProp tag=" $ E.Tag $ " at " $ Loc, , 'BEIDownpourDress');
            }
            else if (default.bLogEntries)
                `log("[BEIDownpourDress] skip RoofProp tag=" $ E.Tag $ " (no roof)", , 'BEIDownpourDress');
            continue;
        }
        if (E.Kind ~= "Cover" || E.Kind ~= "CoverAttach")
        {
            if (!default.bCoverEnabled)
                continue;
            Loc.Z = 4096;
            if (World != none)
                Loc.Z = World.GetFloorZForPosition(Loc, true);
            Loc.Z += E.ZOffset;
            if (E.Kind ~= "CoverAttach" && !bLastCover)
                continue;
            r = DoCover(WI, World, E, Loc, Rot, CoverState, CStates, CRots);
            if (E.Kind ~= "Cover")
                bLastCover = (r > 0);
            if (r == 2) nK++;
            else if (r > 0) nC++;
            else if (r < 0) nS++;
            else { nF++; `log("[BEIDownpourDress] FAILED Cover tag=" $ E.Tag $ " asset=" $ E.Asset, , 'BEIDownpourDress'); }
            continue;
        }
        if (Left(E.Kind, 2) ~= "In")
        {
            if (!TraceInterior(WI, E, Loc))
            {
                if (default.bLogEntries)
                    `log("[BEIDownpourDress] skip " $ E.Kind $ " tag=" $ E.Tag $ " (not interior)", , 'BEIDownpourDress');
                continue;
            }
            E.Kind = Mid(E.Kind, 2);
        }
        else
        {
            Loc.Z = 2048;
            if (World != none)
                Loc.Z = World.GetFloorZForPosition(Loc, true);
            else
                Loc.Z = 0;
            Loc.Z += E.ZOffset;
        }
        bOk = false;
        if (E.Kind ~= "Emitter")
        {
            bOk = DoEmitter(WI, E, Loc, Rot, Watch);
            if (bOk) nE++;
        }
        else if (E.Kind ~= "Light" || E.Kind ~= "Spot")
        {
            bOk = DoLight(WI, E, Loc, Rot, Watch);
            if (bOk) nL++;
        }
        else if (E.Kind ~= "Decal")
        {
            bOk = DoDecal(WI, E, Loc, Rot);
            if (bOk) nD++;
        }
        else if (E.Kind ~= "Prop")
        {
            bOk = DoProp(WI, E, Loc, Rot, Watch);
            if (bOk) nP++;
        }
        if (!bOk)
        {
            nF++;
            `log("[BEIDownpourDress] FAILED " $ E.Kind $ " tag=" $ E.Tag $ " asset=" $ E.Asset, , 'BEIDownpourDress');
        }
        else if (default.bLogEntries)
        {
            `log("[BEIDownpourDress] ok " $ E.Kind $ " tag=" $ E.Tag $ " at " $ Loc, , 'BEIDownpourDress');
        }
    }
    `log("[BEIDownpourDress] plot=" $ Plot $ " spawned " $ (nE + nL + nD + nP) $ " (emitters " $ nE $ ", lights " $ nL $ ", decals " $ nD $ ", props " $ nP $ "), failed " $ nF, , 'BEIDownpourDress');
    if (Watch != none)
        Watch.StartWatching(MarkerHost);
    bSubmitted = true;
    if (CoverState != none)
    {
        bSubmitted = `TACTICALRULES.SubmitGameState(CoverState);
        if (!bSubmitted)
        {
            `log("[BEIDownpourDress] FAILED to submit the cover game state (" $ CStates.Length $ " destructibles not created)", , 'BEIDownpourDress');
            `XCOMHISTORY.CleanupPendingGameState(CoverState);
        }
    }
    if (bSubmitted)
    {
        for (i = 0; i < CStates.Length; i++)
        {
            DA = XComDestructibleActor(CStates[i].FindOrCreateVisualizer());
            if (DA == none)
                continue;
            DA.SetRotation(CRots[i]);
            World.RefreshActorTileData(DA);
            if (default.bLogEntries || default.bDumpTileMap)
                `log("[BEIDownpourDress] ok Cover state " $ CStates[i].ObjectID $ " " $ DA.Name $ " at " $ DA.Location, , 'BEIDownpourDress');
        }
    }
    if (nC > 0 || nS > 0 || nK > 0)
        `log("[BEIDownpourDress] plot=" $ Plot $ " cover " $ nC $ " placed (" $ CStates.Length $ " destructible states, submitted=" $ bSubmitted $ "), " $ nK $ " kept from the save, " $ nS $ " skipped (unit or blocked tile)", , 'BEIDownpourDress');
    if (default.bDumpTileMap && World != none)
    {
        DumpTileMap(World);
    }
}
static function int DoCover(WorldInfo WI, XComWorldData World, BEIDownpourEntry E, vector Loc, rotator Rot,
                            out XComGameState CoverState, out array<XComGameState_Destructible> CStates, out array<rotator> CRots)
{
    local Actor Arch, A;
    local XComDestructibleActor DA;
    local XComGameState_Destructible S;
    local XComGameStateHistory History;
    local XComUnitPawn P;
    local TTile T;
    local vector V;
    local float R;
    if (E.Asset == "" || World == none)
        return 0;
    Arch = Actor(DynamicLoadObject(E.Asset, class'Actor', true));
    if (Arch == none)
        return 0;
    History = `XCOMHISTORY;
    if (XComDestructibleActor(Arch) != none)
    {
        foreach History.IterateByClassType(class'XComGameState_Destructible', S)
        {
            if (S.SpawnedDestructibleArchetype ~= E.Asset && VSize(S.SpawnedDestructibleLocation - Loc) < 8)
            {
                DA = XComDestructibleActor(S.FindOrCreateVisualizer());
                if (DA != none)
                {
                    DA.SetRotation(Rot);
                    World.RefreshActorTileData(DA);
                }
                return 2;
            }
        }
    }
    R = (E.Radius > 0) ? E.Radius : 160.0;
    if (!(E.Kind ~= "CoverAttach"))
    {
        foreach WI.AllActors(class'XComUnitPawn', P)
        {
            V = P.Location - Loc;
            if (VSize2D(V) < R)
            {
                `log("[BEIDownpourDress] skip Cover tag=" $ E.Tag $ " (unit " $ P.Name $ " within " $ int(R) $ ")", , 'BEIDownpourDress');
                return -1;
            }
        }
        V = Loc;
        V.Z += 32;
        T = World.GetTileCoordinatesFromPosition(V);
        if (!World.CanUnitsEnterTile(T))
        {
            `log("[BEIDownpourDress] skip Cover tag=" $ E.Tag $ " (tile " $ T.X $ "," $ T.Y $ "," $ T.Z $ " blocked)", , 'BEIDownpourDress');
            return -1;
        }
    }
    if (XComDestructibleActor(Arch) != none)
    {
        if (History.GetStartState() != none)
            S = class'XComDestructibleActor'.static.SpawnDynamicGameStateDestructible(E.Asset, Loc, eTeam_Neutral);
        else
        {
            if (CoverState == none)
                CoverState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("BEIDownpourDress cover");
            S = class'XComDestructibleActor'.static.SpawnDynamicGameStateDestructible(E.Asset, Loc, eTeam_Neutral, CoverState);
        }
        if (S == none)
            return 0;
        CStates.AddItem(S);
        CRots.AddItem(Rot);
        return 1;
    }
    A = WI.Spawn(Arch.Class, , 'BEIDownpourDressCover', Loc, Rot, Arch, true);
    if (A == none)
        return 0;
    A.SetHidden(false);
    return 1;
}
static function DumpTileMap(XComWorldData World)
{
    local string LOWERZ, UPPERZ;
    local int x, y;
    local TTile T;
    local vector V;
    local float Z;
    local string S;
    LOWERZ = "abcdefghijklmnopqrstuvwxyz";
    UPPERZ = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    T.X = 0; T.Y = 0; T.Z = 0;
    V = World.GetPositionFromTileCoordinates(T);
    `log("[ZZ_TileMap] size " $ World.NumX $ " " $ World.NumY $ " " $ World.NumZ $ " origin " $ V.X $ " " $ V.Y $ " " $ V.Z, , 'ZZ_TileMap');
    for (y = 0; y < World.NumY; y++)
    {
        S = "";
        for (x = 0; x < World.NumX; x++)
        {
            T.X = x; T.Y = y; T.Z = 0;
            V = World.GetPositionFromTileCoordinates(T);
            V.Z = 4096;
            Z = World.GetFloorZForPosition(V, true);
            V.Z = Z + 32;
            T = World.GetTileCoordinatesFromPosition(V);
            if (!World.IsFloorTile(T))
                S $= "#";
            else if (!World.CanUnitsEnterTile(T))
                S $= Mid(UPPERZ, Clamp(T.Z, 0, 25), 1);
            else
                S $= Mid(LOWERZ, Clamp(T.Z, 0, 25), 1);
        }
        `log("[ZZ_TileMap] " $ y $ " " $ S, , 'ZZ_TileMap');
    }
}
static function bool TraceRoof(WorldInfo WI, BEIDownpourEntry E, out vector Loc)
{
    local vector Start, End, HitLoc, HitNorm;
    local Actor HitActor;
    Start.X = E.X; Start.Y = E.Y; Start.Z = 4096;
    End.X = E.X;   End.Y = E.Y;   End.Z = -1024;
    HitActor = WI.Trace(HitLoc, HitNorm, End, Start, true);
    if (HitActor == none || HitNorm.Z < 0.7 || HitLoc.Z < E.MinZ)
        return false;
    Loc = HitLoc;
    Loc.Z += E.ZOffset;
    return true;
}
static function bool TraceInterior(WorldInfo WI, BEIDownpourEntry E, out vector Loc)
{
    local vector Start, End, HitLoc, HitNorm, UpLoc, UpNorm;
    local Actor HitActor;
    local float Probe, Below;
    Probe = (E.MinZ != 0) ? E.MinZ : 224.0;
    Below = (E.HitBelow > 0) ? E.HitBelow : 120.0;
    Start.X = E.X; Start.Y = E.Y; Start.Z = Probe;
    End.X = E.X;   End.Y = E.Y;   End.Z = Probe - 1024.0;
    HitActor = WI.Trace(HitLoc, HitNorm, End, Start, true);
    if (HitActor == none || HitNorm.Z < 0.7 || HitLoc.Z > Probe - Below)
        return false;
    Start = HitLoc; Start.Z += 24.0;
    End = HitLoc;   End.Z += 640.0;
    if (WI.Trace(UpLoc, UpNorm, End, Start, true) == none)
        return false;
    Loc = HitLoc;
    Loc.Z += E.ZOffset;
    return true;
}
static function bool DoEmitter(WorldInfo WI, BEIDownpourEntry E, vector Loc, rotator Rot, BEIDownpourRoof Watch)
{
    local ParticleSystem PS;
    local ParticleSystemComponent PSC;
    if (WI.MyEmitterPool == none || E.Asset == "")
        return false;
    PS = ParticleSystem(DynamicLoadObject(E.Asset, class'ParticleSystem', true));
    if (PS == none)
        return false;
    if (Watch != none && E.Tag ~= "DP63_Squall" && E.Asset ~= "FX_Weather_Global.P_Snow_DP75_R8"
        && E.Plot ~= "Plot_Downpour1224b46839d9b8_Atlas")
        return Watch.BindSquall(PS, Loc, Rot, E.Scale);
    PSC = WI.MyEmitterPool.SpawnEmitter(PS, Loc, Rot);
    if (PSC == none)
        return false;
    if (E.Scale > 0)
        PSC.SetScale(E.Scale);
    return true;
}
static function bool DoLight(WorldInfo WI, BEIDownpourEntry E, vector Loc, rotator Rot, BEIDownpourRoof Watch)
{
    local DynamicSMActor_Spawnable H;
    local PointLightComponent PL;
    local SpotLightComponent SL;
    H = SpawnHost(WI, Loc, Rot, 'BEIDownpourDressLight');
    if (H == none)
        return false;
    if (E.Kind ~= "Spot")
    {
        SL = new(H) class'SpotLightComponent';
        if (SL == none)
            return false;
        SL.OuterConeAngle = (E.Cone > 0) ? E.Cone : 44.0;
        SL.InnerConeAngle = SL.OuterConeAngle * 0.5;
        PL = SL;
    }
    else
    {
        PL = new(H) class'PointLightComponent';
    }
    if (PL == none)
        return false;
    PL.Radius = (E.Radius > 0) ? E.Radius : 512.0;
    H.AttachComponent(PL);
    PL.SetLightProperties((E.Brightness > 0) ? E.Brightness : 2.0, E.LightColor);
    PL.SetEnabled(true);
    if (Watch != none)
        Watch.Track(E.Tag, Loc, none, PL);
    return true;
}
static function bool DoDecal(WorldInfo WI, BEIDownpourEntry E, vector Loc, rotator Rot)
{
    local MaterialInterface M;
    local DecalComponent DC;
    local float W, Hh;
    if (WI.MyDecalManager == none || E.Asset == "")
        return false;
    M = MaterialInterface(DynamicLoadObject(E.Asset, class'MaterialInterface', true));
    if (M == none)
        return false;
    W = (E.Width > 0) ? E.Width : 192.0;
    Hh = (E.Height > 0) ? E.Height : 192.0;
    DC = WI.MyDecalManager.SpawnDecal(M, Loc, Rot, W, Hh, 256.0, false, float(E.Roll) * 360.0 / 65536.0,
        none, true, false, '', INDEX_NONE, INDEX_NONE, 10000000.0);
    return DC != none;
}
static function bool DoProp(WorldInfo WI, BEIDownpourEntry E, vector Loc, rotator Rot, BEIDownpourRoof Watch)
{
    local StaticMesh SM;
    local DynamicSMActor_Spawnable H;
    if (E.Asset == "")
        return false;
    SM = StaticMesh(DynamicLoadObject(E.Asset, class'StaticMesh', true));
    if (SM == none)
        return false;
    H = SpawnHost(WI, Loc, Rot, 'BEIDownpourDressProp');
    if (H == none || H.StaticMeshComponent == none)
        return false;
    H.StaticMeshComponent.SetStaticMesh(SM, true);
    H.StaticMeshComponent.SetActorCollision(false, false);
    H.StaticMeshComponent.SetBlockRigidBody(false);
    if (E.Scale > 0)
        H.SetDrawScale(E.Scale);
    if (Watch != none)
        Watch.Track(E.Tag, Loc, H.StaticMeshComponent, none);
    return true;
}
