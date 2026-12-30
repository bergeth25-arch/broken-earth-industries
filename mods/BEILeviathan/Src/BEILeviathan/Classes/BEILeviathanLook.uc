//---------------------------------------------------------------------------------------
//  FILE:    BEILeviathanLook
//
//  PURPOSE: "Director's Cut" cinematic look system. Applies a film-style colour grade to
//           the live tactical view by pushing a PostProcessSettings override onto the
//           LocalPlayer.
//
//  HOW THIS WORKS (all verified against SDK source, not guessed):
//
//    LocalPlayer.uc:227  simulated native function OverridePostProcessSettings(
//                            PostProcessSettings OverrideSettings, optional float BlendInTime );
//    LocalPlayer.uc:234  simulated native function ClearPostProcessSettingsOverride(
//                            optional float BlendOutTime );
//
//  These are NATIVE, non-editor, and ship in the retail build -- Firaxis' own marketing
//  screenshot tool drives them at UIDebugMarketing.uc:470 / :488 using exactly this call
//  shape. They maintain a STACK (LocalPlayer.ActivePPOverrides) and blend in/out over
//  time, which is what makes a grade a live cinematic element rather than a static filter.
//
//  GRADE MODEL -- exact wording from the engine's own field comments:
//    Scene_Shadows     = BLACK POINT   neutral (0,0,0)
//    Scene_MidTones    = GAMMA CURVE   neutral (1,1,1)
//    Scene_HighLights  = WHITE POINT   neutral (1,1,1)
//    Scene_Colorize    = tint applied AFTER desaturate
//
//  STAGED (LookStage, config). 2026-08-01: this system made a live mission unplayable, so
//  it now applies the minimum that is provably safe and grows only on evidence.
//    1 = LUT only -- a bounded lookup table; cannot produce static or a black frame
//    2 = + desaturation / colorize
//    3 = + black point / gamma / white point / bloom / fog   (all clamped)
//    4 = + atmosphere (light shafts / FOW) -- mutates the rig's actors, biggest blast radius
//
//  NEVER APPLIED, and why -- see the block in BuildSettings():
//    Scene_TonemapperScale        inert (XCOM 2 ships the NoTonemap chain)
//    Scene_ExposureAdjustment     undocumented
//    Scene_CurveOutputAdjustment  undocumented
//    Scene_ImageGrainScale        gate lives on a SHARED object; had no off switch
//    MagneticChromaticAbberation  semantics unverified
//
//  Every field is gated by its own bOverride_ flag; a field with the flag clear is left
//  at whatever the map's baked lighting rig already produces.
//
//  INTENSITY: PostProcessSettings has a native OverrideSettingsFor(settings, Alpha)
//  blend, but it lives in the struct's cpptext block and is NOT script-callable. So the
//  LookIntensity scalar is applied here in script by lerping each value toward its
//  NEUTRAL (see Lerp helpers below). Same result, and we keep full control of the curve.
//
//  IMPORTANT: a local PostProcessSettings is zero-initialised, which means MidTones and
//  HighLights start at (0,0,0) -- NOT neutral. Never raise a bOverride_ flag without
//  also writing that field's value, or the screen goes black.
//
//  Recipes live in Config/XComZZLooks.ini so they can be re-tuned without recompiling.
//---------------------------------------------------------------------------------------
class BEILeviathanLook extends Object
    config(BEILeviathanLooks);

// Explicit tactical console choice wins over mission-start restoration.
var config bool bManualMissionLook;
var config int ManualLookMissionID;
// 11-29: the typed-look lock. Ticks of the watchdog since the last typed look, and log lines spent.
var config int ManualLookTicks;
var config int ManualLookLogs;


struct ZZLookDef
{
    var config string   LookName;        // key typed at the console: ZZLook SE7EN
    var config string   DisplayName;     // shown in the Phase 2 picker
    var config string   Reference;       // "Fincher / Khondji" -- shown by ZZLook list

    // --- Grade -----------------------------------------------------------------------
    var config vector   Shadows;               // BLACK POINT  neutral (0,0,0)   stage 3
    var config vector   MidTones;              // GAMMA CURVE  neutral (1,1,1)   stage 3
    var config vector   HighLights;            // WHITE POINT  neutral (1,1,1)   stage 3
    var config float    Desaturation;          // neutral 0 (1 = fully grey)     stage 2
    var config vector   Colorize;              // tint AFTER desaturate          stage 2

    // RETIRED 2026-08-01 -- kept only so old config rows still parse. NOTHING READS THESE.
    // Do not re-wire without proving each one in a single live mission first.
    var config float    TonemapperScale;       // inert: XCOM 2 ships the NoTonemap chain
    var config float    ExposureAdjustment;    // undocumented unit and range
    var config float    CurveOutputAdjustment; // undocumented unit and range
    var config float    ImageGrainScale;       // gate is on a SHARED object; see ApplyLook

    // --- Lens ------------------------------------------------------------------------
    var config bool     bGradeBloom;
    var config float    BloomScale;            // neutral 1
    var config float    BloomThreshold;        // neutral 1  (lower = more things bloom)

    // RETIRED 2026-08-01 -- semantics unverified, no documented range. Not applied.
    var config bool     bChromaticAberration;
    var config vector   ChromaticAberration;

    // --- Colour grading LUT ----------------------------------------------------------
    // Name of one of the 19 LUTs Firaxis already ships. Bare names resolve against
    // "XComEngineMaterials.Textures."; a name containing a '.' is used as a full path.
    // These live in a STARTUP package, so they are resident all session -- referencing
    // one costs nothing and needs no cooked content of our own.
    var config string   LUTName;

    // --- Atmosphere ------------------------------------------------------------------
    var config bool     bSetLightShafts;       // drive god rays off the dominant sun
    var config bool     bLightShafts;          //   ...on or off
    var config float    ShaftBloomScale;       // shipped rigs use ~1.0; 2-4 is dramatic
    var config vector   ShaftBloomTint;        // RGB 0-255
    var config float    ShaftOcclusionDarkness;// 1 = no darkening, lower = denser shafts

    // FOG -- on/off ONLY.
    // ExponentialHeightFogComponent declares every tunable (FogDensity, FogMaxOpacity,
    // StartDistance, LightInscatteringColor, ...) as `var() const`, and in UnrealScript
    // `const` blocks SCRIPT assignment, not merely the editor -- writing them is a compile
    // error ("Can't assign Const variables"). The only native entry point on that component
    // is SetEnabled(bool) (ExponentialHeightFogComponent.uc:70). So per-look fog *density
    // and colour* are BAKED into the lighting rig and cannot be changed at runtime; the
    // only honest lever is whether height fog draws at all.
    var config bool     bSetFog;               // take control of height-fog visibility
    var config bool     bShowFog;              //   ...true = keep it, false = clear plate

