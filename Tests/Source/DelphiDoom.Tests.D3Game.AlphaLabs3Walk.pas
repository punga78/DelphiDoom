{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through alphalabs3    }
{                                                                              }
{  game/alphalabs3 on the real data, from the start to the gui that loads      }
{  game/alphalabs4: the crane that clears the toxic room, the lift that        }
{  breaks, the pinkies. Skipped without the data.                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AlphaLabs3Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>Alpha Labs Sector 3 walked as a player walks it, the crane included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameAlphaLabs3Walk = class(TD3LevelWalkSteps)
  strict private
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure Clear(const AStep: string);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure PressCrane(const AWhat: string; const AButtonY, AButtonX: Single);
    procedure SlideCrane(const ATarget: TIdVec3; const AComponent: Integer);
    procedure LowerCrane;
    procedure WaitForCraneAtRest(const AStep: string; const AMaxFrames: Integer);
    procedure DisposeOfBarrel(const ABarrel: AnsiString);
    procedure StartLevel;
    procedure WalkEntrance;
    procedure WalkControlRoom;
    procedure WorkTheCrane;
    procedure WalkToxicRoom;
    procedure WalkCoolant;
    procedure WalkAmbush;
    procedure WalkLift;
    procedure WalkBasement;
    procedure WalkPinkies;
    procedure WalkExit;
  public
    /// <summary>
    ///   alphalabs3 from the start to the gui that loads game/alphalabs4. The player has the weapons that the map
    ///   keeps for a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him
    ///   health, armor and ammunition before and during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuAlphaLabs3DovrebbeArrivareAdAlphaLabs4SeguendoGliScript;
  end;

implementation

uses
  System.Math, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SAlphaLabs3 = 'game/alphalabs3';
  SAlphaLabs4 = 'game/alphalabs4';
  SCraneGui = 'main_control_gui';
  // what the crane carries: the script reads its place from this mover
  SCraneHook = 'crane_position';
  SBarrel1 = 'bad_object_1';
  SBarrel2 = 'bad_object_2';
  SToxicDoor = 'disposal_door';
  MACHINEGUN_SLOT = 3;
  SHOTGUN_SLOT = 2;
  // the long fights, a second and a half at a time
  ROUND_FRAMES = 180;
  LONG_FIGHT_ROUNDS = 40;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 60;
  // the buttons of crane_control.gui: the arrows act while they are held
  CRANE_FORWARD_Y = 0.181;
  CRANE_BACK_Y = 0.590;
  CRANE_FORWARD_BACK_X = 0.734;
  CRANE_LEFT_RIGHT_Y = 0.381;
  CRANE_LEFT_X = 0.625;
  CRANE_RIGHT_X = 0.844;
  CRANE_DOWN_Y = 0.574;
  CRANE_DOWN_X = 0.438;
  CRANE_PICKUP_Y = 0.252;
  CRANE_PICKUP_X = 0.266;
  CRANE_TRANSFER_Y = 0.771;
  CRANE_TRANSFER_X = 0.178;
  // the crane slides 30 units a second, half a unit a frame, and stops a few frames after the button
  CRANE_TOLERANCE = 3.0;
  CRANE_ATTEMPTS = 8;
  CRANE_SLIDE_FRAMES = 900;
  CRANE_STILL_FRAMES = 40;
  CRANE_TRANSFER_FRAMES = 3600;
  // crane_maxs_z of map_alphalabs3_crane.script
  CRANE_TOP = -48.0;
  // the waits of kill_lastobject: 5 s, 5 s, 7 s
  TOXIC_DOOR_FRAMES = 900;
  OBJECTIVE_FRAMES = 1200;
  // trigger_relay_126 comes 45 s after the third guard
  AMBUSH_FRAMES = 8000;
  // al3_platform_break: 2.5 s down, then it breaks
  LIFT_FRAMES = 600;
  // trigger_relay_255 (2 s), then the door takes 2.75 s
  EXIT_FRAMES = 900;

procedure TTestD3GameAlphaLabs3Walk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.ClickGui(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameAlphaLabs3Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

procedure TTestD3GameAlphaLabs3Walk.Clear(const AStep: string);
var
  LRound: Integer;
  LOver: Boolean;
begin
  Resupply;
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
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

function TTestD3GameAlphaLabs3Walk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameAlphaLabs3Walk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  LEnd := Walker.Frames + AMaxFrames;
  while IsDoorLocked(ADoor) and (Walker.Frames < LEnd) do
  begin
    Resupply;
    Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, string(ADoor) + ': the player survives the wait');
  end;
  Assert.IsFalse(IsDoorLocked(ADoor), string(ADoor) + ' unlocked');
  Report(string(ADoor) + ' unlocked');
end;

procedure TTestD3GameAlphaLabs3Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

function TTestD3GameAlphaLabs3Walk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

procedure TTestD3GameAlphaLabs3Walk.PressCrane(const AWhat: string; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.PressKey(SCraneGui, 1, AButtonY, AButtonX), 'the crane: ' + AWhat);
  Report('the crane: ' + AWhat);
end;

// forward is -x and back +x ($crane_top), left -y and right +y ($crane_carrier)
procedure TTestD3GameAlphaLabs3Walk.SlideCrane(const ATarget: TIdVec3; const AComponent: Integer);
var
  LAttempt: Integer;
  LUp: Boolean;
  LY, LX, LGoal: Single;
begin
  LGoal := ATarget[AComponent];
  for LAttempt := 1 to CRANE_ATTEMPTS do
  begin
    if Abs(PlaceOf(SCraneHook)[AComponent] - LGoal) <= CRANE_TOLERANCE then
      Break;
    LUp := PlaceOf(SCraneHook)[AComponent] < LGoal;
    LY := CRANE_LEFT_RIGHT_Y;
    LX := CRANE_FORWARD_BACK_X;
    if AComponent = 0 then
      LY := IfThen(LUp, CRANE_BACK_Y, CRANE_FORWARD_Y)
    else
      LX := IfThen(LUp, CRANE_RIGHT_X, CRANE_LEFT_X);
    Assert.IsTrue(Walker.HoldKey(SCraneGui, 1, LY, LX,
      function: Boolean
      begin
        if LUp then
          Result := PlaceOf(SCraneHook)[AComponent] >= LGoal - 1
        else
          Result := PlaceOf(SCraneHook)[AComponent] <= LGoal + 1;
      end, CRANE_SLIDE_FRAMES), Format('the crane slides to %.1f (axis %d): it is at %.1f',
      [LGoal, AComponent, PlaceOf(SCraneHook)[AComponent]]));
  end;
  Assert.IsTrue(Abs(PlaceOf(SCraneHook)[AComponent] - LGoal) <= CRANE_TOLERANCE, 'the crane is over the barrel');
end;

procedure TTestD3GameAlphaLabs3Walk.WaitForCraneAtRest(const AStep: string; const AMaxFrames: Integer);
var
  LLast: TIdVec3;
  LSince: Integer;
begin
  LLast := PlaceOf(SCraneHook);
  LSince := Walker.Frames;
  WaitFor(AStep,
    function: Boolean
    begin
      if (PlaceOf(SCraneHook) - LLast).Length > 0.01 then
      begin
        LLast := PlaceOf(SCraneHook);
        LSince := Walker.Frames;
      end;
      Result := Walker.Frames - LSince > CRANE_STILL_FRAMES;
    end, AMaxFrames);
end;

procedure TTestD3GameAlphaLabs3Walk.LowerCrane;
var
  LLast: Single;
  LSince: Integer;
begin
  LLast := PlaceOf(SCraneHook).Z;
  LSince := Walker.Frames;
  // the script stops it when its laser finds something: the button is still held
  Assert.IsTrue(Walker.HoldKey(SCraneGui, 1, CRANE_DOWN_Y, CRANE_DOWN_X,
    function: Boolean
    begin
      if Abs(PlaceOf(SCraneHook).Z - LLast) > 0.01 then
      begin
        LLast := PlaceOf(SCraneHook).Z;
        LSince := Walker.Frames;
      end;
      Result := Walker.Frames - LSince > CRANE_STILL_FRAMES * 2;
    end, CRANE_SLIDE_FRAMES), 'the crane goes down');
  Report(Format('the crane is down at %.1f', [PlaceOf(SCraneHook).Z]));
  Assert.IsTrue(PlaceOf(SCraneHook).Z < CRANE_TOP - 90, 'the crane went down');
end;

procedure TTestD3GameAlphaLabs3Walk.DisposeOfBarrel(const ABarrel: AnsiString);
var
  LWalker: TD3LevelWalker;
  LPlace: TIdVec3;
begin
  LWalker := Walker;
  Assert.IsNotNull(Walker.Find(ABarrel), string(ABarrel) + ' is there');
  LPlace := Walker.Center(Walker.Find(ABarrel));
  Report(Format('%s at %.1f %.1f %.1f, the crane at %.1f %.1f %.1f', [string(ABarrel), LPlace.X, LPlace.Y, LPlace.Z,
    PlaceOf(SCraneHook).X, PlaceOf(SCraneHook).Y, PlaceOf(SCraneHook).Z]));
  SlideCrane(LPlace, 0);
  SlideCrane(LPlace, 1);
  LowerCrane;
  PressCrane('pick up', CRANE_PICKUP_Y, CRANE_PICKUP_X);
  WaitFor(string(ABarrel) + ' in the claw',
    function: Boolean
    begin
      Result := Assigned(LWalker.Find(ABarrel).GetBindMaster());
    end, DOOR_FRAMES * 2);
  Assert.AreEqual('crane', string(Walker.Find(ABarrel).GetBindMaster.GetName), 'bound to the crane');
  // crane_cmd_pickup moves it up by itself
  WaitForCraneAtRest('the crane is up', CRANE_SLIDE_FRAMES);
  Assert.IsTrue(Walker.Center(Walker.Find(ABarrel)).Z > LPlace.Z + 60, string(ABarrel) + ' went up with the crane');
  PressCrane('transfer', CRANE_TRANSFER_Y, CRANE_TRANSFER_X);
  WaitFor(string(ABarrel) + ' disposed of',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find(ABarrel));
    end, CRANE_TRANSFER_FRAMES);
  WaitForCraneAtRest('the crane is back', CRANE_TRANSFER_FRAMES);
