{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through enpro         }
{                                                                              }
{  game/enpro on the real data, from the start to the gui that loads           }
{  game/commoutside: the steam, the lost souls of the bridge, the lift and     }
{  its hatches, the rod, the machine room, the wounded marine. Skipped         }
{  without the data.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EnproWalk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>EnPro Plant walked as a player walks it, the change of the rod included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameEnproWalk = class(TD3LevelWalkSteps)
  strict private
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure RaiseMachinegun;
    procedure Clear(const AStep: string);
    procedure ShootBarrelsNear(const AName: AnsiString);
    procedure Pass(const ATriggers: array of AnsiString);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);

    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure RideTheLift(const ADown: Boolean);
    procedure StartLevel;
    procedure WalkAirlock;
    procedure WalkCeilingRoom;
    procedure WalkSteam;
    procedure WalkLostSouls;
    procedure WalkBridge;
    procedure WalkReactor;
    procedure WalkToTheLift;
    procedure WalkBottom;
    procedure ChangeTheRod;
    procedure WalkBack;
    procedure WalkHazardDoor;
    procedure WalkMachineRoom;
    procedure WalkStorage;
    procedure WalkExit;
  public
    /// <summary>
    ///   enpro from the start to the gui that loads game/commoutside. The player has the weapons that the map
    ///   keeps for a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him
    ///   health, armor and ammunition before and during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuEnproDovrebbeArrivareACommOutsideSeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SEnpro = 'game/enpro';
  SCommOutside = 'game/commoutside';
  // where the cinematic of the monorail leaves the player
  SRealStart = 'info_player_teleport_1';
  SLift = 'lift';
  SHatchAbove = 'func_door_1691';
  SHatchBelow = 'func_door_1693';
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 60;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 75;
  NEAR_START = 128.0;
  // relay_300 and relay_299 (2 s each), then the door takes 2.75 s
  AIRLOCK_FRAMES = 900;
  // relay_50 (4 s) and relay_71 (8 s)
  OBJECTIVE_FRAMES = 1200;
  // target_lock_2 comes 10 s after target_lock_1
  LOCKED_FRAMES = 1200;
  // move_time of the lift is 32 s
  LIFT_FRAMES = 2600;
  LIFT_TOP = -130.0;
  LIFT_BOTTOM = -3700.0;
  // map_enpro::rod_replace
  ROD_FRAMES = 2400;
  // moveable_explodingbarrel_1 .. 30; the radius of damage_explodingbarrel is 140
  BARREL_COUNT = 30;
  BARREL_REACH = 200.0;
  BARREL_NEAR = 300.0;
  BARREL_FRAMES = 120;
  EXIT_FRAMES = 1200;

procedure TTestD3GameEnproWalk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.ClickGui(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameEnproWalk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

// An item on the way (the plasmagun, the chaingun) or an empty clip changes the weapon: FightOff presses the button
// every other frame, and the barrel of the chaingun never gets to its speed.
procedure TTestD3GameEnproWalk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

procedure TTestD3GameEnproWalk.Clear(const AStep: string);
var
  LRound: Integer;
  LOver: Boolean;
begin
  Resupply;
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    RaiseMachinegun;
    LOver := Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, AStep + ': the player survives');
    if LOver then
      Break;
    if Walker.Player.Health < WOUNDED_HEALTH then
      Resupply;
  end;
  Assert.IsTrue(LOver, AStep + ': the fight is over');
  Report(AStep);
end;

// The fireballs of the imps blow up the barrels around a player who stands still among them (trigger_once_72 has four
// at 130 units: 100 points at once); a player shoots them from afar before he goes there.
procedure TTestD3GameEnproWalk.ShootBarrelsNear(const AName: AnsiString);
var
  LBarrel: TD3Entity;
  LIndex, LShot: Integer;
begin
  if not Assigned(Walker.Find(AName)) then
    Exit;
  LShot := 0;
  for LIndex := 1 to BARREL_COUNT do
  begin
    LBarrel := Walker.Find(AnsiString('moveable_explodingbarrel_' + IntToStr(LIndex)));
    if Assigned(LBarrel) and not LBarrel.IsHidden and
      ((LBarrel.GetPhysics.GetOrigin - PlaceOf(AName)).Length < BARREL_NEAR) and
      ((LBarrel.GetPhysics.GetOrigin - Walker.Player.GetPhysics.GetOrigin).Length > BARREL_REACH) then
    begin
      LBarrel.Damage('damage_explodingbarrel', 1.0);
      Inc(LShot);
    end;
  end;
  if LShot = 0 then
    Exit;
  Walker.RunFrames(BARREL_FRAMES);
  Report(Format('%d barrels shot near %s', [LShot, string(AName)]));
end;

