class BEIDownpourLook extends Object
    config(BEIDownpourLooks);
var config bool bManualMissionLook;
var config int ManualLookMissionID;
var config int ManualLookTicks;
var config int ManualLookLogs;
struct BEIDownpourLookDef
{
    var config string   LookName;
    var config string   DisplayName;
    var config string   Reference;
    var config vector   Shadows;
    var config vector   MidTones;
    var config vector   HighLights;
    var config float    Desaturation;
    var config vector   Colorize;
    var config float    TonemapperScale;
    var config float    ExposureAdjustment;
    var config float    CurveOutputAdjustment;
    var config float    ImageGrainScale;
    var config bool     bGradeBloom;
    var config float    BloomScale;
    var config float    BloomThreshold;
    var config bool     bChromaticAberration;
    var config vector   ChromaticAberration;
    var config string   LUTName;
    var config bool     bSetLightShafts;
    var config bool     bLightShafts;
    var config float    ShaftBloomScale;
    var config vector   ShaftBloomTint;
    var config float    ShaftOcclusionDarkness;
    var config bool     bSetFog;
    var config bool     bShowFog;
    var config bool     bSetFOW;
    var config vector   FOWColor;
    var config vector   HaveSeenTint;
    var config array<string> AtmosphereCommands;
    var config array<string> PairedRigs;
    var config float    BlendTime;
    var config bool     bNoShadowLift;
};
struct BEIDownpourOverride
{
    var config string Rig;
    var config string Look;
    var config string Plot;
};
var config array<BEIDownpourOverride> RigLookOverrides;
var config array<BEIDownpourLookDef> Looks;
var config float LookIntensity;
var config bool bVerboseLog;
var config float ShadowLift;
var config float HighlightHold;
var config bool bEnableFilmGrain;
var config int LookStage;
var config array<string> SharpenCommands;
var config array<string> SharpenResetCommands;
var config bool          bAutoSharpen;
var config bool          bSharpenActive;
var config string        SharpenPresetName;
var config bool   bAutoLook;
var config string DefaultLook;
var config bool   bAutoLookAnyIfNoMatch;
var config bool  bAtmoSaved;
var config bool  OrigShaftsOn;
var config float OrigShaftBloomScale;
var config float OrigShaftOcclusion;
var config Color OrigShaftBloomTint;
var config bool  bFOWSaved;
var config bool  OrigOverrideFOW;
var config bool  OrigOverrideHaveSeen;
var config Color OrigFOWColor;
var config Color OrigHaveSeenTint;
var config bool                bActivePPValid;
var config PostProcessSettings ActivePP;
var config BEIDownpourLookDef ActiveDef;
var config string    ActiveName;
var config bool      bActive;
static function LocalPlayer GetLocalPlayerSafe()
{
    local WorldInfo       WI;
    local PlayerController PC;
    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return none;
    PC = WI.GetALocalPlayerController();
    if (PC == none)
        return none;
    return LocalPlayer(PC.Player);
}
static function int FindLook(string LookName)
{
    local int i;
    local string Wanted;
    Wanted = Locs(LookName);
    for (i = 0; i < default.Looks.Length; i++)
    {
        if (Locs(default.Looks[i].LookName) == Wanted)
            return i;
    }
    return INDEX_NONE;
}
static function vector LerpV(vector Neutral, vector Target, float A)
{
    local vector R;
    R.X = Neutral.X + (Target.X - Neutral.X) * A;
    R.Y = Neutral.Y + (Target.Y - Neutral.Y) * A;
    R.Z = Neutral.Z + (Target.Z - Neutral.Z) * A;
    return R;
}
static function float LerpF(float Neutral, float Target, float A)
{
    return Neutral + (Target - Neutral) * A;
}
static function vector ClampV(vector V, float Lo, float Hi)
{
    local vector R;
    R.X = FClamp(V.X, Lo, Hi);
    R.Y = FClamp(V.Y, Lo, Hi);
    R.Z = FClamp(V.Z, Lo, Hi);
    return R;
}
static function PostProcessSettings BuildSettings(BEIDownpourLookDef Def, float I)
{
    local PostProcessSettings PP;
    local Texture LUT;
    local float Probe;
    local vector Orig;
    PP.bOverride_EnableSceneEffect = true;
    PP.bEnableSceneEffect          = true;
    if (default.LookStage >= 2)
    {
        PP.bOverride_Scene_Desaturation = true;
        PP.Scene_Desaturation           = FClamp(LerpF(0.0, Def.Desaturation, I), 0.0, 1.0);
        PP.bOverride_Scene_Colorize     = true;
        PP.Scene_Colorize               = ClampV(LerpV(vect(1,1,1), Def.Colorize, I), 0.50, 2.00);
    }
    if (default.LookStage >= 3)
    {
        PP.bOverride_Scene_Shadows    = true;
        PP.Scene_Shadows              = ClampV(LerpV(vect(0,0,0), Def.Shadows, I), -0.05, 0.08);
        PP.bOverride_Scene_MidTones   = true;
        PP.Scene_MidTones             = ClampV(LerpV(vect(1,1,1), Def.MidTones, I), 0.62, 1.60);
        PP.bOverride_Scene_HighLights = true;
        PP.Scene_HighLights           = ClampV(LerpV(vect(1,1,1), Def.HighLights, I), 0.80, 1.30);
        if (default.ShadowLift > 0.0 && !Def.bNoShadowLift)
        {
            Orig = PP.Scene_Shadows;
            PP.Scene_Shadows.X = FMax(Orig.X - default.ShadowLift * I, FMin(Orig.X, 0.0));
            PP.Scene_Shadows.Y = FMax(Orig.Y - default.ShadowLift * I, FMin(Orig.Y, 0.0));
            PP.Scene_Shadows.Z = FMax(Orig.Z - default.ShadowLift * I, FMin(Orig.Z, 0.0));
            if (PP.Scene_Shadows != Orig)
                PP.Scene_HighLights = ClampV(PP.Scene_HighLights
                                             + vect(1,1,1) * (default.HighlightHold * I),
                                             0.80, 1.30);
        }
        if (Def.bGradeBloom)
        {
            PP.bOverride_EnableBloom    = true;
            PP.bEnableBloom             = true;
            PP.bOverride_Bloom_Scale    = true;
            PP.Bloom_Scale              = FClamp(LerpF(1.0, Def.BloomScale, I), 0.00, 2.00);
            PP.bOverride_Bloom_Threshold = true;
            PP.Bloom_Threshold           = FClamp(LerpF(1.0, Def.BloomThreshold, I), 0.50, 4.00);
        }
        if (Def.bSetFog)
        {
            PP.bOverride_ShowFog = true;
            PP.bShowFog          = Def.bShowFog;
        }
    }
    if (default.LookStage >= 3)
    {
        Probe = (FClamp(0.5 - PP.Scene_Shadows.X, 0.0, 1.0) / PP.Scene_HighLights.X)
                ** PP.Scene_MidTones.X;
        if (Probe < 0.15 || Probe > 0.80)
        {
            `log("[BEIDownpourLook] REJECT: mid-grey probe " $ Probe $ " outside 0.15-0.80; forcing"
                @ "a neutral grade for this look.",, 'BEIDownpourLook');
            PP.Scene_Shadows    = vect(0,0,0);
            PP.Scene_MidTones   = vect(1,1,1);
            PP.Scene_HighLights = vect(1,1,1);
        }
    }
    if (Def.LUTName != "" && I >= 0.5)
    {
        LUT = LoadLUT(Def.LUTName);
        if (LUT != none)
        {
            PP.bOverride_Scene_ColorGradingLUT = true;
            PP.ColorGrading_LookupTable = LUT;
        }
    }
    return PP;
}
static function Texture LoadLUT(string LUTName)
{
    local string Path;
    local Texture Tex;
    Path = (InStr(LUTName, ".") != INDEX_NONE)
        ? LUTName
        : ("XComEngineMaterials.Textures." $ LUTName);
    Tex = Texture(DynamicLoadObject(Path, class'Texture', true));
    if (Tex == none)
        `log("[BEIDownpourLook] LUT '" $ Path $ "' could not be resolved -- falling back to the"
            @ "numeric grade for this look.",, 'BEIDownpourLook');
    return Tex;
}
static function EnableImageGrain()
{
    local LocalPlayer LP;
    local PostProcessChain Chain;
    local UberPostProcessEffect Uber;
    local int i, j, n;
    LP = GetLocalPlayerSafe();
    if (LP == none)
        return;
    for (i = 0; i < LP.PlayerPostProcessChains.Length; i++)
    {
        Chain = LP.PlayerPostProcessChains[i];
        if (Chain == none)
            continue;
        for (j = 0; j < Chain.Effects.Length; j++)
        {
            Uber = UberPostProcessEffect(Chain.Effects[j]);
            if (Uber != none && !Uber.bEnableImageGrain)
            {
                Uber.bEnableImageGrain = true;
                n++;
            }
        }
    }
    if (n > 0)
        `log("[BEIDownpourLook] Enabled image grain on " $ n $ " UberPostProcessEffect(s).",, 'BEIDownpourLook');
}
static function DisableImageGrain()
{
    local LocalPlayer LP;
    local PostProcessChain Chain;
    local UberPostProcessEffect Uber;
    local int i, j, n;
    LP = GetLocalPlayerSafe();
    if (LP == none)
        return;
    for (i = 0; i < LP.PlayerPostProcessChains.Length; i++)
    {
        Chain = LP.PlayerPostProcessChains[i];
        if (Chain == none)
            continue;
        for (j = 0; j < Chain.Effects.Length; j++)
        {
            Uber = UberPostProcessEffect(Chain.Effects[j]);
            if (Uber != none && Uber.bEnableImageGrain)
            {
                Uber.bEnableImageGrain = false;
                n++;
            }
        }
    }
    `log("[BEIDownpourLook] Disabled image grain on " $ n $ " UberPostProcessEffect(s).",, 'BEIDownpourLook');
}
static function FullReset()
{
    local LocalPlayer LP;
    LP = GetLocalPlayerSafe();
    if (LP != none)
        LP.ClearPostProcessSettingsOverride(0.0);
    DisableImageGrain();
    SetRigFog(true);
    RestoreAtmosphere();
    default.bActive        = false;
    default.ActiveName     = "";
    default.bAtmoSaved     = false;
    default.bFOWSaved      = false;
    default.bSharpenActive = false;
    default.bActivePPValid = false;
    `log("[BEIDownpourLook] FULL RESET -- renderer returned to the game's own state.",, 'BEIDownpourLook');
}
static function WorldInfo GetWorldInfoSafe()
{
    return class'WorldInfo'.static.GetWorldInfo();
}
static function bool ApplyLook(string LookName, float Blend)
{
    local int                 idx;
    local LocalPlayer         LP;
    local PostProcessSettings PP;
    local float               I;
    idx = FindLook(LookName);
    if (idx == INDEX_NONE)
    {
        `log("[BEIDownpourLook] Unknown look '" $ LookName $ "'. Type 'ZZLook list' for the roster.",, 'BEIDownpourLook');
        return false;
    }
    LP = GetLocalPlayerSafe();
    if (LP == none)
    {
        `log("[BEIDownpourLook] No LocalPlayer available -- looks only apply inside a tactical mission.",, 'BEIDownpourLook');
        return false;
    }
    if (default.bActive && default.ActiveName != default.Looks[idx].LookName)
        RestoreAtmosphere();
    if (!default.bActive || default.ActiveName != default.Looks[idx].LookName)
        default.ActiveDef = default.Looks[idx];
    default.ActiveName = default.Looks[idx].LookName;
    default.bActive    = true;
    if (Blend < 0.0)
        Blend = default.ActiveDef.BlendTime;
    I  = FClamp(default.LookIntensity, 0.0, 1.0);
    if (default.bEnableFilmGrain)
        EnableImageGrain();
    PP = BuildSettings(default.ActiveDef, I);
    LP.OverridePostProcessSettings(PP, Blend);
    default.ActivePP       = PP;
    default.bActivePPValid = true;
    class'UISL_BEIDownpourLook'.static.EnsureWatchdog();
    if (default.LookStage >= 4)
        ApplyAtmosphere(default.ActiveDef);
    `log("[BEIDownpourLook] Applied '" $ default.ActiveName $ "' (" $ default.ActiveDef.Reference
        $ ") intensity=" $ I $ " blend=" $ Blend $ "s"
        $ (default.ActiveDef.LUTName != "" ? " LUT=" $ default.ActiveDef.LUTName : ""),, 'BEIDownpourLook');
    return true;
}
static function bool RestoreIfCleared()
{
    local LocalPlayer         LP;
    local PostProcessSettings Current;
    if (!default.bActive || !default.bActivePPValid)
        return false;
    LP = GetLocalPlayerSafe();
    if (LP == none)
        return false;
    if (default.bManualMissionLook)
        return HoldManualLook(LP);
    if (LP.GetMainActivePPOverride(Current))
        return false;
    LP.OverridePostProcessSettings(default.ActivePP, 0.0);
    if (default.bVerboseLog)
        `log("[BEIDownpourLook] WATCHDOG: override slot was empty, re-pushed '"
            $ default.ActiveName $ "'.",, 'BEIDownpourLook');
    return true;
}
static function bool SameGrade(PostProcessSettings A, PostProcessSettings B)
{
    return A.bOverride_EnableSceneEffect == B.bOverride_EnableSceneEffect
        && A.bEnableSceneEffect == B.bEnableSceneEffect
        && A.bOverride_ShowFog == B.bOverride_ShowFog
        && A.bShowFog == B.bShowFog
        && VSize(A.Scene_Shadows - B.Scene_Shadows) < 0.001
        && VSize(A.Scene_MidTones - B.Scene_MidTones) < 0.001
        && VSize(A.Scene_HighLights - B.Scene_HighLights) < 0.001
        && VSize(A.Scene_Colorize - B.Scene_Colorize) < 0.001
        && Abs(A.Scene_Desaturation - B.Scene_Desaturation) < 0.001
        && Abs(A.Bloom_Scale - B.Bloom_Scale) < 0.001
        && A.ColorGrading_LookupTable == B.ColorGrading_LookupTable;
}
static function bool HoldManualLook(LocalPlayer LP)
{
    local PostProcessSettings Current;
    local WorldInfo           WI;
    local Color               C;
    local string              Why;
    default.ManualLookTicks++;
    if (!LP.GetMainActivePPOverride(Current))
        Why = "slot empty";
    else if (!SameGrade(Current, default.ActivePP))
        Why = "slot held another grade, mid " $ Current.Scene_MidTones.X $ " high " $ Current.Scene_HighLights.X;
    else if (default.ManualLookTicks == 100)
        `log("[BEIDownpourLook] LOCK: slot still holds" @ default.ActiveName @ "after 3 s",, 'BEIDownpourLook');
    if (Why != "")
    {
        LP.ClearPostProcessSettingsOverride(0.0);
        LP.OverridePostProcessSettings(default.ActivePP, 0.0);
    }
    if (default.LookStage >= 4 && default.ActiveDef.bSetFOW)
    {
        WI = GetWorldInfoSafe();
        if (WI != none)
        {
            C = VecToColor(default.ActiveDef.FOWColor);
            if (!WI.bOverrideXComFOWColor || WI.XComFogOfWarColor.R != C.R
                || WI.XComFogOfWarColor.G != C.G || WI.XComFogOfWarColor.B != C.B)
            {
                WI.bOverrideXComFOWColor = true;
                WI.XComFogOfWarColor     = C;
                Why = Why $ " +fog-of-war colour was changed";
            }
            if (!WI.bOverrideXComHaveSeenTint)
            {
                WI.bOverrideXComHaveSeenTint = true;
                WI.HaveSeenTintColor         = VecToColor(default.ActiveDef.HaveSeenTint);
                Why = Why $ " +have-seen tint was dropped";
            }
        }
    }
    if (Why == "")
        return false;
    if (default.ManualLookLogs < 40)
    {
        default.ManualLookLogs++;
        `log("[BEIDownpourLook] LOCK:" @ Why $ ", re-pushed" @ default.ActiveName @ "tick" @ default.ManualLookTicks,, 'BEIDownpourLook');
    }
    return true;
}
static function bool ReapplyActive(float Blend)
{
    if (!default.bActive || default.ActiveName == "")
        return false;
    return ApplyLook(default.ActiveName, Blend);
}
static function ClearLook(float Blend)
{
    local LocalPlayer LP;
    class'UISL_BEIDownpourLook'.static.StopWatchdog();
    LP = GetLocalPlayerSafe();
    if (LP != none)
        LP.ClearPostProcessSettingsOverride(Blend);
    RestoreAtmosphere();
    DisableImageGrain();
    if (default.bManualMissionLook)
        SetRigFog(true);
    default.bActive    = false;
    default.ActiveName = "";
    default.bActivePPValid = false;
    `log("[BEIDownpourLook] Look CLEARED (blend " $ Blend $ "s) -- back to the map's own lighting.",, 'BEIDownpourLook');
}
static function string CurrentPlotMapForLook()
{
    local XComGameState_BattleData BD;
    BD = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
    return BD != none ? BD.MapData.PlotMapName : "";
}
static function string GetCurrentLightingMap()
{
    local XComEnvLightingManager Mgr;
    Mgr = XComEnvLightingManager(class'Engine'.static.GetEngine().GetEnvLightingManager());
    if (Mgr == none)
        return "";
    return Mgr.currentMapName;
}
static function array<int> FindLooksForRig(string Rig)
{
    local array<int> Out;
    local int i, j;
    local string Wanted;
    Wanted = Locs(Rig);
    if (Wanted == "")
        return Out;
    for (i = 0; i < default.Looks.Length; i++)
    {
        for (j = 0; j < default.Looks[i].PairedRigs.Length; j++)
        {
            if (Locs(default.Looks[i].PairedRigs[j]) == Wanted)
            {
                Out.AddItem(i);
                break;
            }
        }
    }
    return Out;
}
static function bool AutoApplyForMission()
{
    local string Rig;
    local array<int> Candidates;
    local int Pick;
    if (!default.bAutoLook)
        return false;
    Rig = GetCurrentLightingMap();
    for (Pick = 0; Pick < default.RigLookOverrides.Length; Pick++)
    {
        if (Locs(default.RigLookOverrides[Pick].Rig) == Locs(Rig) && default.RigLookOverrides[Pick].Look != ""
            && (default.RigLookOverrides[Pick].Plot == "" || Locs(default.RigLookOverrides[Pick].Plot) == Locs(CurrentPlotMapForLook())))
        {
            `log("[BEIDownpourLook] AUTO: rig '" $ Rig $ "' has an override; using '" $ default.RigLookOverrides[Pick].Look $ "'.",, 'BEIDownpourLook');
            return ApplyLook(default.RigLookOverrides[Pick].Look, -1.0);
        }
    }
    Candidates = FindLooksForRig(Rig);
    if (Candidates.Length > 0)
    {
        Pick = Candidates[Rand(Candidates.Length)];
        `log("[BEIDownpourLook] AUTO: rig '" $ Rig $ "' matched " $ Candidates.Length
            $ " look(s); chose '" $ default.Looks[Pick].LookName $ "'.",, 'BEIDownpourLook');
        return ApplyLook(default.Looks[Pick].LookName, -1.0);
    }
    if (default.DefaultLook != "")
    {
        `log("[BEIDownpourLook] AUTO: rig '" $ Rig $ "' matched no look; using DefaultLook '"
            $ default.DefaultLook $ "'.",, 'BEIDownpourLook');
        return ApplyLook(default.DefaultLook, -1.0);
    }
    if (default.bAutoLookAnyIfNoMatch && default.Looks.Length > 0)
    {
        Pick = Rand(default.Looks.Length);
        `log("[BEIDownpourLook] AUTO: rig '" $ Rig $ "' matched no look; random fallback '"
            $ default.Looks[Pick].LookName $ "'.",, 'BEIDownpourLook');
        return ApplyLook(default.Looks[Pick].LookName, -1.0);
    }
    `log("[BEIDownpourLook] AUTO: rig '" $ Rig $ "' matched no look and no fallback set -- "
        $ "leaving the map's own lighting alone.",, 'BEIDownpourLook');
    return false;
}
static function RememberManualLook()
{
    local XComGameState_BattleData BattleData;
    BattleData = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
    if (BattleData == none)
        return;
    default.bManualMissionLook = true;
    default.ManualLookMissionID = BattleData.m_iMissionID;
    default.ManualLookTicks = 0;
    default.ManualLookLogs = 0;
}
static function SetRigFog(bool bShow)
{
    local WorldInfo            WI;
    local ExponentialHeightFog Fog;
    local int                  n;
    WI = GetWorldInfoSafe();
    if (WI == none)
        return;
    foreach WI.AllActors(class'ExponentialHeightFog', Fog)
    {
        if (Fog.Component == none)
            continue;
        Fog.Component.SetEnabled(bShow && Fog.bEnabled);
        n++;
    }
    `log("[BEIDownpourLook] Rig height fog on =" @ bShow @ "for" @ n @ "actors",, 'BEIDownpourLook');
}
static function bool ApplyManualLook(string LookName, float Blend)
{
    local LocalPlayer LP;
    LP = GetLocalPlayerSafe();
    if (LP != none && FindLook(LookName) != INDEX_NONE)
        LP.ClearPostProcessSettingsOverride(0.0);
    if (!ApplyLook(LookName, 0.0))
        return false;
    RememberManualLook();
    SetRigFog(!default.ActiveDef.bSetFog || default.ActiveDef.bShowFog);
    return true;
}
static function EnsureApplied()
{
    if (!(CurrentPlotMapForLook() ~= "Plot_Downpour1224b46839d9b8_Atlas"))
        return;
    if (default.bActive && default.ActiveName != "")
        ApplyLook(default.ActiveName, 0.0);
    else
        AutoApplyForMission();
}
static function EndOfMission()
{
    default.bManualMissionLook = false;
    default.ManualLookMissionID = 0;
    if (default.bActive)
        ClearLook(0.0);
    default.bActive    = false;
    default.ActiveName = "";
    default.bAtmoSaved     = false;
    default.bFOWSaved      = false;
    default.bActivePPValid = false;
}
static function Color VecToColor(vector V)
{
    return MakeColor(byte(FClamp(V.X, 0, 255)),
                     byte(FClamp(V.Y, 0, 255)),
                     byte(FClamp(V.Z, 0, 255)), 255);
}
static function ApplyAtmosphere(BEIDownpourLookDef Def)
{
    local WorldInfo WI;
    local LightComponent LC;
    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return;
    if (Def.bSetLightShafts
        && WI.m_kDominantDirectionalLight != none
        && WI.m_kDominantDirectionalLight.LightComponent != none)
    {
        LC = WI.m_kDominantDirectionalLight.LightComponent;
        if (!default.bAtmoSaved)
        {
            default.OrigShaftsOn         = LC.bRenderLightShafts;
            default.OrigShaftBloomScale  = LC.BloomScale;
            default.OrigShaftOcclusion   = LC.OcclusionMaskDarkness;
            default.OrigShaftBloomTint   = LC.BloomTint;
            default.bAtmoSaved = true;
        }
        LC.bRenderLightShafts = Def.bLightShafts;
        if (Def.bLightShafts)
        {
            LC.BloomScale            = FClamp(Def.ShaftBloomScale, 0.0, 2.5);
            LC.BloomTint             = VecToColor(Def.ShaftBloomTint);
            LC.OcclusionMaskDarkness = FClamp(Def.ShaftOcclusionDarkness, 0.5, 1.0);
        }
        LC.UpdateLightShaftParameters();
        if (default.bVerboseLog)
            `log("[BEIDownpourLook] Light shafts " $ (Def.bLightShafts ? "ON" : "off")
                $ " (bloom " $ Def.ShaftBloomScale $ ", occlusion " $ Def.ShaftOcclusionDarkness $ ")",, 'BEIDownpourLook');
    }
    if (Def.bSetFOW)
    {
        if (!default.bFOWSaved)
        {
            default.OrigOverrideFOW      = WI.bOverrideXComFOWColor;
            default.OrigOverrideHaveSeen = WI.bOverrideXComHaveSeenTint;
            default.OrigFOWColor         = WI.XComFogOfWarColor;
            default.OrigHaveSeenTint     = WI.HaveSeenTintColor;
            default.bFOWSaved            = true;
        }
        WI.bOverrideXComFOWColor     = true;
        WI.XComFogOfWarColor         = VecToColor(Def.FOWColor);
        WI.bOverrideXComHaveSeenTint = true;
        WI.HaveSeenTintColor         = VecToColor(Def.HaveSeenTint);
    }
}
static function RestoreAtmosphere()
{
    local WorldInfo WI;
    local LightComponent LC;
    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return;
    if (default.bAtmoSaved)
    {
        if (WI.m_kDominantDirectionalLight != none
            && WI.m_kDominantDirectionalLight.LightComponent != none)
        {
            LC = WI.m_kDominantDirectionalLight.LightComponent;
            LC.bRenderLightShafts    = default.OrigShaftsOn;
            LC.BloomScale            = default.OrigShaftBloomScale;
            LC.OcclusionMaskDarkness = default.OrigShaftOcclusion;
            LC.BloomTint              = default.OrigShaftBloomTint;
            LC.UpdateLightShaftParameters();
        }
        default.bAtmoSaved = false;
    }
    if (default.bFOWSaved)
    {
        WI.bOverrideXComFOWColor     = default.OrigOverrideFOW;
        WI.bOverrideXComHaveSeenTint = default.OrigOverrideHaveSeen;
        WI.XComFogOfWarColor         = default.OrigFOWColor;
        WI.HaveSeenTintColor         = default.OrigHaveSeenTint;
        default.bFOWSaved            = false;
    }
}