    var config bool     bSetFOW;               // XCOM-specific: recolour the fog of war
    var config vector   FOWColor;              // RGB 0-255, unexplored tiles
    var config vector   HaveSeenTint;          // RGB 0-255, explored-but-not-visible

    /** Free-text `scale ...` commands attached to this look. Escape hatch for any of the
     *  ~170 settable engine names without needing a code change. */
    var config array<string> AtmosphereCommands;

    // --- Pairing / timing ------------------------------------------------------------
    var config array<string> PairedRigs;       // lighting rigs this look is authored for
    var config float    BlendTime;             // seconds to blend in
    var config bool     bNoShadowLift;         // 11-16: keep this look's own black point (skip the global readability lift)
};

// 11-16 (Claude): "for rig R always use look L". Lets ZZ_CustomAdditions replace a look that another mod
// (the map library) pairs with its rig, without editing that mod's files and without the random pick
// between several paired looks. Rig names compare case-insensitively.
struct ZZRigLookOverride
{
    var config string Rig;
    var config string Look;
    var config string Plot;   // optional: only on this plot map (blank = any plot). Keeps a shared rig's other maps untouched.
};
var config array<ZZRigLookOverride> RigLookOverrides;

var config array<ZZLookDef> Looks;

/** Global 0..1 scalar. 1.0 = the look exactly as authored; 0.0 = no grade at all. */
var config float LookIntensity;

var config bool bVerboseLog;

//--- Readability floor -------------------------------------------------------------------
// The darkest looks crush their shadows to the point where nothing is visible: measured on
// the installed roster, BLAIRWITCH renders a surface that should read 30 at just 7 -- a 77%
// reduction, so cover interiors and unlit corners are solid black.
//
// The fix is the BLACK POINT, not the gamma. Both can brighten shadows, but tuned to the
// same result at the dark end, lifting Shadows disturbs the midtones 11% where lowering
// MidTones disturbs them 18%. The black point targets exactly the broken region and leaves
// the rest of the curve alone; gamma reshapes everything and washes the look out.
//
// Lifting the floor also lifts the ceiling, which pushed six looks past 250 and into
// clipping. HighlightHold cancels that by nudging HighLights UP -- which DARKENS, since
// HighLights divides. Lift the floor, hold the ceiling.
//
// Measured at 0.030/0.03 across all 46: +17-24% perceived on the darkest, highlights within
// ~1 point, hue shift under 2 on almost everything, MidTones never touched, zero probe-gate
// failures, and 11 already-bright looks unchanged. Set ShadowLift=0 for exactly as authored.
var config float ShadowLift;
var config float HighlightHold;

/** Film grain master switch. DEFAULT OFF -- see the note in ApplyLook(). Enabling this
 *  turns on a SHARED effect-object flag that ClearPostProcessSettingsOverride does not
 *  undo, so only set it if you are actively tuning grain. */
var config bool bEnableFilmGrain;

/**
 * How much of a look is allowed to apply. Staged deliberately after 2026-08-01, when an
 * unproven effect made a live mission unplayable.
 *   1 = LUT only          -- bounded lookup table, cannot produce static or a black frame
 *   2 = + desaturation / colorize   (documented, bounded)
 *   3 = + black point / gamma / white point / bloom / fog  (clamped)
 * Raise ONE step at a time and look at the result in a real mission before going further.
 */
var config int LookStage;

// --- Sharpening: runtime [SystemSettings] via the engine's `scale` exec. See the
// SHARPENING section near the bottom of this file for the evidence trail. -------------
var config array<string> SharpenCommands;       // applied by `ZZSharp`
var config array<string> SharpenResetCommands;  // applied by `ZZSharp off`
var config bool          bAutoSharpen;          // re-apply on each tactical mission start
var config bool          bSharpenActive;        // runtime state

/** Display name for our preset. The game's own dropdown is a native enum we cannot extend
 *  (Disabled/Low/Medium/High/Custom), so this is our label for it in logs and ZZSharp
 *  status. It is kept alive by re-applying, not by living in that menu. */
var config string        SharpenPresetName;

// --- Automatic look selection -------------------------------------------------------
/** Master switch. When true a look is chosen and applied at the start of every mission. */
var config bool   bAutoLook;
/** Used when the mission's lighting rig matches no look's PairedRigs. Blank = none. */
var config string DefaultLook;
/** If no rig matches and DefaultLook is blank, pick any look at random instead. */
var config bool   bAutoLookAnyIfNoMatch;

// --- Saved atmosphere state, so `ZZLook off` can put the map back ---------------------
// Captured once per mission, the first time a look touches the atmosphere. Lighting rigs
// stream fresh per mission so this does not need to persist across missions.
var config bool  bAtmoSaved;
var config bool  OrigShaftsOn;
var config float OrigShaftBloomScale;
var config float OrigShaftOcclusion;
var config Color OrigShaftBloomTint;
var config bool  bFOWSaved;
var config bool  OrigOverrideFOW;
var config bool  OrigOverrideHaveSeen;
// Added 2026-08-15: RestoreAtmosphere used to put the two OVERRIDE FLAGS back but never the
// COLOUR VALUES themselves, leaving whatever the look last wrote sitting on WorldInfo even
// with the override off. Almost certainly harmless in isolation -- the tactical WorldInfo
// dies with the level -- but it was a documented gap and costs nothing to close.
var config Color OrigFOWColor;
var config Color OrigHaveSeenTint;


// --- The exact settings currently pushed to the override slot -------------------------
// Cached so the watchdog can re-push them with ONE native call when another mod clears the
// slot. Deliberately NOT re-running ApplyLook() for a repair: that would redo LoadLUT(),
// ApplyAtmosphere() and a render-thread light-shaft enqueue on every repair, dozens of
// times per turn -- the same blast radius that produced the unplayable session on
// 2026-08-01. A repair must be one cheap call and nothing else.
var config bool                bActivePPValid;
var config PostProcessSettings ActivePP;


// --- runtime state, set via default.X from static context. Declared `config` ONLY
// because UnrealScript forbids writing default.X on non-config properties; nothing
// ever calls SaveConfig(), so these are never persisted to the ini. ------------------
var config ZZLookDef ActiveDef;
var config string    ActiveName;
var config bool      bActive;

//---------------------------------------------------------------------------------------
//  ACCESS
//---------------------------------------------------------------------------------------

