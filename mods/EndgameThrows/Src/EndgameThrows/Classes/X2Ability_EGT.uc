class X2Ability_EGT extends X2Ability;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> A;
    A.AddItem(MakeThrow('EGT_ThrowMjolnir'));
    A.AddItem(MakeThrow('EGT_ThrowStormbreaker'));
    A.AddItem(MakePickup('EGT_PickMjolnir', 'Mjolnir'));
    A.AddItem(MakePickup('EGT_PickStormbreaker', 'Stormbreaker'));
    return A;
}

static function X2AbilityTemplate MakeThrow(name ID)
{
    local X2AbilityTemplate T;
    local X2AbilityCost_ActionPoints Cost;
    local X2Condition_EGTReady Ready;
    local X2Effect_ApplyWeaponDamage Strike;
    local X2Condition_UnitProperty RangeCheck;
    `CREATE_X2ABILITY_TEMPLATE(T, ID);
    T.IconImage = "img:///UILibrary_DLC2Images.UIPerk_throwaxe";
    T.ShotHUDPriority = class'UIUtilities_Tactical'.const.CLASS_MAJOR_PRIORITY;
    T.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailableOrNoTargets;
    T.AbilitySourceName = 'eAbilitySource_Item';
    T.AbilityConfirmSound = "TacticalUI_ActivateAbility";
    T.Hostility = eHostility_Offensive;
    T.DisplayTargetHitChance = true;
    T.bUniqueSource = false;
    T.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    Cost = new class'X2AbilityCost_ActionPoints';
    Cost.iNumPoints = 1;
    Cost.bConsumeAllPoints = false;
    T.AbilityCosts.AddItem(Cost);
    T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
    Ready = new class'X2Condition_EGTReady';
    Ready.RequireSupportedWeapon = true;
    T.AbilityShooterConditions.AddItem(Ready);
    T.AddShooterEffectExclusions();
    T.AbilityTargetStyle = new class'X2AbilityTarget_Single';
    T.AbilityTargetConditions.AddItem(default.GameplayVisibilityCondition);
    T.AbilityTargetConditions.AddItem(default.LivingHostileUnitOnlyProperty);
    RangeCheck = new class'X2Condition_UnitProperty';
    RangeCheck.RequireWithinRange = true;
    RangeCheck.WithinRange = 12 * class'XComWorldData'.const.WORLD_StepSize;
    T.AbilityTargetConditions.AddItem(RangeCheck);
    T.AbilityTargetConditions.AddItem(new class'X2Condition_EGTLanding');
    T.AbilityToHitCalc = default.SimpleStandardAim;
    T.AbilityToHitOwnerOnMissCalc = default.SimpleStandardAim;
    // The throw has its own damage entry. Melee templates keep their authored values.
    T.bAllowBonusWeaponEffects = false;
    Strike = new class'X2Effect_ApplyWeaponDamage';
    Strike.bIgnoreBaseDamage = true;
    Strike.EffectDamageValue.Damage = 16;
    Strike.EffectDamageValue.DamageType = 'Melee';
    T.AddTargetEffect(Strike);
    T.CustomFireAnim = 'NO_AxeThrow_BM';
    T.CustomFireKillAnim = 'NO_AxeThrow_BM';
    T.ActionFireClass = class'X2Action_EGTThrow';
    T.TargetingMethod = class'X2TargetingMethod_OverTheShoulder';
    T.SkipRenderOfTargetingTemplate = true;
    T.BuildNewGameStateFn = BuildThrow;
    T.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    T.SuperConcealmentLoss = class'X2AbilityTemplateManager'.default.SuperConcealmentStandardShotLoss;
    T.ChosenActivationIncreasePerUse = class'X2AbilityTemplateManager'.default.StandardShotChosenActivationIncreasePerUse;
    T.LostSpawnIncreasePerUse = class'X2AbilityTemplateManager'.default.MeleeLostSpawnIncreasePerUse;
    return T;
}

static function XComGameState BuildThrow(XComGameStateContext Context)
{
    local XComGameStateContext_Ability C;
    local XComGameState G;
    local XComGameState_Unit U, Target;
    local XComGameState_Item I;
    local XComGameState_EGTDrop D, Existing;
    local TTile Ground;
    C = XComGameStateContext_Ability(Context);
    // Lock the impact square before damage. Death, ragdoll and knockback cannot move it.
    Target = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(C.InputContext.PrimaryTarget.ObjectID));
    I = XComGameState_Item(`XCOMHISTORY.GetGameStateForObjectID(C.InputContext.ItemObject.ObjectID));
    if (Target != none) class'XComGameState_EGTDrop'.static.GroundBelow(Target.TileLocation, Ground);
    G = TypicalAbility_BuildGameState(Context);
    if (C.InterruptionStatus == eInterruptionStatus_Interrupt || Target == none || I == none) return G;
    U = XComGameState_Unit(G.GetGameStateForObjectID(C.InputContext.SourceObject.ObjectID));
    if (U == none || U.ObjectID != I.OwnerStateObject.ObjectID) return G;
    foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_EGTDrop', Existing)
    {
        if (Existing.Weapon.ObjectID != I.ObjectID) continue;
        D = XComGameState_EGTDrop(G.ModifyStateObject(class'XComGameState_EGTDrop', Existing.ObjectID));
        break;
    }
    if (D == none) D = XComGameState_EGTDrop(G.CreateNewStateObject(class'XComGameState_EGTDrop'));
    D.Place(U, I, Ground, class'X2DownloadableContentInfo_EndgameThrows'.static.Family(I.GetMyTemplateName()));
    return G;
}