procedure TTestD3GameEnproWalk.Pass(const ATriggers: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ATriggers do
  begin
    ShootBarrelsNear(LName);
    TouchIfThere(LName);
    Clear('after ' + string(LName));
  end;
end;

function TTestD3GameEnproWalk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameEnproWalk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  LEnd := Walker.Frames + AMaxFrames;
  while IsDoorLocked(ADoor) and (Walker.Frames < LEnd) do
  begin
    Resupply;
    RaiseMachinegun;
    Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, string(ADoor) + ': the player survives the wait');
  end;
  Assert.IsFalse(IsDoorLocked(ADoor), string(ADoor) + ' unlocked');
  Report(string(ADoor) + ' unlocked');
end;

procedure TTestD3GameEnproWalk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
var
  LDoor: TD3Door;
begin
  LDoor := Walker.Find(ADoor) as TD3Door;
  WaitFor(string(ADoor) + ' open',
    function: Boolean
    begin
      Result := LDoor.IsOpen;
    end, AMaxFrames);
end;


function TTestD3GameEnproWalk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

procedure TTestD3GameEnproWalk.StartLevel;
var
  LStart: TIdVec3;
begin
  Walker.Start(SEnpro, START_FRAMES);
  Report('the start of enpro');
  LStart := PlaceOf(SRealStart);
  // the soldiers at the exit, then the ride in the monorail: the player is where he starts when they are over
  WaitFor('the cinematic of the soldiers is over',
    function: Boolean
    begin
      Result := not Walker.InCinematic and
        ((Walker.Player.GetPhysics.GetOrigin - LStart).Length < NEAR_START);
    end, INTRO_FRAMES);
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameEnproWalk.WalkAirlock;
var
  LObjective: AnsiString;
begin
  LObjective := Walker.Find('item_objective_1').SpawnArgs.GetString('objectivetitle');
  TouchIfThere('trigger_once_87');
  WaitForDoorOpen('func_door_1720', AIRLOCK_FRAMES);
  Pass(['trigger_once_94']);
  WaitFor('the objective of the rod',
    function: Boolean
    begin
      Result := HasObjective(LObjective);
    end, OBJECTIVE_FRAMES);
  OpenDoor('func_door_1709');
  // trigger_once_52 and trigger_once_53, behind it, only drop more of the boxes that lie on the way now
  Pass(['trigger_once_33']);
  Assert.IsTrue(IsDoorLocked('func_door_6'), 'the door of the first imp is locked');
  Pass(['trigger_once_16']);
  Assert.IsFalse(IsDoorLocked('func_door_6'), 'trigger_once_16 unlocks it');
  Pass(['trigger_once_82', 'trigger_once_83']);
end;

procedure TTestD3GameEnproWalk.WalkCeilingRoom;
begin
  OpenDoor('func_door_1707');
  Pass(['trigger_once_32', 'trigger_once_51', 'trigger_once_95', 'trigger_once_28', 'trigger_once_38']);
  // relay_29, relay_38 and relay_39: two imps, 4 s later
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the imps of the ceiling room');
  Pass(['trigger_once_37', 'trigger_once_68']);
end;

procedure TTestD3GameEnproWalk.WalkSteam;
begin
  Touch('item_pda_10');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  ClickGui('func_static_3199');
  OpenDoor('func_door_371');
  Pass(['trigger_once_96', 'trigger_once_30', 'trigger_once_60', 'trigger_once_54', 'trigger_once_55',
    'trigger_once_93', 'trigger_once_57']);
  OpenDoor('func_door_1705');
  Clear('behind func_door_1705');
end;

procedure TTestD3GameEnproWalk.WalkLostSouls;
var
  LSkipped: Integer;
begin
  LSkipped := Walker.CinematicsSkipped;
  OpenDoor('func_door_4');
  TouchIfThere('fredlostintrotrigger');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES, LSkipped), 'the cinematic of the lost souls is over');
  Report('the cinematic of the lost souls');
  Clear('the first lost souls');
  Touch('item_pda_71');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

procedure TTestD3GameEnproWalk.WalkBridge;
begin
  Assert.IsTrue(IsDoorLocked('func_door_1702'), 'the door of the bridge is locked');
  // bridge_open.gui: trigger_relay_28 arms bridge_trigger
  ClickGui('func_static_4785', 0.7);
  WaitForDoorUnlocked('func_door_1702', DOOR_FRAMES);
  Pass(['bridge_trigger', 'trigger_once_80']);
  OpenDoor('func_door_1702');
  Clear('the lost souls of the bridge');
end;

procedure TTestD3GameEnproWalk.WalkReactor;
begin
  Pass(['trigger_once_31']);
  OpenDoor('func_door_1695');
  Pass(['trigger_once_34', 'trigger_once_103']);
  Assert.IsTrue(IsDoorLocked('hazdoor1'), 'the hazard door is closed');
  Pass(['trigger_once_105']);
  OpenDoor('func_door_1700');
  Clear('behind func_door_1700');
  OpenDoor('func_door_1711');
  Clear('the imp of func_door_1713');
end;

