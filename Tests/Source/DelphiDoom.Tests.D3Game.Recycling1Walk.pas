{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through recycling1    }
{                                                                              }
{  game/recycling1 on the real data, from the airlock to the gui that loads    }
{  game/recycling2: the skybridge that breaks, the first airlock, the          }
{  revenant, the lift, the pumps, the valve of the nukage, the caves, the      }
{  second airlock, the outside. Skipped without the data.                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Recycling1Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>The recycling sector 1 walked as a player walks it, the valve of the nukage included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameRecycling1Walk = class(TD3LevelWalkSteps)
  strict private
    FObjective: AnsiString;
    procedure Click(const AName: AnsiString; const AButtonY: Single = 0.5);
    procedure Resupply;
    procedure RaiseMachinegun;
    function HealthOfMonsters(out ANear: string): Integer;
    function NextBarrel: TD3Entity;
    procedure ShootBarrels;
    procedure Clear(const AStep: string);
    procedure Pass(const ATriggers: array of AnsiString);
    function BottomOf(const AEntity: TD3Entity): TIdVec3;
    procedure Drop(const ATrigger: AnsiString);
    procedure WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure TakeArmor(const AName: AnsiString);
    procedure PassDoor(const ADoor: AnsiString);
    procedure OpenDoorNear(const ADoor: AnsiString);
    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure CycleAirlock(const AAirlock: string; const AState: Integer);
    procedure WaitForLift(const AFloor: Single);
    procedure ReportTriggersLeft;
    procedure StartLevel;
    procedure WalkSkybridge;
    procedure WalkFirstAirlock;
    procedure WalkHall;
    procedure MeetRevenant;
    procedure WalkWalkways;
    procedure WalkUpperHall;
    procedure RideLift;
    procedure WalkPumps;
    procedure WalkTanks;
    procedure WalkPlatforms;
    procedure BreakPipe;
    procedure WalkLadder;
    procedure StopNukage;
    procedure WalkBack;
    procedure WalkCaves;
    procedure WalkToxin;
    procedure WalkSecondAirlock;
    procedure WalkExit;
  public
    /// <summary>
    ///   recycling1 from the start to the gui that loads game/recycling2. The player has the weapons that the map
    ///   keeps for a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him
    ///   health, armor, ammunition and air before and during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuRecycling1DovrebbeArrivareARecycling2SeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Game.ExplodingBarrel, DelphiDoom.D3Game.Trigger.Multi, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SRecycling1 = 'game/recycling1';
  SRecycling2 = 'game/recycling2';
  SLift = 'elev1';
  SRevenantDoor = 'func_door_1650';
  SWalkwayDoor = 'func_door_1651';
  SUpperDoor = 'func_door_1636';
  SLadderDoor = 'func_door_1644';
  SCaveDoor = 'func_door_1645';
  SScratch = 'damage_painTrigger';
  SPipe = 'func_damagable_1';
  SObjective = 'item_objective_1';
  SExitDoor = 'func_door_1653';
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 60;
  QUIET_FRAMES = 90;
  // the rounds of a fight that hurts nobody, and the monsters that it tells of
  USELESS_ROUNDS = 3;
  NEAR_MONSTER = 1024.0;
  WOUNDED_HEALTH = 75;
  // the radius of damage_explodingbarrel is 140
  BARREL_NEAR = 200.0;
  BARREL_FAR = 500.0;
  BARREL_SHOTS = 4;
  BARREL_FRAMES = 30;
  // the locks (1 s), the braces (0.75 s), the doors (1.2 s), a door closed first
  AIRLOCK_FRAMES = 900;
  // the big button of airlock_outer.gui and the one of airlock_inner.gui
  OUTER_BUTTON = 0.36;
  INNER_BUTTON = 0.36;
  // rec1_relay_256 and rec1_relay_216 (2 s each), then the door takes 2.75 s
  EXIT_FRAMES = 900;
  LOCK_FRAMES = 3600;
  // the middle of the player from the face of a door
  DOOR_NEAR = 20.0;
  // the floors of elev1, half a minute for a way of 6 s
  LIFT_FRAMES = 1800;
  LIFT_NEAR = 2.0;
  IMPS_FRAMES = 360;
  TOP_FLOOR = 160.0;
  BOTTOM_FLOOR = -640.0;
  // the origin of elev1 and the feet of the player on it
  LIFT_STANDING_HEIGHT = 80.0;
  // the lower arrow of liftmove_opendoor.gui; the button of floodpump1.gui and the one of ladder.gui
  LIFT_BUTTON = 0.75;
  VALVE_BUTTON = 0.80;
  LADDER_BUTTON = 0.45;
  SHOT_FRAMES = 240;

procedure TTestD3GameRecycling1Walk.Click(const AName: AnsiString; const AButtonY: Single);
begin
  Assert.IsTrue(Walker.PressKey(AName, 1, AButtonY, 0.5), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin), and
// the air of the bottles he would look for outside.
procedure TTestD3GameRecycling1Walk.Resupply;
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
procedure TTestD3GameRecycling1Walk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

function TTestD3GameRecycling1Walk.HealthOfMonsters(out ANear: string): Integer;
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

// A barrel that the player sees, far enough from him and near enough to blow up under the next rocket
function TTestD3GameRecycling1Walk.NextBarrel: TD3Entity;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LTrace: TCollisionTrace;
  LEye: TIdVec3;
  LDistance: Single;
begin
  LEye := Walker.Player.View.FirstPersonViewOrigin;
  for LIndex := 0 to Walker.Game.NumEntities - 1 do
  begin
    LEntity := Walker.Game.GetEntityByNumber(LIndex);
    if not (LEntity is TD3ExplodingBarrel) or LEntity.IsHidden or (LEntity.Health <= 0) then
      Continue;
    LDistance := (Walker.Center(LEntity) - LEye).Length;
    if (LDistance < BARREL_NEAR) or (LDistance > BARREL_FAR) then
      Continue;
    LTrace := Default(TCollisionTrace);
    Walker.Game.GetClip.TracePoint(LTrace, LEye, Walker.Center(LEntity), CONTENTS_SOLID or CONTENTS_RENDERMODEL,
      Walker.Player);
    if (LTrace.Fraction >= 1) or (Walker.Game.GetEntityByNumber(LTrace.C.EntityNum) = LEntity) then
      Exit(LEntity);
  end;
  Result := nil;
end;

// damage_explodingbarrel takes 300: a player shoots the barrels before he stands by them in a fight
procedure TTestD3GameRecycling1Walk.ShootBarrels;
var
  LBarrel: TD3Entity;
  LShot: Integer;
begin
  for LShot := 1 to BARREL_SHOTS do
  begin
    LBarrel := NextBarrel;
    if not Assigned(LBarrel) then
      Exit;
    Walker.Fight(LBarrel.GetName, BARREL_FRAMES);
    Walker.RunFrames(BARREL_FRAMES);
  end;
end;

procedure TTestD3GameRecycling1Walk.Clear(const AStep: string);
var
  LRound, LUseless, LHealth, LBefore, LPlayerHealth: Integer;
  LOver: Boolean;
  LNear: string;
begin
  Resupply;
  LOver := False;
  LUseless := 0;
  LBefore := HealthOfMonsters(LNear);
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    RaiseMachinegun;
    ShootBarrels;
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

procedure TTestD3GameRecycling1Walk.Pass(const ATriggers: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ATriggers do
  begin
    TouchIfThere(LName);
    Clear('after ' + string(LName));
  end;
end;

function TTestD3GameRecycling1Walk.BottomOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := Walker.Center(AEntity);
  Result.Z := AEntity.GetPhysics.GetAbsBoundsMin.Z;
end;

// A trigger with no floor in it: the player falls through it. The physics of the trigger is read in a function of its
// own: a reference kept here would keep the clip of a trigger that is removed.
procedure TTestD3GameRecycling1Walk.Drop(const ATrigger: AnsiString);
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

procedure TTestD3GameRecycling1Walk.WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
var
  LEnd, LHealth: Integer;
  LNear: string;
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
  if not ACondition() then
  begin
    LHealth := HealthOfMonsters(LNear);
    Report(Format('%s: not yet, monsters %d:%s', [AStep, LHealth, LNear]));
  end;
  Assert.IsTrue(ACondition(), AStep);
  Report(AStep);
end;

function TTestD3GameRecycling1Walk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameRecycling1Walk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameRecycling1Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

// A player with all his armor does not take another (idPlayer::Give): a scratch first
procedure TTestD3GameRecycling1Walk.TakeArmor(const AName: AnsiString);
begin
  Walker.Player.Damage(nil, nil, TIdVec3.Create(0, 0, 0), SScratch, 1, 0);
  Touch(AName);
end;

procedure TTestD3GameRecycling1Walk.PassDoor(const ADoor: AnsiString);
begin
  OpenDoor(ADoor);
  Clear('behind ' + string(ADoor));
end;

// A door with a thin trigger (triggersize 16): OpenDoor stands too far from it. The player goes to its faces.
procedure TTestD3GameRecycling1Walk.OpenDoorNear(const ADoor: AnsiString);
var
  LDoor: TD3Door;
  LHalf, LSide, LFeet: TIdVec3;
  LTry: Integer;
begin
  LDoor := Walker.Find(ADoor) as TD3Door;
  LHalf := (LDoor.GetPhysics.GetAbsBoundsMax - LDoor.GetPhysics.GetAbsBoundsMin) * 0.5;
  LSide := TIdVec3.Create(LHalf.X + DOOR_NEAR, 0, 0);
  if LHalf.Y < LHalf.X then
    LSide := TIdVec3.Create(0, LHalf.Y + DOOR_NEAR, 0);
  for LTry := 0 to 1 do
  begin
    LFeet := Walker.Center(LDoor) + LSide * (1 - 2 * LTry);
    LFeet.Z := LDoor.GetPhysics.GetAbsBoundsMin.Z + 1;
    Walker.Player.Teleport(LFeet, Walker.Player.ViewAngles, nil);
    if Walker.WaitUntil(
      function: Boolean
      begin
        Result := LDoor.IsOpen;
      end, DOOR_FRAMES div 2) then
      Break;
  end;
  Assert.IsTrue(LDoor.IsOpen, string(ADoor) + ' opened by its trigger');
  Clear('behind ' + string(ADoor));
end;

function TTestD3GameRecycling1Walk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

// map_recycling1::airlock_main_activate: the key "state" of the first portal is the number of the open door
procedure TTestD3GameRecycling1Walk.CycleAirlock(const AAirlock: string; const AState: Integer);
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

procedure TTestD3GameRecycling1Walk.WaitForLift(const AFloor: Single);
begin
  WaitFighting(Format('%s at %.0f', [SLift, AFloor]),
    function: Boolean
    begin
      Result := Abs(PlaceOf(SLift).Z - AFloor) < LIFT_NEAR;
    end, LIFT_FRAMES);
  // its doors open
  Walker.RunFrames(DOOR_FRAMES);
  Report(Format('the lift at %s, the player at %s', [string(PlaceOf(SLift).ToString(0)),
    string(Walker.Player.GetPhysics.GetOrigin.ToString(0))]));
end;

procedure TTestD3GameRecycling1Walk.ReportTriggersLeft;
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

procedure TTestD3GameRecycling1Walk.StartLevel;
begin
  Walker.Start(SRecycling1, START_FRAMES);
  Report('the start of recycling1');
  FObjective := Walker.Find(SObjective).SpawnArgs.GetString('objectivetitle');
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameRecycling1Walk.WalkSkybridge;
begin
  WaitForDoorOpen('rec1_door_444', EXIT_FRAMES);
  Assert.IsFalse(Walker.Player.Air.Airless, 'air before the bridge breaks');
  Pass(['trigger_once_84']);
  Assert.IsTrue(Walker.Player.Air.Airless, 'the bridge is broken: no air');
  Drop('trigger_once_90');
  Pass(['trigger_once_91']);
end;

procedure TTestD3GameRecycling1Walk.WalkFirstAirlock;
begin
  Click('airlock_door1_gui', OUTER_BUTTON);
  CycleAirlock('airlock', 1);
  Click('airlock_innerguiholder', INNER_BUTTON);
  CycleAirlock('airlock', 2);
  // the trigger behind it closes it again
  Pass(['trigger_once_34']);
  CycleAirlock('airlock', 1);
  Assert.IsFalse(Walker.Player.Air.Airless, 'air behind the airlock');
end;

procedure TTestD3GameRecycling1Walk.WalkHall;
begin
  Assert.IsTrue(IsDoorLocked(SRevenantDoor), 'the door after the hall is locked');
  Pass(['trigger_once_30', 'trigger_once_68', 'trigger_once_66', 'trigger_once_18']);
  // five monsters on trigger_count_1, then target_lock_2
  WaitForDoorUnlocked(SRevenantDoor, LOCK_FRAMES);
end;

procedure TTestD3GameRecycling1Walk.MeetRevenant;
begin
  PassDoor(SRevenantDoor);
  Touch('trigger_once_62');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES, 0), 'the revenant has come');
  Clear('the revenant');
  Assert.IsTrue(IsDoorLocked(SRevenantDoor), 'the way back is locked');
  TouchIfThere('trigger_once_116');
