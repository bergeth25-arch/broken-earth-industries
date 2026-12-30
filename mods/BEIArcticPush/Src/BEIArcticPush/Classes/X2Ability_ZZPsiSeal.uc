class X2Ability_ZZPsiSeal extends X2Ability config(ZZPsiSeal);

var config float ARCTIC_RADIUS_METERS;
var config int ARCTIC_COOLDOWN;
var string FrostKingBreath;             // the Viper King's Frostbite breath (stock Alien Hunters sound event)
var config string ARCTIC_ICON;          // "" = the ice blue copy of the Warden Push glyph (Content/AF_ZZFrostIcons.upk)
var config string ARCTIC_ICON_COLOR;    // "" = 7FD8FF (ice blue), the tactical ability bar tint
var config string ARCTIC_CAST_SOUND;    // "" = the Viper King's frost breath; "none" = no added sound; else Package.AkEvent
var config string ARCTIC_CAST_SOUND_2;  // "" or "none" = nothing; a second sound event layered on the first

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Templates;

	Templates.AddItem(ArcticPush());

	return Templates;
}

// Shared Warden's Tide shell: cost, cooldown, self target, radius, enemy filter, cast anim.
static function X2AbilityTemplate PushShell(name TemplateName, string Icon, float RadiusMeters, int CooldownTurns)
{
	local X2AbilityTemplate				Template;
	local X2AbilityCost_ActionPoints	ActionPointCost;
	local X2AbilityCooldown				Cooldown;
	local X2AbilityMultiTarget_Radius	MultiTarget;
	local X2Condition_UnitProperty		UnitPropertyCondition;

	`CREATE_X2ABILITY_TEMPLATE(Template, TemplateName);
	Template.IconImage = Icon;
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_AlwaysShow;
	Template.AbilitySourceName = 'eAbilitySource_Psionic';
	Template.Hostility = eHostility_Offensive;
	Template.ShotHUDPriority = class'UIUtilities_Tactical'.const.CLASS_MAJOR_PRIORITY;
	Template.bFriendlyFireWarning = false;

	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = 1;
	ActionPointCost.bConsumeAllPoints = false;
	ActionPointCost.AllowedTypes.AddItem('Standard');
	ActionPointCost.AllowedTypes.AddItem('Momentum');
	Template.AbilityCosts.AddItem(ActionPointCost);

	Cooldown = new class'X2AbilityCooldown';
	Cooldown.iNumTurns = CooldownTurns;
	Template.AbilityCooldown = Cooldown;

	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	Template.AddShooterEffectExclusions();

	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);

	MultiTarget = new class'X2AbilityMultiTarget_Radius';
	MultiTarget.fTargetRadius = RadiusMeters;
	MultiTarget.bIgnoreBlockingCover = true;
	MultiTarget.bExcludeSelfAsTargetIfWithinRadius = true;
	Template.AbilityMultiTargetStyle = MultiTarget;

	UnitPropertyCondition = new class'X2Condition_UnitProperty';
	UnitPropertyCondition.ExcludeDead = true;
	UnitPropertyCondition.ExcludeFriendlyToSource = true;
	UnitPropertyCondition.ExcludeHostileToSource = false;
	UnitPropertyCondition.ExcludeCivilian = true;
	UnitPropertyCondition.FailOnNonUnits = true;
	Template.AbilityMultiTargetConditions.AddItem(UnitPropertyCondition);

	Template.ActivationSpeech = 'NullLance';
	Template.CustomFireAnim = 'HL_WardenPush';
	Template.bShowActivation = true;
	Template.CinescriptCameraType = "AdvShieldBearer_EnergyShieldArmor";

	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;

	Template.SuperConcealmentLoss = class'X2AbilityTemplateManager'.default.SuperConcealmentStandardShotLoss;
	Template.ChosenActivationIncreasePerUse = class'X2AbilityTemplateManager'.default.StandardShotChosenActivationIncreasePerUse;
	Template.LostSpawnIncreasePerUse = class'X2AbilityTemplateManager'.default.StandardShotLostSpawnIncreasePerUse;
	Template.bFrameEvenWhenUnitIsHidden = true;
	Template.AbilityConfirmSound = "TacticalUI_ActivateAbility";

	return Template;
}

static function X2AbilityTemplate ArcticPush()
{
	local X2AbilityTemplate			Template;
	local X2Effect_ZZArcticFreeze	FreezeEffect;

	Template = PushShell('ZZ_ArcticPush', "img:///UILibrary_DLC2Images.UIPerk_freezingbreath",
		default.ARCTIC_RADIUS_METERS, default.ARCTIC_COOLDOWN);
	// Player 12-12: "change the icon to a blue warden push". Warden Push's glyph (UIPerk_chosenreckoning) with its
	// fill swapped to ice blue, the Frost Storm method; AbilityIconColor makes the tactical ability bar match.
	Template.IconImage = (default.ARCTIC_ICON != "") ? default.ARCTIC_ICON : "img:///AF_ZZFrostIcons.UIPerk_arcticpush";
	Template.AbilityIconColor = (default.ARCTIC_ICON_COLOR != "") ? default.ARCTIC_ICON_COLOR : "7FD8FF";

	// Stock Frost Bomb freeze (ice shell, no actions, immobile, defence down, clears stun/fire/poison),
	// held for ARCTIC_FREEZE_TURNS instead of 1-2.
	FreezeEffect = class'X2Effect_ZZArcticFreeze'.static.CreateArcticFreeze();
	Template.AddMultiTargetEffect(FreezeEffect);
	Template.AddMultiTargetEffect(class'X2Effect_DLC_Day60Freeze'.static.CreateFreezeRemoveEffects());

	Template.BuildVisualizationFn = ArcticPush_Visualization;

	return Template;
}

// The stock push visualization, then the Viper King's frost breath sound when the push lands.
static function ArcticPush_Visualization(XComGameState VisualizeGameState)
{
	local XComGameStateContext_Ability   Context;
	local XComGameStateVisualizationMgr  VisMgr;
	local XComGameStateHistory           History;
	local VisualizationActionMetadata    Meta;
	local X2Action                       Parent;
	local string                         First, Second;
	local int                            SourceID;

	TypicalAbility_BuildVisualization(VisualizeGameState);
	EnsurePawnPerk(XComGameStateContext_Ability(VisualizeGameState.GetContext()));

	First = (default.ARCTIC_CAST_SOUND != "") ? default.ARCTIC_CAST_SOUND : default.FrostKingBreath;
	Second = default.ARCTIC_CAST_SOUND_2;
	if (First ~= "none")
		First = "";
	if (Second ~= "none")
		Second = "";
	if (First == "" && Second == "")
		return;

	Context = XComGameStateContext_Ability(VisualizeGameState.GetContext());
	VisMgr = `XCOMVISUALIZATIONMGR;
	History = `XCOMHISTORY;
	if (Context == none || VisMgr.BuildVisTree == none)
		return;

	Parent = VisMgr.GetNodeOfType(VisMgr.BuildVisTree, class'X2Action_Fire');
	if (Parent == none)
		Parent = VisMgr.BuildVisTree;

	SourceID = Context.InputContext.SourceObject.ObjectID;
	Meta.StateObject_OldState = History.GetGameStateForObjectID(SourceID, eReturnType_Reference, VisualizeGameState.HistoryIndex - 1);
	Meta.StateObject_NewState = VisualizeGameState.GetGameStateForObjectID(SourceID);
	if (Meta.StateObject_NewState == none)
		Meta.StateObject_NewState = Meta.StateObject_OldState;
	Meta.VisualizeActor = History.GetVisualizer(SourceID);

	AddCastSound(Meta, Context, Parent, First);
	AddCastSound(Meta, Context, Parent, Second);
	`log("[ZZ_ArcticPush] CAST SOUND queued" @ First @ Second @ "targets=" $ Context.InputContext.MultiTargets.Length,, 'ZZ_PsiDestroyer');
}