procedure TTestD3GameEnproWalk.WalkToTheLift;
begin
  Pass(['trigger_once_36', 'trigger_once_62']);
  WaitForDoorUnlocked('func_door_1700', LOCKED_FRAMES);
  Pass(['trigger_once_61', 'trigger_once_97']);
end;

procedure TTestD3GameEnproWalk.RideTheLift(const ADown: Boolean);
var
  LAbove, LBelow: Boolean;
begin
  LAbove := False;
  LBelow := False;
  ClickGui(SLift);
  WaitFor('the lift has arrived',
    function: Boolean
    begin
      LAbove := LAbove or (Walker.Find(SHatchAbove) as TD3Door).IsOpen;
      LBelow := LBelow or (Walker.Find(SHatchBelow) as TD3Door).IsOpen;
      if ADown then
        Result := PlaceOf(SLift).Z < LIFT_BOTTOM
      else
        Result := PlaceOf(SLift).Z > LIFT_TOP;
    end, LIFT_FRAMES);
  Assert.IsTrue(LAbove, 'func_activator_1 opened the hatch above');
  Assert.IsTrue(LBelow, 'func_activator_1 opened the hatch below');
  Walker.RunFrames(START_FRAMES);
  Assert.IsTrue(Abs(Walker.Player.GetPhysics.GetOrigin.Z - PlaceOf(SLift).Z) < NEAR_START,
    'the player went with the lift');
  Assert.IsTrue(Walker.Player.Health > 0, 'the player is alive');
end;

procedure TTestD3GameEnproWalk.WalkBottom;
begin
  Pass(['trigger_once_63', 'trigger_once_49']);
  OpenDoor('func_door_1714');
  Pass(['trigger_once_72']);
  OpenDoor('func_door_1716');
  Pass(['trigger_once_99']);
  OpenDoor('func_door_1680');
  Clear('the room of the rod');
end;

procedure TTestD3GameEnproWalk.ChangeTheRod;
var
  LSkipped: Integer;
begin
  LSkipped := Walker.CinematicsSkipped;
  ClickGui('func_static_4898');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES, LSkipped), 'the cinematic of Swann and Campbell is over');
  Report('the cinematic of the monitor');
  // the end of rod_replace
  WaitForDoorUnlocked('hazdoor1', ROD_FRAMES);
  Pass(['obj1complete_trigger']);
end;

procedure TTestD3GameEnproWalk.WalkBack;
begin
  Pass(['trigger_once_67', 'trigger_once_73', 'trigger_once_75']);
  RideTheLift(False);
  Pass(['trigger_once_74']);
end;

procedure TTestD3GameEnproWalk.WalkHazardDoor;
begin
  Pass(['trigger_once_101']);
  WaitForDoorOpen('hazdoor1', DOOR_FRAMES);
  TouchIfThere('trigger_once_65');
  OpenDoor('func_door_1718');
  Clear('behind func_door_1718');
  Pass(['trigger_once_89', 'trigger_once_108', 'trigger_once_27', 'trigger_once_46']);
end;

procedure TTestD3GameEnproWalk.WalkMachineRoom;
begin
  OpenDoor('func_door_1681');
  Pass(['trigger_once_7', 'trigger_once_26']);
  OpenDoor('func_door_1677');
  Pass(['trigger_once_69', 'trigger_once_70', 'trigger_once_91', 'trigger_once_92']);
  OpenDoor('func_door_1678');
  Pass(['trigger_once_71']);
end;

procedure TTestD3GameEnproWalk.WalkStorage;
begin
  Pass(['trigger_once_10']);
  OpenDoor('func_door_369');
end;

procedure TTestD3GameEnproWalk.WalkExit;
var
  LSkipped: Integer;
begin
  LSkipped := Walker.CinematicsSkipped;
  Touch('trigger_once_88');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES, LSkipped), 'the cinematic of the wounded marine is over');
  Report('the cinematic of the wounded marine');
  Clear('the wraith of the wounded marine');
  Pass(['trigger_once_107', 'trigger_once_102']);
  Touch('item_pda_34');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  ClickGui('airlock_door2_gui');
  Walker.RunFrames(EXIT_FRAMES);
  Clear('the airlock of the exit');
  // the lost souls do not charge: the flight of idAI (FlyMove) is not ported; the events after the click are of
  // commoutside
  AssertNoUnsupportedEventsBut(['testChargeAttack']);
  LeaveBy('func_static_18', SCommOutside);
end;

procedure TTestD3GameEnproWalk.SuEnproDovrebbeArrivareACommOutsideSeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkAirlock;
  WalkCeilingRoom;
  WalkSteam;
  WalkLostSouls;
  WalkBridge;
  WalkReactor;
  WalkToTheLift;
  RideTheLift(True);
  WalkBottom;
  ChangeTheRod;
  WalkBack;
  WalkHazardDoor;
  WalkMachineRoom;
  WalkStorage;
  WalkExit;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEnproWalk);

end.
