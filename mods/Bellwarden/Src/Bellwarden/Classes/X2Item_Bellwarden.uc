class X2Item_Bellwarden extends X2Item;

static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> Items;
 local X2WeaponTemplate T;
 `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, 'BW_DeathKnell');
 T.ItemCat='weapon';
 T.WeaponCat='rifle';
 T.WeaponTech='beam';
 T.WeaponPanelImage="_BeamRifle";
 T.InventorySlot=eInvSlot_PrimaryWeapon;
 T.strImage="img:///UILibrary_Common.AlienWeapons.AdventAssaultRifle";
 T.GameArchetype="BW_DeathKnell_Gun.BW_DeathKnell_Gun";
 T.RangeAccuracy=class'X2Item_DefaultWeapons'.default.FLAT_MAGNETIC_RANGE;
 T.BaseDamage.Damage=10;
 T.BaseDamage.Spread=1;
 T.BaseDamage.Crit=4;
 T.BaseDamage.Shred=2;
 T.BaseDamage.Pierce=2;
 T.BaseDamage.DamageType='Projectile_BeamAvatar';
 T.DamageTypeTemplateName='Projectile_BeamAvatar';
 T.iClipSize=6;
 T.iSoundRange=30;
 T.iEnvironmentDamage=12;
 T.iIdealRange=11;
 T.iPhysicsImpulse=5;
 T.Abilities.AddItem('StandardShot');
 T.Abilities.AddItem('BW_Toll');
 T.Abilities.AddItem('Reload');
 T.Abilities.AddItem('Overwatch');
 T.Abilities.AddItem('OverwatchShot');
 T.Abilities.AddItem('HotLoadAmmo');
 Items.AddItem(T);
 `CREATE_X2TEMPLATE(class'X2WeaponTemplate', T, 'BW_Cantor');
 T.ItemCat='weapon';
 T.WeaponCat='psiamp';
 T.WeaponTech='conventional';
 T.WeaponPanelImage="_PsiAmp";
 T.strImage="img:///UILibrary_StrategyImages.X2InventoryIcons.Inv_Psi_Amp";
 T.InventorySlot=eInvSlot_SecondaryWeapon;
 T.StowedLocation=eSlot_RightBack;
 T.GameArchetype="BW_Cantor_Gauntlet.BW_Cantor_Gauntlet";
 T.DamageTypeTemplateName='Psi';
 T.Abilities.AddItem('BW_Dirge');
 T.Abilities.AddItem('BW_Requiem');
 T.Abilities.AddItem('BW_Absolution');
 Items.AddItem(T);
 return Items;
}