end;

procedure TTestD3GameRecycling1Walk.WalkWalkways;
begin
  Pass(['trigger_once_69', 'trigger_once_75', 'trigger_once_115', 'trigger_once_63', 'trigger_once_54']);
  // the two revenants on trigger_count_5, then target_lock_3
  WaitForDoorUnlocked(SWalkwayDoor, LOCK_FRAMES);
  PassDoor(SWalkwayDoor);
end;

procedure TTestD3GameRecycling1Walk.WalkUpperHall;
begin
  Pass(['trigger_once_53', 'trigger_once_74']);
  // three monsters on trigger_count_2
  WaitForDoorUnlocked(SUpperDoor, LOCK_FRAMES);
  PassDoor(SUpperDoor);
  Pass(['trigger_once_33', 'trigger_once_93']);
  // trigger_relay_47 (5 s) makes the last one of them come
  Walker.RunFrames(IMPS_FRAMES);
  Clear('the hall of the lift');
  Walker.StandIn('ammo_clip_large_4', 1);
  Clear('by the lift');
end;

procedure TTestD3GameRecycling1Walk.RideLift;
begin
  Click('func_static_1511');
  WaitForLift(TOP_FLOOR);
  Clear('the lift has come');
  Click(SLift, LIFT_BUTTON);
  Report(Format('the player at %s', [string(Walker.Player.GetPhysics.GetOrigin.ToString(0))]));
  WaitForLift(BOTTOM_FLOOR);
  Assert.IsTrue(Abs(Walker.Player.GetPhysics.GetOrigin.Z - BOTTOM_FLOOR) < LIFT_STANDING_HEIGHT,
    'the player went with the lift');
  Assert.IsNull(Walker.Find('trigger_once_94'), 'trigger_once_94 touched in the lift');
  Assert.IsNull(Walker.Find('trigger_once_31'), 'trigger_once_31 touched in the lift');
  Clear('out of the lift');
  TouchIfThere('trigger_once_106');
