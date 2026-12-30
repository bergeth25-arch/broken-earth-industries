class X2DownloadableContentInfo_BEIArcticPush extends X2DownloadableContentInfo;
static event OnPostTemplatesCreated()
{
 local X2AbilityTemplateManager M;
 local array<X2DataTemplate> AllVariants;
 local X2DataTemplate D;
 local X2AbilityTemplate A;
 M = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager();
 if (M == none || M.FindAbilityTemplate('ZZ_ArcticPush') == none) return;
 M.FindDataTemplateAllDifficulties('WardenPush', AllVariants);
 foreach AllVariants(D)
 {
  A = X2AbilityTemplate(D);
  if (A != none && A.AdditionalAbilities.Find('ZZ_ArcticPush') == INDEX_NONE)
   A.AdditionalAbilities.AddItem('ZZ_ArcticPush');
 }
}
static function FinalizeUnitAbilitiesForInit(XComGameState_Unit UnitState, out array<AbilitySetupData> SetupData, optional XComGameState StartState, optional XComGameState_Player PlayerState, optional bool bMultiplayerDisplay)
{
	if (SetupData.Find('TemplateName', 'ZZ_ArcticPush') != INDEX_NONE)
		class'X2Ability_ZZPsiSeal'.static.EnsureFrostPerk('ZZ_ArcticPush');
}
