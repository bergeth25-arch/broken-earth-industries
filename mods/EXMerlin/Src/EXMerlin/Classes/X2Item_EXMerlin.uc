class X2Item_EXMerlin extends X2Item;
static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> A;
 A.AddItem(Sidearm('EX_Sable',"Sable"));
 A.AddItem(Sidearm('EX_Frost',"Frost"));
 A.AddItem(Sidearm('EX_Merlin',"Merlin"));
 A.AddItem(Sidearm('EX_Sable_Utility',"Sable",1));
 A.AddItem(Sidearm('EX_Frost_Utility',"Frost",1));
 A.AddItem(Sidearm('EX_Merlin_Utility',"Merlin",1));
 A.AddItem(Sidearm('EX_Sable_Drawn',"Sable",2));
 A.AddItem(Sidearm('EX_Frost_Drawn',"Frost",2));
 A.AddItem(Sidearm('EX_Merlin_Drawn',"Merlin",2));
 return A;
}
static function X2WeaponTemplate Sidearm(name ID,string Code,optional int Mode)
{
 local X2WeaponTemplate T;
 local ArtifactCost Part;
 local X2PairedWeaponTemplate P;
 if (Mode==1)
 {
  `CREATE_X2TEMPLATE(class'X2PairedWeaponTemplate', P, ID);
  T=P;
 }
 else
 {
  `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, ID);
 }
 T.WeaponPanelImage="_Pistol";
 T.ItemCat='weapon';
 T.WeaponCat='pistol';
 T.WeaponTech='beam';
 T.strImage="img:///R03_Icons.Inv_" $ Code;
 T.GameArchetype="R03_Arms.WP_" $ Code;
 T.EquipSound="Secondary_Weapon_Equip_Beam";
 T.Tier=6;
 T.iRange=class'X2Item_XpackWeapons'.default.CHOSENSNIPERPISTOL_RANGE;
 T.RangeAccuracy=class'X2Item_DefaultWeapons'.default.SHORT_MAGNETIC_RANGE;
 T.BaseDamage.Damage=5;
 T.BaseDamage.Spread=0;
 T.BaseDamage.PlusOne=50;
 T.BaseDamage.DamageType='Projectile_MagAdvent';
 T.BaseDamage.Pierce=5;
 T.BaseDamage.Shred=1;
 T.BaseDamage.Crit=2;
 T.CritChance=15;
 T.Aim=5;
 if (Code=="Sable")
 {
  T.CritChance=25;
  T.BaseDamage.Crit=3;
 }
 else if (Code=="Frost")
 {
  T.Aim=15;
 }
 else if (Code=="Merlin")
 {
  T.BaseDamage.Shred=2;
 }
 T.SetUIStatMarkup(class'XLocalizedData'.default.PierceLabel,eStat_ArmorPiercing,T.BaseDamage.Pierce);
 T.SetAnimationNameForAbility('FanFire','FF_FireMultiShotMagA');


 T.iClipSize=class'X2Item_XpackWeapons'.default.CHOSENSNIPERPISTOL_XCOM_ICLIPSIZE;
 T.iSoundRange=class'X2Item_XpackWeapons'.default.CHOSENSNIPERPISTOL_XCOM_ISOUNDRANGE;

 T.iEnvironmentDamage=class'X2Item_XpackWeapons'.default.CHOSENSNIPERPISTOL_XCOM_IENVIRONMENTDAMAGE;
 T.OverwatchActionPoint=class'X2CharacterTemplateManager'.default.PistolOverwatchReserveActionPoint;
 T.InfiniteAmmo=true;
 T.InventorySlot=eInvSlot_SecondaryWeapon;
 T.Abilities.AddItem('PistolOverwatch');
 T.Abilities.AddItem('PistolOverwatchShot');
 T.Abilities.AddItem('Reload');
 T.Abilities.AddItem('HotLoadAmmo');
 T.iPhysicsImpulse=5;
 T.StartingItem=false;
 T.CanBeBuilt = false;
 if (Mode != 2)
 {
  T.CanBeBuilt = true;
  T.PointsToComplete = 0;
  Part.ItemTemplateName = 'Supplies';
  Part.Quantity = 35;
  T.Cost.ResourceCosts.AddItem(Part);
 }
 T.bInfiniteItem=false;
 T.DamageTypeTemplateName='Projectile_MagAdvent';
 T.bHideClipSizeStat=true;
 if(Mode==1)
 {
  P.InventorySlot=eInvSlot_Utility;
  P.iItemSize=1;
  P.PairedSlot=eInvSlot_QuaternaryWeapon;
  P.PairedTemplateName=name("EX_" $ Code $ "_Drawn");
  P.Abilities.Length=0;
  P.GameArchetype="";
 }
 else if(Mode==2)
 {
  T.InventorySlot=eInvSlot_QuaternaryWeapon;
  T.Abilities.AddItem('PistolStandardShot');
 }
 return T;
}
