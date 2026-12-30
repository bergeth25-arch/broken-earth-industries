class X2Ability_Bellwarden extends X2Ability;

static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> Templates;
 Templates.AddItem(Plate());
 Templates.AddItem(Toll());
 Templates.AddItem(Dirge());
 Templates.AddItem(Requiem());
 Templates.AddItem(Absolution());
 Templates.AddItem(RulerReaction());
 Templates.AddItem(CallChoir());
 return Templates;
}

static function X2AbilityTemplate Plate()
{
 local X2AbilityTemplate T;
 local X2Effect_BWPlate E;
 T=PurePassive('BW_CathedralPlate',"img:///UILibrary_PerkIcons.UIPerk_armor");
 T.AbilityTargetEffects.Length=0;
 E=new class'X2Effect_BWPlate';
 E.BuildPersistentEffect(1,true,true);
 E.SetDisplayInfo(ePerkBuff_Passive,T.LocFriendlyName,T.LocLongDescription,T.IconImage,true);
 T.AddTargetEffect(E);
 return T;
}

static function SetDelay(X2AbilityTemplate T,int Rounds)
{
 local X2AbilityCooldown CD;
 CD=new class'X2AbilityCooldown';
 CD.iNumTurns=Rounds;
 T.AbilityCooldown=CD;
}

// One ballistic attack before the turn-ending verse. The one-turn lock prevents a recursive volley.
static function X2AbilityTemplate Toll()
{
 local X2AbilityTemplate T;
 T=class'X2Ability_WeaponCommon'.static.Add_StandardShot('BW_Toll');
 X2AbilityCost_ActionPoints(T.AbilityCosts[0]).bConsumeAllPoints=false;
 T.bDontDisplayInAbilitySummary=false;
 T.bShowActivation=true;
 T.bDisplayInUITooltip=true;
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_chainshot";
 SetDelay(T,1);
 return T;
}

static function X2Condition_UnitProperty Victim()
{
 local X2Condition_UnitProperty V;
 V=new class'X2Condition_UnitProperty';
 V.FailOnNonUnits=true;
 V.ExcludeDead=true;
 V.ExcludeCivilian=true;
 V.ExcludeFriendlyToSource=true;
 V.ExcludeRobotic=true;
 V.ExcludeInStasis=true;
 return V;
}

static function X2Effect_ApplyWeaponDamage Resonance(int Amount)
{
 local X2Effect_ApplyWeaponDamage D;
 D=new class'X2Effect_ApplyWeaponDamage';
 D.bIgnoreBaseDamage=true;
 D.bIgnoreArmor=true;
 D.EffectDamageValue.Damage=Amount;
 D.EffectDamageValue.DamageType='Psi';
 return D;
}

