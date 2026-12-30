class BEILeviathanDressing_UISL extends UIScreenListener;
event OnInit(UIScreen Screen)
{
    if (!class'BEILeviathanDressing'.default.bAlwaysKept)
        class'BEILeviathanDressing'.static.KeepAlways();
    if (UITacticalHUD(Screen) == none)
        return;
    class'BEILeviathanDressing'.static.Apply();
}
defaultproperties
{
    ScreenClass = none
}
