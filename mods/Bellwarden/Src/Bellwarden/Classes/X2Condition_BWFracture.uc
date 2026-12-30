class X2Condition_BWFracture extends X2Condition;
event name CallMeetsCondition(XComGameState_BaseObject kTarget)
{
 if(class'X2Effect_BWPlate'.static.InFinalPhase(XComGameState_Unit(kTarget))) return 'AA_Success';
 return 'AA_AbilityUnavailable';
}
