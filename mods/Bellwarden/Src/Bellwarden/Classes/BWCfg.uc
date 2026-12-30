// 12-21 integration: every squad, SITREP and ruler knob in one place (Config\XComBellwarden.ini).
class BWCfg extends Object config(Bellwarden);

// --- ruler tier ---
var config bool bRulerReactions;      // act after each soldier action, like the Alien Rulers
var config bool bMentalImmune;
var config int RulerHP;               // 72 in the 12-21 release
var config bool bCallChoir;
var config int ChoirCharges, ChoirCooldown, ChoirCountdown, ChoirOffsetTiles;
var config array<name> ChoirPicks;    // the wave written on each call, in order

// --- ordinary squads (one owner: this mod, after ZZ_CustomAdditions) ---
var config bool bOrdinaryPlacement;
var config int OrdinaryMinForce;
var config int OrdinaryChancePerMission;  // one roll per mission, not per pod
// --- the Cathedral Choir: the escort written behind him ---
var config array<name> EscortPicks;
var config int MinPodSize, MaxPodSize;

// --- protected pods: never take one of these ---
var config array<name> ProtectedTemplates;
var config array<string> ProtectedTemplatePrefixes;
var config array<string> ProtectedEncounterSubstrings;
var config array<name> ProtectedGroups;

// --- SITREP The Last Toll ---
var config bool bSitRep;
var config int SitRepMinForce;
var config array<string> SitRepMissions;   // 12-25: empty = every mission type
// 12-25: on these mission types The Last Toll puts him in the pod tagged FieldCommanderGroup, as its leader = the kill target
var config bool bTakeCommanderPod;
var config array<string> CommanderMissions;

static function string Tag() { return "[BW_Squad]"; }
static function L(string S) { `log(Tag() @ S,, 'Bellwarden'); }
