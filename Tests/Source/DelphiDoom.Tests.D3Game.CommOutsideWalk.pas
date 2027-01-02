{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through commoutside   }
{                                                                              }
{  game/commoutside on the real data, from the start to the gui that loads     }
{  game/comm1: the airlocks and the air outside, the tunnel of the trites, the }
{  room of the chainsaw, the lift on the rails (the signals of the scripts),   }
{  the floor that drops. Skipped without the data.                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.CommOutsideWalk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>Site 3 - Outside walked as a player walks it, the lift on the rails included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameCommOutsideWalk = class(TD3LevelWalkSteps)
  strict private
    FRides: Integer;
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure ClickInTheTunnel(const AName: AnsiString);
    procedure Resupply;
    procedure RaiseMachinegun;
    function HealthOfMonsters(out ANear: string): Integer;
    procedure Clear(const AStep: string);
    procedure Pass(const ATriggers: array of AnsiString);
    function BottomOf(const AEntity: TD3Entity): TIdVec3;
    procedure Drop(const ATrigger: AnsiString);
    procedure WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure ClosePda;
    procedure CycleAirlock(const AAirlock: string; const AState: Integer);
    procedure CallTheLift(const AStation: Integer; const ASpot: AnsiString);
    procedure CountTheRide;
    function PointOnGui(const AName: AnsiString): string;
    procedure RideTo(const AButtonY: Single; const ASpot: AnsiString);
    function LiftStopsAt(const ASpot: AnsiString): Boolean;
    procedure ReportTriggersLeft;
    procedure StartLevel;
    procedure WalkFirstAirlock;
    procedure WalkSecondAirlock;
    procedure WalkMaintenance;
    procedure WalkHellDoor;
    procedure WalkTunnel;
    procedure RideTheUnderlift;
    procedure WalkStorage;
    procedure WalkChainsawRoom;
    procedure WalkSpectrum;
    procedure WalkBrokenElevator;
    procedure RideToTheSouth;
    procedure WalkUpperFloor;
    procedure RideToTheEast;
    procedure WalkDropFloor;
    procedure WalkExit;
  public
    /// <summary>
    ///   commoutside from the start to the gui that loads game/comm1. The player has the weapons that the map keeps
    ///   for a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him health,
    ///   armor, ammunition and air before and during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuCommOutsideDovrebbeArrivareAComm1SeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Game.Trigger.Multi, DelphiDoom.D3Game.EntityGuiTrace.Intf, DelphiDoom.D3Render.GuiTrace.Intf,
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Tests.D3Game.LevelWalker;

const
  SCommOutside = 'game/commoutside';
  SComm1 = 'game/comm1';
  SLift = 'lift_bottom';
  SLiftCage = 'lift_cage';
  SUnderlift = 'underlift';
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 60;
  QUIET_FRAMES = 90;
  // the rounds of a fight that hurts nobody, and the monsters that it tells of
  USELESS_ROUNDS = 3;
  NEAR_MONSTER = 1024.0;
  WOUNDED_HEALTH = 75;
  // the locks (1 s), the braces (0.75 s), the doors (1.2 s), a door closed first
  AIRLOCK_FRAMES = 900;
  // the big button of airlock_outer.gui and the one of airlock_inner.gui
  OUTER_BUTTON = 0.36;
  INNER_BUTTON = 0.36;
  // three moves of 3 s and the hatches
  UNDERLIFT_FRAMES = 1500;
  // the longest way of the lift on the rails is of nine spots, 2 s each, with three turns of 2.5 s
  RAIL_FRAMES = 3600;
  UNDERLIFT_REACH = 128.0;
  SPOT_REACH = 2.0;
  // the lift stands when it is in the same place after a while, longer than the waits of the scripts between two moves
  STILL_FRAMES = 30;
  STILL_REACH = 0.001;
  LIFT_TRIES = 5;
  GUI_REACH = 100.0;
  // the feet of a player in front of the button of the tunnel: between the rocks and the ceiling
  TUNNEL_PLACE: TIdVec3 = (X: -33; Y: 0; Z: -34);
  SETTLE_FRAMES = 30;
  // mover.gui: the buttons of the stations 2 and 3
  STATION_2_BUTTON = 0.84;
  STATION_3_BUTTON = 0.92;
  // spectrum_stop waits 3 s, then eleven relays
  SPECTRUM_FRAMES = 900;
  LOCK_FRAMES = 1200;
  WAVES_FRAMES = 18000;

procedure TTestD3GameCommOutsideWalk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.ClickGui(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The ClickGui of the walker finds no place here: the rocks of the floor are higher at the sides of the player.
procedure TTestD3GameCommOutsideWalk.ClickInTheTunnel(const AName: AnsiString);
begin
  Walker.Player.Teleport(Walker.Center(Walker.Find(AName)) + TUNNEL_PLACE, TIdAngles.Create(0, 0, 0), nil);
  Walker.RunFrames(SETTLE_FRAMES);
  Walker.Aim(Walker.Center(Walker.Find(AName)));
  Walker.RunFrames(1);
  Assert.IsTrue(Walker.Player.Focus.GuiEntity = Walker.Find(AName), string(AName) + ': the focus on its gui');
  Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  Walker.RunFrames(1);
  Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Walker.RunFrames(1);
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin), and
// the air of the bottles he would look for outside.
procedure TTestD3GameCommOutsideWalk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
  if Walker.Player.Air.Airless then
  begin
    Walker.Give('item_aircannister');
    Walker.Give('item_aircannister');
  end;
end;

// An item on the way or an empty clip changes the weapon.
procedure TTestD3GameCommOutsideWalk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

function TTestD3GameCommOutsideWalk.HealthOfMonsters(out ANear: string): Integer;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LDistance: Single;
begin
  Result := 0;
  ANear := '';
  for LIndex := 0 to Walker.Game.NumEntities - 1 do
  begin
    LEntity := Walker.Game.GetEntityByNumber(LIndex);
    if not (LEntity is TD3AI) or LEntity.IsHidden or (LEntity.Health <= 0) then
      Continue;
    Inc(Result, LEntity.Health);
    LDistance := (LEntity.GetPhysics.GetOrigin - Walker.Player.GetPhysics.GetOrigin).Length;
    if LDistance < NEAR_MONSTER then
      ANear := ANear + Format(' %s (%d) at %.0f', [string(LEntity.GetName), LEntity.Health, LDistance]);
  end;
end;

procedure TTestD3GameCommOutsideWalk.Clear(const AStep: string);
var
  LRound, LUseless, LHealth, LBefore, LPlayerHealth: Integer;
  LOver: Boolean;
  LNear: string;
begin
  Resupply;
  LUseless := 0;
  LBefore := HealthOfMonsters(LNear);
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    RaiseMachinegun;
    LPlayerHealth := Walker.Player.Health;
    LOver := Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, AStep + ': the player survives');
    if LOver then
      Break;
    // a monster behind a glass or a grate: neither of the two hurts the other
    LHealth := HealthOfMonsters(LNear);
    if (LHealth = LBefore) and (Walker.Player.Health >= LPlayerHealth) then
      Inc(LUseless)
    else
      LUseless := 0;
    LBefore := LHealth;
    LOver := LUseless >= USELESS_ROUNDS;
    if LOver then
    begin
      Report('out of reach:' + LNear);
      Break;
    end;
    if Walker.Player.Health < WOUNDED_HEALTH then
      Resupply;
  end;
  Assert.IsTrue(LOver, AStep + ': the fight is over');
  Report(AStep);
