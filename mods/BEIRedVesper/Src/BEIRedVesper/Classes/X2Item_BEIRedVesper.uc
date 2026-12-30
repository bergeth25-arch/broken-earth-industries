class X2Item_BEIRedVesper extends X2Item;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> Items;
    Items.AddItem(CreateRifle('CC_Vesper', "Vesper", 15,4,3,1));
    return Items;
}

static function X2WeaponTemplate CreateRifle(name ID, string Model, int Base, int Critical, int Shred, int Pierce)
{
    local X2WeaponTemplate T;
    local ArtifactCost Cost;

    `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, ID);
    T.ItemCat = 'weapon';
    T.WeaponCat = 'rifle';
    T.WeaponTech = 'beam';
    T.InventorySlot = eInvSlot_PrimaryWeapon;
    T.Tier = 5;
    T.WeaponPanelImage = "_BeamRifle";
    T.EquipSound = "Beam_Weapon_Equip";
    T.UIArmoryCameraPointTag = 'UIPawnLocation_WeaponUpgrade_AssaultRifle';
    T.GameArchetype = "CCX_Arms.WP_" $ Model;
    T.strImage = "img:///CCX_Icons.Inv_" $ Model;
    T.AddDefaultAttachment('Mag', "LWAttachments_LS.Meshes.SK_Laser_Mag_A");
    T.AddDefaultAttachment('Stock', "LWAttachments_LS.Meshes.SK_Laser_Stock_A");
    T.AddDefaultAttachment('Reargrip', "LWAttachments_LS.Meshes.SK_Laser_Trigger_A");
    T.AddDefaultAttachment('Foregrip', "CCX_Models.FG_" $ Model);

    T.AddDefaultAttachment('Crossbar', "CCX_Shells.SM_" $ Model);
    T.BaseDamage.Damage = Base;
    T.BaseDamage.Spread = 0;
    T.BaseDamage.PlusOne = 50;
    T.BaseDamage.Crit = Critical;
    T.BaseDamage.Shred = Shred;
    T.BaseDamage.Pierce = Pierce;
    
    
    T.CritChance = 0;
    T.iClipSize = 9;
    T.InfiniteAmmo = false;
    T.bHideClipSizeStat = false;
    T.iSoundRange = 30;
    
    T.iPhysicsImpulse = 5;
    T.NumUpgradeSlots = 0;


    T.BaseDamage.DamageType='Explosion';
    T.DamageTypeTemplateName='Explosion';
    T.iEnvironmentDamage=50;
    T.BonusWeaponEffects.AddItem(class'X2StatusEffects'.static.CreateBurningStatusEffect(2,0));
    T.Abilities.AddItem('CC_Vespers');
    // Use the same configured range curve and actions as the beam assault rifle.
    T.RangeAccuracy = class'X2Item_DefaultWeapons'.default.MEDIUM_BEAM_RANGE;
    T.Abilities.AddItem('StandardShot');
    T.Abilities.AddItem('Overwatch');
    T.Abilities.AddItem('OverwatchShot');
    T.Abilities.AddItem('Reload');
    T.Abilities.AddItem('HotLoadAmmo');

    // Individual purchases, available without a schematic or pre-existing inventory.
    T.CanBeBuilt = true;
    T.StartingItem = false;
    T.bInfiniteItem = false;
    T.bOneTimeBuild = false;
    T.PointsToComplete = 0;
    Cost.ItemTemplateName = 'Supplies';
    Cost.Quantity = 50;
    T.Cost.ResourceCosts.AddItem(Cost);
    Cost.ItemTemplateName = 'AlienAlloy';
    Cost.Quantity = 5;
    T.Cost.ResourceCosts.AddItem(Cost);
    Cost.ItemTemplateName = 'EleriumDust';
    Cost.Quantity = 3;
    T.Cost.ResourceCosts.AddItem(Cost);
    return T;
}
