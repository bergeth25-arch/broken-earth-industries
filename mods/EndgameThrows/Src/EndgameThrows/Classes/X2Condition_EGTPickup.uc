class X2Condition_EGTPickup extends X2Condition;

var name Family;

event name CallMeetsCondition(XComGameState_BaseObject kTarget)
{
    if (class'XComGameState_EGTDrop'.static.Closest(XComGameState_Unit(kTarget), Family) == none)
        return 'AA_AbilityUnavailable';
    return 'AA_Success';
}
