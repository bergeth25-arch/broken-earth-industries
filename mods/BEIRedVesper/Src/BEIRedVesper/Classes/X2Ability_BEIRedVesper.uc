class X2Ability_BEIRedVesper extends X2Ability;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> A;
    A.AddItem(Shot('CC_Vespers',2,3,"suppression"));
    return A;
}

static function X2AbilityTemplate Shot(name ID,int Rounds,int Delay,string Icon)
{
 local X2AbilityTemplate T;
 local X2AbilityCost_Ammo A;
 local X2AbilityCooldown D;
 T=BaseShot(ID);
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_" $ Icon;
 T.PostActivationEvents.Length=0;
 T.AlternateFriendlyNameFn=none;
 T.bDontDisplayInAbilitySummary=false;
 T.bDisplayInUITooltip=true;
 T.bDisplayInUITacticalText=true;
 T.AbilitySourceName='eAbilitySource_Item';
 T.ShotHUDPriority=class'UIUtilities_Tactical'.const.CLASS_SQUADDIE_PRIORITY;
 D=new class'X2AbilityCooldown';
 D.iNumTurns=Delay;
 T.AbilityCooldown=D;
 A=new class'X2AbilityCost_Ammo';
 A.iAmmo=Rounds;
 A.bConsumeAllAmmo=false;
 T.AbilityCosts.AddItem(A);
 T.AddTargetEffect(new class'X2Effect_DisableWeapon');
 return T;
}

static function X2AbilityTemplate BaseShot(name ID)
{
 local X2AbilityTemplate T;
 local X2AbilityCost_ActionPoints AP;
 `CREATE_X2ABILITY_TEMPLATE(T,ID);
 T.Hostility=eHostility_Offensive;
 T.AbilitySourceName='eAbilitySource_Item';
 T.eAbilityIconBehaviorHUD=eAbilityIconBehavior_AlwaysShow;
 T.DisplayTargetHitChance=true;
 T.AbilityTriggers.AddItem(default.PlayerInputTrigger);
 T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
 T.AddShooterEffectExclusions();
 T.AbilityTargetConditions.AddItem(default.LivingHostileUnitDisallowMindControlProperty);
 T.AbilityTargetConditions.AddItem(default.GameplayVisibilityCondition);
 T.AbilityTargetStyle=default.SimpleSingleTarget;
 AP=new class'X2AbilityCost_ActionPoints';
 AP.iNumPoints=1;
 AP.bConsumeAllPoints=true;
 T.AbilityCosts.AddItem(AP);
 T.bAllowAmmoEffects=true;
 T.bAllowBonusWeaponEffects=true;
 T.AddTargetEffect(class'X2Ability_GrenadierAbilitySet'.static.ShredderDamageEffect());
 T.AbilityToHitCalc=default.SimpleStandardAim;
 T.AbilityToHitOwnerOnMissCalc=default.SimpleStandardAim;
 T.TargetingMethod=class'X2TargetingMethod_OverTheShoulder';
 T.bUsesFiringCamera=true;
 T.CinescriptCameraType="StandardGunFiring";
 T.BuildNewGameStateFn=TypicalAbility_BuildGameState;
 T.BuildVisualizationFn=TypicalAbility_BuildVisualization;
 T.BuildInterruptGameStateFn=TypicalAbility_BuildInterruptGameState;
 T.SuperConcealmentLoss=class'X2AbilityTemplateManager'.default.SuperConcealmentStandardShotLoss;
 T.ChosenActivationIncreasePerUse=class'X2AbilityTemplateManager'.default.StandardShotChosenActivationIncreasePerUse;
 T.LostSpawnIncreasePerUse=class'X2AbilityTemplateManager'.default.StandardShotLostSpawnIncreasePerUse;
 T.bFrameEvenWhenUnitIsHidden=true;
 return T;
}
