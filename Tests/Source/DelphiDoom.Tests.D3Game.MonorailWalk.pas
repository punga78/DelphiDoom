{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through monorail      }
{                                                                              }
{  game/monorail on the real data, from the cinematic of Betruger to the gui   }
{  that loads game/delta1: the platform, the ride in the monorail with its     }
{  passenger, the airlock override of site 2, the second ride and the crash,   }
{  the wrecked station, the security room and the turret of the exit. Skipped  }
{  without the data.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MonorailWalk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.AI, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>The monorail walked as a player walks it, aboard the train for its two rides</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameMonorailWalk = class(TD3LevelWalkSteps)
  strict private
    procedure Click(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure RaiseMachinegun;
    procedure Clear(const AStep: string);
    procedure Pass(const ATriggers: array of AnsiString);
    procedure PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
    procedure TakePda(const AName: AnsiString);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    function PlaceOf(const AName: AnsiString): TIdVec3;
    function SeatInTrain: TIdVec3;
    function IsGone(const AName: AnsiString): Boolean;
    procedure AssertAboard(const ASeat: TIdVec3; const AWhere: string);
    procedure StartLevel;
    procedure WalkPlatform;
    function TrainTurn(const AStart: TIdVec3): Single;
    function DigestAfter(const AFrames: Integer): string;
    procedure RideToSite2;
    procedure WaitForSite2(const ASeat: TIdVec3);
    procedure EnterSite2;
    procedure WalkSite2;
    procedure WalkControlRoom;
    procedure OverrideAirlock;
    procedure RideToTheCrash;
    procedure ClimbLadder;
    procedure WalkWreck;
    procedure WalkLowerFloor;
    procedure WalkUpperFloor;
    procedure WalkSecurity;
    procedure StandBeforeTurret(const ATurret: TD3AI);
    procedure StopTurret;
    procedure WalkExit;
  public
    /// <summary>
    ///   monorail from the start to the gui that loads game/delta1. The player has the weapons that the map keeps for
    ///   a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him health,
    ///   armor and ammunition before and during the fights (<c>Resupply</c>). During the two rides nobody moves him:
    ///   the train carries him
    /// </summary>
    [Test]
    procedure SuMonorailDovrebbeArrivareADelta1SeguendoGliScript;
    /// <summary>
    ///   A save in the first bend of the ride, loaded by the session: the player is still aboard, the train goes on to
    ///   site 2; there, in the middle of a fight, another save gives the same digest after the same frames
    /// </summary>
    [Test]
    procedure DovrebbeRiprendereLaCorsaDalSalvataggio;
  end;

implementation

uses
  DelphiDoom.Doom3.GameDigest, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door;

const
  SMonorail = 'game/monorail';
  SDelta1 = 'game/delta1';
  STrain = 'bm_monorail';
  STrainGui = 'monorail_gui';
  SRider = 'monorail_rider_1';
  STurret = 'monster_turret_1';
  SKeypad = 'func_static_9321';
  SCrashPlace = 'fred_player_teleporter';
  SRideSave = 'ride';
  SSiteSave = 'site2';
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 60;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 75;
  NEAR_START = 128.0;
  // trigger_relay_19 and trigger_relay_20, then the door
  PLATFORM_FRAMES = 600;
  // $TRAIN_ANCHOR.time( 70 ) and $TRAIN_ANCHOR.time( 20 ) of map_monorail
  FIRST_RIDE_FRAMES = 4800;
  SECOND_RIDE_FRAMES = 1800;
  // the cosine of 45 degrees: the train is turning
  MIDDLE_OF_BEND = 0.707;
  SAVED_FRAMES = 300;
  SAME_PLACE = 1.0;
  // where the button of monorail.gui is
  TRAIN_BUTTON_Y = 0.79;
  // spline1 ends and spline2 starts here
  SITE2_Y = 9012.0;
  SITE2_NEAR = 64.0;
  // how much the player may slide on the floor of the train
  ABOARD_NEAR = 48.0;
  // stop1.gui: the button that opens the keypad, then the keys of 826 (gui_parm1 .. gui_parm3)
  OPEN_KEYPAD_X = 0.642;
  OPEN_KEYPAD_Y = 0.347;
  KEY8_X = 0.777;
  KEY8_Y = 0.744;
  KEY2_X = 0.660;
  KEY2_Y = 0.627;
  KEY6_X = 0.541;
  KEY6_Y = 0.744;
  // the ladder of the wrecked station, seen from the north side, and the floor above it
  LADDER_X = 7679.0;
  LADDER_Y = 23872.0;
  LADDER_YAW = 270.0;
  LADDER_TOP = 255.0;
  LADDER_FRAMES = 600;
  WALK_MOVE = 127;
  PDA_DOOR_Y = 0.60;
  // the button of enable.gui
  TURRET_BUTTON_X = 0.31;
  TURRET_BUTTON_Y = 0.81;
  // the reach of the focus in idPlayer::UpdateFocus is 80
  FOCUS_REACH = 75.0;
  TURRET_FRAMES = 600;
  // a round before the turret: it takes half of the health of the player
  TURRET_ROUND_FRAMES = 100;
  TURRET_QUIET_FRAMES = 60;
  // where trigger_once_40 is, in the corridor of the turret
  TURRET_VIEW_X = 8896.0;
  TURRET_VIEW_Y = 24032.0;
  TURRET_VIEW_Z = 417.0;
  // trigger_relay_23 (2 s), then the door takes 2.75 s
  EXIT_FRAMES = 600;

procedure TTestD3GameMonorailWalk.Click(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.PressKey(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameMonorailWalk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

// An item on the way or an empty clip changes the weapon: FightOff presses the button every other frame, and the
// barrel of the chaingun never gets to its speed.
procedure TTestD3GameMonorailWalk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

procedure TTestD3GameMonorailWalk.Clear(const AStep: string);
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

procedure TTestD3GameMonorailWalk.Pass(const ATriggers: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ATriggers do
  begin
    TouchIfThere(LName);
    Clear('after ' + string(LName));
  end;
end;

// A trigger that something else arms (triggerFirst): touched until it goes
procedure TTestD3GameMonorailWalk.PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  LEnd := Walker.Frames + AMaxFrames;
  while Assigned(Walker.Find(ATrigger)) and (Walker.Frames < LEnd) do
    if not Walker.TouchTrigger(ATrigger, TALK_FRAMES) then
      Clear('before ' + string(ATrigger));
  Assert.IsNull(Walker.Find(ATrigger), string(ATrigger) + ' armed and touched');
  Clear('after ' + string(ATrigger));
end;

procedure TTestD3GameMonorailWalk.TakePda(const AName: AnsiString);
begin
  Touch(AName);
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

function TTestD3GameMonorailWalk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

function TTestD3GameMonorailWalk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

function TTestD3GameMonorailWalk.IsGone(const AName: AnsiString): Boolean;
begin
  Result := not Assigned(Walker.Find(AName));
end;

// Where the player is in the space of the train, which turns with its spline
function TTestD3GameMonorailWalk.SeatInTrain: TIdVec3;
var
  LTrain: TD3Entity;
  LOffset: TIdVec3;
begin
  LTrain := Walker.Find(STrain);
  LOffset := Walker.Player.GetPhysics.GetOrigin - LTrain.GetPhysics.GetOrigin;
  Result := TIdVec3.Create(LOffset * LTrain.GetPhysics.GetAxis.Rows[0], LOffset * LTrain.GetPhysics.GetAxis.Rows[1],
    LOffset * LTrain.GetPhysics.GetAxis.Rows[2]);
end;

procedure TTestD3GameMonorailWalk.AssertAboard(const ASeat: TIdVec3; const AWhere: string);
begin
  Walker.Log(Format('%s: the train at %s, the player at %s, his seat %s (was %s)', [AWhere,
    string(PlaceOf(STrain).ToString(0)), string(Walker.Player.GetPhysics.GetOrigin.ToString(0)),
    string(SeatInTrain.ToString(1)), string(ASeat.ToString(1))]));
  Assert.IsTrue((SeatInTrain - ASeat).Length < ABOARD_NEAR, AWhere + ': the player is where he was in the train');
  Assert.IsTrue(Walker.Player.Health > 0, AWhere + ': the player is alive');
end;

procedure TTestD3GameMonorailWalk.StartLevel;
var
  LStart: TIdVec3;
begin
  Walker.Start(SMonorail, START_FRAMES);
  Report('the start of monorail');
  LStart := PlaceOf('info_player_teleport_1');
  // the player starts in the cinematic of the commando that Betruger raises; its camera sends him to the platform
  WaitFor('the cinematic of Betruger is over',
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

procedure TTestD3GameMonorailWalk.WalkPlatform;
var
  LDoor: TD3Door;
begin
  TouchIfThere('trigger_once_41');
  LDoor := Walker.Find('func_door_1681') as TD3Door;
  WaitFor('the door of the platform open',
    function: Boolean
    begin
      Result := LDoor.IsOpen;
    end, PLATFORM_FRAMES);
  TouchIfThere('trigger_once_48');
  TakePda('item_pda_52');
  Clear('the platform');
end;

procedure TTestD3GameMonorailWalk.RideToSite2;
var
  LSeat: TIdVec3;
begin
  // trigger_multiple_1 is bound to the train: map_monorail::move_train
  Click(STrainGui, TRAIN_BUTTON_Y);
  Assert.IsFalse(Walker.Player.Weapons.WeaponEnabled, 'target_enableweapons_1: no weapons aboard');
  LSeat := SeatInTrain;
  // the triggers along the rails are noClient: only the func_activator bound to the train (idActivator) touches them
  WaitFor('the train opens its rider''s door',
    function: Boolean
    begin
      Result := IsGone('trigger_once_16');
    end, FIRST_RIDE_FRAMES);
  AssertAboard(LSeat, 'the first straight');
  WaitFor('the train is past its first bend',
    function: Boolean
    begin
      Result := IsGone('trigger_once_21');
    end, FIRST_RIDE_FRAMES);
  AssertAboard(LSeat, 'the second straight');
  WaitForSite2(LSeat);
end;

procedure TTestD3GameMonorailWalk.WaitForSite2(const ASeat: TIdVec3);
begin
  WaitFor('the train reaches site 2',
    function: Boolean
    begin
      Result := HasObjective(Walker.Find('item_objective_5').SpawnArgs.GetString('objectivetitle'));
    end, FIRST_RIDE_FRAMES);
  AssertAboard(ASeat, 'site 2');
  Assert.IsTrue((Walker.Find('rd_1_1') as TD3Door).IsOpen, 'the right door of the train is open');
end;

procedure TTestD3GameMonorailWalk.EnterSite2;
begin
  // map_monorail::close_tram_doors, and the weapons are back
  Touch('trigger_once_62');
  Walker.RunFrames(TALK_FRAMES);
  Assert.IsTrue(Walker.Player.Weapons.WeaponEnabled, 'target_enableweapons_2');
  Clear('the platform of site 2');
  OpenDoor('func_door_206');
  Clear('behind func_door_206');
  PassArmed('trigger_once_36', PLATFORM_FRAMES);
end;

procedure TTestD3GameMonorailWalk.WalkSite2;
begin
  Pass(['trigger_once_24', 'trigger_once_39', 'trigger_once_22', 'trigger_once_58', 'trigger_once_60',
    'trigger_once_61']);
  // the imps come one after the other, up to 3 s
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the imps of site 2');
end;

procedure TTestD3GameMonorailWalk.WalkControlRoom;
begin
  Pass(['trigger_once_37', 'trigger_once_55']);
  Pass(['xian_trigger_once_37']);
  OpenDoor('func_door_195');
  Clear('behind func_door_195');
  TakePda('item_pda_50');
  PassArmed('trigger_once_56', DOOR_FRAMES);
end;

procedure TTestD3GameMonorailWalk.OverrideAirlock;
begin
  Click(SKeypad, OPEN_KEYPAD_Y, OPEN_KEYPAD_X);
  Walker.RunFrames(TALK_FRAMES);
  Click(SKeypad, KEY8_Y, KEY8_X);
  Click(SKeypad, KEY2_Y, KEY2_X);
  Click(SKeypad, KEY6_Y, KEY6_X);
  // map_monorail::reset_door
  WaitFor('the train can go on',
    function: Boolean
    begin
      Result := (Walker.Find('rd_1_1') as TD3Door).IsOpen;
    end, DOOR_FRAMES);
  Clear('the airlocks are open');
  PassArmed('trigger_once_28', DOOR_FRAMES);
  Assert.IsTrue(IsGone(SRider), 'trigger_relay_27: the rider is gone');
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the trites of the platform');
  Pass(['remove_rider']);
end;

procedure TTestD3GameMonorailWalk.RideToTheCrash;
var
  LSeat, LCrash: TIdVec3;
  LSkipped: Integer;
begin
  Resupply;
  LSkipped := Walker.CinematicsSkipped;
  Click(STrainGui, TRAIN_BUTTON_Y);
  LSeat := SeatInTrain;
  WaitFor('the train is in the last tunnel',
    function: Boolean
    begin
      Result := IsGone('trigger_once_45');
    end, SECOND_RIDE_FRAMES);
  AssertAboard(LSeat, 'the last tunnel');
  // map_monorail::thud_crash: crash_destination takes the player out, where the trigger of the cinematic is
  Assert.IsTrue(Walker.WaitForCinematic(SECOND_RIDE_FRAMES, LSkipped), 'the cinematic of the crash is over');
  Report('the crash');
  LCrash := PlaceOf(SCrashPlace);
  WaitFor('the player is out of the wreck',
    function: Boolean
    begin
      Result := (Walker.Player.GetPhysics.GetOrigin - LCrash).Length < NEAR_START;
    end, START_FRAMES);
  Assert.IsTrue(IsGone(STrain), 'map_monorail::hide_train');
end;

// The ladder out of the wrecked station: trigger_once_10 is at half its height, over the void, trigger_once_18 at its
// top. The player climbs it with the forward key (idPhysics_Player::LadderMove).
procedure TTestD3GameMonorailWalk.ClimbLadder;
begin
  Walker.Player.Teleport(TIdVec3.Create(LADDER_X, LADDER_Y, 1), TIdAngles.Create(0, LADDER_YAW, 0), nil);
  Walker.RunFrames(1);
  Walker.Engine.Game.TestUsercmds.SetMoves(WALK_MOVE, 0, 0);
  try
    WaitFor('the top of the ladder',
      function: Boolean
      begin
        Result := Walker.Player.GetPhysics.GetOrigin.Z > LADDER_TOP;
      end, LADDER_FRAMES);
  finally
    Walker.Engine.Game.TestUsercmds.SetMoves(0, 0, 0);
  end;
  Assert.IsTrue(IsGone('trigger_once_10'), 'trigger_once_10 touched on the ladder');
  Clear('the top of the ladder');
end;

procedure TTestD3GameMonorailWalk.WalkWreck;
begin
  TouchIfThere('trigger_once_59');
  Walker.RunFrames(TALK_FRAMES);
  Assert.IsTrue(Walker.Player.Weapons.WeaponEnabled, 'target_enableweapons_3');
  ClimbLadder;
  Pass(['trigger_once_18', 'xian_trigger_once_40']);
  OpenDoor('func_door_173');
  Pass(['trigger_once_25', 'trigger_once_26', 'trigger_once_27']);
end;

procedure TTestD3GameMonorailWalk.WalkLowerFloor;
begin
  OpenDoor('func_door_174');
  Pass(['trigger_once_52']);
  OpenDoor('func_static_2136');
  Pass(['trigger_once_47', 'trigger_once_53']);
  Click('func_static_9319');
  Clear('the klaxxon');
  Pass(['trigger_once_20']);
  OpenDoor('func_door_183');
  Clear('behind func_door_183');
  OpenDoor('func_door_185');
  Clear('behind func_door_185');
end;

procedure TTestD3GameMonorailWalk.WalkUpperFloor;
begin
  TakePda('item_pda_2');
  Clear('the room of the PDA');
  OpenDoor('func_door_189');
  Clear('behind func_door_189');
  Pass(['xian_trigger_once_39', 'trigger_once_54']);
  OpenDoor('func_static_2005');
  Pass(['trigger_once_57', 'xian_trigger_once_34']);
  OpenDoor('func_static_2009');
  Clear('behind func_static_2009');
end;

procedure TTestD3GameMonorailWalk.WalkSecurity;
begin
  OpenDoor('func_door_176');
  Clear('behind func_door_176');
  Pass(['trigger_once_43']);
  Assert.IsTrue(IsDoorLocked('func_door_1678'), 'the security room is locked');
  // pda_door.gui: the PDA of Cullen
  Click('func_static_5415', PDA_DOOR_Y);
  Assert.IsFalse(IsDoorLocked('func_door_1678'), 'the PDA unlocks it');
  OpenDoor('func_door_1678');
  Clear('the security room');
end;

// trigger_once_40 takes a monster too (anyTouch), and the turret (team 2) shoots whoever it sees, monsters included:
// the player stays in its sight until the monsters are dead and the bullets are for him.
procedure TTestD3GameMonorailWalk.StandBeforeTurret(const ATurret: TD3AI);
var
  LRound, LBefore: Integer;
  LAlone: Boolean;
begin
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    Resupply;
    RaiseMachinegun;
    Walker.Player.Teleport(TIdVec3.Create(TURRET_VIEW_X, TURRET_VIEW_Y, TURRET_VIEW_Z), TIdAngles.Create(0, 0, 0), nil);
    LBefore := Walker.Player.Health;
    LAlone := Walker.FightOff(TURRET_QUIET_FRAMES, TURRET_ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, 'the player survives the turret');
    if LAlone and (ATurret.Enemy.GetEnemy = Walker.Player) and (Walker.Player.Health < LBefore) then
      Exit;
  end;
  Assert.Fail('the turret does not shoot the player');
end;

procedure TTestD3GameMonorailWalk.StopTurret;
var
  LTurret: TD3AI;
begin
  LTurret := Walker.Find(STurret) as TD3AI;
  TouchIfThere('trigger_once_40');
  StandBeforeTurret(LTurret);
  Report('the turret shoots the player');
  Assert.AreEqual('state_Combat', string(LTurret.ScriptState), 'the turret is on');
  Resupply;
  // enable.gui: map_monorail::deactivate_turret, with the PDA of Cullen
  // the screen is behind a desk
  Walker.GuiReach := FOCUS_REACH;
  Click('func_static_5390', TURRET_BUTTON_Y, TURRET_BUTTON_X);
  WaitFor('the turret is off',
    function: Boolean
    begin
      Result := string(LTurret.ScriptState) = 'state_Disabled';
    end, TURRET_FRAMES);
  Clear('the turret is off');
end;

procedure TTestD3GameMonorailWalk.WalkExit;
var
  LDoor: TD3Door;
begin
  Pass(['trigger_multiple_2']);
  // trigger_relay_17 (2 s), trigger_relay_15 (8 s), trigger_relay_319 (3 s)
  Walker.RunFrames(EXIT_FRAMES);
  Clear('the imps of the last corridor');
  OpenDoor('func_door_1679');
  Clear('behind func_door_1679');
  Click('func_static_5265');
  LDoor := Walker.Find('func_door_255') as TD3Door;
  WaitFor('the exit open',
    function: Boolean
    begin
      Result := LDoor.IsOpen;
    end, EXIT_FRAMES);
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the airlock of the exit');
  AssertNoUnsupportedEventsBut([]);
  LeaveBy('func_static_5379', SDelta1);
end;

procedure TTestD3GameMonorailWalk.SuMonorailDovrebbeArrivareADelta1SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkPlatform;
  RideToSite2;
  EnterSite2;
  WalkSite2;
  WalkControlRoom;
  OverrideAirlock;
  RideToTheCrash;
  WalkWreck;
  WalkLowerFloor;
  WalkUpperFloor;
  WalkSecurity;
  StopTurret;
  WalkExit;
end;

// The cosine of the angle between the train and the direction it started in
function TTestD3GameMonorailWalk.TrainTurn(const AStart: TIdVec3): Single;
begin
  Result := Walker.Find(STrain).GetPhysics.GetAxis.Rows[0] * AStart;
end;

function TTestD3GameMonorailWalk.DigestAfter(const AFrames: Integer): string;
begin
  Walker.RunFrames(AFrames);
  Result := TD3GameDigest.Line(Walker.Game);
  Walker.Log(Format('the train at %s, %s', [string(PlaceOf(STrain).ToString(1)), Result]));
end;

// The train on its curve comes back without the curve for one frame: idMover::Event_PostRestore is an event, and the
// events come after the thinking, as in the C++. The digest is the same at the load, then the turn of the train and
// the push of the player differ by less than a unit. Where no mover is on a curve the digest stays the same.
procedure TTestD3GameMonorailWalk.DovrebbeRiprendereLaCorsaDalSalvataggio;
var
  LSeat, LStart, LTrain: TIdVec3;
  LSaved, LLater: string;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkPlatform;
  LStart := Walker.Find(STrain).GetPhysics.GetAxis.Rows[0];
  Click(STrainGui, TRAIN_BUTTON_Y);
  LSeat := SeatInTrain;
  WaitFor('the train is in its first bend',
    function: Boolean
    begin
      Result := TrainTurn(LStart) < MIDDLE_OF_BEND;
    end, FIRST_RIDE_FRAMES);
  Assert.IsTrue(Walker.Engine.Session.SaveGame(SRideSave), 'the game saved');
  LSaved := DigestAfter(0);
  DigestAfter(SAVED_FRAMES);
  LTrain := PlaceOf(STrain);
  Assert.IsTrue(Walker.Engine.Session.LoadGame(SRideSave), 'the game loaded');
  Assert.AreEqual(LSaved, DigestAfter(0), 'the state of the save');
  DigestAfter(SAVED_FRAMES);
  Assert.IsTrue((PlaceOf(STrain) - LTrain).Length < SAME_PLACE, 'the train is where it was without the load');
  AssertAboard(LSeat, 'after the load');
  WaitForSite2(LSeat);
  Touch('trigger_once_62');
  OpenDoor('func_door_206');
  Assert.IsTrue(Walker.Engine.Session.SaveGame(SSiteSave), 'the game saved at site 2');
  LSaved := DigestAfter(0);
  LLater := DigestAfter(SAVED_FRAMES);
  Assert.IsTrue(Walker.Engine.Session.LoadGame(SSiteSave), 'the game loaded at site 2');
  Assert.AreEqual(LSaved, DigestAfter(0), 'the state of the save at site 2');
  Assert.AreEqual(LLater, DigestAfter(SAVED_FRAMES), 'the same fight after the load');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMonorailWalk);

end.
