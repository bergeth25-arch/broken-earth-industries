class X2DownloadableContentInfo_BEIDownpour extends X2DownloadableContentInfo config(Game);
struct BEIDownpourLane
{
	var float Along;
	var float FromLOP;
};
struct BEIDownpourPlotLane
{
	var string Plot;
	var float Along;
	var float FromLOP;
};
struct BEIDownpourRule
{
	var string Plot;
	var float  LaneScale;
	var float  MaxLateral;
	var float  MinAlong;
	var float  MaxAlong;
	var float  MinSquadGap;
	var float  ZoneWidth;
	var bool bShiftAuthoredZones;
	var float AuthoredAlongShift, AuthoredFromShift;
	var bool bOverrideCommanderZone;
	var float CommanderAlong, CommanderFrom;
	var int LaneOffset;
	var float  ZoneDepth;
	var float  SquadDistance;
	var string GuardMatch;
	var float  GuardAlong, GuardFrom;
	structdefaultproperties
	{
		LaneScale = 1.0
	}
};
var config bool bEnabled;
var config array<BEIDownpourRule> Rules;
var config array<BEIDownpourLane> Lanes;
var config array<name> SkipEncounters;
var config array<BEIDownpourPlotLane> PlotLanes;
var config bool  bScaleToSchedule;
var config float ScheduleShrinkRatio;
static function float ScheduleSquadDistance(XComGameState_MissionSite MissionSite, BEIDownpourRule Rule)
{
	local MissionSchedule Schedule;
	local float Real, Ratio;
	if (!default.bScaleToSchedule || Rule.SquadDistance <= 0 || MissionSite == none
		|| MissionSite.SelectedMissionData.SelectedMissionScheduleName == '')
	{
		return 0;
	}
	`TACTICALMISSIONMGR.GetMissionSchedule(MissionSite.SelectedMissionData.SelectedMissionScheduleName, Schedule);
	Real = float(Schedule.IdealXComSpawnDistance > 0 ? Schedule.IdealXComSpawnDistance : Schedule.MinXComSpawnDistance);
	Ratio = default.ScheduleShrinkRatio > 0 ? default.ScheduleShrinkRatio : 0.85;
	if (Real <= 0 || Real >= Rule.SquadDistance * Ratio)
	{
		return 0;
	}
	return Real;
}
static function float RemapAlong(float Along, float Real, BEIDownpourRule Rule)
{
	local float OldMax, NewMax;
	if (Real <= 0 || Along <= Rule.MinAlong)
	{
		return Along;
	}
	OldMax = Rule.SquadDistance - Rule.MinSquadGap;
	if (Rule.MaxAlong > Rule.MinAlong)
	{
		OldMax = FMin(OldMax, Rule.MaxAlong);
	}
	NewMax = Real - Rule.MinSquadGap;
	if (OldMax <= Rule.MinAlong + 1 || NewMax <= Rule.MinAlong + 1)
	{
		return Along;
	}
	return Rule.MinAlong + (FMin(Along, OldMax) - Rule.MinAlong) * (NewMax - Rule.MinAlong) / (OldMax - Rule.MinAlong);
}
static function PostEncounterCreation(out name EncounterName, out PodSpawnInfo Encounter, int ForceLevel, int AlertLevel, optional XComGameState_BaseObject SourceObject)
{
	local XComGameState_MissionSite MissionSite;
	local BEIDownpourRule Rule;
	local string PlotName;
	local int i, RuleIdx, Lane, Slot, Taken;
	local float OldAlong, OldFrom, NewAlong, NewFrom, MaxAlong, Real, RawAlong;
	if (!default.bEnabled || default.Rules.Length == 0 || default.Lanes.Length == 0)
	{
		return;
	}
	MissionSite = XComGameState_MissionSite(SourceObject);
	if (MissionSite == none)
	{
		return;
	}
	PlotName = Locs(MissionSite.GeneratedMission.Plot.MapName);
	if (PlotName == "")
	{
		return;
	}
	RuleIdx = INDEX_NONE;
	for (i = 0; i < default.Rules.Length; ++i)
	{
		if (Locs(default.Rules[i].Plot) == PlotName)
		{
			RuleIdx = i;
			break;
		}
	}
	if (RuleIdx == INDEX_NONE)
	{
		return;
	}
	if (Encounter.EncounterZoneVolumeTag != '' || Encounter.SpawnLocationActorTag != '')
	{
		return;
	}
	if (default.SkipEncounters.Find(EncounterName) != INDEX_NONE)
	{
		return;
	}
	Rule = default.Rules[RuleIdx];
	OldAlong = Encounter.EncounterZoneOffsetAlongLOP;
	OldFrom = Encounter.EncounterZoneOffsetFromLOP;
	if (IsGuardEncounter(EncounterName, Rule) && IsOrdinaryTeam(EncounterName, Encounter.Team))
	{
		ApplyZone(Encounter, Rule.GuardAlong, Rule.GuardFrom, Rule);
		`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName $ " GUARD"
			$ " along " $ OldAlong $ "->" $ Rule.GuardAlong $ " from " $ OldFrom $ "->" $ Rule.GuardFrom
			$ " width=" $ Encounter.EncounterZoneWidth $ " depth=" $ Encounter.EncounterZoneDepth,, 'BEIDownpourEncounters');
		return;
	}
	if (CountPlotLanes(PlotName) > 0)
	{
		if (!IsOrdinaryTeam(EncounterName, Encounter.Team))
		{
			`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName
				$ " left as authored (not an ADVENT/alien pod; along " $ OldAlong $ " from " $ OldFrom $ ")",, 'BEIDownpourEncounters');
			return;
		}
		if (InStr(string(EncounterName), "FieldCommander") != INDEX_NONE)
		{
			if (Rule.bOverrideCommanderZone)
			{
				Encounter.EncounterZoneOffsetAlongLOP = Rule.CommanderAlong;
				Encounter.EncounterZoneOffsetFromLOP = Rule.CommanderFrom;
			}
			`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName $ " COMMANDER"
				$ " along " $ OldAlong $ "->" $ Encounter.EncounterZoneOffsetAlongLOP $ " from " $ OldFrom $ "->" $ Encounter.EncounterZoneOffsetFromLOP
				$ " width=" $ Encounter.EncounterZoneWidth $ " depth=" $ Encounter.EncounterZoneDepth,, 'BEIDownpourEncounters');
			return;
		}
		Taken = 0;
		for (i = 0; i < MissionSite.SelectedMissionData.SelectedEncounters.Length; ++i)
		{
			if (TakesPlotLane(MissionSite.SelectedMissionData.SelectedEncounters[i].SelectedEncounterName,
				MissionSite.SelectedMissionData.SelectedEncounters[i].EncounterSpawnInfo.Team,
				MissionSite.SelectedMissionData.SelectedEncounters[i].EncounterSpawnInfo.EncounterZoneVolumeTag,
				MissionSite.SelectedMissionData.SelectedEncounters[i].EncounterSpawnInfo.SpawnLocationActorTag, Rule))
			{
				++Taken;
			}
		}
		GetPlotLane(PlotName, Taken, NewAlong, NewFrom);
		Real = ScheduleSquadDistance(MissionSite, Rule);
		if (Real > 0)
		{
			RawAlong = NewAlong;
			NewAlong = RemapAlong(NewAlong, Real, Rule);
			`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName $ " v5 schedule "
				$ MissionSite.SelectedMissionData.SelectedMissionScheduleName $ " squad " $ int(Real) $ " (rule " $ int(Rule.SquadDistance)
				$ "): lane along " $ RawAlong $ " -> " $ NewAlong,, 'BEIDownpourEncounters');
		}
		MaxAlong = MaxAlongFor(MissionSite, Rule);
		if (MaxAlong > Rule.MinAlong)
		{
			NewAlong = FClamp(NewAlong, Rule.MinAlong, MaxAlong);
		}
		if (Rule.MaxLateral > 0)
		{
			NewFrom = FClamp(NewFrom, -Rule.MaxLateral, Rule.MaxLateral);
		}
		ApplyZone(Encounter, NewAlong, NewFrom, Rule);
		`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName $ " v3 lane=" $ Taken
			$ " along " $ OldAlong $ "->" $ NewAlong $ " from " $ OldFrom $ "->" $ NewFrom
			$ " width=" $ Encounter.EncounterZoneWidth $ " depth=" $ Encounter.EncounterZoneDepth,, 'BEIDownpourEncounters');
		return;
	}
	if (Abs(OldFrom) >= 0.5 && !Rule.bShiftAuthoredZones && !(Rule.bOverrideCommanderZone && InStr(string(EncounterName),"FieldCommander") != INDEX_NONE))
	{
		`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName
			$ " left as authored (along " $ OldAlong $ " from " $ OldFrom $ ")",, 'BEIDownpourEncounters');
		return;
	}
	Lane = MissionSite.SelectedMissionData.SelectedEncounters.Length;
	Slot = (Lane + Rule.LaneOffset) % default.Lanes.Length;
	NewAlong = default.Lanes[Slot].Along * Rule.LaneScale;
	NewFrom = default.Lanes[Slot].FromLOP * Rule.LaneScale;
	Real = ScheduleSquadDistance(MissionSite, Rule);
	if (Real > 0)
	{
		NewAlong = RemapAlong(NewAlong, Real, Rule);
	}
	MaxAlong = MaxAlongFor(MissionSite, Rule);
	if (MaxAlong > Rule.MinAlong)
	{
		NewAlong = FClamp(NewAlong, Rule.MinAlong, MaxAlong);
	}
	if (Rule.MaxLateral > 0)
	{
		NewFrom = FClamp(NewFrom, -Rule.MaxLateral, Rule.MaxLateral);
	}
	if (Rule.bShiftAuthoredZones && Abs(OldFrom) >= 0.5)
	{
		NewAlong=FClamp(OldAlong+Rule.AuthoredAlongShift,Rule.MinAlong,Rule.MaxAlong);
		NewFrom=OldFrom+Rule.AuthoredFromShift;
		if(Rule.MaxLateral>0)NewFrom=FClamp(NewFrom,-Rule.MaxLateral,Rule.MaxLateral);
	}
	if (Rule.bOverrideCommanderZone && InStr(string(EncounterName),"FieldCommander") != INDEX_NONE)
	{
		NewAlong=Rule.CommanderAlong;
		NewFrom=Rule.CommanderFrom;
	}
	ApplyZone(Encounter, NewAlong, NewFrom, Rule);
	`log("[BEIDownpourEncounters] plot=" $ MissionSite.GeneratedMission.Plot.MapName $ " pod=" $ EncounterName $ " lane=" $ Lane
		$ " along " $ OldAlong $ "->" $ NewAlong $ " from " $ OldFrom $ "->" $ NewFrom
		$ " width=" $ Encounter.EncounterZoneWidth $ " depth=" $ Encounter.EncounterZoneDepth,, 'BEIDownpourEncounters');
}
static function ApplyZone(out PodSpawnInfo Encounter, float NewAlong, float NewFrom, BEIDownpourRule Rule)
{
	Encounter.EncounterZoneOffsetAlongLOP = NewAlong;
	Encounter.EncounterZoneOffsetFromLOP = NewFrom;
	if (Rule.ZoneWidth > 0)
	{
		Encounter.EncounterZoneWidth = Rule.ZoneWidth;
	}
	if (Rule.ZoneDepth > 0)
	{
		Encounter.EncounterZoneDepth = Rule.ZoneDepth;
	}
}
static function float MaxAlongFor(XComGameState_MissionSite MissionSite, BEIDownpourRule Rule)
{
	local MissionSchedule Schedule;
	local float MaxAlong, SquadDist;
	MaxAlong = Rule.MaxAlong;
	if (Rule.MinSquadGap > 0)
	{
		SquadDist = Rule.SquadDistance;
		if (ScheduleSquadDistance(MissionSite, Rule) > 0)
		{
			SquadDist = ScheduleSquadDistance(MissionSite, Rule);
		}
		if (SquadDist <= 0 && MissionSite.SelectedMissionData.SelectedMissionScheduleName != '')
		{
			`TACTICALMISSIONMGR.GetMissionSchedule(MissionSite.SelectedMissionData.SelectedMissionScheduleName, Schedule);
			SquadDist = float(Schedule.MinXComSpawnDistance);
		}
		if (SquadDist > 0)
		{
			MaxAlong = FMin(MaxAlong, SquadDist - Rule.MinSquadGap);
		}
	}
	return MaxAlong;
}
static function bool IsOrdinaryTeam(name EncounterName, ETeam Team)
{
	local string S;
	if (Team == eTeam_TheLost || Team == eTeam_Neutral || Team == eTeam_Resistance || Team == eTeam_XCom)
	{
		return false;
	}
	S = Locs(string(EncounterName));
	return Left(S, 3) != "lst" && InStr(S, "thelost") == INDEX_NONE;
}
static function bool IsGuardEncounter(name EncounterName, BEIDownpourRule Rule)
{
	return Rule.GuardMatch != "" && InStr(Locs(string(EncounterName)), Locs(Rule.GuardMatch)) != INDEX_NONE;
}
static function bool TakesPlotLane(name EncounterName, ETeam Team, name VolumeTag, name ActorTag, BEIDownpourRule Rule)
{
	if (VolumeTag != '' || ActorTag != '' || default.SkipEncounters.Find(EncounterName) != INDEX_NONE)
	{
		return false;
	}
	if (IsGuardEncounter(EncounterName, Rule) || !IsOrdinaryTeam(EncounterName, Team))
	{
		return false;
	}
	return InStr(string(EncounterName), "FieldCommander") == INDEX_NONE;
}
static function int CountPlotLanes(string PlotName)
{
	local int i, n;
	for (i = 0; i < default.PlotLanes.Length; ++i)
	{
		if (Locs(default.PlotLanes[i].Plot) == PlotName)
		{
			++n;
		}
	}
	return n;
}
static function GetPlotLane(string PlotName, int Index, out float Along, out float FromLOP)
{
	local int i, k;
	k = Index % CountPlotLanes(PlotName);
	for (i = 0; i < default.PlotLanes.Length; ++i)
	{
		if (Locs(default.PlotLanes[i].Plot) == PlotName)
		{
			if (k == 0)
			{
				Along = default.PlotLanes[i].Along;
				FromLOP = default.PlotLanes[i].FromLOP;
				return;
			}
			--k;
		}
	}
}
static function PostReinforcementCreation(out name EncounterName, out PodSpawnInfo Encounter, int ForceLevel, int AlertLevel, optional XComGameState_BaseObject SourceObject, optional XComGameState_BaseObject ReinforcementState)
{
}
defaultproperties
{
	bScaleToSchedule=true
	ScheduleShrinkRatio=0.85
}
static function bool BEIIsSupportedMission(MissionDefinition Mission)
{
    return Mission.sType == "NeutralizeFieldCommander"
        && Mission.MissionFamily == "NeutralizeFieldCommander"
        && Mission.RequiredParcelObjectiveTags.Find("NeutralizeCommander") != INDEX_NONE
        && Mission.MapNames.Find("Obj_NeutralizeFieldCommander") != INDEX_NONE;
}
static function BEIGuardMissionDefinitions(out array<MissionDefinition> Missions)
{
    local int i;
    for (i = 0; i < Missions.Length; ++i)
    {
        if (!BEIIsSupportedMission(Missions[i])
            && Missions[i].ExcludedPlotObjectiveTags.Find("BEIDownpour_FieldCommander") == INDEX_NONE)
        {
            Missions[i].ExcludedPlotObjectiveTags.AddItem("BEIDownpour_FieldCommander");
        }
    }
}
static function BEIApplyMissionEligibility()
{
    local XComTacticalMissionManager MissionManager;
    MissionManager = `TACTICALMISSIONMGR;
    if (MissionManager != none)
    {
        BEIGuardMissionDefinitions(MissionManager.arrMissions);
    }
}
static event OnPostTemplatesCreated()
{
    BEIApplyMissionEligibility();
}
static event OnLoadedSavedGameToStrategy()
{
    BEIApplyMissionEligibility();
}
static event InstallNewCampaign(XComGameState StartState)
{
    BEIApplyMissionEligibility();
}
