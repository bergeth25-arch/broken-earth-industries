class X2EventListener_EXTrio extends X2EventListener;
static function array<X2DataTemplate> CreateTemplates()
{
 local array<X2DataTemplate> A;
 local EXShotListener T;
 `CREATE_X2TEMPLATE(class'EXShotListener',T,'EXTrioSound');
 T.RegisterInTactical=true;
 A.AddItem(T);
 return A;
}
