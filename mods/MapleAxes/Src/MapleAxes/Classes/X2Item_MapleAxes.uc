class X2Item_MapleAxes extends X2Item;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> Items;
    local X2PairedWeaponTemplate Pair;
    local X2WeaponTemplate Loose;

    `CREATE_X2TEMPLATE(class'X2PairedWeaponTemplate',Pair,'MWA_MapleAxes');
    SetupPair(Pair, eInvSlot_SecondaryWeapon, 'MWA_Flight');
    Items.AddItem(Pair);
    `CREATE_X2TEMPLATE(class'X2WeaponTemplate',Loose,'MWA_Flight');
    SetupFlight(Loose);
    Items.AddItem(Loose);

    `CREATE_X2TEMPLATE(class'X2PairedWeaponTemplate',Pair,'MWA_Utility');
    SetupPair(Pair, eInvSlot_Utility, 'MWA_UtilityFlight');
    Pair.iItemSize=1;
    Pair.Abilities.AddItem('MWA_Hew');
    Items.AddItem(Pair);
    `CREATE_X2TEMPLATE(class'X2WeaponTemplate',Loose,'MWA_UtilityFlight');
    SetupFlight(Loose);
    Items.AddItem(Loose);
    return Items;
}

static function SetupPair(X2PairedWeaponTemplate Pair, EInventorySlot Slot, name FlightID)
{
    local ArtifactCost Price;
    SetupAxe(Pair);
    Pair.PairedSlot=eInvSlot_TertiaryWeapon;
    Pair.PairedTemplateName=FlightID;
    Pair.InventorySlot=Slot;
    Pair.GameArchetype="MWA_Arms.WP_Keeper";
    Pair.InfiniteAmmo=true;
    Pair.CanBeBuilt=true;
    Pair.PointsToComplete=0;
    Price.ItemTemplateName='Supplies';
    Price.Quantity=75;
    Pair.Cost.ResourceCosts.AddItem(Price);
}

static function SetupFlight(X2WeaponTemplate Loose)
{
    SetupAxe(Loose);
    Loose.InventorySlot=eInvSlot_TertiaryWeapon;
    Loose.GameArchetype="MWA_Arms.WP_Flight";
    Loose.WeaponPanelImage="_Pistol";
    Loose.iClipSize=1;
    Loose.InfiniteAmmo=false;
    Loose.CanBeBuilt=false;
    Loose.bHideWithNoAmmo=true;
    Loose.WeaponPrecomputedPathData.InitialPathTime=0.5;
    Loose.WeaponPrecomputedPathData.MaxPathTime=1.0;
    Loose.WeaponPrecomputedPathData.MaxNumberOfBounces=0;
    Loose.Abilities.AddItem('MWA_Throw');
}

static function SetupAxe(X2WeaponTemplate T)
{
    T.WeaponPanelImage="_Sword";
    T.ItemCat='weapon';
    T.WeaponCat='sword';
    T.WeaponTech='beam';
    T.strImage="img:///MWA_Icons.Inv_MapleAxes";
    T.EquipSound="Sword_Equip_Conventional";
    T.StowedLocation=eSlot_RightBack;
    T.Tier=6;
    T.iRadius=1;
    T.iPhysicsImpulse=5;
    T.iRange=0;
    T.BaseDamage.Damage=13;
    T.BaseDamage.Spread=1;
    T.BaseDamage.Crit=4;
    T.BaseDamage.PlusOne=50;
    T.BaseDamage.Pierce=3;
    T.BaseDamage.Shred=2;
    T.BaseDamage.DamageType='Melee';
    T.Aim=20;
    T.CritChance=20;
    T.iSoundRange=8;
    T.iEnvironmentDamage=5;
    T.DamageTypeTemplateName='Melee';
    T.bInfiniteItem=false;
    T.StartingItem=false;
}
