class X2DownloadableContentInfo_EndgameThrows extends X2DownloadableContentInfo;

// Only these original item IDs are eligible. Never infer eligibility from WeaponCat.
static function name Family(name ID)
{
    switch (ID)
    {
    case 'Mjolnir_CV':
    case 'Mjolnir_MG':
    case 'Mjolnir_BM':
    case 'EGR_Mjolnir_S':
    case 'EGR_Mjolnir_U':
        return 'Mjolnir';
    case 'Stormbreaker_CV':
    case 'Stormbreaker_MG':
    case 'Stormbreaker_BM':
    case 'EGR_Stormbreaker_S':
    case 'EGR_Stormbreaker_U':
        return 'Stormbreaker';
    }
    return '';
}

static function bool BindItem(X2WeaponTemplate W)
{
    local name F, A;
    if (W == none) return false;
    F = Family(W.DataName);
    if (F == '') return false;
    A = F == 'Mjolnir' ? 'EGT_ThrowMjolnir' : 'EGT_ThrowStormbreaker';
    if (W.Abilities.Find(A) == INDEX_NONE) W.Abilities.AddItem(A);
    return true;
}

static function GuardAttack(X2AbilityTemplate A)
{
    local X2Condition C;
    if (A == none) return;
    if (!A.IsMelee() && A.DataName != 'SwordSlice' && A.DataName != 'BladestormAttack' &&
        A.DataName != 'EGR_Cleave' && A.DataName != 'EGR_Smite') return;
    foreach A.AbilityShooterConditions(C)
        if (X2Condition_EGTReady(C) != none) return;
    A.AbilityShooterConditions.AddItem(new class'X2Condition_EGTReady');
}

static event OnPostTemplatesCreated()
{
    local X2ItemTemplateManager Items;
    local X2AbilityTemplateManager Abilities;
    local X2DataTemplate T;
    local int Count;
    Items = class'X2ItemTemplateManager'.static.GetItemTemplateManager();
    foreach Items.IterateTemplates(T, none)
        if (BindItem(X2WeaponTemplate(T))) ++Count;
    `log("EndgameThrows linked weapon templates:" @ Count,, 'EndgameThrows');
    if (Count == 0) return;
    Abilities = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager();
    foreach Abilities.IterateTemplates(T, none)
        GuardAttack(X2AbilityTemplate(T));
}

static function GrantPickup(out array<AbilitySetupData> List, name ID)
{
    local AbilitySetupData Entry;
    if (List.Find('TemplateName', ID) != INDEX_NONE) return;
    Entry.TemplateName = ID;
    Entry.Template = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager().FindAbilityTemplate(ID);
    if (Entry.Template != none) List.AddItem(Entry);
}

static function FinalizeUnitAbilitiesForInit(XComGameState_Unit UnitState, out array<AbilitySetupData> SetupData,
    optional XComGameState StartState, optional XComGameState_Player PlayerState, optional bool bMultiplayerDisplay)
{
    if (bMultiplayerDisplay || UnitState == none || !UnitState.IsSoldier()) return;
    GrantPickup(SetupData, 'EGT_PickMjolnir');
    GrantPickup(SetupData, 'EGT_PickStormbreaker');
}

// Recreate world actors from the tactical snapshot. The item stays on its original owner.
static event OnLoadedSavedGameToTactical()
{
    local XComGameState_EGTDrop D;
    foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_EGTDrop', D)
        if (D.OnGround) D.SyncVisualizer();
}

// Highlander hook. Supply both variants without touching the weapon rig or animation assets.
static function UpdateAnimations(out array<AnimSet> CustomAnimSets, XComGameState_Unit UnitState, XComUnitPawn Pawn)
{
    local string Path;
    local AnimSet ThrowSet;
    local XComGameState_Item Item;
    local array<XComGameState_Item> EquippedItems;
    if (UnitState == none || Pawn == none || !UnitState.IsSoldier()) return;
    EquippedItems = UnitState.GetAllInventoryItems();
    foreach EquippedItems(Item)
    {
        if (Item == none || Family(Item.GetMyTemplateName()) == '') continue;
        Path = "DLC_60_Soldier_HuntmansAxe_ANIM.Anims.AS_ThrowingAxe";
        if (Pawn.bIsFemale) Path $= "_F";
        ThrowSet = AnimSet(`CONTENT.RequestGameArchetype(Path));
        if (ThrowSet != none && CustomAnimSets.Find(ThrowSet) == INDEX_NONE) CustomAnimSets.AddItem(ThrowSet);
        return;
    }
}
