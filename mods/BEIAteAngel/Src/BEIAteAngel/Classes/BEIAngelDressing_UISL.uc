class BEIAngelDressing_UISL extends UIScreenListener;
event OnInit(UIScreen Screen)
{
    if (!class'BEIAngelDressing'.default.bAlwaysKept)
        class'BEIAngelDressing'.static.KeepAlways();
    if (UITacticalHUD(Screen) == none)
        return;
    class'BEIAngelDressing'.static.Apply();
}
defaultproperties
{
    ScreenClass = none
}