end;

procedure TTestD3GameAlphaLabs3Walk.StartLevel;
var
  LItem: AnsiString;
begin
  Walker.Start(SAlphaLabs3, START_FRAMES);
  Report('the start of alphalabs3');
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  for LItem in TArray<AnsiString>.Create('ammo_clip_large', 'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(SHOTGUN_SLOT), 'the shotgun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkEntrance;
begin
  // the airlock opens by itself (trigger_relay_3, trigger_relay_256)
  WaitForDoorOpen('func_door_444', DOOR_FRAMES * 2);
  Touch('trigger_once_55');
  Clear('the imp of trigger_once_55');
  Touch('trigger_once_6');
  Clear('the guards of trigger_once_6');
  TouchIfThere('trigger_once_15');
  Clear('the imp of trigger_once_15');
  TouchIfThere('trigger_once_56');
  Clear('the guard of trigger_once_56');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkControlRoom;
begin
  // the door of the toxic room is locked: trigger_once_70 gives the objective
  Assert.IsTrue(IsDoorLocked(SToxicDoor), 'the toxic room is closed');
  TouchIfThere('trigger_once_70');
  Walker.RunFrames(START_FRAMES);
  Assert.IsTrue(HasObjective(Walker.Find('item_objective_1').SpawnArgs.GetString('objectivetitle')),
    'the objective of the toxic room');
  Clear('the corridor of the toxic room');
  OpenDoor('da_func_door_5');
  Touch('trigger_once_46');
  Clear('the guard of the control room');
  Touch('item_pda_35');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

procedure TTestD3GameAlphaLabs3Walk.WorkTheCrane;
var
  LObjective: AnsiString;
begin
  LObjective := Walker.Find('item_objective_2').SpawnArgs.GetString('objectivetitle');
  DisposeOfBarrel(SBarrel1);
  Assert.IsTrue(IsDoorLocked(SToxicDoor), 'one barrel is not enough');
  Clear('after the first barrel');
  DisposeOfBarrel(SBarrel2);
  WaitForDoorUnlocked(SToxicDoor, TOXIC_DOOR_FRAMES);
  WaitFor('item_objective_2 given',
    function: Boolean
    begin
      Result := HasObjective(LObjective);
    end, OBJECTIVE_FRAMES);
end;

procedure TTestD3GameAlphaLabs3Walk.WalkToxicRoom;
begin
  OpenDoor(SToxicDoor);
  Touch('item_keycard_generic_1');
  // the key arms trigger_once_47: the guards of the way back
  Touch('trigger_once_47');
  Clear('the guards of trigger_once_47');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkCoolant;
begin
  Assert.IsTrue(IsDoorLocked('coolant_door_1'), 'the coolant room wants the key');
  ClickGui('func_static_3920');
  WaitForDoorUnlocked('coolant_door_2', DOOR_FRAMES);
  OpenDoor('coolant_door_1');
  TouchIfThere('trigger_once_48');
  Clear('the guard behind the door');
  TouchIfThere('trigger_once_44');
  Clear('the trites of trigger_once_44');
  TouchIfThere('trigger_once_49');
  Clear('the trite of trigger_once_49');
  TouchIfThere('trigger_once_28');
  Clear('the trites of trigger_once_28');
  TouchIfThere('trigger_once_59');
  Touch('mal_trigger_once_5');
  // the imp, then the trites of trigger_relay_100 .. 102, 267 and 268
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the imp and the trites of mal_trigger_once_5');
  TouchIfThere('trigger_once_60');
  Clear('the corridor of trigger_once_60');
  TouchIfThere('trigger_once_7');
  Clear('the maggot of trigger_once_7');
  TouchIfThere('trigger_once_58');
  OpenDoor('func_door_420');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkAmbush;
begin
  // target_lock_1 closes the door behind him; three guards, then four trites 45 seconds later
  Touch('trigger_once_12');
  Assert.IsTrue(IsDoorLocked('func_door_420'), 'target_lock_1 locks func_door_420');
  Assert.IsTrue(IsDoorLocked('tim_func_door_226'), 'the way on is locked');
  Clear('the first guards of the ambush');
  // the guard with the machinegun keeps his place behind the machines: the player goes and looks for him
  PickUpAll(['ammo_shells_small_5']);
  Clear('the east side of the ambush');
  PickUpAll(['ammo_clip_small_11', 'ammo_clip_small_12']);
  Clear('the west side of the ambush');
  Report('trigger_count_2 counts the dead');
  WaitForDoorUnlocked('tim_func_door_226', AMBUSH_FRAMES);
  Clear('the trites of trigger_count_3');
  OpenDoor('tim_func_door_226');
  Touch('trigger_once_53');
  Clear('the guards of trigger_relay_130');
  TouchIfThere('trigger_once_61');
  Clear('the zombie of trigger_once_61');
  OpenDoor('func_door_155');
  Touch('trigger_once_50');
  Clear('the zombies of trigger_once_50');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkLift;
var
  LFloor: Single;
begin
  // the little lift goes down 190 units and breaks
  LFloor := PlaceOf('al3_platform_break').Z;
  ClickGui('func_static_5060');
  WaitFor('the lift is down',
    function: Boolean
    begin
      Result := PlaceOf('al3_platform_break').Z < LFloor - 185;
    end, LIFT_FRAMES);
  Walker.RunFrames(START_FRAMES);
  Assert.IsTrue(Walker.Player.GetPhysics.GetOrigin.Z < LFloor - 150, 'the player went down with the lift');
  Assert.IsTrue(Walker.Player.Health > 0, 'the player is alive');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkBasement;
begin
  Assert.IsTrue(IsDoorLocked('func_door_425'), 'the way on is locked');
  // at the foot of the lift: touched while it goes down
  TouchIfThere('trigger_once_17');
  // an imp and four maggots (trigger_count_4)
  WaitForDoorUnlocked('func_door_425', FIGHT_FRAMES);
  Clear('the maggots of trigger_once_17');
  OpenDoor('func_door_425');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkPinkies;
var
  LRound: Integer;
begin
  Touch('trigger_once_52');
  // trigger_count_5 arms trigger_once_51 two seconds after the third pinky
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    Clear('the pinkies');
    // the player may stand in it when it is armed: touched during the fight
    if not Assigned(Walker.Find('trigger_once_51')) or Walker.TouchTrigger('trigger_once_51', START_FRAMES) then
      Break;
  end;
  Assert.IsNull(Walker.Find('trigger_once_51'), 'trigger_once_51 armed by the dead pinkies');
  Report('touch trigger_once_51');
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the imps of trigger_relay_219');
end;

procedure TTestD3GameAlphaLabs3Walk.WalkExit;
begin
  // the gui of the airlock (outerdoor_open.gui -> trigger_relay_254, trigger_relay_255)
  ClickGui('func_static_5266');
  WaitForDoorOpen('func_door_255', EXIT_FRAMES);
  Clear('the airlock of the exit');
  LeaveBy('func_static_5253', SAlphaLabs4);
end;

procedure TTestD3GameAlphaLabs3Walk.SuAlphaLabs3DovrebbeArrivareAdAlphaLabs4SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkEntrance;
  WalkControlRoom;
  WorkTheCrane;
  WalkToxicRoom;
  WalkCoolant;
  WalkAmbush;
  WalkLift;
  WalkBasement;
  WalkPinkies;
  WalkExit;
  AssertNoUnsupportedEventsBut([]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAlphaLabs3Walk);

end.
