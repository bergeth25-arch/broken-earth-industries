//---------------------------------------------------------------------------------------
//  ZZ_PsiDestroyer - play one stock Wwise sound event on the acting unit (12-12).
//  Player 12-12 on Arctic Push: "the sound effect should be borrowed from the frost king".
//  EventPath = "Package.Event", e.g. DLC_60_SoundViperKing.ViperKing_Ice_Spit (the Viper King's frost breath).
//
//  12-12 evening: the first version loaded the event and called PlayAkEvent in the same instant; the log said
//  "played" and the player heard nothing. Two changes:
//   - Preload() runs when the cast is queued (seconds before the push lands), so the event's sound bank is in memory.
//   - the event is POSTED on the pawn (PostAkEvent), the call stock character sounds use (XComUnitPawn bodyfall,
//     X2Action_StartStopSound); PlayAkEvent first asks "is this audible from the player controller" and can drop it.
//  A ZZAkEventHolder keeps the event (and its bank) alive for 30 s so garbage collection cannot cut the sound.
//---------------------------------------------------------------------------------------
class X2Action_ZZPlayAkEvent extends X2Action;

var string EventPath;
var AkEvent LoadedEvent;

event bool BlocksAbilityActivation()
{
	return false;
}

function Preload()
{
	if (LoadedEvent == none && EventPath != "")
		LoadedEvent = AkEvent(DynamicLoadObject(EventPath, class'AkEvent'));
}

function PlayIt()
{
	local ZZAkEventHolder Holder;
	local bool bEarly;
	local Actor Where;

	if (EventPath == "")
		return;
	bEarly = (LoadedEvent != none);
	Preload();
	if (LoadedEvent == none)
	{
		`log("[ZZ_ArcticPush] SOUND LOAD FAIL" @ EventPath,, 'ZZ_PsiDestroyer');
		return;
	}
	Where = UnitPawn;
	if (Where == none)
		Where = Unit;
	if (Where == none)
	{
		`log("[ZZ_ArcticPush] SOUND NO ACTOR" @ EventPath,, 'ZZ_PsiDestroyer');
		return;
	}
	Holder = Where.Spawn(class'ZZAkEventHolder');
	if (Holder != none)
	{
		Holder.Held = LoadedEvent;
		Holder.LifeSpan = 30.0;
	}
	Where.PostAkEvent(LoadedEvent);
	`log("[ZZ_ArcticPush] SOUND posted v2" @ EventPath @ "pawn=" $ (UnitPawn != none) @ "loadedEarly=" $ bEarly
		@ "bank=" $ ((LoadedEvent.RequiredBank != none) ? string(LoadedEvent.RequiredBank.Name) : "none"),, 'ZZ_PsiDestroyer');
}

simulated state Executing
{
Begin:
	PlayIt();
	CompleteAction();
}

defaultproperties
{
}
