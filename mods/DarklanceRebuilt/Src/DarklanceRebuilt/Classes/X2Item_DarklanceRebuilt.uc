class X2Item_DarklanceRebuilt extends X2Item config(DarklanceRebuilt);

// The Hunter's Darklance, rebuilt by XCOM around a .50 barrel. Numbers live in XComDarklanceRebuilt.ini.
var config WeaponDamageValue REBUILT_BASEDAMAGE;
var config int REBUILT_AIM;
var config int REBUILT_CRITCHANCE;
var config int REBUILT_ICLIPSIZE;
var config int REBUILT_ISOUNDRANGE;
var config int REBUILT_IENVIRONMENTDAMAGE;
var config int REBUILT_UPGRADESLOTS;
var config int REBUILT_ACTIONCOST;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> Items;

    Items.AddItem(CreateRebuilt());
    return Items;
}

static function X2DataTemplate CreateRebuilt()
{
    local X2WeaponTemplate T;
 local ArtifactCost Part;

    `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, 'DLR_Rebuilt');
    T.WeaponPanelImage = "_BeamSniperRifle";
    T.ItemCat = 'weapon';
    T.WeaponCat = 'sniper_rifle';
    T.WeaponTech = 'beam';
    T.strImage = "img:///DLR_Rebuilt.Inv_Rebuilt";
    T.EquipSound = "Beam_Weapon_Equip";
    T.Tier = 6;
    T.UIArmoryCameraPointTag = 'UIPawnLocation_WeaponUpgrade_Sniper';

    T.RangeAccuracy = class'X2Item_DefaultWeapons'.default.LONG_BEAM_RANGE;
    T.BaseDamage = default.REBUILT_BASEDAMAGE;
    T.Aim = default.REBUILT_AIM;
    T.CritChance = default.REBUILT_CRITCHANCE;
    T.iClipSize = default.REBUILT_ICLIPSIZE;
    T.iSoundRange = default.REBUILT_ISOUNDRANGE;
    T.iEnvironmentDamage = default.REBUILT_IENVIRONMENTDAMAGE;
    T.NumUpgradeSlots = default.REBUILT_UPGRADESLOTS;
    T.iTypicalActionCost = default.REBUILT_ACTIONCOST;

    T.InventorySlot = eInvSlot_PrimaryWeapon;
    T.Abilities.AddItem('SniperStandardFire');
    T.Abilities.AddItem('SniperRifleOverwatch');
    T.Abilities.AddItem('OverwatchShot');
    T.Abilities.AddItem('Reload');
    T.Abilities.AddItem('HotLoadAmmo');

    // The game's own Darklance rig with the rebuilt parts riding on its muzzle socket.
    T.GameArchetype = "DLR_Rebuilt.WP_Rebuilt";
    T.AddDefaultAttachment('gun_fire', "DLR_Rebuilt.SM_Kit");

    T.iPhysicsImpulse = 5;
    T.StartingItem = false;
    T.CanBeBuilt = true;
 T.PointsToComplete = 0;
  Part.ItemTemplateName = 'Supplies';
  Part.Quantity = 125;
  T.Cost.ResourceCosts.AddItem(Part);
    T.bInfiniteItem = false;
    T.DamageTypeTemplateName = 'Projectile_MagAdvent';
    return T;
}
