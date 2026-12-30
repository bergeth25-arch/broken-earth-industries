//---------------------------------------------------------------------------------------
//  ZZ_PsiDestroyer - keeps one sound event referenced for a short time (12-12).
//  An AkEvent loaded by name is only referenced by the code that loaded it; once that code is done the engine may
//  collect it and unload its sound bank mid-sound. X2Action_ZZPlayAkEvent spawns one of these with LifeSpan = 30 s.
//---------------------------------------------------------------------------------------
class ZZAkEventHolder extends Actor;

var AkEvent Held;

defaultproperties
{
	bHidden=true
	bCollideActors=false
	bBlockActors=false
	RemoteRole=ROLE_None
}
