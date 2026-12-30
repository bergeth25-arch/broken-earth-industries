class X2Condition_EGTLanding extends X2Condition;

// An aimed throw needs real ground below the target, including flying targets.
event name CallMeetsCondition(XComGameState_BaseObject kTarget)
{
    local TTile Ground;
    local XComGameState_Unit TargetUnit;
    TargetUnit = XComGameState_Unit(kTarget);
    if (TargetUnit == none || !class'XComGameState_EGTDrop'.static.GroundBelow(TargetUnit.TileLocation, Ground))
        return 'AA_AbilityUnavailable';
    return 'AA_Success';
}