end;

procedure TTestD3GameRecycling1Walk.WalkPumps;
begin
  Pass(['trigger_once_28', 'trigger_once_64', 'trigger_once_57', 'trigger_once_65']);
  TakeArmor('item_armor_security_1');
  Clear('the imps of the armor');
  Pass(['trigger_once_95', 'trigger_once_27']);
  PassDoor('func_door_1628');
end;

procedure TTestD3GameRecycling1Walk.WalkTanks;
begin
  Pass(['trigger_once_29', 'trigger_once_41', 'trigger_once_86', 'trigger_once_76', 'trigger_once_24',
    'trigger_once_72', 'trigger_once_25', 'trigger_once_56', 'trigger_once_73']);
end;

procedure TTestD3GameRecycling1Walk.WalkPlatforms;
begin
  Pass(['trigger_once_109', 'trigger_once_77', 'trigger_once_2']);
  PassDoor('func_door_1631');
  Pass(['trigger_once_23', 'trigger_once_55', 'trigger_once_87']);
  PassDoor('func_door_1640');
  Assert.IsFalse(HasObjective(FObjective), 'no objective yet');
  Pass(['trigger_once_1']);
  Assert.IsTrue(HasObjective(FObjective), 'the objective');
  Pass(['trigger_once_104', 'trigger_once_98', 'trigger_once_45', 'trigger_once_39']);
