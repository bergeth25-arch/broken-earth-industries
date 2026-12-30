// 12-21: the one owner of Bellwarden placement. Runs from this mod's PostEncounterCreation, which the
// Highlander calls AFTER ZZ_CustomAdditions (CHDLCRunOrder RunAfter), so what is written here spawns.
// Pure functions take plain arrays so the BWCheck commandlet exercises the exact production code.
class BWSquad extends Object;

const BOSS='BW_Bellwarden';
const CMDTAG='FieldCommanderGroup';

// ---------- pure logic ----------
static function bool IsProtectedName(name N, string EncounterName)
{
 local string S;
 if(class'BWCfg'.default.ProtectedTemplates.Find(N)!=INDEX_NONE) return true;
 foreach class'BWCfg'.default.ProtectedTemplatePrefixes(S)
  if(S!="" && Left(string(N),Len(S))~=S) return true;
 return false;
}

static function bool IsProtectedEncounter(string EncounterName)
{
 local string S;
 foreach class'BWCfg'.default.ProtectedEncounterSubstrings(S)
  if(S!="" && InStr(Caps(EncounterName),Caps(S))!=INDEX_NONE) return true;
 return false;
}

// Reason string; "" = this pod may take the Bellwarden.
static function string PodRefusal(const out PodSpawnInfo P, string EncounterName)
{
 local name N;
 local int i;
 if(P.Team!=eTeam_Alien) return "not alien team";
 if(P.bDisableSpawn) return "spawn disabled";
 if(P.StrategyUnitTag!='') return "strategy unit pod";
 if(P.SpawnLocationActorTag!='') return "scripted spawn location";
 if(P.SelectedCharacterTemplateNames.Length==0) return "empty";
 if(IsProtectedEncounter(EncounterName)) return "protected encounter name";
 for(i=0;i<P.SelectedCharacterTemplateNames.Length;++i)
 {
  N=P.SelectedCharacterTemplateNames[i];
  if(IsProtectedName(N,EncounterName)) return "protected member "$N;
 }
 return "";
}

static function int Hash100(int A, int B)
{
 local int H;
 H=(A*73856093) ^ (B*19349663) ^ 0x5bd1e995;
 H=H ^ (H>>>13);
 H=H*1274126177;
 H=H ^ (H>>>16);
 return (H & 0x7fffffff)%100;
}

// The Cathedral Choir: Bellwarden first, then EscortPicks in order, cycling, to Size members.
// Only names in Registered are written (an unregistered spawn name is the +0xB39B6C crash class).
static function BuildChoir(out array<name> Members, int Size, const out array<name> Registered)
{
 local array<name> Picks;
 local name N;
 local int i;
 foreach class'BWCfg'.default.EscortPicks(N)
  if(Registered.Find(N)!=INDEX_NONE) Picks.AddItem(N);
 Members.Length=0;
 Members.AddItem(BOSS);
 for(i=0;Picks.Length>0 && Members.Length<Size;++i)
  Members.AddItem(Picks[i%Picks.Length]);
}

static function int ChoirSize(int Current, int MaxSpawn)
{
 local int S;
 S=Max(Current,class'BWCfg'.default.MinPodSize);
 if(class'BWCfg'.default.MaxPodSize>0) S=Min(S,class'BWCfg'.default.MaxPodSize);
 if(MaxSpawn>0) S=Min(S,Max(MaxSpawn,Current));
 return Max(S,1);
}

// Every Bellwarden after the first (or every one if AlreadyPlaced) becomes an escort. Returns count kept.
static function int Reconcile(out array<name> Members, bool AlreadyPlaced, const out array<name> Registered)
{
 local int i,Kept;
 local name Swap;
 Swap='AdvTrooperM3';
 if(class'BWCfg'.default.EscortPicks.Length>0 && Registered.Find(class'BWCfg'.default.EscortPicks[0])!=INDEX_NONE) Swap=class'BWCfg'.default.EscortPicks[0];
 for(i=Members.Length-1;i>=0;--i)
 {
  if(Members[i]!=BOSS) continue;
  if(AlreadyPlaced || Kept>0) Members[i]=Swap;
  else Kept++;
 }
 // keep the survivor as leader (index 0)
 i=Members.Find(BOSS);
 if(i>0){Members.Remove(i,1);Members.InsertItem(0,BOSS);}
 return Kept;
}

