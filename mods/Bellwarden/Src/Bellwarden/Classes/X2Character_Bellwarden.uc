class X2Character_Bellwarden extends X2Character;

static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> OutTemplates;
 local X2CharacterTemplate T;
 local LootReference L;
 `CREATE_X2CHARACTER_TEMPLATE(T, 'BW_Bellwarden');
 T.strCharacterName="The Bellwarden";
 T.CharacterGroupName='BW_Cathedral';
 T.DefaultLoadout='BW_BossLoadout';
 T.BehaviorClass=class'XGAIBehavior';
 T.strBehaviorTree="BW::CharacterRoot";
 T.strPawnArchetypes.AddItem("BW_Actor_Bellguard.ARC_GameUnit_AdvPriestM3_M");
 T.strMatineePackages.AddItem("CIN_Advent");
 T.strMatineePackages.AddItem("CIN_Soldier");
 T.RevealMatineePrefix="CIN_Advent_Priest";
 T.GetRevealMatineePrefixFn=class'X2Character_DefaultCharacters'.static.GetAdventMatineePrefix;
 T.strTargetIconImage=class'UIUtilities_Image'.const.TargetIcon_Advent;
 T.strHackIconImage="UILibrary_Common.TargetIcons.Hack_captain_icon";
 T.UnitSize=1;
 T.MaxCharactersPerGroup=1;
 T.bCanUse_eTraversal_Normal=true;
 T.bCanUse_eTraversal_ClimbOver=true;
 T.bCanUse_eTraversal_ClimbOnto=true;
 T.bCanUse_eTraversal_ClimbLadder=true;
 T.bCanUse_eTraversal_DropDown=true;
 T.bCanUse_eTraversal_Landing=true;
 T.bCanUse_eTraversal_BreakWindow=true;
 T.bCanUse_eTraversal_KickDoor=true;
 T.bAppearanceDefinesPawn=false;
 T.bSetGenderAlways=true;
 T.bCanTakeCover=true;
 T.bIsAlien=false;
 T.bIsAdvent=true;
 T.bIsPsionic=true;
 T.bCanBeCriticallyWounded=false;
 T.bIsAfraidOfFire=false;
 T.bAllowSpawnFromATT=false;
 T.CharacterBaseStats[eStat_HP]=class'BWCfg'.default.RulerHP>0 ? class'BWCfg'.default.RulerHP : 72;
 T.CharacterBaseStats[eStat_ArmorChance]=100;
 T.CharacterBaseStats[eStat_ArmorMitigation]=5;
 T.CharacterBaseStats[eStat_Offense]=98;
 T.CharacterBaseStats[eStat_CritChance]=15;
 T.CharacterBaseStats[eStat_Mobility]=16;
 T.CharacterBaseStats[eStat_Will]=150;
 T.CharacterBaseStats[eStat_PsiOffense]=125;
 T.CharacterBaseStats[eStat_Defense]=15;
 T.CharacterBaseStats[eStat_Dodge]=10;
 T.CharacterBaseStats[eStat_SightRadius]=27;
 T.CharacterBaseStats[eStat_DetectionRadius]=12;
 T.CharacterBaseStats[eStat_AlertLevel]=2;
 T.CharacterBaseStats[eStat_UtilityItems]=0;
 T.XpKillscore=42;
 T.DirectXpAmount=20;
 T.Abilities.AddItem('BW_CathedralPlate');
 T.Abilities.AddItem('Sustain');
 // 12-21 ruler tier (player: "make them ruler level powerful"), the Ascendant Rulers pattern
 if(class'BWCfg'.default.bMentalImmune) T.ImmuneTypes.AddItem('Mental');
 if(class'BWCfg'.default.bRulerReactions)
 {
  T.bCanTickEffectsEveryAction=true;
  T.bManualCooldownTick=false;
  T.bAllowRushCam=false;
  T.bHideInShadowChamber=false;
  T.Abilities.AddItem('AlienRulerPassive');
  T.Abilities.AddItem('BW_RulerReaction');
 }
 if(class'BWCfg'.default.bCallChoir) T.Abilities.AddItem('BW_CallChoir');
 L.ForceLevel=0;
 L.LootTableName='AdvPriestM3_BaseLoot';
 T.Loot.LootReferences.AddItem(L);
 L.LootTableName='AdvPriestM3_TimedLoot';
 T.TimedLoot.LootReferences.AddItem(L);
 L.LootTableName='AdvPriestM3_VultureLoot';
 T.VultureLoot.LootReferences.AddItem(L);
 OutTemplates.AddItem(T);
 return OutTemplates;
}