end;

// idDamagable with one of health: a shot breaks it, its relay lights the fire (trigger_hurt_2)
procedure TTestD3GameRecycling1Walk.BreakPipe;
begin
  Assert.IsTrue(Walker.Fight(SPipe, SHOT_FRAMES), 'the pipe is broken');
  Assert.IsFalse(Walker.Find(SPipe).TakeDamage, 'the pipe breaks once');
  WaitFor('the pipe burns',
    function: Boolean
    begin
      Result := Walker.Find('pipe_whole').IsHidden and not Walker.Find('pipe_burst').IsHidden;
    end, DOOR_FRAMES);
end;

procedure TTestD3GameRecycling1Walk.WalkLadder;
begin
  Pass(['trigger_once_99', 'trigger_once_78']);
  Assert.IsTrue(IsDoorLocked(SLadderDoor), 'the door of the upper floor is locked');
  Pass(['trigger_once_35']);
  WaitForDoorUnlocked(SLadderDoor, DOOR_FRAMES);
  PassDoor(SLadderDoor);
  Pass(['trigger_once_92']);
  TouchIfThere('item_pda_13');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Click('func_static_3867', LADDER_BUTTON);
  WaitFor('the ladder is down',
    function: Boolean
    begin
      Result := (PlaceOf('ladder1') - PlaceOf('ladder_down')).Length < LIFT_NEAR;
    end, LIFT_FRAMES);
  Pass(['trigger_once_38', 'trigger_once_100', 'trigger_once_40']);