// Decision: 0 none, 1 ordinary roll, 2 SITREP.
static function int Decide(bool bSitRepOnMission, string MissionType, int ForceLevel, int Roll, bool AlreadyPlaced, bool HaveContent, out string Why)
{
 if(!HaveContent){Why="Bellwarden templates missing";return 0;}
 if(AlreadyPlaced){Why="already placed this mission";return 0;}
 if(bSitRepOnMission && class'BWCfg'.default.bSitRep)
 {
  if(ForceLevel<class'BWCfg'.default.SitRepMinForce){Why="SITREP below FL"$class'BWCfg'.default.SitRepMinForce;return 0;}
  if(class'BWCfg'.default.SitRepMissions.Length>0 && class'BWCfg'.default.SitRepMissions.Find(MissionType)==INDEX_NONE){Why="SITREP mission type "$MissionType$" unsupported";return 0;}
  Why="SITREP The Last Toll";return 2;
 }
 if(!class'BWCfg'.default.bOrdinaryPlacement){Why="ordinary placement off";return 0;}
 if(ForceLevel<class'BWCfg'.default.OrdinaryMinForce){Why="FL"$ForceLevel$" below "$class'BWCfg'.default.OrdinaryMinForce;return 0;}
 if(Roll>=class'BWCfg'.default.OrdinaryChancePerMission){Why="mission roll "$Roll$" >= "$class'BWCfg'.default.OrdinaryChancePerMission;return 0;}
 Why="mission roll "$Roll$" < "$class'BWCfg'.default.OrdinaryChancePerMission;return 1;
}

// 12-25 kill-the-commander. 0 = ordinary pod rules, 1 = hold (the commander pod is still to come),
// 2 = take this pod as the kill target, 3 = leave the commander pod alone.
static function int CommanderStep(int Mode, string MissionType, bool bPodTagged, bool bCommanderAhead)
{
 local bool bMission;
 bMission=Mode==2 && class'BWCfg'.default.bTakeCommanderPod && class'BWCfg'.default.CommanderMissions.Find(MissionType)!=INDEX_NONE;
 if(bPodTagged) return bMission ? 2 : 3;
 if(bMission && bCommanderAhead) return 1;
 return 0;
}

// The commander pod skips the name / encounter protections: the player picked the SITREP on a commander mission.
static function string CommanderRefusal(const out PodSpawnInfo P)
{
 if(P.Team!=eTeam_Alien) return "not alien team";
 if(P.bDisableSpawn) return "spawn disabled";
 if(P.SelectedCharacterTemplateNames.Length==0) return "empty";
 return "";
}

