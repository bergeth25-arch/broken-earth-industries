//---------------------------------------------------------------------------------------
//  BEILeviathanLook_UISL
//
//  Re-applies the active look when the tactical HUD comes up.
//
//  WHY THIS EXISTS: a PostProcessSettings override lives on the LocalPlayer at runtime and
//  does NOT survive loading a save. Without this, the grade would silently disappear every
//  time you reloaded mid-mission -- the single most likely "it stopped working" bug in the
//  whole system. OnTacticalBeginPlay does not fire again on a load, so the HUD's OnInit is
//  the reliable hook.
//
//  BEILeviathanLook.EnsureApplied() is idempotent: it re-applies the remembered look if
//  there is one, otherwise it auto-picks from the mission's lighting rig.
//
//  UIScreenListeners are auto-discovered; ScreenClass=none means "every screen", so the
//  cast below is what filters.
//---------------------------------------------------------------------------------------
//  It also hosts the WATCHDOG timer. WOTC_NVG empties the single shared post-process
//  override slot after essentially every unit move (X2NVGUnit.uc:254, silent), which killed
//  the grade mid-mission. Rather than race its timer -- which is undecidable, see
//  BEILeviathanLook.RestoreIfCleared -- we poll and repair. XGBattle is the Actor that owns
//  the timer because a UIScreenListener is a plain Object; passing a non-Actor as the timer
//  object is legal and Firaxis ships it (AnalyticsManager.uc:71).
//
//  BACKSTOP CLEAR -- added 2026-08-15 after a LIVE bug: BLAIRWITCH rode straight into the
//  Avenger (desat 0.52, mid 1.42 still on the LocalPlayer override slot, confirmed via
//  ZZLookProbe + Launch.log). The primary clear is UITacticalHUD.OnRemoved, and it did not
//  fire that time -- no proof of why, and no proof it can't happen again. LocalPlayer is
//  not level-scoped, so nothing else would ever clear a grade left behind like that. Four
//  screens the tactical-to-strategy flow passes through now get a defensive clear on OnInit
//  (same four UISL_NVG.uc:57 already hooks for the identical question in a different mod --
//  proven precedent in this exact engine). EndOfMission() is idempotent, so this is free on
//  the normal path where OnRemoved already did its job.
class BEILeviathanLook_UISL extends UIScreenListener config(BEILeviathanLooks);

/** 30ms ~= 2 frames at 60fps. Fast enough that the repair is not perceptible, cheap enough
 *  to ignore -- the poll is one array-length check and returns immediately unless the slot
 *  is actually empty. */
const WATCHDOG_RATE = 0.03;

// One stable callback object, shared by HUD initialization and successful applications.
// If the HUD arrived before Battle existed, a later ApplyLook repairs registration.
var config string WatchdogPath;

static function EnsureWatchdog()
{
    local XGBattle Battle;
    local BEILeviathanLook_UISL Watchdog;
    Battle = `BATTLE;
    if (Battle == none)
        return;
    Watchdog = BEILeviathanLook_UISL(FindObject(default.WatchdogPath, class'BEILeviathanLook_UISL'));
    if (Watchdog == none)
    {
        Watchdog = new class'BEILeviathanLook_UISL';
        default.WatchdogPath = PathName(Watchdog);
    }
    if (!Battle.IsTimerActive('PollGrade', Watchdog))
        Battle.SetTimer(WATCHDOG_RATE, true, 'PollGrade', Watchdog);
}

static function bool IsWatchdogActive()
{
    local XGBattle Battle;
    local BEILeviathanLook_UISL Watchdog;
    Battle = `BATTLE;
    Watchdog = BEILeviathanLook_UISL(FindObject(default.WatchdogPath, class'BEILeviathanLook_UISL'));
    return Battle != none && Watchdog != none && Battle.IsTimerActive('PollGrade', Watchdog);
}

static function StopWatchdog()
{
    local XGBattle Battle;
    local BEILeviathanLook_UISL Watchdog;
    Battle = `BATTLE;
    Watchdog = BEILeviathanLook_UISL(FindObject(default.WatchdogPath, class'BEILeviathanLook_UISL'));
    if (Battle != none && Watchdog != none)
        Battle.ClearTimer('PollGrade', Watchdog);
}


event OnInit(UIScreen Screen)
{
    if (UITacticalHUD(Screen) != none)
    {
        class'BEILeviathanLook'.static.EnsureApplied();

        // The camera's live nudge works in deltas from a remembered position
        // (X2Camera_LookAt keeps its real pitch/yaw protected, so there is no getter). A
        // new mission puts the camera back at its config default, so that memory is now
        // stale -- clear it here or the next ZZCamAngle lands at the wrong angle. See
        // ZZ_CamManager for the full note.


        return;
    }

    // BACKSTOP -- see the class header. Any of these four means tactical is over, however
    // we got here; if ZZ still thinks a grade is active, OnRemoved missed it, so clear now
    // rather than let it ride into the Avenger.
    if (UIMissionSummary(Screen) != none || UIShell(Screen) != none
        || UIFinalShell(Screen) != none || UIAvengerHUD(Screen) != none)
    {
        if (class'BEILeviathanLook'.default.bActive)
        {
            `log("[ZZ_Look] BACKSTOP: grade still active entering a post-tactical screen ("
                $ string(Screen.class.Name) $ ") -- OnRemoved did not fire. Clearing now.",,
                'ZZ_Look');
            class'BEILeviathanLook'.static.EndOfMission();
        }
    }
}

event OnRemoved(UIScreen Screen)
{
    // Leaving tactical -- drop the grade so the Avenger and the strategy layer are
    // never left graded.
    if (UITacticalHUD(Screen) == none)
        return;

    // Stop the watchdog BEFORE clearing, so it cannot re-push the grade we are removing.
    StopWatchdog();

    class'BEILeviathanLook'.static.EndOfMission();
}

/** Watchdog tick. Almost always a no-op; see BEILeviathanLook.RestoreIfCleared(). */
function PollGrade()
{
    class'BEILeviathanLook'.static.RestoreIfCleared();
}

defaultproperties
{
    ScreenClass = none
}
