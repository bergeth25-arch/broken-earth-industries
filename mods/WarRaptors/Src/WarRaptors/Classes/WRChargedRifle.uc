class WRChargedRifle extends XComWeapon;

var transient MaterialInstanceConstant Rail;
var transient float LastGlow;

// Both AS_SniperRifle variants send their FF_FireMagA volley at 2.15 seconds.
// Read the playing animation clock so pausing, interruption and slow motion follow it.
static function float ChargeAt(float Seconds)
{
 local float A;
 if(Seconds<1.75 || Seconds>=2.34)return 3.25;
 if(Seconds<2.15){
  A=FClamp((Seconds-1.75)/0.36,0.0,1.0);
  return 3.25+22.75*A*A*(3.0-2.0*A);
 }
 A=(2.34-Seconds)/0.19;
 return 3.25+22.75*A*A;
}

simulated event PostBeginPlay()
{
 super.PostBeginPlay();
 if(WorldInfo!=none && XComUnitPawn(Owner)!=none)
  SetTimer(0.025,true,'UpdateCharge');
}

simulated function UpdateCharge()
{
 local SkeletalMeshComponent Skel;
 
 local AnimNodeSequence Seq;
 local float Glow;
 local MaterialInterface RailParent;
 Skel=SkeletalMeshComponent(Mesh);
 if(Skel==none || bDeleteMe)return;
 Glow=3.25;
 if(!bHidden && Skel.Animations!=none)
 {
  foreach Skel.AllAnimNodes(class'AnimNodeSequence',Seq)
  {
   
   if(Seq!=none && Seq.bPlaying && Seq.bRelevant && Seq.AnimSeqName=='FF_FireWeaponA')
     Glow=FMax(Glow,ChargeAt(Seq.CurrentTime));
  }
 }
 if(Glow==LastGlow && (Rail==none || Skel.GetMaterial(0)==Rail))return;
 if(Glow==3.25 && Rail==none)return;
 RailParent=Skel.GetMaterial(0);
 if(RailParent==none)return;
 if(Rail==none || RailParent!=Rail)
 {
  Rail=new(self)class'MaterialInstanceConstant';
  Rail.SetParent(RailParent);
  Skel.SetMaterial(0,Rail);
 }
 Rail.SetScalarParameterValue('EmissiveScale',Glow);
 LastGlow=Glow;
}

simulated event Destroyed()
{
 ClearTimer('UpdateCharge');
 Rail=none;
 super.Destroyed();
}

defaultproperties
{
 LastGlow=3.25
}
