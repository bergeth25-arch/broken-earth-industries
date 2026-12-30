class X2DownloadableContentInfo_EXMerlin extends X2DownloadableContentInfo;

var localized string strPairedSlotBusy;

// Never let PairEquipped evict an existing weapon from the hidden slot.
static function bool PairConflict(name Candidate, name Occupant)
{
    if (Candidate=='EX_Sable_Utility' || Candidate=='EX_Frost_Utility' || Candidate=='EX_Merlin_Utility') return Occupant!='';
    return Occupant=='EX_Sable_Drawn' || Occupant=='EX_Frost_Drawn' || Occupant=='EX_Merlin_Drawn';
}

static function bool CanAddItemToInventory_CH_Improved(out int bCanAddItem, const EInventorySlot Slot, const X2ItemTemplate ItemTemplate, int Quantity, XComGameState_Unit UnitState, optional XComGameState CheckGameState, optional out string DisabledReason, optional XComGameState_Item ItemState)
{
    local X2PairedWeaponTemplate Pair;
    local XComGameState_Item Occupant;
    Pair=X2PairedWeaponTemplate(ItemTemplate);
    if (Pair!=none && Pair.PairedSlot==eInvSlot_QuaternaryWeapon && UnitState!=none && Slot==Pair.InventorySlot)
    {
        Occupant=UnitState.GetItemInSlot(eInvSlot_QuaternaryWeapon,CheckGameState);
        if (Occupant!=none && PairConflict(Pair.DataName,Occupant.GetMyTemplateName()))
        {
            bCanAddItem=0;
            DisabledReason=default.strPairedSlotBusy;
            return CheckGameState!=none;
        }
    }
    return CheckGameState==none;
}

static function FinalizeUnitAbilitiesForInit(XComGameState_Unit UnitState, out array<AbilitySetupData> SetupData, optional XComGameState StartState, optional XComGameState_Player PlayerState, optional bool bMultiplayerDisplay)
{
 local XComGameState_Item Gun, Pack;
 local X2PairedWeaponTemplate Link;
 local array<XComGameState_Item> Items;
 local int i;
 if(UnitState==none)return;
 Gun=UnitState.GetItemInSlot(eInvSlot_QuaternaryWeapon,StartState);
 if(Gun==none || !PairConflict('',Gun.GetMyTemplateName()))return;
 Items=UnitState.GetAllItemsInSlot(eInvSlot_Utility,StartState);
 foreach Items(Pack)
 {
  Link=X2PairedWeaponTemplate(Pack.GetMyTemplate());
  if(Link==none || Link.PairedTemplateName!=Gun.GetMyTemplateName())continue;
  for(i=0;i<SetupData.Length;i++)
  {
   if(SetupData[i].SourceWeaponRef.ObjectID==Pack.ObjectID)
    SetupData[i].SourceWeaponRef=Gun.GetReference();
  }
 }
}
