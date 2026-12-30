class X2Condition_EGTReady extends X2Condition;

var bool RequireSupportedWeapon;

event name CallAbilityMeetsCondition(XComGameState_Ability kAbility, XComGameState_BaseObject kTarget)
{
    local XComGameState_Item Item;
    local XComGameState_Unit U;
    if (kAbility == none || kAbility.SourceWeapon.ObjectID == 0)
        return RequireSupportedWeapon ? 'AA_AbilityUnavailable' : 'AA_Success';
    Item = kAbility.GetSourceWeapon();
    if (Item == none || class'X2DownloadableContentInfo_EndgameThrows'.static.Family(Item.GetMyTemplateName()) == '')
        return RequireSupportedWeapon ? 'AA_AbilityUnavailable' : 'AA_Success';
    U = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(kAbility.OwnerStateObject.ObjectID));
    if (U == none || Item.OwnerStateObject.ObjectID != U.ObjectID ||
        class'XComGameState_EGTDrop'.static.IsAway(U, Item.ObjectID)) return 'AA_AbilityUnavailable';
    return 'AA_Success';
}