static function X2AbilityTemplate Verse(name Id,int Rounds,bool EndTurn)
{
 local X2AbilityTemplate T;
 local X2AbilityCost_ActionPoints AP;
 `CREATE_X2ABILITY_TEMPLATE(T, Id);
 T.AbilitySourceName='eAbilitySource_Psionic';
 T.Hostility=eHostility_Offensive;
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_soulfire";
 T.eAbilityIconBehaviorHUD=eAbilityIconBehavior_AlwaysShow;
 T.AbilityTriggers.AddItem(default.PlayerInputTrigger);
 T.AbilityToHitCalc=default.DeadEye;
 T.AbilityTargetStyle=default.SimpleSingleTarget;
 T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
 T.AddShooterEffectExclusions();
 T.AbilityTargetConditions.AddItem(default.GameplayVisibilityCondition);
 T.AbilityTargetConditions.AddItem(Victim());
 AP=new class'X2AbilityCost_ActionPoints';
 AP.iNumPoints=1;
 AP.bConsumeAllPoints=EndTurn;
 T.AbilityCosts.AddItem(AP);
 SetDelay(T,Rounds);
 T.bShowActivation=true;
 T.CustomFireAnim='HL_Psi_ProjectileMedium';
 T.bFrameEvenWhenUnitIsHidden=true;
 T.CinescriptCameraType="Psionic_FireAtUnit";
 T.BuildNewGameStateFn=TypicalAbility_BuildGameState;
 T.BuildVisualizationFn=TypicalAbility_BuildVisualization;
 T.BuildInterruptGameStateFn=TypicalAbility_BuildInterruptGameState;
 return T;
}

static function X2AbilityTemplate Dirge()
{
 local X2AbilityTemplate T;
 local X2Effect_PersistentStatChange E;
 local X2Condition_UnitEffects C;
 T=Verse('BW_Dirge',3,true);
 C=new class'X2Condition_UnitEffects';
 C.AddExcludeEffect('BW_Resonant','AA_DuplicateEffectIgnored');
 T.AbilityTargetConditions.AddItem(C);
 E=new class'X2Effect_PersistentStatChange';
 E.EffectName='BW_Resonant';
 E.DuplicateResponse=eDupe_Ignore;
 E.BuildPersistentEffect(2,false,true,false,eGameRule_PlayerTurnBegin);
 E.bRemoveWhenTargetDies=true;
 E.AddPersistentStatChange(eStat_Defense,-15);
 E.SetDisplayInfo(ePerkBuff_Penalty,T.LocFriendlyName,T.LocLongDescription,T.IconImage,true);
 T.AddTargetEffect(E);
 T.AddTargetEffect(Resonance(4));
 return T;
}

static function X2AbilityTemplate Requiem()
{
 local X2AbilityTemplate T;
 local X2AbilityMultiTarget_Radius R;
 local X2Condition_UnitEffectsWithAbilitySource C;
 local X2Effect_RemoveEffects Clean;
 T=Verse('BW_Requiem',1,true);
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_voidrift";
 T.CustomFireAnim='HL_Psi_ProjectileHigh';
 C=new class'X2Condition_UnitEffectsWithAbilitySource';
 C.AddRequireEffect('BW_Resonant','AA_AbilityUnavailable');
 T.AbilityTargetConditions.AddItem(C);
 R=new class'X2AbilityMultiTarget_Radius';
 R.fTargetRadius=6.0;
 R.bIgnoreBlockingCover=true;
 R.bExcludeSelfAsTargetIfWithinRadius=true;
 R.bAddPrimaryTargetAsMultiTarget=false;
 T.AbilityMultiTargetStyle=R;
 T.AbilityMultiTargetConditions.AddItem(Victim());
 Clean=new class'X2Effect_RemoveEffects';
 Clean.EffectNamesToRemove.AddItem('BW_Resonant');
 T.AddTargetEffect(Clean);
 T.AddTargetEffect(Resonance(9));
 T.AddMultiTargetEffect(Resonance(7));
 return T;
}

// The exposed choir drains a living target and repairs its host's HP, never its shredded armor.
static function X2AbilityTemplate Absolution()
{
 local X2AbilityTemplate T;
 local X2Effect_ApplyMedikitHeal H;
 T=Verse('BW_Absolution',3,false);
 T.AbilityShooterConditions.AddItem(new class'X2Condition_BWFracture');
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_soulsteal";
 T.AddTargetEffect(Resonance(6));
 H=new class'X2Effect_ApplyMedikitHeal';
 H.PerUseHP=6;
 T.AddShooterEffect(H);
 return T;
}

// 12-21 ruler tier: one action after each soldier action while revealed (the Alien Ruler rule), running BW::ReactRoot.
static function X2AbilityTemplate RulerReaction()
{
 local X2AbilityTemplate T;
 local X2AbilityTrigger_DLC_Day60OnAbilityActivated Trigger;
 local X2Effect_DLC_2RulerActionPoint Grant;
 local X2Effect_RunBehaviorTree Tree;
 local X2Condition_UnitProperty Revealed;
 `CREATE_X2ABILITY_TEMPLATE(T, 'BW_RulerReaction');
 T.bDontDisplayInAbilitySummary=true;
 T.AbilitySourceName='eAbilitySource_Perk';
 T.eAbilityIconBehaviorHUD=eAbilityIconBehavior_NeverShow;
 T.AbilityToHitCalc=default.DeadEye;
 T.AbilityTargetStyle=default.SelfTarget;
 Trigger=new class'X2AbilityTrigger_DLC_Day60OnAbilityActivated';
 Trigger.ListenerData.Deferral=ELD_OnStateSubmitted;
 Trigger.ListenerData.EventID='AbilityActivated';
 Trigger.ListenerData.EventFn=class'XComGameState_Ability'.static.OnAbilityActivated;
 Trigger.ListenerData.Filter=eFilter_None;
 Trigger.ListenerData.Priority=20;
 T.AbilityTriggers.AddItem(Trigger);
 T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
 Revealed=new class'X2Condition_UnitProperty';
 Revealed.ExcludeUnrevealedAI=true;
 T.AbilityShooterConditions.AddItem(Revealed);
 Grant=new class'X2Effect_DLC_2RulerActionPoint';
 Grant.PointType=class'X2CharacterTemplateManager'.default.StandardActionPoint;
 Grant.NumActionPoints=1;
 Grant.SkipWithEffect.AddItem(class'X2AbilityTemplateManager'.default.StunnedName);
 Grant.SkipWithEffect.AddItem(class'X2Effect_DLC_Day60Freeze'.default.EffectName);
 Grant.bApplyOnlyWhenOut=true;
 T.AddTargetEffect(Grant);
 Tree=new class'X2Effect_RunBehaviorTree';
 Tree.BehaviorTreeName=name("BW::ReactRoot");
 Tree.bInitFromPlayer=true;
 T.AddTargetEffect(Tree);
 T.FrameAbilityCameraType=eCameraFraming_Never;
 T.BuildNewGameStateFn=TypicalAbility_BuildGameState;
 T.BuildVisualizationFn=TypicalAbility_BuildVisualization;
 T.AssociatedPlayTiming=SPT_AfterSequential;
 T.bSkipFireAction=true;
 T.bTickPerActionEffects=true;
 T.bFrameEvenWhenUnitIsHidden=true;
 return T;
}