static function X2AbilityTemplate MakePickup(name ID, name Kind)
{
    local X2AbilityTemplate T;
    local X2Condition_EGTPickup Near;
    `CREATE_X2ABILITY_TEMPLATE(T, ID);
    T.ShotHUDPriority = class'UIUtilities_Tactical'.const.RELOAD_PRIORITY;
    T.AbilitySourceName = 'eAbilitySource_Standard';
    T.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
    T.IconImage = "img:///UILibrary_PerkIcons.UIPerk_loot";
    T.Hostility = eHostility_Neutral;
    T.bUniqueSource = true;
    T.bDisplayInUITooltip = false;
    T.bDisplayInUITacticalText = false;
    T.bSkipFireAction = true;
    T.AbilityTargetStyle = default.SelfTarget;
    T.AbilityToHitCalc = default.DeadEye;
    T.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    T.AbilityCosts.AddItem(default.FreeActionCost);
    T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
    T.AddShooterEffectExclusions();
    Near = new class'X2Condition_EGTPickup';
    Near.Family = Kind;
    T.AbilityShooterConditions.AddItem(Near);
    T.BuildNewGameStateFn = BuildPickup;
    T.BuildVisualizationFn = ShowPickup;
    return T;
}

static function XComGameState BuildPickup(XComGameStateContext Context)
{
    local XComGameStateContext_Ability C;
    local XComGameState G;
    local XComGameState_Unit Picker, U;
    local XComGameState_EGTDrop D;
    local name Kind;
    C = XComGameStateContext_Ability(Context);
    G = TypicalAbility_BuildGameState(Context);
    if (C.InterruptionStatus == eInterruptionStatus_Interrupt) return G;
    Picker = XComGameState_Unit(G.GetGameStateForObjectID(C.InputContext.SourceObject.ObjectID));
    Kind = C.InputContext.AbilityTemplateName == 'EGT_PickMjolnir' ? 'Mjolnir' : 'Stormbreaker';
    D = class'XComGameState_EGTDrop'.static.Closest(Picker, Kind);
    if (D == none) return G;
    D = XComGameState_EGTDrop(G.ModifyStateObject(class'XComGameState_EGTDrop', D.ObjectID));
    if (Picker.ObjectID == D.Thrower.ObjectID) U = Picker;
    else U = XComGameState_Unit(G.ModifyStateObject(class'XComGameState_Unit', D.Thrower.ObjectID));
    D.Recover(U, Picker.ObjectID);
    return G;
}

static function ShowPickup(XComGameState G)
{
    local XComGameStateContext_Ability C;
    local XComGameState_EGTDrop D;
    local VisualizationActionMetadata M;
    local X2Action_PlayAnimation Anim;
    local X2Action_EGTRecover ReturnAction;
    C = XComGameStateContext_Ability(G.GetContext());
    foreach G.IterateByClassType(class'XComGameState_EGTDrop', D)
    {
        if (D.OnGround || D.RecoveredBy != C.InputContext.SourceObject.ObjectID) continue;
        M.StateObject_NewState = G.GetGameStateForObjectID(D.RecoveredBy);
        M.StateObject_OldState = `XCOMHISTORY.GetGameStateForObjectID(D.RecoveredBy,,G.HistoryIndex - 1);
        M.VisualizeActor = M.StateObject_NewState.GetVisualizer();
        class'X2Action_ExitCover'.static.AddToVisualizationTree(M, C);
        Anim = X2Action_PlayAnimation(class'X2Action_PlayAnimation'.static.AddToVisualizationTree(M, C));
        Anim.Params.AnimName = 'HL_LootBodyStart';
        Anim.bFinishAnimationWait = true;
        ReturnAction = X2Action_EGTRecover(class'X2Action_EGTRecover'.static.AddToVisualizationTree(M, C));
        ReturnAction.Drop = D;
        Anim = X2Action_PlayAnimation(class'X2Action_PlayAnimation'.static.AddToVisualizationTree(M, C));
        Anim.Params.AnimName = 'HL_LootStop';
        Anim.bFinishAnimationWait = true;
        class'X2Action_EnterCover'.static.AddToVisualizationTree(M, C);
    }
}
