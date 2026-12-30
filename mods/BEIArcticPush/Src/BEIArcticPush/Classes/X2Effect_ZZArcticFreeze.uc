//---------------------------------------------------------------------------------------
//  ZZ_PsiDestroyer - Arctic Push freeze (12-10).
//  The stock Alien Hunters Frost Bomb freeze with every visual and rule kept;
//  only the length changes: ARCTIC_FREEZE_TURNS for every unit size.
//  Alien Rulers keep the stock per-action ruler rules, with min/max = ARCTIC_RULER_FREEZE_ACTIONS.
//---------------------------------------------------------------------------------------
class X2Effect_ZZArcticFreeze extends X2Effect_DLC_Day60Freeze config(ZZPsiSeal);

var config int ARCTIC_FREEZE_TURNS;
var config int ARCTIC_RULER_FREEZE_ACTIONS;
var int FreezeTurnsOverride;    // >0: this instance's length (Frost Bolt); 0 = ARCTIC_FREEZE_TURNS

static function X2Effect_ZZArcticFreeze CreateArcticFreeze(optional int Turns = 0, optional int RulerActions = 0)
{
	local X2Effect_ZZArcticFreeze Effect;

	Effect = new class'X2Effect_ZZArcticFreeze';
	Effect.BuildPersistentEffect(1, false, false, true, eGameRule_PlayerTurnBegin);
	Effect.bUseSourcePlayerState = true;
	Effect.bRemoveWhenTargetDies = true;
	Effect.SetDisplayInfo(ePerkBuff_Penalty, class'X2Effect_DLC_Day60Freeze'.default.FreezeName,
		class'X2Effect_DLC_Day60Freeze'.default.FreezeDesc, class'X2Effect_DLC_Day60Freeze'.default.ConfigStatusIcon);
	Effect.AddPersistentStatChange(eStat_Dodge, 0, MODOP_PostMultiplication);
	Effect.AddPersistentStatChange(eStat_Defense, class'X2Effect_DLC_Day60Freeze'.default.DefenseMod);
	Effect.FreezeTurnsOverride = Turns;
	Effect.MinRulerFreezeCount = RulerActions > 0 ? RulerActions : default.ARCTIC_RULER_FREEZE_ACTIONS;
	Effect.MaxRulerFreezeCount = Effect.MinRulerFreezeCount;
	return Effect;
}

function int GetStartingNumTurns(const out EffectAppliedData ApplyEffectParameters)
{
	local XComGameState_Unit TargetUnit;

	TargetUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(ApplyEffectParameters.TargetStateObjectRef.ObjectID));
	if (TargetUnit == none)
		return 0;
	if (class'X2Helpers_DLC_Day60'.static.IsUnitAlienRuler(TargetUnit))
		return super.GetStartingNumTurns(ApplyEffectParameters);
	return FreezeTurnsOverride > 0 ? FreezeTurnsOverride : ARCTIC_FREEZE_TURNS;
}

defaultproperties
{
}