end;

procedure TTestD3GameCommOutsideWalk.Pass(const ATriggers: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ATriggers do
  begin
    TouchIfThere(LName);
    Clear('after ' + string(LName));
  end;
end;

function TTestD3GameCommOutsideWalk.BottomOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := Walker.Center(AEntity);
  Result.Z := AEntity.GetPhysics.GetAbsBoundsMin.Z;
end;

// A trigger with no floor in it (a shaft): the player falls through it. The physics of the trigger is read in a
// function of its own: a reference kept here would keep the clip of a trigger that is removed.
procedure TTestD3GameCommOutsideWalk.Drop(const ATrigger: AnsiString);
var
  LTrigger: TD3Entity;
begin
  LTrigger := Walker.Find(ATrigger);
  if Assigned(LTrigger) then
  begin
    Walker.Player.Teleport(BottomOf(LTrigger), Walker.Player.ViewAngles, nil);
    Walker.RunFrames(START_FRAMES);
  end;
  Assert.IsNull(Walker.Find(ATrigger), string(ATrigger) + ' touched in the fall');
  Clear('fallen through ' + string(ATrigger));
end;

procedure TTestD3GameCommOutsideWalk.WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  LEnd := Walker.Frames + AMaxFrames;
  while not ACondition() and (Walker.Frames < LEnd) do
  begin
    if Walker.Player.Health < WOUNDED_HEALTH then
      Resupply;
    RaiseMachinegun;
    Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, AStep + ': the player survives the wait');
  end;
  Assert.IsTrue(ACondition(), AStep);
  Report(AStep);
