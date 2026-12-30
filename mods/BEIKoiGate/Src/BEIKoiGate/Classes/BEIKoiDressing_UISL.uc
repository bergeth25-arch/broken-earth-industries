class BEIKoiDressing_UISL extends UIScreenListener;
event OnInit(UIScreen Screen)
{
    if (!class'BEIKoiDressing'.default.bAlwaysKept)
        class'BEIKoiDressing'.static.KeepAlways();
    if (UITacticalHUD(Screen) == none)
        return;
    class'BEIKoiDressing'.static.Apply();
}
defaultproperties
{
    ScreenClass = none
}
