class BEINoonBlackDressing_UISL extends UIScreenListener;
event OnInit(UIScreen Screen)
{
    if (!class'BEINoonBlackDressing'.default.bAlwaysKept)
        class'BEINoonBlackDressing'.static.KeepAlways();
    if (UITacticalHUD(Screen) == none)
        return;
    class'BEINoonBlackDressing'.static.Apply();
}
defaultproperties
{
    ScreenClass = none
}
