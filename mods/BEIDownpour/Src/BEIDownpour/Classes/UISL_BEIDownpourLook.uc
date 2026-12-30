class UISL_BEIDownpourLook extends UIScreenListener config(BEIDownpourLooks);
const WATCHDOG_RATE = 0.03;
var config string WatchdogPath;
static function EnsureWatchdog()
{
    local XGBattle Battle;
    local UISL_BEIDownpourLook Watchdog;
    Battle = `BATTLE;
    if (Battle == none)
        return;
    Watchdog = UISL_BEIDownpourLook(FindObject(default.WatchdogPath, class'UISL_BEIDownpourLook'));
    if (Watchdog == none)
    {
        Watchdog = new class'UISL_BEIDownpourLook';
        default.WatchdogPath = PathName(Watchdog);
    }
    if (!Battle.IsTimerActive('PollGrade', Watchdog))
        Battle.SetTimer(WATCHDOG_RATE, true, 'PollGrade', Watchdog);
}
static function bool IsWatchdogActive()
{
    local XGBattle Battle;
    local UISL_BEIDownpourLook Watchdog;
    Battle = `BATTLE;
    Watchdog = UISL_BEIDownpourLook(FindObject(default.WatchdogPath, class'UISL_BEIDownpourLook'));
    return Battle != none && Watchdog != none && Battle.IsTimerActive('PollGrade', Watchdog);
}
static function StopWatchdog()
{
    local XGBattle Battle;
    local UISL_BEIDownpourLook Watchdog;
    Battle = `BATTLE;
    Watchdog = UISL_BEIDownpourLook(FindObject(default.WatchdogPath, class'UISL_BEIDownpourLook'));
    if (Battle != none && Watchdog != none)
        Battle.ClearTimer('PollGrade', Watchdog);
}
event OnInit(UIScreen Screen)
{
    if (UITacticalHUD(Screen) != none)
    {
        class'BEIDownpourLook'.static.EnsureApplied();
        return;
    }
    if (UIMissionSummary(Screen) != none || UIShell(Screen) != none
        || UIFinalShell(Screen) != none || UIAvengerHUD(Screen) != none)
    {
        if (class'BEIDownpourLook'.default.bActive)
        {
            `log("[BEIDownpourLook] BACKSTOP: grade still active entering a post-tactical screen ("
                $ string(Screen.class.Name) $ ") -- OnRemoved did not fire. Clearing now.",,
                'BEIDownpourLook');
            class'BEIDownpourLook'.static.EndOfMission();
        }
    }
}
event OnRemoved(UIScreen Screen)
{
    if (UITacticalHUD(Screen) == none)
        return;
    StopWatchdog();
    class'BEIDownpourLook'.static.EndOfMission();
}
function PollGrade()
{
    class'BEIDownpourLook'.static.RestoreIfCleared();
}
defaultproperties
{
    ScreenClass = none
}