/**
 * Canonical local-player access, matching Helpers.uc:65. Returns none outside a mission
 * (main menu / strategy layer / mid-transition), which every caller must tolerate.
 */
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

//---------------------------------------------------------------------------------------
//  INTENSITY LERP HELPERS
//  Blend a value from its NEUTRAL toward the authored value by alpha.
//---------------------------------------------------------------------------------------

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

/** Per-component clamp. A bad config row should dull the look, never cost you a mission. */
static function vector ClampV(vector V, float Lo, float Hi)
{
    local vector R;

    R.X = FClamp(V.X, Lo, Hi);
    R.Y = FClamp(V.Y, Lo, Hi);
    R.Z = FClamp(V.Z, Lo, Hi);
    return R;
}

//---------------------------------------------------------------------------------------
//  BUILD
//---------------------------------------------------------------------------------------

/**
 * Translate a look definition into a PostProcessSettings override at the given intensity.
 * Only the fields this system actually grades get their bOverride_ flag raised -- DOF,
 * motion blur, SSAO and fog are deliberately left alone so the map's own lighting rig and
 * the game's readability rules stay intact.
 */
static function PostProcessSettings BuildSettings(ZZLookDef Def, float I)
{
    local PostProcessSettings PP;
    local Texture LUT;
    local float Probe;
    local vector Orig;

    // The scene colour path must be enabled for any of the grade fields to evaluate.
    PP.bOverride_EnableSceneEffect = true;
    PP.bEnableSceneEffect          = true;

    //-----------------------------------------------------------------------------------
    //  STAGE 1 (always on) -- fields that CANNOT break the frame.
    //  A LUT is a bounded lookup: whatever goes in, what comes out is a colour that was
    //  authored into the table. It is physically incapable of producing static or black,
    //  which is why it is the only thing enabled by default after 2026-08-01.
    //  Handled below, after the staged blocks.
    //-----------------------------------------------------------------------------------

    if (default.LookStage >= 2)
    {
        // Desaturation is a documented 0-1 blend toward luminance; Colorize is a tint
        // applied AFTER desaturate. Both are bounded and cannot black the screen.
        PP.bOverride_Scene_Desaturation = true;
        PP.Scene_Desaturation           = FClamp(LerpF(0.0, Def.Desaturation, I), 0.0, 1.0);

        PP.bOverride_Scene_Colorize     = true;
        PP.Scene_Colorize               = ClampV(LerpV(vect(1,1,1), Def.Colorize, I), 0.50, 2.00);
    }

    if (default.LookStage >= 3)
    {
        // Black point / gamma / white point. These CAN black or white the screen at
        // extreme values, so every one is clamped -- a bad config row should degrade the
        // look, never cost you a mission.
        PP.bOverride_Scene_Shadows    = true;
        PP.Scene_Shadows              = ClampV(LerpV(vect(0,0,0), Def.Shadows, I), -0.05, 0.08);

        PP.bOverride_Scene_MidTones   = true;
        // MidTones floor lowered 0.85 -> 0.62 on 2026-08-29. Reason: gamma is the ONLY
        // brightening lever that cannot clip -- input 1.0 maps to output 1.0 at every
        // exponent. HighLights DIVIDES, so the "brighten" direction (below 1.0) is a gain
        // that crushes everything above HighLights+Shadows to flat white; the 0.85 floor
        // left so little gamma range that the three readability looks were authored with
        // HighLights 0.70-0.86 instead and threw away 11-17% of the highlight range.
        // 0.62 is the lowest floor that keeps the WHOLE clamp box inside the mid-grey
        // probe band below: worst corner is (0.5+0.05)/0.80 ^ 0.62 = 0.7927 < 0.80.
        // Do not lower it further without re-deriving that corner.
        PP.Scene_MidTones             = ClampV(LerpV(vect(1,1,1), Def.MidTones, I), 0.62, 1.60);

        PP.bOverride_Scene_HighLights = true;
        PP.Scene_HighLights           = ClampV(LerpV(vect(1,1,1), Def.HighLights, I), 0.80, 1.30);

        // --- readability floor (see the ShadowLift declaration for the full reasoning) ---
        // Placed AFTER the per-field clamps so it operates on final values, and BEFORE the
        // mid-grey probe below so the probe validates what actually ships.
        //
        // Scaled by I because Scene_Shadows is itself lerped by intensity above -- without
        // that, a half-strength look would receive a full-strength lift and come out too
        // bright. min(x, 0.0) is the floor: the lift moves the black point TOWARD zero and
        // stops there, so it can never push a look past what it authored. Looks that already
        // sit at or below zero (NAPALM, CONTAGION, DISCOVERYONE) are left completely alone.
        if (default.ShadowLift > 0.0 && !Def.bNoShadowLift)
        {
            Orig = PP.Scene_Shadows;
            PP.Scene_Shadows.X = FMax(Orig.X - default.ShadowLift * I, FMin(Orig.X, 0.0));
            PP.Scene_Shadows.Y = FMax(Orig.Y - default.ShadowLift * I, FMin(Orig.Y, 0.0));
            PP.Scene_Shadows.Z = FMax(Orig.Z - default.ShadowLift * I, FMin(Orig.Z, 0.0));

            // Only pay the highlight cost on looks that actually got lifted.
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

        // Height-fog visibility rides the override, so it reverts on ClearLook().
        if (Def.bSetFog)
        {
            PP.bOverride_ShowFog = true;
            PP.bShowFog          = Def.bShowFog;
        }
    }

    // Combination gate: clamp each field and you can still stack three legal values into
    // an unusable frame. Probe mid-grey through the real shader maths
    // (PostProcessCommon.usf:53) and refuse anything outside a sane band.
    if (default.LookStage >= 3)
    {
        Probe = (FClamp(0.5 - PP.Scene_Shadows.X, 0.0, 1.0) / PP.Scene_HighLights.X)
                ** PP.Scene_MidTones.X;
        if (Probe < 0.15 || Probe > 0.80)
        {
            `log("[ZZ_Look] REJECT: mid-grey probe " $ Probe $ " outside 0.15-0.80; forcing"
                @ "a neutral grade for this look.",, 'ZZ_Look');
            PP.Scene_Shadows    = vect(0,0,0);
            PP.Scene_MidTones   = vect(1,1,1);
            PP.Scene_HighLights = vect(1,1,1);
        }
    }

    //-----------------------------------------------------------------------------------
    //  DELIBERATELY NEVER SET (2026-08-01 QA):
    //
    //  Scene_TonemapperScale       INERT. Documented "only used if tone mapper is on", and
    //                              XCOM 2 ships DefaultScenePostProcess_NoTonemap
    //                              (DefaultEngine.ini:38). There is no tonemapper.
    //  Scene_ExposureAdjustment    UNDOCUMENTED. No engine comment at all. I previously set
    //  Scene_CurveOutputAdjustment this on every look guessing the unit was stops.
    //  Scene_ImageGrainScale       Gated behind bEnableFilmGrain and zeroed in config; the
    //                              gate lives on a SHARED effect object (see ApplyLook).
    //  MagneticChromaticAbberation Semantics unverified; "How strong the effect is" is the
    //                              only documentation, with no range.
    //
    //  Do not re-add any of these without first proving them in a single live mission.
    //-----------------------------------------------------------------------------------

    // --- colour grading LUT (STAGE 1 -- the safe core) --------------------------------
    // Only at full-ish intensity: a LUT is an all-or-nothing table, it cannot be lerped
    // toward neutral the way the numeric fields can. Below the threshold we simply drop
    // it and let the (stage-gated) numeric fields do the work, which IS scalable.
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

/**
 * Resolve one of the 19 shipped grading LUTs. Bare names are looked up under
 * XComEngineMaterials.Textures.; anything containing a '.' is treated as a full path
 * (LUT_Default lives at XComEngineMaterials.LUT_Default, outside the Textures group).
 *
 * XComEngineMaterials is a startup package (DefaultEngine.ini:306) so these are already
 * resident -- this is a lookup, not a load, and cannot stall.
 */
static function Texture LoadLUT(string LUTName)
{
    local string Path;
    local Texture Tex;

    Path = (InStr(LUTName, ".") != INDEX_NONE)
        ? LUTName
        : ("XComEngineMaterials.Textures." $ LUTName);

    Tex = Texture(DynamicLoadObject(Path, class'Texture', true));

    if (Tex == none)
        `log("[ZZ_Look] LUT '" $ Path $ "' could not be resolved -- falling back to the"
            @ "numeric grade for this look.",, 'ZZ_Look');

    return Tex;
}

/**
 * Film grain is gated by UberPostProcessEffect.bEnableImageGrain, which ships FALSE on the
 * asset (UberPostProcessEffect.uc:58). Without this, every look's ImageGrainScale is inert.
 * The effect object lives in the player's post-process chains and is mutable at runtime --
 * XComCameraBase.uc:181 walks the same chains to toggle bShowInGame, so this is a
 * sanctioned pattern, not a hack.
 */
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
        `log("[ZZ_Look] Enabled image grain on " $ n $ " UberPostProcessEffect(s).",, 'ZZ_Look');
}

/**
 * The counterpart that MUST exist for anything we switch on.
 *
 * 2026-08-01, learned the hard way: EnableImageGrain() shipped without this. The flag lives
 * on a SHARED effect object, so ClearPostProcessSettingsOverride could not undo it and there
 * was no console path to reach it -- a bad frame became an unrecoverable session that could
 * only be escaped by killing the game. Any future toggle gets its off switch written first.
 */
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

    `log("[ZZ_Look] Disabled image grain on " $ n $ " UberPostProcessEffect(s).",, 'ZZ_Look');
}

/**
 * PANIC BUTTON. Puts the renderer back to the game's own state, unconditionally.
 * Deliberately ignores every config flag and every cached state variable, because the whole
 * point is that it must still work when those are wrong.
 */
static function FullReset()
{
    local LocalPlayer LP;

    // 1. drop any post-process override, no blend
    LP = GetLocalPlayerSafe();
    if (LP != none)
        LP.ClearPostProcessSettingsOverride(0.0);


    // 3. turn off the shared effect flag we may have set
    DisableImageGrain();

    // 4. put the map's own shafts / fog / FOW back
    SetRigFog(true);
    RestoreAtmosphere();

    // 5. return every [SystemSettings] value to stock
    ResetSharpen();

    // 6. forget all cached state so nothing re-applies behind our back -- including the
    //    watchdog's cached settings, which would otherwise re-push the grade a frame later
    //    and make the panic button look broken.
    default.bActive        = false;
    default.ActiveName     = "";
    default.bAtmoSaved     = false;
    default.bFOWSaved      = false;
    default.bSharpenActive = false;
    default.bActivePPValid = false;

    `log("[ZZ_Look] FULL RESET -- renderer returned to the game's own state.",, 'ZZ_Look');
}

//---------------------------------------------------------------------------------------
//  SECOND CHANNEL -- WorldInfo.DefaultPostProcessSettings
//
//  WHY THIS EXISTS (2026-08-03): LocalPlayer keeps exactly ONE post-process override slot
//  -- LocalPlayer.uc:76-78, "Restricting this to 1 'active' and have all others be fading
//  out". Whoever writes it last wins. WOTC_NVG (workshop 3384432756), through its parent
//  PostProcessStatusEffects (1290331416), registers a visualization observer and runs
//  X2NVGUnit.UpdateEffects() on OnVisualizationBlockComplete / OnActiveUnitChanged /
//  OnVisualizationIdle -- after essentially every unit move. Its else-branch
//  (X2NVGUnit.uc:254) calls ClearPostProcessSettingsOverride() with no blend, no log and
//  no guard; with no soldier wearing night-vision goggles that branch ALWAYS runs. The
//  grade therefore died every time the player moved, silently and with nothing in the log.
//
//  WorldInfo.DefaultPostProcessSettings (WorldInfo.uc:199) is a separate, plain,
//  script-writable, per-level field. ClearPostProcessSettingsOverride only empties
//  LocalPlayer.ActivePPOverrides, so it PROVABLY cannot reach this one.
//
//  Deliberately BOTH channels, not a migration. bOverride_ flags replace rather than
//  accumulate, so writing both cannot double-apply the grade; and if this channel turns
//  out to be ineffective on some map we are exactly where we were before. No regression path.
//
//  Racing NVG instead (our own observer plus a re-assert timer) was designed and REJECTED:
//  observers are notified backwards (XComGameStateVisualizationMgr.uc:585), both mods share
//  one XGBattle timer array, and at <=33fps both timers land in the same pass where array
//  order decides -- so it is mod-load-order dependent, and it strobes even when it wins.
//---------------------------------------------------------------------------------------

/** WorldInfo, or none outside a live level. Same contract as GetLocalPlayerSafe(). */
static function WorldInfo GetWorldInfoSafe()
{
    return class'WorldInfo'.static.GetWorldInfo();
}

//---------------------------------------------------------------------------------------
//  TOMBSTONE -- two "put the grade somewhere the clear cannot reach" attempts, both dead.
//  Removed 2026-08-08. Recorded so nobody spends another round rediscovering them.
//
//  1. WorldInfo.DefaultPostProcessSettings (WorldInfo.uc:199).
//     Written with correct values AND their bOverride_ flags. ZZLookProbe read it back
//     NEUTRAL (desat 0.0, mid 1.0, high 1.0) while the override slot simultaneously held the
//     correct values. Something re-drives that struct continuously; a script write does not
//     survive. XComCamera.uc:159-207 writes DOF into it every frame, so it is live -- just
//     not ours to own.
//
//  2. WorldInfo.DefaultPostProcessObject.Settings (WorldInfo.uc:196).
//     **IT IS NULL AT RUNTIME.** ZZLookProbe printed "RIGASSET: none" in a live mission.
//     I had measured 76 of 80 rig .umap FILES containing the DefaultPostProcessObject string
//     and wrongly concluded it was set at runtime -- but EnvLighting_* rigs are STREAMED
//     SUBLEVELS, and a sublevel's WorldInfo is not the live one. Only the persistent map's
//     WorldInfo is active, and it defines no post-process asset.
//     LESSON: grepping map files measures CONTENT, never RUNTIME REACHABILITY. Probe first.
//
//  Still-standing constraint: ClearPostProcessSettingsOverride() empties
//  LocalPlayer.ActivePPOverrides only. Whatever eventually fixes this must live OUTSIDE that
//  array and be reachable from script. The watchdog below works but repairs after the fact,
//  so it shows a 1-2 frame seam on every unit move -- rejected by the user, and correctly so.
//---------------------------------------------------------------------------------------

//---------------------------------------------------------------------------------------
//  APPLY / CLEAR
//---------------------------------------------------------------------------------------

/** Apply a look by name. Blend < 0 uses the look's own authored BlendTime. */
static function bool ApplyLook(string LookName, float Blend)
{
    local int                 idx;
    local LocalPlayer         LP;
    local PostProcessSettings PP;
    local float               I;

    idx = FindLook(LookName);
    if (idx == INDEX_NONE)
    {
        `log("[ZZ_Look] Unknown look '" $ LookName $ "'. Type 'ZZLook list' for the roster.",, 'ZZ_Look');
        return false;
    }

    LP = GetLocalPlayerSafe();
    if (LP == none)
    {
        `log("[ZZ_Look] No LocalPlayer available -- looks only apply inside a tactical mission.",, 'ZZ_Look');
        return false;
    }

    // Reload the definition from config ONLY when this is a different look.
    //
    // 2026-08-03: this used to be unconditional, which silently made ZZLookSet a no-op.
    // SetField() writes its tweak into default.ActiveDef and then calls back in here to
    // re-apply -- and this line overwrote the tweak from the config array before
    // BuildSettings() below ever read it. The documented tune-then-ZZLookDump loop has
    // therefore never worked. Re-applying the already-active look must preserve it.
    if (default.bActive && default.ActiveName != default.Looks[idx].LookName)
        RestoreAtmosphere();

    if (!default.bActive || default.ActiveName != default.Looks[idx].LookName)
        default.ActiveDef = default.Looks[idx];

    default.ActiveName = default.Looks[idx].LookName;
    default.bActive    = true;

    if (Blend < 0.0)
        Blend = default.ActiveDef.BlendTime;

    I  = FClamp(default.LookIntensity, 0.0, 1.0);

    // Film grain is OFF by default and must stay that way unless explicitly asked for.
    //
    // 2026-08-01: forcing UberPostProcessEffect.bEnableImageGrain=true made the screen
    // unplayable -- solid static over the whole view. The engine ships that gate FALSE,
    // so the ImageGrainScale values in every look had NEVER rendered and were therefore
    // never sanity-checked; Scene_ImageGrainScale is not a 0-1 percentage and even 0.05
    // is enormous. Worse, the gate lives on a SHARED effect object, so it survived
    // ClearPostProcessSettingsOverride -- turning a look off did not turn the grain off.
    // Opt-in only, and note that nothing here ever turns it back off once enabled.
    if (default.bEnableFilmGrain)
        EnableImageGrain();

    PP = BuildSettings(default.ActiveDef, I);

    LP.OverridePostProcessSettings(PP, Blend);

    // Remember exactly what we pushed, so RestoreIfCleared() can put it back cheaply.
    default.ActivePP       = PP;
    default.bActivePPValid = true;
    class'BEILeviathanLook_UISL'.static.EnsureWatchdog();

    // NOTE: two "second channel" attempts were removed here on 2026-08-08. See the tombstone
    // above GetLocalPlayerSafe() -- both were measured inert in a live mission and neither
    // is worth re-attempting.

    // Light shafts / FOW live OUTSIDE PostProcessSettings -- they mutate the streamed rig's
    // own actors, so they are not covered by ClearPostProcessSettingsOverride and need
    // RestoreAtmosphere() to undo. That makes them a bigger blast radius than the grade,
    // so they are their own stage and stay off until the grade stages are proven.
    if (default.LookStage >= 4)
        ApplyAtmosphere(default.ActiveDef);

    `log("[ZZ_Look] Applied '" $ default.ActiveName $ "' (" $ default.ActiveDef.Reference
        $ ") intensity=" $ I $ " blend=" $ Blend $ "s"
        $ (default.ActiveDef.LUTName != "" ? " LUT=" $ default.ActiveDef.LUTName : ""),, 'ZZ_Look');
    return true;
}

//---------------------------------------------------------------------------------------
//  WATCHDOG -- repair the override slot after another mod empties it.
//
//  MEASURED, not inferred. ZZLookProbe across one unit move, 2026-08-08:
//      before move : OVERRIDE slot: PRESENT  desat=1.0000 mid=1.3000
//      after  move : OVERRIDE slot: EMPTY
//  with ZZ's own clear never called (bActive stayed True, no "Look CLEARED" logged). That is
//  WOTC_NVG's X2NVGUnit.uc:254 else-branch, fired from a visualization observer after every
//  move. First direct observation of it -- the clear itself is silent by construction.
//
//  REPAIR, NOT RACE. Earlier designs tried to out-order NVG's timer and were rejected:
//  observers are notified backwards, both mods share one XGBattle timer array, and below
//  ~33fps both timers land in the same pass where array order decides. This instead lets NVG
//  do whatever it likes and simply puts our settings back afterwards, so ordering is
//  irrelevant and the outcome is deterministic.
//
//  ONLY refills an EMPTY slot. If anything at all is present we leave it alone -- that is
//  the stand-down rule: when a soldier genuinely has night-vision goggles, NVG's own override
//  is present and correct, and fighting it would ping-pong the screen every frame.
//---------------------------------------------------------------------------------------
static function bool RestoreIfCleared()
{
    local LocalPlayer         LP;
    local PostProcessSettings Current;

    if (!default.bActive || !default.bActivePPValid)
        return false;

    LP = GetLocalPlayerSafe();
    if (LP == none)
        return false;

    // 11-29: a look the player typed wins over everything until the mission ends or ZZLook off.
    if (default.bManualMissionLook)
        return HoldManualLook(LP);

    // Something owns the slot -- ours or another mod's. Either way, hands off.
    if (LP.GetMainActivePPOverride(Current))
        return false;

    // Slot is empty and we are supposed to be active: put it back, no blend, no side effects.
    LP.OverridePostProcessSettings(default.ActivePP, 0.0);

    if (default.bVerboseLog)
        `log("[ZZ_Look] WATCHDOG: override slot was empty, re-pushed '"
            $ default.ActiveName $ "'.",, 'ZZ_Look');

    return true;
}

/** True when two grades are the same on every field a look writes. */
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

/**
 * 11-29: hold the look the player typed. Runs on the watchdog tick (0.03 s).
 *  - slot empty or holding another grade: clear it and push ours again at once
 *  - no pushes while the slot is right; one proof line in the log after 3 s
 *  - the fog-of-war colour is put back when anything changed it. The have-seen tint VALUE is left to
 *    ZZ_FogOfWar (it thins that tint on purpose); only a dropped override flag is repaired.
 */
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
        `log("[ZZ_Look] LOCK: slot still holds" @ default.ActiveName @ "after 3 s",, 'ZZ_Look');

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
        `log("[ZZ_Look] LOCK:" @ Why $ ", re-pushed" @ default.ActiveName @ "tick" @ default.ManualLookTicks,, 'ZZ_Look');
    }
    return true;
}

/** Re-push the active look. Used after an intensity or field tweak, and after a load. */
static function bool ReapplyActive(float Blend)
{
    if (!default.bActive || default.ActiveName == "")
        return false;

    return ApplyLook(default.ActiveName, Blend);
}

static function ClearLook(float Blend)
{
    local LocalPlayer LP;

    class'BEILeviathanLook_UISL'.static.StopWatchdog();

    LP = GetLocalPlayerSafe();
    if (LP != none)
        LP.ClearPostProcessSettingsOverride(Blend);


    // Shafts/fog/FOW are not part of the post-process override, so clearing that is not
    // enough -- put the rig's own atmosphere back explicitly.
    RestoreAtmosphere();

    // Likewise the grain gate: it lives on a shared effect object and survives the override
    // being cleared, so "off" has to mean off.
    DisableImageGrain();

    if (default.bManualMissionLook)
        SetRigFog(true);

    default.bActive    = false;
    default.ActiveName = "";

    // MUST come before the watchdog can run again, or it would helpfully undo this.
    default.bActivePPValid = false;

    `log("[ZZ_Look] Look CLEARED (blend " $ Blend $ "s) -- back to the map's own lighting.",, 'ZZ_Look');
}

//---------------------------------------------------------------------------------------
//  TUNING SUPPORT
//---------------------------------------------------------------------------------------

static function string VecToIni(vector V)
{
    return "(X=" $ V.X $ ",Y=" $ V.Y $ ",Z=" $ V.Z $ ")";
}

/**
 * Print the active look as a paste-ready XComZZLooks.ini row. The tuning loop is:
 * tune by eye in a live mission with ZZLookSet -> ZZLookDump -> paste into the ini.
 */
static function string DumpActive()
{
    local ZZLookDef D;
    local string S;

    if (!default.bActive)
        return "[ZZ_Look] No look active. Apply one first: ZZLook SE7EN";

    D = default.ActiveDef;

    S = "+Looks=(LookName=\"" $ D.LookName $ "\""
      $ ", DisplayName=\"" $ D.DisplayName $ "\""
      $ ", Reference=\"" $ D.Reference $ "\""
      $ ", Shadows="    $ VecToIni(D.Shadows)
      $ ", MidTones="   $ VecToIni(D.MidTones)
      $ ", HighLights=" $ VecToIni(D.HighLights)
      $ ", Desaturation=" $ D.Desaturation
      $ ", Colorize="   $ VecToIni(D.Colorize)
      $ ", TonemapperScale=" $ D.TonemapperScale
      $ ", ExposureAdjustment=" $ D.ExposureAdjustment
      $ ", CurveOutputAdjustment=" $ D.CurveOutputAdjustment
      $ ", ImageGrainScale=" $ D.ImageGrainScale
      $ ", bGradeBloom=" $ (D.bGradeBloom ? "true" : "false")
      $ ", BloomScale=" $ D.BloomScale
      $ ", BloomThreshold=" $ D.BloomThreshold
      $ ", bChromaticAberration=" $ (D.bChromaticAberration ? "true" : "false")
      $ ", ChromaticAberration=" $ VecToIni(D.ChromaticAberration)
      $ ", BlendTime=" $ D.BlendTime
      $ ")";

    return S;
}

/**
 * Live-tweak one field of the ACTIVE look and re-apply instantly. In-memory only --
 * ZZLookDump then gives you the ini row to make it permanent.
 * Scalar fields use A and ignore B/C.
 */
static function bool SetField(string Field, float A, float B, float C)
{
    local string F;
    local vector V;

    if (!default.bActive)
    {
        `log("[ZZ_Look] No look active. Apply one first: ZZLook SE7EN",, 'ZZ_Look');
        return false;
    }

    F = Locs(Field);
    V.X = A;  V.Y = B;  V.Z = C;

    switch (F)
    {
        case "shadows":        default.ActiveDef.Shadows    = V;  break;
        case "midtones":       default.ActiveDef.MidTones   = V;  break;
        case "highlights":     default.ActiveDef.HighLights = V;  break;
        case "colorize":       default.ActiveDef.Colorize   = V;  break;
        // 'chroma' intentionally has no case: MagneticChromaticAbberation is no longer
        // applied by BuildSettings (unverified semantics), so a setter would silently do
        // nothing and imply otherwise.

        case "desaturation":   default.ActiveDef.Desaturation          = A;  break;
        // tonemapper / exposure / curve / grain deliberately absent: BuildSettings no
        // longer applies them, so a setter would silently do nothing.

        case "bloomscale":     default.ActiveDef.BloomScale     = A;
                               default.ActiveDef.bGradeBloom    = true;  break;
        case "bloomthreshold": default.ActiveDef.BloomThreshold = A;
                               default.ActiveDef.bGradeBloom    = true;  break;

        default:
            `log("[ZZ_Look] Unknown field '" $ Field $ "'. Vector fields: shadows, midtones,"
                $ " highlights, colorize. Scalar fields: desaturation, bloomscale,"
                $ " bloomthreshold. (tonemapper/exposure/curve/grain/chroma are retired.)",, 'ZZ_Look');
            return false;
    }

    // Re-push immediately with a short blend so the change reads as a tweak, not a cut.
    ApplyLook(default.ActiveName, 0.25);
    RememberManualLook();
    return true;
}

//---------------------------------------------------------------------------------------
//  SHARPENING -- runtime [SystemSettings] via the engine's own `scale` exec
//
//  A mod's XComEngine.ini [SystemSettings] is INERT: Launch.log boot order shows the RHI
//  initialised at 0001.75s but the Mods folder not opened until 0009.79s, and an active
//  mod (2031929512) setting MotionBlur=True is demonstrably ignored (effective dump reads
//  MotionBlur=false). So boot-time config cannot sharpen anything.
//
//  BUT the settings are not frozen after boot -- only the RHI is. Launch.log proves the
//  game itself rewrites them live at 0622s ("System Settings changed using
//  SetFriendlyGraphicsSettings"). UE3's FSystemSettings::Exec is intact in the shipping
//  XCom2.exe; verified by string-scanning the binary:
//
//    command word ..... 'SCALE'   (proven by the shipped default bind strings
//                                  'setbind XboxTypeS_RightShoulder scale incr' /
//                                  '... LeftShoulder scale decr')
//    verbs ............ SET, TOGGLE, INCR, DECR, ADJUST, BasedOn
//    responses ........ 'Float %s set to %f', 'Int %s set to %u',
//                       'Switch %s set to %u', 'Switch %s toggled, new value %u',
//                       'Unrecognized system setting',
//                       'System settings changed by exec command:'
//    live feedback .... 'ScreenPercentage incremented to %f' / 'decremented to %f'
//
//  So: `scale set ScreenPercentage 150` works at runtime, from the console or from a mod
//  via ConsoleCommand(). That is the whole sharpening solution -- no file edits, no boot,
//  instantly revertible, and it cannot be stomped by the Options menu because we re-apply.
//
//  Any name in the engine's settings table is settable; the sharpening-relevant ones are
//  ScreenPercentage, UpscaleScreenPercentage, TextureLODBias, MaxAnisotropy, FXAAQuality,
//  MaxShadowResolution, ShadowTexelsPerPixel, ShadowFilterRadius, bUseMaxQualityMode.
//  A bad name is harmless -- the engine answers 'Unrecognized system setting'.
//---------------------------------------------------------------------------------------

static function PlayerController GetPCSafe()
{
    local WorldInfo WI;

    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return none;

    return WI.GetALocalPlayerController();
}

/** Run a list of `scale set ...` commands. Returns how many were issued. */
static function int RunSettingCommands(array<string> Commands)
{
    local PlayerController PC;
    local string Cmd;
    local int n;

    PC = GetPCSafe();
    if (PC == none)
    {
        `log("[ZZ_Sharp] No PlayerController -- cannot issue scale commands yet.",, 'ZZ_Look');
        return 0;
    }

    foreach Commands(Cmd)
    {
        if (Cmd == "")
            continue;

        PC.ConsoleCommand(Cmd);
        `log("[ZZ_Sharp]   " $ Cmd,, 'ZZ_Look');
        n++;
    }
    return n;
}

static function int ApplySharpen()
{
    local int n;

    n = RunSettingCommands(default.SharpenCommands);
    if (n > 0)
        default.bSharpenActive = true;

    `log("[ZZ_Sharp] Applied preset '" $ default.SharpenPresetName $ "' ("
        $ n $ " setting command(s)).",, 'ZZ_Look');
    return n;
}

static function int ResetSharpen()
{
    local int n;

    n = RunSettingCommands(default.SharpenResetCommands);
    default.bSharpenActive = false;

    `log("[ZZ_Sharp] Reset via " $ n $ " command(s).",, 'ZZ_Look');
    return n;
}

//---------------------------------------------------------------------------------------
//  AUTOMATIC SELECTION
//
//  A look is chosen from the mission's ACTUAL lighting rig. XComEnvLightingManager
//  publishes the rig it settled on in `currentMapName` (XComEnvLightingManager.uc:44),
//  which is set during map generation -- i.e. after ZZ's own OverrideLightingMap night
//  bias has already had its say. So the look automatically follows the weather/time of
//  day you actually got, rather than second-guessing it.
//
//  Each look lists the rigs it was authored for in PairedRigs (see XComZZLooks.ini).
//  Several looks can claim the same rig; one is picked at random among them, so repeat
//  visits to the same kind of map still vary.
//---------------------------------------------------------------------------------------

/** The lighting rig this mission actually loaded, or "" if unavailable. */
/** 11-17: the loaded plot map name ('' outside tactical), for plot-scoped RigLookOverrides. */
static function string CurrentPlotMapForLook()
{
    local XComGameState_BattleData BD;
    BD = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
    return BD != none ? BD.MapData.PlotMapName : "";
}

static function string GetCurrentLightingMap()
{
    local XComEnvLightingManager Mgr;

    // Longhand of the `ENVLIGHTINGMGR macro (Core/Globals.uci:249).
    Mgr = XComEnvLightingManager(class'Engine'.static.GetEngine().GetEnvLightingManager());
    if (Mgr == none)
        return "";

    return Mgr.currentMapName;
}

/** Indices of every look whose PairedRigs contains Rig. */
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

/**
 * Pick and apply a look for the mission that is starting. Safe to call unconditionally --
 * it no-ops when bAutoLook is false or nothing matches and no fallback is configured.
 */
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
            `log("[ZZ_Look] AUTO: rig '" $ Rig $ "' has an override; using '" $ default.RigLookOverrides[Pick].Look $ "'.",, 'ZZ_Look');
            return ApplyLook(default.RigLookOverrides[Pick].Look, -1.0);
        }
    }
    Candidates = FindLooksForRig(Rig);

    if (Candidates.Length > 0)
    {
        Pick = Candidates[Rand(Candidates.Length)];
        `log("[ZZ_Look] AUTO: rig '" $ Rig $ "' matched " $ Candidates.Length
            $ " look(s); chose '" $ default.Looks[Pick].LookName $ "'.",, 'ZZ_Look');
        return ApplyLook(default.Looks[Pick].LookName, -1.0);
    }

    if (default.DefaultLook != "")
    {
        `log("[ZZ_Look] AUTO: rig '" $ Rig $ "' matched no look; using DefaultLook '"
            $ default.DefaultLook $ "'.",, 'ZZ_Look');
        return ApplyLook(default.DefaultLook, -1.0);
    }

    if (default.bAutoLookAnyIfNoMatch && default.Looks.Length > 0)
    {
        Pick = Rand(default.Looks.Length);
        `log("[ZZ_Look] AUTO: rig '" $ Rig $ "' matched no look; random fallback '"
            $ default.Looks[Pick].LookName $ "'.",, 'ZZ_Look');
        return ApplyLook(default.Looks[Pick].LookName, -1.0);
    }

    `log("[ZZ_Look] AUTO: rig '" $ Rig $ "' matched no look and no fallback set -- "
        $ "leaving the map's own lighting alone.",, 'ZZ_Look');
    return false;
}

/**
 * Called at mission start AND from the tactical-HUD screen listener.
 *
 * The screen-listener path is what covers SAVE/LOAD: a PostProcessSettings override is a
 * runtime-only thing on LocalPlayer and does NOT survive loading a save, so without this
 * the grade would silently vanish on every reload. Re-applying is idempotent.
 */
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

/**
 * 11-29: switch the streamed rig's height fog itself. The post-process ShowFog flag did not clear a dense rig
 * (EnvLighting_Celebration, density 0.30). Typed looks only. The actor's own bEnabled copy is never written, so it
 * still says what the rig wanted: bShow puts exactly that back.
 */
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
    `log("[ZZ_Look] Rig height fog on =" @ bShow @ "for" @ n @ "actors",, 'ZZ_Look');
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
    local XComGameState_BattleData BattleData;
    if (default.bManualMissionLook)
    {
        BattleData = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
        if (BattleData != none && BattleData.m_iMissionID == default.ManualLookMissionID)
        {
            if (default.bActive && default.ActiveName != "")
            {
                ReapplyActive(0.0);
                SetRigFog(!default.ActiveDef.bSetFog || default.ActiveDef.bShowFog);
            }
            return;
        }
        EndOfMission();
    }

    if (default.bAutoSharpen && !default.bSharpenActive)
        ApplySharpen();


    if (default.bActive && default.ActiveName != "")
    {
        // Had a look before a load -- put it straight back, no blend.
        ApplyLook(default.ActiveName, 0.0);
        return;
    }

    AutoApplyForMission();
}