end;

procedure TTestD3GameRecycling1Walk.StopNukage;
begin
  Assert.IsTrue(IsDoorLocked(SCaveDoor), 'the door of the caves is locked');
  Click('func_static_1524', VALVE_BUTTON);
  WaitForDoorUnlocked(SCaveDoor, DOOR_FRAMES);
  WaitFor('the objective is done',
    function: Boolean
    begin
      Result := not HasObjective(FObjective);
    end, DOOR_FRAMES);
end;

procedure TTestD3GameRecycling1Walk.WalkBack;
begin
  Pass(['trigger_once_108', 'trigger_once_110', 'trigger_once_111', 'trigger_once_59', 'trigger_once_42']);
  PassDoor(SCaveDoor);
  Pass(['trigger_once_36']);
  TouchIfThere('ammo_belt_small_2');
  Clear('the imps of the ammunition');
  Pass(['trigger_once_102']);
end;

procedure TTestD3GameRecycling1Walk.WalkCaves;
begin
  Pass(['trigger_once_103', 'trigger_once_9', 'trigger_once_113']);
  PassDoor('func_door_1632');
  Pass(['trigger_once_44', 'trigger_once_12', 'trigger_once_13', 'trigger_once_85', 'trigger_once_51',
    'trigger_once_82', 'trigger_once_83']);
end;

procedure TTestD3GameRecycling1Walk.WalkToxin;
begin
  PassDoor('func_door_1634');
  Pass(['trigger_once_14', 'trigger_once_88', 'trigger_once_89', 'trigger_once_50']);
  PassDoor('func_door_1638');
  Pass(['trigger_once_46', 'trigger_once_52', 'trigger_once_21']);
  OpenDoorNear('func_door_1649');
end;

procedure TTestD3GameRecycling1Walk.WalkSecondAirlock;
begin
  Click('airlock2_door2_gui', OUTER_BUTTON);
  CycleAirlock('airlock2', 2);
  Click('func_static_3817', INNER_BUTTON);
  CycleAirlock('airlock2', 1);
end;

procedure TTestD3GameRecycling1Walk.WalkExit;
begin
  Pass(['trigger_once_107', 'trigger_once_81', 'trigger_once_114']);
  Assert.IsTrue(Walker.Player.Air.Airless, 'outside again');
  Click('func_static_5310');
  WaitForDoorOpen(SExitDoor, EXIT_FRAMES);
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the airlock of the exit');
  ReportTriggersLeft;
  AssertNoUnsupportedEventsBut([]);
  LeaveBy('func_static_5309', SRecycling2);
end;

procedure TTestD3GameRecycling1Walk.SuRecycling1DovrebbeArrivareARecycling2SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkSkybridge;
  WalkFirstAirlock;
  WalkHall;
  MeetRevenant;
  WalkWalkways;
  WalkUpperHall;
  RideLift;
  WalkPumps;
  WalkTanks;
  WalkPlatforms;
  BreakPipe;
  WalkLadder;
  StopNukage;
  WalkBack;
  WalkCaves;
  WalkToxin;
  WalkSecondAirlock;
  WalkExit;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameRecycling1Walk);

end.