end;

function TTestD3GameCommOutsideWalk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameCommOutsideWalk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
var
  LDoor: AnsiString;
begin
  LDoor := ADoor;
  WaitFighting(string(ADoor) + ' unlocked',
    function: Boolean
    begin
      Result := not IsDoorLocked(LDoor);
    end, AMaxFrames);
end;

function TTestD3GameCommOutsideWalk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

procedure TTestD3GameCommOutsideWalk.ClosePda;
begin
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

// map_commoutside::airlock_main_activate: the key "state" of the first portal is the number of the open door
procedure TTestD3GameCommOutsideWalk.CycleAirlock(const AAirlock: string; const AState: Integer);
var
  LPortal: AnsiString;
begin
  LPortal := AnsiString(AAirlock + '_door1_portal');
  WaitFor(Format('%s: the door %d is open', [AAirlock, AState]),
    function: Boolean
    begin
      Result := Walker.Find(LPortal).SpawnArgs.GetInt('state', '0') = AState;
    end, AIRLOCK_FRAMES);
end;

// map_commoutside_lift.script: sys.onSignal( SIG_BLOCKED ) before every move, sys.clearSignalThread after it. What
// stands on the rails (a dead monster) sends the lift back to the last spot, and the gui has to be used again.
function TTestD3GameCommOutsideWalk.LiftStopsAt(const ASpot: AnsiString): Boolean;
var
  LBefore: TIdVec3;
  LAxis: TIdMat3;
  LFound, LWaitsForABlock: Boolean;
begin
  LFound := (PlaceOf(SLift) - PlaceOf(ASpot)).Length < SPOT_REACH;
  LWaitsForABlock := False;
  WaitFighting('the lift stands',
    function: Boolean
    begin
      LBefore := PlaceOf(SLift);
      LAxis := Walker.Find(SLift).GetPhysics.GetAxis;
      Walker.RunFrames(STILL_FRAMES);
      LWaitsForABlock := LWaitsForABlock or Walker.Find(SLift).HasSignal(D3_SIG_BLOCKED);
      Result := not Walker.Find(SLift).HasSignal(D3_SIG_BLOCKED) and
        ((PlaceOf(SLift) - LBefore).Length < STILL_REACH) and
        ((Walker.Find(SLift).GetPhysics.GetAxis.Rows[0] - LAxis.Rows[0]).Length < STILL_REACH);
    end, RAIL_FRAMES);
  Assert.IsTrue(LFound or LWaitsForABlock, 'a thread waits for the lift to be blocked while it moves');
  Result := (PlaceOf(SLift) - PlaceOf(ASpot)).Length < SPOT_REACH;
  if Result then
    Report('the lift at ' + string(ASpot))
  else
    Report(Format('the lift stands at (%.0f %.0f), not at %s', [PlaceOf(SLift).X, PlaceOf(SLift).Y, string(ASpot)]));
end;

procedure TTestD3GameCommOutsideWalk.CallTheLift(const AStation: Integer; const ASpot: AnsiString);
var
  LPanel: AnsiString;
  LTry: Integer;