/** Drop the grade and mark us inactive. Called when a mission ends. */
static function EndOfMission()
{
    default.bManualMissionLook = false;
    default.ManualLookMissionID = 0;
    if (default.bActive)
        ClearLook(0.0);

    default.bActive    = false;
    default.ActiveName = "";

    // Lighting rigs stream fresh per mission, so the fog actor and sun we touched are
    // about to be destroyed. Just forget them rather than writing to dying objects.
    default.bAtmoSaved     = false;
    default.bFOWSaved      = false;
    default.bActivePPValid = false;
}

//---------------------------------------------------------------------------------------
//  ATMOSPHERE -- light shafts, fog and fog-of-war tint
//
//  None of these are in PostProcessSettings, so they are NOT covered by
//  OverridePostProcessSettings. Each is a live object in the streamed lighting rig that a
//  mod can reach and mutate:
//
//    light shafts  WorldInfo.m_kDominantDirectionalLight.LightComponent  (WorldInfo.uc:176)
//                  then LightComponent.UpdateLightShaftParameters()      (LightComponent.uc:345)
//                  precedent: XComWeatherControl.uc:441 does exactly this for lightning
//    fog           AllActors(class'ExponentialHeightFog'), then
//                  Component.ForceUpdate(false)                          (ActorComponent.uc:37)
//                  -- plain field writes do NOT reach the render thread on their own,
//                     because only SetEnabled() is native on that component
//    FOW tint      WorldInfo.bOverrideXComFOWColor / XComFogOfWarColor /
//                  bOverrideXComHaveSeenTint / HaveSeenTintColor          (WorldInfo.uc:202-206)
//                  the shipping rigs already use these (Day sets FOW to (55,40,30))
//---------------------------------------------------------------------------------------

