// 12-21: The Last Toll. Opt-in, from the ZZ picker (it lists every SITREP template). Not rolled by strategy.
// 12-25: the Multiple Sitreps REDUX editor skips every bExcludeFromStrategy SITREP, so it is never listed there.
class X2SitRep_BWLastToll extends X2SitRep;

static function X2SitRepTemplate Build()
{
 local X2SitRepTemplate S;
 local string M;
 `CREATE_X2TEMPLATE(class'X2SitRepTemplate', S, 'SitRep_BW_LastToll');
 S.bExcludeFromStrategy=true;
 S.MinimumForceLevel=class'BWCfg'.default.SitRepMinForce;
 S.bNegativeEffect=true;
 foreach class'BWCfg'.default.SitRepMissions(M) S.ValidMissionTypes.AddItem(M);
 S.TacticalGameplayTags.AddItem('SitRep_BW_LastToll');
 return S;
}

static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> Templates;
 if(!class'BWCfg'.default.bSitRep) return Templates;
 Templates.AddItem(Build());
 return Templates;
}

// 12-25: called once the game has built every template. Writes one proof line per launch and
// registers the SITREP itself if the data set route did not.
static function EnsureRegistered()
{
 local X2SitRepTemplateManager Mgr;
 local X2SitRepTemplate S;
 local X2DataTemplate T;
 local bool Was;
 local int Total;
 Mgr=class'X2SitRepTemplateManager'.static.GetSitRepTemplateManager();
 if(Mgr==none){class'BWCfg'.static.L("SITREP check: no SITREP manager");return;}
 S=Mgr.FindSitRepTemplate('SitRep_BW_LastToll');
 Was=(S!=none);
 if(!Was && class'BWCfg'.default.bSitRep)
 {
  S=Build();
  S.ClassThatCreatedUs=default.Class;
  Mgr.AddSitRepTemplate(S,true);
  S=Mgr.FindSitRepTemplate('SitRep_BW_LastToll');
 }
 foreach Mgr.IterateTemplates(T) Total++;
 if(S!=none) class'BWCfg'.static.L("SITREP The Last Toll registered=True by-data-set="$Was$" of "$Total$" SITREPs, ZZ picker row: "$S.GetFriendlyName()$"  (SitRep_BW_LastToll)");
 else class'BWCfg'.static.L("SITREP The Last Toll registered=False bSitRep="$class'BWCfg'.default.bSitRep$" of "$Total$" SITREPs");
}