// ---------- game-state glue ----------
// True while the schedule still owes an unconditional FieldCommanderGroup pod that has not been created yet.
static function bool CommanderAhead(XComGameState_MissionSite M)
{
 local MissionSchedule Sched;
 local int i;
 local bool bOwed;
 if(M.SelectedMissionData.SelectedMissionScheduleName=='') return false;
 `TACTICALMISSIONMGR.GetMissionSchedule(M.SelectedMissionData.SelectedMissionScheduleName,Sched);
 for(i=0;i<Sched.PrePlacedEncounters.Length;++i)
  if(Sched.PrePlacedEncounters[i].PrePlacedEncounterTag==CMDTAG && Sched.PrePlacedEncounters[i].IncludeTacticalTag=='' && Sched.PrePlacedEncounters[i].ExcludeTacticalTag=='') bOwed=true;
 if(!bOwed) return false;
 for(i=0;i<M.SelectedMissionData.SelectedEncounters.Length;++i)
  if(M.SelectedMissionData.SelectedEncounters[i].EncounterSpawnInfo.PrePlacedEncounterTag==CMDTAG) return false;
 return true;
}

static function GetRegistered(out array<name> Registered)
{
 local X2CharacterTemplateManager M;
 local name N;
 local array<name> Want;
 M=class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
 Want=class'BWCfg'.default.EscortPicks;
 foreach class'BWCfg'.default.ChoirPicks(N) Want.AddItem(N);
 Want.AddItem(BOSS);Want.AddItem('AdvTrooperM3');
 Registered.Length=0;
 foreach Want(N)
  if(Registered.Find(N)==INDEX_NONE && M!=none && M.FindCharacterTemplate(N)!=none) Registered.AddItem(N);
}

static function bool HaveContent(const out array<name> Registered)
{
 local X2ItemTemplateManager I;
 I=class'X2ItemTemplateManager'.static.GetItemTemplateManager();
 return Registered.Find(BOSS)!=INDEX_NONE && I!=none && I.FindItemTemplate('BW_DeathKnell')!=none && I.FindItemTemplate('BW_Cantor')!=none;
}

// Saved state only: earlier encounters of this mission (the current one is not appended yet).
static function bool PlacedEarlier(XComGameState_MissionSite M)
{
 local int i;
 for(i=0;i<M.SelectedMissionData.SelectedEncounters.Length;++i)
  if(M.SelectedMissionData.SelectedEncounters[i].EncounterSpawnInfo.SelectedCharacterTemplateNames.Find(BOSS)!=INDEX_NONE) return true;
 return false;
}

static function PreplacedPod(name EncounterName, out PodSpawnInfo P, int ForceLevel, XComGameState_BaseObject Source)
{
 local XComGameState_MissionSite M;
 local array<name> Registered, Before;
 local ConfigurableEncounter Def;
 local bool Earlier;
 local string Why, Refuse, Was;
 local int Mode, Roll, Step;
 local name N;
 M=XComGameState_MissionSite(Source);
 if(M==none) return;
 GetRegistered(Registered);
 Earlier=PlacedEarlier(M);
 Before=P.SelectedCharacterTemplateNames;
 // final reconciliation first: whoever wrote a Bellwarden into this pod, at most one per mission survives
 if(P.SelectedCharacterTemplateNames.Find(BOSS)!=INDEX_NONE)
 {
  if(Reconcile(P.SelectedCharacterTemplateNames,Earlier,Registered)>0) {class'BWCfg'.static.L("kept existing Bellwarden pod="$EncounterName);return;}
  class'BWCfg'.static.L("reconciled duplicate Bellwarden out of pod="$EncounterName);
  Earlier=true;
 }
 Roll=Hash100(M.ObjectID,M.GeneratedMission.MissionID);
 Mode=Decide(M.GeneratedMission.SitReps.Find('SitRep_BW_LastToll')!=INDEX_NONE,M.GeneratedMission.Mission.sType,ForceLevel,Roll,Earlier,HaveContent(Registered),Why);
 if(Mode==0) return;
 Step=CommanderStep(Mode,M.GeneratedMission.Mission.sType,P.PrePlacedEncounterTag==CMDTAG,P.PrePlacedEncounterTag!=CMDTAG && CommanderAhead(M));
 if(Step==3){class'BWCfg'.static.L("skip pod="$EncounterName$" (commander pod, not his mission), "$Why);return;}
 if(Step==1){class'BWCfg'.static.L("hold pod="$EncounterName$" (waiting for the commander pod), "$Why);return;}
 if(Step==2){Refuse=CommanderRefusal(P);Why=Why$", KILL TARGET";}
 else Refuse=PodRefusal(P,string(EncounterName));
 if(Refuse!=""){class'BWCfg'.static.L("skip pod="$EncounterName$" ("$Refuse$"), "$Why);return;}
 `TACTICALMISSIONMGR.GetConfigurableEncounter(EncounterName,Def);
 BuildChoir(P.SelectedCharacterTemplateNames,ChoirSize(P.SelectedCharacterTemplateNames.Length,Def.MaxSpawnCount),Registered);
 foreach Before(N) Was=Was@N;
 class'BWCfg'.static.L("CHOIR pod="$EncounterName$" FL="$ForceLevel$" mode="$Mode$" ("$Why$") was:"$Was$" now:"$Roster(P.SelectedCharacterTemplateNames));
}

static function string Roster(array<name> A)
{
 local string S; local name N;
 foreach A(N) S=S@N;
 return S;
}

static function Wave(name EncounterName, out PodSpawnInfo P, int ForceLevel)
{
 local array<name> Registered, Squad;
 local name N;
 GetRegistered(Registered);
 if(EncounterName=='BW_ChoirCall')
 {
  foreach class'BWCfg'.default.ChoirPicks(N) if(Registered.Find(N)!=INDEX_NONE) Squad.AddItem(N);
  if(Squad.Length>0){P.SelectedCharacterTemplateNames=Squad;class'BWCfg'.static.L("CHOIR CALL FINAL FL"$ForceLevel$":"$Roster(Squad));}
  return;
 }
 // never in an ordinary wave
 if(P.SelectedCharacterTemplateNames.Find(BOSS)!=INDEX_NONE)
 {
  Reconcile(P.SelectedCharacterTemplateNames,true,Registered);
  class'BWCfg'.static.L("stripped Bellwarden from wave="$EncounterName);
 }
}