static function AddCastSound(out VisualizationActionMetadata Meta, XComGameStateContext Context, X2Action Parent, string EventPath)
{
	local X2Action_ZZPlayAkEvent Snd;

	if (EventPath == "")
		return;
	Snd = X2Action_ZZPlayAkEvent(class'X2Action_ZZPlayAkEvent'.static.AddToVisualizationTree(Meta, Context, false, Parent));
	Snd.AddInputEvent('Visualizer_AbilityHit');     // the moment the push lands, like Frost Bolt's burst
	Snd.EventPath = EventPath;
	Snd.Preload();      // load the event (and its sound bank) now, seconds before the push lands
}

//---------------------------------------------------------------------------------------
//  Ice shell (12-12 evening). The ice on a frozen unit is perk content keyed by the NAME of the cast ability
//  (Content/ZZ_Perk_Frozen.upk). The game only loads a mod's perk objects for names listed under
//  [XComGame.CHHelpers] AbilityTemplatePerksToLoad (this mod's XComGame.ini) - the first install lacked those lines,
//  so the package was never read and the freeze had no ice. These three functions are the backstop and the proof:
//    LoadedPerkCount  how many perk objects for a name are in the content manager
//    EnsureFrostPerk  load them now if the Highlander list did not (called when a unit with the ability is set up)
//    EnsurePawnPerk   at cast: give the caster's pawn the perk if it has none, and log what it holds
//---------------------------------------------------------------------------------------
static function int LoadedPerkCount(name AbilityName)
{
	local XComContentManager Content;
	local XComPerkContent    Perk;
	local int                n;

	Content = `CONTENT;
	if (Content == none)
		return 0;
	foreach Content.PerkContent(Perk)
	{
		if (Perk != none && Perk.AssociatedAbility == AbilityName)
			n++;
	}
	return n;
}

static function EnsureFrostPerk(name AbilityName)
{
	local int Before, After;

	Before = LoadedPerkCount(AbilityName);
	if (Before == 0)
		`CONTENT.CachePerkContent(AbilityName);
	After = LoadedPerkCount(AbilityName);
	`log("[ZZ_Frost] PERK CACHE" @ AbilityName @ "loaded=" $ After @ ((Before > 0) ? "from=HighlanderList" : "from=BackstopLoad"),, 'ZZ_PsiDestroyer');
}

static function EnsurePawnPerk(XComGameStateContext_Ability Context)
{
	local XGUnit                  Caster;
	local XComUnitPawn            Pawn;
	local array<XComPerkContent>  Perks;
	local name                    AbilityName;
	local string                  Fx;
	local bool                    bAddedNow;

	if (Context == none)
		return;
	AbilityName = Context.InputContext.AbilityTemplateName;
	Caster = XGUnit(`XCOMHISTORY.GetVisualizer(Context.InputContext.SourceObject.ObjectID));
	if (Caster != none)
		Pawn = Caster.GetPawn();
	if (Pawn == none)
	{
		`log("[ZZ_Frost] PERK ON CASTER" @ AbilityName @ "NO PAWN",, 'ZZ_PsiDestroyer');
		return;
	}
	class'XComPerkContent'.static.GetAssociatedPerkDefinitions(Perks, Pawn, AbilityName);
	if (Perks.Length == 0)
	{
		EnsureFrostPerk(AbilityName);
		Pawn.AppendAbilityPerks(AbilityName);
		class'XComPerkContent'.static.GetAssociatedPerkDefinitions(Perks, Pawn, AbilityName);
		bAddedNow = true;
	}
	Fx = "none";
	if (Perks.Length > 0 && Perks[0].TargetDurationFX.Length > 0 && Perks[0].TargetDurationFX[0].FXTemplate != none)
		Fx = string(Perks[0].TargetDurationFX[0].FXTemplate.Name);
	`log("[ZZ_Frost] PERK ON CASTER" @ AbilityName @ "defs=" $ Perks.Length @ "iceFX=" $ Fx @ "addedAtCast=" $ bAddedNow
		@ "targets=" $ Context.InputContext.MultiTargets.Length,, 'ZZ_PsiDestroyer');
}

defaultproperties
{
	FrostKingBreath="DLC_60_SoundViperKing.ViperKing_Ice_Spit"
}
