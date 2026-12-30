class XComGameState_EGTDrop extends XComGameState_BaseObject;

// One record per item instance per mission. No HQ or inventory transactions.
var StateObjectReference Thrower, Weapon;
var TTile Landing;
var name Family;
var bool OnGround;
var int RecoveredBy;

static function name AwayKey(int ItemID)
{
    return name("EGT_Away_" $ ItemID);
}

static function bool IsAway(XComGameState_Unit U, int ItemID)
{
    local UnitValue Flag;
    return U != none && U.GetUnitValue(AwayKey(ItemID), Flag) && Flag.fValue > 0;
}

static function bool GroundBelow(TTile FromTile, out TTile Ground)
{
    local XComWorldData World;
    World = `XWORLD;
    Ground = FromTile;
    if (!World.IsFloorTile(Ground)) Ground.Z = World.GetFloorTileZ(FromTile, true);
    return Ground.Z >= 0 && World.IsFloorTile(Ground);
}

static function bool CloseEnough(TTile A, TTile B)
{
    return A.Z == B.Z && Abs(A.X - B.X) <= 1 && Abs(A.Y - B.Y) <= 1;
}

static function bool WithinReach(TTile A, TTile B)
{
    local vector FromPoint, ToPoint;
    if (!CloseEnough(A, B)) return false;
    if (A.X == B.X && A.Y == B.Y) return true;
    FromPoint = `XWORLD.GetPositionFromTileCoordinates(A);
    ToPoint = `XWORLD.GetPositionFromTileCoordinates(B);
    return `XWORLD.IsAdjacentTileVisible(FromPoint, ToPoint);
}

static function bool TeamAllows(int PickerPlayer, int OwnerPlayer, bool OwnerPresent, bool PickerPresent)
{
    return PickerPlayer > 0 && PickerPlayer == OwnerPlayer && OwnerPresent && PickerPresent;
}

function bool PickerInRange(XComGameState_Unit Picker)
{
    local TTile Ground;
    return GroundBelow(Landing, Ground) && WithinReach(Picker.TileLocation, Ground);
}

function bool BothXCom(XComGameState_Unit U, XComGameState_Unit Picker)
{
    return U.GetTeam() == eTeam_XCom && Picker.GetTeam() == eTeam_XCom;
}

function bool Eligible(XComGameState_Unit Picker)
{
    local XComGameState_Unit U;
    local XComGameState_Item I;
    if (!OnGround || Picker == none || !PickerInRange(Picker))
        return false;
    U = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Thrower.ObjectID));
    I = XComGameState_Item(`XCOMHISTORY.GetGameStateForObjectID(Weapon.ObjectID));
    if (U == none || I == none || I.OwnerStateObject.ObjectID != U.ObjectID || !IsAway(U, I.ObjectID))
        return false;
    return TeamAllows(Picker.ControllingPlayer.ObjectID, U.ControllingPlayer.ObjectID,
        U.IsAlive() && !U.bRemovedFromPlay, Picker.IsAlive() && !Picker.bRemovedFromPlay)
        && BothXCom(U, Picker);
}

// Prefer own, then nearest, then lowest stable ID. Multiple adjacent copies remain separate.
static function int Rank(TTile A, TTile B, bool IsOwn)
{
    return (IsOwn ? 0 : 10) + Abs(A.X - B.X) + Abs(A.Y - B.Y);
}

static function XComGameState_EGTDrop Closest(XComGameState_Unit Picker, name Kind)
{
    local XComGameState_EGTDrop D, Best;
    local int R, Prior;
    if (Picker == none) return none;
    foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_EGTDrop', D)
    {
        if (D.Family != Kind || !D.Eligible(Picker)) continue;
        R = Rank(Picker.TileLocation, D.Landing, Picker.ObjectID == D.Thrower.ObjectID);
        if (Best == none || R < Prior || (R == Prior && D.ObjectID < Best.ObjectID))
        {
            Best = D;
            Prior = R;
        }
    }
    return Best;
}

function Place(XComGameState_Unit U, XComGameState_Item I, TTile Ground, name Kind)
{
    Weapon = I.GetReference();
    Thrower = U.GetReference();
    Family = Kind;
    Landing = Ground;
    OnGround = true;
    RecoveredBy = 0;
    U.SetUnitFloatValue(AwayKey(I.ObjectID), 1, eCleanup_BeginTactical);
}

function bool Recover(XComGameState_Unit U, int PickerID)
{
    if (!OnGround || U == none || U.ObjectID != Thrower.ObjectID || !IsAway(U, Weapon.ObjectID)) return false;
    U.ClearUnitValue(AwayKey(Weapon.ObjectID));
    OnGround = false;
    RecoveredBy = PickerID;
    return true;
}

// Stable display order, including two copies of the same model and drops that fall a floor.
static function int StackIndex(int DropID, TTile Ground)
{
    local XComGameState_EGTDrop D;
    local TTile Other;
    local int Count;
    foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_EGTDrop', D)
    {
        if (!D.OnGround || D.ObjectID >= DropID || D.Landing.X != Ground.X || D.Landing.Y != Ground.Y) continue;
        if (D.Landing.Z == Ground.Z || (GroundBelow(D.Landing, Other) && Other.Z == Ground.Z))
            ++Count;
    }
    return Count;
}

function Actor FindOrCreateVisualizer(optional XComGameState GameState = none)
{
    local EGTWeaponActor V;
    V = EGTWeaponActor(GetVisualizer());
    if (V == none && OnGround)
    {
        V = `XCOMGAME.Spawn(class'EGTWeaponActor',,,`XWORLD.GetPositionFromTileCoordinates(Landing),,,true);
        if (V != none)
        {
            V.DropID = ObjectID;
            V.ItemID = Weapon.ObjectID;
            V.Kind = Family;
            `XCOMHISTORY.SetVisualizer(ObjectID, V);
        }
    }
    return V;
}

function SyncVisualizer(optional XComGameState GameState = none)
{
    local EGTWeaponActor V;
    V = EGTWeaponActor(FindOrCreateVisualizer(GameState));
    if (V == none) return;
    if (OnGround && V.InThrow) return;
    if (OnGround) V.Settle(Landing);
    else V.TakeBack();
}


