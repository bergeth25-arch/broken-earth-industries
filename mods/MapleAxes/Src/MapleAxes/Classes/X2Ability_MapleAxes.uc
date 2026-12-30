class X2Ability_MapleAxes extends X2Ability;

static function array<X2DataTemplate> CreateTemplates()
{
    local array<X2DataTemplate> Items;
    local X2AbilityTemplate Throw;
    Items.AddItem(class'X2Ability_RangerAbilitySet'.static.AddSwordSliceAbility('MWA_Hew'));
    // Isolate this visualization from Hunter's Axe and all other mods.
    Throw=class'X2Ability_DLC_Day60ItemGrantedAbilitySet'.static.ThrowAxe();
    Throw.SetTemplateName('MWA_Throw');
    Throw.ActionFireClass=class'X2Action_MWAThrow';
    Items.AddItem(Throw);
    return Items;
}