begin
  LPanel := AnsiString(Format('callspot%d_conpan', [AStation]));
  // the panel comes up for a player in front of it
  Walker.StandIn(LPanel + '_trigger_up', START_FRAMES);
  for LTry := 1 to LIFT_TRIES do
  begin
    ClickGui(LPanel, 0.78);
    if LiftStopsAt(ASpot) then
      Exit;
  end;
  Assert.Fail('the lift does not come to ' + string(ASpot));
end;

// A monster can throw the player out of the cage: the two rides are judged together
procedure TTestD3GameCommOutsideWalk.CountTheRide;
var
  LFeet, LMin, LMax: TIdVec3;
begin
  LFeet := Walker.Player.GetPhysics.GetOrigin;
  LMin := Walker.Find(SLiftCage).GetPhysics.GetAbsBoundsMin;
  LMax := Walker.Find(SLiftCage).GetPhysics.GetAbsBoundsMax;
  Report(Format('the player at (%.0f %.0f %.0f), the cage from (%.0f %.0f %.0f) to (%.0f %.0f %.0f)', [LFeet.X, LFeet.Y,
    LFeet.Z, LMin.X, LMin.Y, LMin.Z, LMax.X, LMax.Y, LMax.Z]));
  if (LFeet.X > LMin.X) and (LFeet.X < LMax.X) and (LFeet.Y > LMin.Y) and (LFeet.Y < LMax.Y) and
    (LFeet.Z >= LMin.Z) and (LFeet.Z < LMax.Z) then
    Inc(FRides);
end;

function TTestD3GameCommOutsideWalk.PointOnGui(const AName: AnsiString): string;
var
  LTrace: ID3EntityGuiTrace;
  LPoint: TD3GuiPoint;
  LEye: TIdVec3;
begin
  LEye := Walker.Player.View.FirstPersonViewOrigin;
  Assert.IsTrue(Supports(Walker.Game, ID3EntityGuiTrace, LTrace), 'the trace of the guis');
  LPoint := LTrace.GuiTrace(Walker.Find(AName).EntityNumber, LEye, LEye + Walker.Player.ViewAngles.ToForward *
    GUI_REACH);
  Result := Format('%.2f %.2f', [LPoint.X, LPoint.Y]);
end;

procedure TTestD3GameCommOutsideWalk.RideTo(const AButtonY: Single; const ASpot: AnsiString);
var
  LTry: Integer;
begin
  for LTry := 1 to LIFT_TRIES do
  begin
    Assert.IsTrue(Walker.PressKey('func_static_4345', 1, AButtonY, 0.5), 'the button in the cage');
    Report('the button for ' + string(ASpot) + ', pressed at ' + PointOnGui('func_static_4345'));
    if LiftStopsAt(ASpot) then
    begin
      CountTheRide;
      Exit;
    end;
  end;
  Assert.Fail('the lift does not go to ' + string(ASpot));
end;

procedure TTestD3GameCommOutsideWalk.ReportTriggersLeft;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LNames: string;
begin
  LNames := '';
  for LIndex := 0 to Walker.Game.NumEntities - 1 do
  begin
    LEntity := Walker.Game.GetEntityByNumber(LIndex);
    if (LEntity is TD3TriggerMulti) and string(LEntity.GetName).StartsWith('trigger_once') then
      LNames := LNames + ' ' + string(LEntity.GetName);
  end;
  Report('not touched:' + LNames);
end;

procedure TTestD3GameCommOutsideWalk.StartLevel;
begin
  FRides := 0;
  Walker.Start(SCommOutside, START_FRAMES);
  Report('the start of commoutside');
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  Resupply;
  ClosePda;
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameCommOutsideWalk.WalkFirstAirlock;
begin
  Assert.IsFalse(Walker.Player.Air.Airless, 'air behind the closed door');
  ClickGui('func_static_18');
  Walker.RunFrames(DOOR_FRAMES);
  Pass(['trigger_once_115']);
  Assert.IsTrue(Walker.Player.Air.Airless, 'the airlock is open: no air');
  Pass(['rovertrigger1']);
end;

