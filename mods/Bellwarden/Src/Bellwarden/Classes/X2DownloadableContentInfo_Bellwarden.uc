// 12-21 integration: placement has ONE owner, BWSquad, called here. This mod runs after ZZ_CustomAdditions
// (XComGame.ini CHDLCRunOrder), so its writes are final. The 12-21 per-pod 40% roll is retired.
class X2DownloadableContentInfo_Bellwarden extends X2DownloadableContentInfo config(Game);

var config int FirstForce;            // legacy keys, read by nothing since 12-21 (see XComBellwarden.ini)
var config int ChancePerEligiblePod;

static function PostEncounterCreation(out name EncounterName, out PodSpawnInfo P, int ForceLevel, int AlertLevel, optional XComGameState_BaseObject SourceObject)
{
 class'BWSquad'.static.PreplacedPod(EncounterName,P,ForceLevel,SourceObject);
}

static function PostReinforcementCreation(out name EncounterName, out PodSpawnInfo Encounter, int ForceLevel, int AlertLevel, optional XComGameState_BaseObject SourceObject, optional XComGameState_BaseObject ReinforcementState)
{
 class'BWSquad'.static.Wave(EncounterName,Encounter,ForceLevel);
}

// 12-25: one proof line per launch that the SITREP is in the game's list; registers it if it is not.
static event OnPostTemplatesCreated()
{
 class'X2SitRep_BWLastToll'.static.EnsureRegistered();
}
