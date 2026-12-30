class X2DownloadableContentInfo_MapleAxes extends X2DownloadableContentInfo;

var localized string strPairedSlotBusy;

// Never let PairEquipped evict an existing weapon from the hidden slot.
static function bool PairConflict(name Candidate, name Occupant)
{
    if (Candidate=='MWA_Utility') return Occupant!='';
    return Occupant=='MWA_UtilityFlight';
}

static function bool CanAddItemToInventory_CH_Improved(out int bCanAddItem, const EInventorySlot Slot, const X2ItemTemplate ItemTemplate, int Quantity, XComGameState_Unit UnitState, optional XComGameState CheckGameState, optional out string DisabledReason, optional XComGameState_Item ItemState)
{
    local X2PairedWeaponTemplate Pair;
    local XComGameState_Item Occupant;
    Pair=X2PairedWeaponTemplate(ItemTemplate);
    if (Pair!=none && Pair.PairedSlot==eInvSlot_TertiaryWeapon && UnitState!=none && Slot==Pair.InventorySlot)
    {
        Occupant=UnitState.GetItemInSlot(eInvSlot_TertiaryWeapon,CheckGameState);
        if (Occupant!=none && PairConflict(Pair.DataName,Occupant.GetMyTemplateName()))
        {
            bCanAddItem=0;
            DisabledReason=default.strPairedSlotBusy;
            return CheckGameState!=none;
        }
    }
    return CheckGameState==none;
}