procedure TTestD3GameCommOutsideWalk.WalkSecondAirlock;
begin
  ClickGui('airlock2_door1_gui', OUTER_BUTTON);
  CycleAirlock('airlock2', 1);
  ClickGui('airlock2_innerguiholder', INNER_BUTTON);
  CycleAirlock('airlock2', 2);
  Pass(['trigger_once_76']);
  Assert.IsFalse(Walker.Player.Air.Airless, 'air behind the airlock');
end;

procedure TTestD3GameCommOutsideWalk.WalkMaintenance;
begin
  Pass(['trigger_once_65', 'trigger_once_66', 'trigger_once_67']);
  OpenDoor('func_door_1661');
  Clear('behind func_door_1661');
  Pass(['trigger_once_68', 'trigger_once_79', 'trigger_once_81']);
  ClickGui('func_static_3798');
  Clear('the compartment of func_door_1692');
end;

procedure TTestD3GameCommOutsideWalk.WalkHellDoor;
begin
  Pass(['trigger_once_77', 'trigger_once_59', 'trigger_once_82', 'trigger_once_107', 'trigger_once_78',
    'trigger_once_83', 'trigger_once_90']);
end;

procedure TTestD3GameCommOutsideWalk.WalkTunnel;
begin
  Pass(['trigger_once_118']);
  Drop('trigger_once_119');
  Pass(['trigger_once_60', 'trigger_once_95', 'trigger_once_101', 'trigger_once_4', 'trigger_once_94',
    'trigger_once_84', 'trigger_once_52']);
end;

procedure TTestD3GameCommOutsideWalk.RideTheUnderlift;
begin
  ClickInTheTunnel('airlock_lift_calldown_button');
  WaitFor('the lift of the tunnel is down',
    function: Boolean
    begin
      Result := (PlaceOf(SUnderlift) - PlaceOf('underlift_pos_bottom')).Length < SPOT_REACH;
    end, UNDERLIFT_FRAMES);
  // the hatch closes behind it
  Walker.RunFrames(DOOR_FRAMES);
  ClickGui('underlift_control');
  WaitFor('the lift of the tunnel is up',
    function: Boolean
    begin
      Result := (PlaceOf(SUnderlift) - PlaceOf('underlift_pos_top')).Length < SPOT_REACH;
    end, UNDERLIFT_FRAMES);
  Assert.IsTrue((Walker.Player.GetPhysics.GetOrigin - PlaceOf(SUnderlift)).Length < UNDERLIFT_REACH,
    'the player went with the lift');
  Clear('the top of the lift');
end;

procedure TTestD3GameCommOutsideWalk.WalkStorage;
begin
  Pass(['trigger_once_61', 'trigger_once_53', 'trigger_once_80', 'trigger_once_89', 'trigger_once_93',
    'trigger_once_125', 'rovertrigger2']);
end;

procedure TTestD3GameCommOutsideWalk.WalkChainsawRoom;
begin
  Pass(['trigger_once_102']);
  TouchIfThere('weapon_chainsaw_1');
  Pass(['trigger_once_122']);
  // two sawyers on trigger_count_5, then target_lock_4
  WaitForDoorUnlocked('func_door_1675', LOCK_FRAMES);
  Pass(['trigger_once_123']);
  TouchIfThere('item_pda_2');
  ClosePda;
  OpenDoor('func_door_1675');
  Clear('behind func_door_1675');
end;

procedure TTestD3GameCommOutsideWalk.WalkSpectrum;
begin
  Pass(['trigger_once_72', 'trigger_once_69', 'trigger_once_112']);
  Assert.IsTrue(IsDoorLocked('func_door_17'), 'the door of Holiday is locked');
  ClickGui('func_static_4865');
  WaitForDoorUnlocked('func_door_17', DOOR_FRAMES);
  OpenDoor('func_door_17');
  Pass(['trigger_once_45', 'trigger_once_99', 'trigger_once_98']);
  Assert.IsTrue(IsDoorLocked('da_func_door_24'), 'the dark hallway is locked');
  ClickGui('mal_func_static_1577');
  Pass(['trigger_once_88']);
  WaitForDoorUnlocked('da_func_door_24', SPECTRUM_FRAMES);
  OpenDoor('da_func_door_24');
  Pass(['trigger_once_124', 'trigger_once_120']);
  OpenDoor('da_func_door_5');
  Pass(['trigger_once_127']);
