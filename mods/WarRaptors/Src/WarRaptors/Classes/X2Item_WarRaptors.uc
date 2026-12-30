class X2Item_WarRaptors extends X2Item;
static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> A;
 A.AddItem(Rifle('WRR_Kestrel',"Kestrel"));
 A.AddItem(Rifle('WRR_Vulture',"Vulture"));
 A.AddItem(Rifle('WRR_North41',"North41"));
 return A;
}
static function X2WeaponTemplate Rifle(name ID,string Code)
{
 local X2WeaponTemplate T;
 local ArtifactCost Part;
 `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, ID);
 T.WeaponPanelImage="_BeamSniperRifle";
 T.ItemCat='weapon';
 T.WeaponCat='sniper_rifle';
 T.WeaponTech='beam';
 T.strImage="img:///WRR_Icons.Inv_" $ Code;
 T.GameArchetype="WRR_Arms.WP_" $ Code;
 T.EquipSound="Beam_Weapon_Equip";
 T.Tier=6;
 T.RangeAccuracy=class'X2Item_DefaultWeapons'.default.LONG_BEAM_RANGE;
 T.BaseDamage=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_BASEDAMAGE;
 T.Aim=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_AIM;
 T.CritChance=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_CRITCHANCE;
 T.iClipSize=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_ICLIPSIZE;
 T.iSoundRange=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_ISOUNDRANGE;
 T.iEnvironmentDamage=class'X2Item_XpackWeapons'.default.CHOSENSNIPERRIFLE_XCOM_IENVIRONMENTDAMAGE;
 T.NumUpgradeSlots=0;
 T.iTypicalActionCost=1;
 T.InventorySlot=eInvSlot_PrimaryWeapon;
 T.Abilities.AddItem('SniperStandardFire');
 T.Abilities.AddItem('SniperRifleOverwatch');
 T.Abilities.AddItem('OverwatchShot');
 T.Abilities.AddItem('Reload');
 T.Abilities.AddItem('HotLoadAmmo');
 T.iPhysicsImpulse=5;
 T.StartingItem=false;
 T.CanBeBuilt = true;
 T.PointsToComplete = 0;
  Part.ItemTemplateName = 'Supplies';
  Part.Quantity = 75;
  T.Cost.ResourceCosts.AddItem(Part);
 T.bInfiniteItem=false;
 T.DamageTypeTemplateName='Projectile_MagAdvent';
 return T;
}