static function Color VecToColor(vector V)
{
    return MakeColor(byte(FClamp(V.X, 0, 255)),
                     byte(FClamp(V.Y, 0, 255)),
                     byte(FClamp(V.Z, 0, 255)), 255);
}

static function ApplyAtmosphere(ZZLookDef Def)
{
    local WorldInfo WI;
    local LightComponent LC;

    WI = class'WorldInfo'.static.GetWorldInfo();
    if (WI == none)
        return;

    // --- light shafts ----------------------------------------------------------------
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
            // Clamped against what Firaxis actually ships (BloomScale 1.0,
            // OcclusionMaskDarkness 0.9 in EnvLighting_DuskSky). Authored values are
            // deliberately stronger than stock, but not unboundedly so -- unclamped
            // extrapolation is what produced the full-screen static on 2026-08-01.
            LC.BloomScale            = FClamp(Def.ShaftBloomScale, 0.0, 2.5);
            LC.BloomTint             = VecToColor(Def.ShaftBloomTint);
            LC.OcclusionMaskDarkness = FClamp(Def.ShaftOcclusionDarkness, 0.5, 1.0);
        }
        LC.UpdateLightShaftParameters();

        // Detail line, gated. bVerboseLog was declared at :129 and set true in the ini but
        // read by nothing until now -- dead config. This is the first of its real uses.
        if (default.bVerboseLog)
            `log("[ZZ_Look] Light shafts " $ (Def.bLightShafts ? "ON" : "off")
                $ " (bloom " $ Def.ShaftBloomScale $ ", occlusion " $ Def.ShaftOcclusionDarkness $ ")",, 'ZZ_Look');
    }

    // Fog visibility is handled in BuildSettings() via PostProcessSettings.bShowFog --
    // it rides the same override and therefore reverts automatically on ClearLook().
    // See the ZZLookDef comment for why density/colour are not reachable.


    // --- fog of war tint -------------------------------------------------------------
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

    // --- free-text passthrough -------------------------------------------------------
    if (Def.AtmosphereCommands.Length > 0)
        RunSettingCommands(Def.AtmosphereCommands);
}

/** Put the map's own atmosphere back. Called by ClearLook / `ZZLook off`. */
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