// 12-21 Call the Choir: free, charges + cooldown, revealed only. A psi gate beside him; the wave is written from
// BWCfg.ChoirPicks here and again, last, in PostReinforcementCreation.
static function X2AbilityTemplate CallChoir()
{
 local X2AbilityTemplate T;
 local X2AbilityCharges Charges;
 local X2AbilityCost_Charges ChargeCost;
 local X2Condition_UnitProperty Revealed;
 local X2Condition_UnitEffects Free;
 `CREATE_X2ABILITY_TEMPLATE(T, 'BW_CallChoir');
 T.IconImage="img:///UILibrary_PerkIcons.UIPerk_psi_rift";
 T.AbilitySourceName='eAbilitySource_Psionic';
 T.Hostility=eHostility_Defensive;
 T.eAbilityIconBehaviorHUD=eAbilityIconBehavior_AlwaysShow;
 T.bShowActivation=true;
 T.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
 Revealed=new class'X2Condition_UnitProperty';
 Revealed.ExcludeUnrevealedAI=true;
 T.AbilityShooterConditions.AddItem(Revealed);
 Free=new class'X2Condition_UnitEffects';
 Free.AddExcludeEffect(class'X2Effect_Stasis'.default.EffectName,'AA_UnitInStasis');
 Free.AddExcludeEffect(class'X2Effect_MindControl'.default.EffectName,'AA_UnitIsMindControlled');
 T.AbilityShooterConditions.AddItem(Free);
 T.AbilityCosts.AddItem(default.FreeActionCost);
 Charges=new class'X2AbilityCharges';
 Charges.InitialCharges=Max(1,class'BWCfg'.default.ChoirCharges);
 T.AbilityCharges=Charges;
 ChargeCost=new class'X2AbilityCost_Charges';
 ChargeCost.NumCharges=1;
 T.AbilityCosts.AddItem(ChargeCost);
 SetDelay(T,Max(1,class'BWCfg'.default.ChoirCooldown));
 T.AbilityTriggers.AddItem(default.PlayerInputTrigger);
 T.AbilityToHitCalc=default.DeadEye;
 T.AbilityTargetStyle=default.SelfTarget;
 T.BuildNewGameStateFn=CallChoir_BuildGameState;
 T.BuildVisualizationFn=TypicalAbility_BuildVisualization;
 T.bSkipFireAction=true;
 return T;
}

static function XComGameState CallChoir_BuildGameState(XComGameStateContext Context)
{
 local XComGameState NewGameState;
 local XComGameStateContext_Ability AC;
 local XComGameState_Unit Source;
 local XComGameState_AIReinforcementSpawner Spawner;
 local ConfigurableEncounter Def;
 local array<name> Registered, Squad;
 local name N;
 local Vector At;
 NewGameState=TypicalAbility_BuildGameState(Context);
 AC=XComGameStateContext_Ability(NewGameState.GetContext());
 Source=XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(AC.InputContext.SourceObject.ObjectID));
 if(Source==none) return NewGameState;
 `TACTICALMISSIONMGR.GetConfigurableEncounter('BW_ChoirCall',Def);
 if(Def.EncounterID==''){class'BWCfg'.static.L("CHOIR CALL encounter BW_ChoirCall missing: no wave");return NewGameState;}
 At=`XWORLD.GetPositionFromTileCoordinates(Source.TileLocation);
 class'XComGameState_AIReinforcementSpawner'.static.InitiateReinforcements('BW_ChoirCall',
  Max(0,class'BWCfg'.default.ChoirCountdown), true, At,
  Max(1,class'BWCfg'.default.ChoirOffsetTiles), NewGameState, false, 'PsiGate',
  false, false, true, true, false, true);
 class'BWSquad'.static.GetRegistered(Registered);
 foreach class'BWCfg'.default.ChoirPicks(N) if(Registered.Find(N)!=INDEX_NONE) Squad.AddItem(N);
 if(Squad.Length>0)
  foreach NewGameState.IterateByClassType(class'XComGameState_AIReinforcementSpawner',Spawner)
   Spawner.SpawnInfo.SelectedCharacterTemplateNames=Squad;
 class'BWCfg'.static.L("CHOIR CALL size="$Squad.Length);
 return NewGameState;
}
