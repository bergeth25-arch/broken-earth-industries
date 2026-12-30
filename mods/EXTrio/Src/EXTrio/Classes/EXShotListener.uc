class EXShotListener extends X2EventListenerTemplate;
function RegisterForEvents()
{
 local Object SelfObject;
 SelfObject=self;
 `XEVENTMGR.RegisterForEvent(SelfObject,'OnProjectileFireSound',OnFire,ELD_Immediate);
}
static function string SelectCue(name ID)
{
 switch(ID)
 {
 case 'EX_Veil_Drawn':
 case 'EX_Veil':
 case 'EX_Veil_Primary':return "EXT_Hush.SC_Veil";
 case 'EX_Osprey_Drawn':
 case 'EX_Osprey':
 case 'EX_Osprey_Primary':return "EXT_Hush.SC_Osprey";
 }
 return "";
}
static function EventListenerReturn OnFire(Object Data,Object Source,XComGameState G,name E,Object Extra)
{
 local XComLWTuple T;
 local XComGameState_Ability A;
 local XComGameState_Item W;
 local string Cue;
 T=XComLWTuple(Data);
 if(T==none || T.Id!='ProjectilSoundOverride' || T.Data.Length<3 || T.Data[2].i<=0) return ELR_NoInterrupt;
 A=XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(T.Data[2].i));
 if(A==none) return ELR_NoInterrupt;
 W=A.GetSourceWeapon();
 if(W==none) return ELR_NoInterrupt;
 Cue=SelectCue(W.GetMyTemplateName());
 if(Cue!="") T.Data[0].o=SoundCue(DynamicLoadObject(Cue,class'SoundCue'));
 return ELR_NoInterrupt;
}