end;

procedure TTestD3GameCommOutsideWalk.WalkBrokenElevator;
begin
  Pass(['trigger_once_48', 'trigger_once_111']);
  Assert.IsTrue(IsDoorLocked('da_func_door_19'), 'the door of the rails is locked');
  Pass(['trigger_once_128']);
  WaitForDoorUnlocked('da_func_door_19', DOOR_FRAMES);
  OpenDoor('da_func_door_19');
  Clear('behind da_func_door_19');
  TouchIfThere('Maintenence Access');
  ClosePda;
end;

procedure TTestD3GameCommOutsideWalk.RideToTheSouth;
begin
  CallTheLift(1, 'lift_spot_13');
  RideTo(STATION_2_BUTTON, 'lift_spot_31');
  Clear('the second station');
end;

procedure TTestD3GameCommOutsideWalk.WalkUpperFloor;
begin
  Pass(['trigger_once_116', 'trigger_once_100', 'trigger_once_34', 'trigger_once_74', 'trigger_once_108']);
  Pass(['trigger_once_41', 'trigger_once_113', 'trigger_once_109', 'trigger_once_110', 'trigger_once_121',
    'trigger_once_117']);
  Assert.IsTrue(IsDoorLocked('da_func_door_2'), 'the door of the third station is locked');
  ClickGui('func_static_3925', 0.66);
  Walker.RunFrames(START_FRAMES);
  Pass(['trigger_once_55']);
  WaitForDoorUnlocked('da_func_door_2', DOOR_FRAMES);
  Pass(['trigger_once_103', 'trigger_once_104']);
end;

procedure TTestD3GameCommOutsideWalk.RideToTheEast;
begin
  CallTheLift(2, 'lift_spot_31');
  RideTo(STATION_3_BUTTON, 'lift_spot_83');
  Assert.IsTrue(FRides > 0, 'the player went with the lift');
  Clear('the third station');
  Pass(['trigger_once_71']);
end;

procedure TTestD3GameCommOutsideWalk.WalkDropFloor;
begin
  OpenDoor('da_func_door_2');
  Clear('behind da_func_door_2');
  Assert.IsTrue(IsDoorLocked('func_door_1678'), 'the door after the floor is locked');
  Pass(['trigger_once_62', 'trigger_once_63']);
  // eleven zombies on trigger_count_3
  WaitForDoorUnlocked('func_door_1678', WAVES_FRAMES);
  OpenDoor('func_door_1678');
  Clear('behind func_door_1678');
end;

procedure TTestD3GameCommOutsideWalk.WalkExit;
begin
  ClickGui('airlock3_door1_gui', OUTER_BUTTON);
  CycleAirlock('airlock3', 1);
  ClickGui('airlock3_innerguiholder', INNER_BUTTON);
  CycleAirlock('airlock3', 2);
  Pass(['trigger_once_75', 'trigger_once_31']);
  Assert.IsTrue(Walker.Player.Air.Airless, 'outside again');
  ClickGui('airlock4_door1_gui', OUTER_BUTTON);
  CycleAirlock('airlock4', 1);
  Clear('the last airlock');
  ReportTriggersLeft;
  // 'time' is of the data: map_commoutside::setup_objects calls it on goofyarm_4, a func_static (the original warns
  // too)
  AssertNoUnsupportedEventsBut(['time']);
  LeaveBy('func_static_4282', SComm1);
end;

procedure TTestD3GameCommOutsideWalk.SuCommOutsideDovrebbeArrivareAComm1SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkFirstAirlock;
  WalkSecondAirlock;
  WalkMaintenance;
  WalkHellDoor;
  WalkTunnel;
  RideTheUnderlift;
  WalkStorage;
  WalkChainsawRoom;
  WalkSpectrum;
  WalkBrokenElevator;
  RideToTheSouth;
  WalkUpperFloor;
  RideToTheEast;
  WalkDropFloor;
  WalkExit;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameCommOutsideWalk);

end.
