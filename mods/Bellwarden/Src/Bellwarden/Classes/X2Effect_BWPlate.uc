class X2Effect_BWPlate extends X2Effect_Persistent;

static function bool Fractured(float Armor, float HP, float Total)
{
 return Armor<=0 || HP*2<=Total;
}

static function bool InFinalPhase(XComGameState_Unit U)
{
 return U!=none && Fractured(U.GetCurrentStat(eStat_ArmorMitigation),U.GetCurrentStat(eStat_HP),U.GetMaxStat(eStat_HP));
}

function ModifyTurnStartActionPoints(XComGameState_Unit UnitState, out array<name> ActionPoints, XComGameState_Effect EffectState)
{
 // Never restore a turn lost to control or turn a stun-reduced pool into a full turn.
 if(InFinalPhase(UnitState) && ActionPoints.Length==2 && ActionPoints[0]==class'X2CharacterTemplateManager'.default.StandardActionPoint && ActionPoints[1]==ActionPoints[0])
  ActionPoints.AddItem(class'X2CharacterTemplateManager'.default.StandardActionPoint);
}

function int GetAttackingDamageModifier(XComGameState_Effect EffectState, XComGameState_Unit Attacker, Damageable TargetDamageable, XComGameState_Ability AbilityState, const out EffectAppliedData AppliedData, const int CurrentDamage, optional XComGameState NewGameState)
{
 if(CurrentDamage>0 && InFinalPhase(Attacker) && AbilityState!=none && (AbilityState.GetMyTemplateName()=='BW_Toll' || AbilityState.GetMyTemplateName()=='StandardShot' || AbilityState.GetMyTemplateName()=='OverwatchShot')) return 2;
 return 0;
}
defaultproperties
{
 EffectName="BW_CathedralPlate"
 DuplicateResponse=eDupe_Ignore
}
