class BEIAngelWeather extends UIScreenListener dependson(XComWeatherControl) config(BEIAngelWeather);
struct BEIAngelRainPlot
{
	var string Plot;
	var float Scale;
};
var config array<BEIAngelRainPlot> RainPlots;
event OnInit(UIScreen Screen)
{
	local XComGameState_BattleData BattleData;
	local XComWeatherControl Weather;
	local XComTacticalController Controller;
	local int i;
	if (UITacticalHUD(Screen) == none)
		return;
	BattleData = XComGameState_BattleData(class'XComGameStateHistory'.static.GetGameStateHistory().GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
	if (BattleData == none)
		return;
	for (i = 0; i < RainPlots.Length; i++)
	{
		if (RainPlots[i].Plot ~= BattleData.MapData.PlotMapName)
			break;
	}
	if (i >= RainPlots.Length)
		return;
	Controller = XComTacticalController(Screen.PC);
	if (Controller == none)
		return;
	Weather = Controller.WeatherControl();
	if (Weather == none)
	{
		return;
	}
	Weather.SetStormIntensity(LightRain, 0, 0, 0);
	if (RainPlots[i].Scale > 0)
		Weather.SetRainScale(RainPlots[i].Scale);
	Weather.UpdateStaticRainDepth();
}
defaultproperties
{
	ScreenClass = none;
}
