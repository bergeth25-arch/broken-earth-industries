class BEIDownpourDressing_UISL extends UIScreenListener;
event OnInit(UIScreen Screen)
{
    if (!class'BEIDownpourDressing'.default.bAlwaysKept)
        class'BEIDownpourDressing'.static.KeepAlways();
    if (UITacticalHUD(Screen) == none)
        return;
    class'BEIDownpourDressing'.static.Apply();
}
defaultproperties
{
    ScreenClass = none
}
