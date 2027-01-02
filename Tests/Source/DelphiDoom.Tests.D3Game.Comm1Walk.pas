{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through comm1         }
{                                                                              }
{  game/comm1 on the real data, from the airlock to the gui that loads         }
{  game/recycling1: the garage, the lobby, Engineering, the sentry of the      }
{  communication annex, the satellite control, the distress message, the       }
{  maintenance floor back to the lobby. The message leaves a trigger for       }
{  game/recycling2 (idTarget_LevelTrigger): followed there. Skipped without    }
{  the data.                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Comm1Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.AI, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>The communications (comm1) walked as a player walks it, the message to the fleet included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameComm1Walk = class(TD3LevelWalkSteps)
  strict private
    procedure Click(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure RaiseMachinegun;
    function MonsterInSight(const AClassName: AnsiString): TD3AI;
    function LeaveMonster(const AMonster: TD3AI): Boolean;
    procedure ShootOverShield;
    procedure Clear(const AStep: string);
    procedure Pass(const ATriggers: array of AnsiString);
    procedure PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
    procedure TakePda(const AName: AnsiString);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure OpenDoorNear(const ADoor: AnsiString);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForObjective(const AItem: AnsiString; const AMaxFrames: Integer);
    procedure WaitForLift(const ALift: AnsiString; const AFloor: Single);
    procedure RideLift(const ALift: AnsiString; const AButtonY, AFloor: Single);
    procedure FollowSentryTo(const ADoor: AnsiString);
    procedure StartLevel;
    procedure WalkAirlock;
    procedure WalkGarage;
    procedure WalkSkyway;
    procedure WalkLobby;
    procedure MeetSwann;
    procedure WalkEngineeringDoor;
    procedure WalkPipes;
    procedure WalkDrills;
    procedure WalkMachines;
    procedure WalkAnnex;
    procedure LeadSentry;
    procedure WalkToTheTower;
    procedure SendMessage;
    procedure CrossMachinePit;
    procedure WalkBack;
    procedure WalkExit;
    procedure FollowLevelTrigger;
  public
    /// <summary>
    ///   comm1 from the start to the gui that loads game/recycling1. The player has the weapons that the map keeps for
    ///   a game started on it (the entity <c>devmap</c>); he shoots standing still, so the test gives him health,
    ///   armor and ammunition before and during the fights (<c>Resupply</c>). He sends the message; then
    ///   game/recycling1 is skipped to see the trigger of the message in game/recycling2
    /// </summary>
    [Test]
    procedure SuComm1DovrebbeArrivareARecycling1SeguendoGliScript;
  end;

implementation

uses
  System.Math, DelphiDoom.D3Game.Entity, DelphiDoom.Collision.Types, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SComm1 = 'game/comm1';
  SRecycling1 = 'game/recycling1';
  SRecycling2 = 'recycling2';
  SRecycling2Map = 'maps/game/recycling2';
  SEndLevel = 'open_exit_door';
  SAirlockDoor = 'airlock_door1_left';
  SGarageLift = 'func_elevator_1';
  STowerLift = 'delta_elevator_01';
  SPipesLift = 'translift';
  SMachinesLift = 'func_elevator_2';
  // the entity of the map is a spawner (character::state_Spawner): the gui makes this one
  SSentry = 'comm1_sentry_1_0';
  SExitDoor = 'func_door_1653';
  SExitDoorGui = 'func_static_5310';
  // what target_leveltrigger_2 leaves for recycling2, and what it removes there (map_recycling2::change2)
  SMessageSent = 'bertchange1';
  SMessageSentRemoves = 'btrigger1';
  SMessageSentKeeps = 'btrigger2';
  SShieldClass = 'monster_zsec_shield';
  // above the joint of the neck, where the head of a guard is attached
  HEAD_HEIGHT = 8.0;
  // the key team of the player and of the characters (the monsters are of team 1)
  PLAYER_TEAM = 0;
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 60;
  // as many rounds with no harm to the monster nor to the player
  USELESS_ROUNDS = 2;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 75;
  // airlock_door1_open: 1 s, the locks, then 1.2 s for the 45 degrees
  AIRLOCK_FRAMES = 600;
  AIRLOCK_OPEN_COSINE = 0.75;
  // tim_trigger_relay_1 (2 s) and trigger_relay_63 (12.1 s)
  OBJECTIVE_FRAMES = 1200;
  // the buttons of elevator3floor.gui and elevator3floorpda.gui
  TOP_BUTTON_Y = 0.33;
  MID_BUTTON_Y = 0.50;
  BOTTOM_BUTTON_Y = 0.675;
  LIFT_FRAMES = 1800;
  CROSS_FRAMES = 20;
  // the middle of the player from the face of a door
  DOOR_NEAR = 20.0;
  LIFT_NEAR = 2.0;
  // the origin of the floor of a lift and the feet of the player on it
  LIFT_STANDING_HEIGHT = 60.0;
  GARAGE_FLOOR = -88.0;
  SKYWAY_FLOOR = 224.0;
  MAINTENANCE_FLOOR = -672.0;
  ANNEX_FLOOR = 256.0;
  TOWER_FLOOR = 1536.0;
  PIPES_UPPER_FLOOR = 264.0;
  PIPES_LOWER_FLOOR = -24.0;
  MACHINES_FLOOR = 40.0;
  // the upper button of securitylock.gui: the door of the satellite control
  LOCK_BUTTON_Y = 0.486;
  SWANN_FRAMES = 3600;
  PDA_DOOR_Y = 0.60;
  HATCH_Y = 0.72;
  SENTRY_BUTTON_Y = 0.23;
  SENTRY_FRAMES = 7200;
  // the buttons of commterminal.gui: 17.6 s after the first click
  TERMINAL_ON_FRAMES = 240;
  TERMINAL_FRAMES = 1200;
  TRANSMIT_X = 0.266;
  TRANSMIT_Y = 0.52;
  // trigger_relay_28 (15 s) and trigger_relay_30 (8.7 s)
  MESSAGE_FRAMES = 1800;
  // trigger_relay_39 (2 s), then the door takes 2.75 s
  EXIT_FRAMES = 900;
  CHANGE_FRAMES = 120;

procedure TTestD3GameComm1Walk.Click(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.PressKey(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameComm1Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

// An item on the way or an empty clip changes the weapon: FightOff presses the button every other frame, and the
// barrel of the chaingun never gets to its speed.
procedure TTestD3GameComm1Walk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

// The nearest living monster that the player sees, as FightOff chooses it (every class if AClassName is empty)
function TTestD3GameComm1Walk.MonsterInSight(const AClassName: AnsiString): TD3AI;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LTrace: TCollisionTrace;
  LEye: TIdVec3;
  LDistance, LBest: Single;
begin
  Result := nil;
  LBest := MaxSingle;
  LEye := Walker.Player.View.FirstPersonViewOrigin;
  for LIndex := 0 to Walker.Game.NumEntities - 1 do
  begin
    LEntity := Walker.Game.GetEntityByNumber(LIndex);
    if not (LEntity is TD3AI) or LEntity.IsHidden or (LEntity.Health <= 0) or not LEntity.TakeDamage or
      (TD3AI(LEntity).Team = PLAYER_TEAM) or
      ((AClassName <> '') and (LEntity.SpawnArgs.GetString('classname') <> AClassName)) then
      Continue;
    LDistance := (Walker.Center(LEntity) - LEye).Length;
    if LDistance >= LBest then
      Continue;
    LTrace := Default(TCollisionTrace);
    Walker.Game.GetClip.TracePoint(LTrace, LEye, Walker.Center(LEntity), CONTENTS_SOLID, Walker.Player);
    if LTrace.Fraction >= 1 then
    begin
      LBest := LDistance;
      Result := TD3AI(LEntity);
    end;
  end;
end;

// A monster that he sees but his bullets do not reach, and that does not hurt him (a guard that still waits for its
// trigger behind its shield, one behind a grating): the player shoots what is nearer and goes on.
function TTestD3GameComm1Walk.LeaveMonster(const AMonster: TD3AI): Boolean;
var
  LRange: Single;
  LEnemy: TObject;
  LTrace: TCollisionTrace;
  LEye: TIdVec3;
  LStop: string;
begin
  LEye := Walker.Player.View.FirstPersonViewOrigin;
  LTrace := Default(TCollisionTrace);
  Walker.Game.GetClip.TracePoint(LTrace, LEye, Walker.Center(AMonster), CONTENTS_SOLID or CONTENTS_RENDERMODEL,
    Walker.Player);
  LStop := '';
  if LTrace.Fraction < 1 then
    LStop := string(Walker.Game.GetEntityByNumber(LTrace.C.EntityNum).GetName);
  LEnemy := AMonster.Enemy.GetEnemy;
  LRange := Walker.ShootingRange;
  Walker.ShootingRange := (Walker.Center(AMonster) - LEye).Length - 1;
  try
    Result := Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
  finally
    Walker.ShootingRange := LRange;
  end;
  if Result then
    Walker.Log(Format('%s left: health %d, has an enemy %s, the bullets stop at ''%s''',
      [string(AMonster.GetName), AMonster.Health, BoolToStr(Assigned(LEnemy), True), LStop]));
end;

// FightOff aims at the middle of the body, and the shield of these guards takes every bullet there (damage_scale
// shield 0): a player shoots the head above it.
procedure TTestD3GameComm1Walk.ShootOverShield;
var
  LGuard: TD3AI;
  LFrame: Integer;
  LHeld: Boolean;
begin
  LGuard := MonsterInSight(SShieldClass);
  if not Assigned(LGuard) then
    Exit;
  LHeld := False;
  LFrame := 0;
  while (LFrame < ROUND_FRAMES) and (LGuard.Health > 0) and (Walker.Player.Health > 0) do
  begin
    LHeld := not LHeld;
    Walker.Aim(LGuard.GetHead.GetPhysics.GetOrigin + TIdVec3.Create(0, 0, HEAD_HEIGHT));
    Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LHeld);
    Walker.RunFrames(1);
    Inc(LFrame);
  end;
  Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Walker.Log(Format('over the shield: %d frames, guard %d, player %d', [LFrame, LGuard.Health,
    Walker.Player.Health]));
end;

procedure TTestD3GameComm1Walk.Clear(const AStep: string);
var
  LRound, LUseless, LHealth, LMonsterHealth: Integer;
  LMonster, LLast: TD3AI;
  LOver: Boolean;
begin
  LOver := False;
  LUseless := 0;
  LLast := nil;
  LMonsterHealth := 0;
  Resupply;
  for LRound := 1 to LONG_FIGHT_ROUNDS do
  begin
    RaiseMachinegun;
    LHealth := Walker.Player.Health;
    LOver := Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, AStep + ': the player survives');
    if LOver then
      Break;
    LMonster := MonsterInSight('');
    if Assigned(LMonster) and (LMonster = LLast) and (LMonster.Health = LMonsterHealth) and
      (Walker.Player.Health = LHealth) then
      Inc(LUseless)
    else
      LUseless := 0;
    LLast := LMonster;
    if Assigned(LMonster) then
      LMonsterHealth := LMonster.Health;
    LOver := (LUseless >= USELESS_ROUNDS) and LeaveMonster(LMonster);
    if LOver then
      Break;
    if Walker.Player.Health < WOUNDED_HEALTH then
      Resupply;
    ShootOverShield;
  end;
  Assert.IsTrue(LOver, AStep + ': the fight is over');
  Report(AStep);
end;

procedure TTestD3GameComm1Walk.Pass(const ATriggers: array of AnsiString);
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
procedure TTestD3GameComm1Walk.PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameComm1Walk.TakePda(const AName: AnsiString);
begin
  Touch(AName);
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

function TTestD3GameComm1Walk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

function TTestD3GameComm1Walk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

procedure TTestD3GameComm1Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

// A door with a thin trigger (triggersize 16): OpenDoor stands too far from it. The player goes to its faces.
procedure TTestD3GameComm1Walk.OpenDoorNear(const ADoor: AnsiString);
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
    Walker.Player.Teleport(LFeet, TIdAngles.Create(0, 0, 0), nil);
    if Walker.WaitUntil(
      function: Boolean
      begin
        Result := LDoor.IsOpen;
      end, DOOR_FRAMES div 2) then
      Break;
  end;
  Assert.IsTrue(LDoor.IsOpen, string(ADoor) + ' opened by its trigger');
  Walker.RunFrames(DOOR_FRAMES div 2);
  Report('open ' + string(ADoor));
end;

procedure TTestD3GameComm1Walk.WaitForObjective(const AItem: AnsiString; const AMaxFrames: Integer);
var
  LTitle: AnsiString;
begin
  LTitle := Walker.Find(AItem).SpawnArgs.GetString('objectivetitle');
  WaitFor('the objective of ' + string(AItem),
    function: Boolean
    begin
      Result := HasObjective(LTitle);
    end, AMaxFrames);
end;

procedure TTestD3GameComm1Walk.WaitForLift(const ALift: AnsiString; const AFloor: Single);
begin
  WaitFor(Format('%s at %.0f', [string(ALift), AFloor]),
    function: Boolean
    begin
      Result := Abs(PlaceOf(ALift).Z - AFloor) < LIFT_NEAR;
    end, LIFT_FRAMES);
  // its doors open
  Walker.RunFrames(DOOR_FRAMES);
end;

procedure TTestD3GameComm1Walk.RideLift(const ALift: AnsiString; const AButtonY, AFloor: Single);
begin
  Click(ALift, AButtonY);
  WaitForLift(ALift, AFloor);
  Assert.IsTrue(Abs(Walker.Player.GetPhysics.GetOrigin.Z - AFloor) < LIFT_STANDING_HEIGHT,
    'the player went with ' + string(ALift));
  Clear('out of ' + string(ALift));
end;

procedure TTestD3GameComm1Walk.StartLevel;
begin
  Walker.Start(SComm1, START_FRAMES);
  Report('the start of comm1');
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameComm1Walk.WalkAirlock;
var
  LDoor: TD3Entity;
  LClosed: TIdVec3;
begin
  LDoor := Walker.Find(SAirlockDoor);
  LClosed := LDoor.GetPhysics.GetAxis.Rows[0];
  TouchIfThere('tim_trigger_once_1');
  // trigger_relay_323 calls #str_02680, map_comm1::airlock_door1_open
  Click('func_static_4282');
  WaitFor('the airlock open',
    function: Boolean
    begin
      Result := LDoor.GetPhysics.GetAxis.Rows[0] * LClosed < AIRLOCK_OPEN_COSINE;
    end, AIRLOCK_FRAMES);
  WaitForObjective('item_objective_5', OBJECTIVE_FRAMES);
end;

procedure TTestD3GameComm1Walk.WalkGarage;
begin
  Pass(['trigger_once_111', 'trigger_once_72', 'trigger_once_14', 'trigger_once_56']);
  PassArmed('trigger_once_55', DOOR_FRAMES);
  Click('func_static_4569');
  WaitForLift(SGarageLift, GARAGE_FLOOR);
  RideLift(SGarageLift, TOP_BUTTON_Y, SKYWAY_FLOOR);
end;

procedure TTestD3GameComm1Walk.WalkSkyway;
begin
  Pass(['trigger_once_15', 'trigger_once_51', 'trigger_once_74', 'trigger_once_58', 'trigger_once_73']);
  // maintenance.gui opens the secret panel
  Click('func_static_4689');
  WaitForDoorOpen('skyway_secret_panel', DOOR_FRAMES);
  OpenDoor('func_door_1657');
  Pass(['trigger_once_49']);
end;

procedure TTestD3GameComm1Walk.WalkLobby;
begin
  OpenDoor('func_door_1659');
  Clear('behind func_door_1659');
  Pass(['trigger_once_17', 'trigger_once_24']);
  Assert.IsTrue(IsDoorLocked('func_door_1680'), 'the door of the satellite control is locked');
  // the exit: nothing before the message (outerdoor_locked.gui shows its button when it is triggered)
  Assert.IsTrue(Assigned(Walker.Find('target_leveltrigger_2')), 'target_leveltrigger_2 is there');
  Assert.AreEqual(0, Walker.Player.LevelTriggers.Count, 'no trigger for another level yet');
  Walker.PressKey(SExitDoorGui, 1, 0.5, 0.5);
  Walker.RunFrames(EXIT_FRAMES div 2);
  Assert.IsFalse((Walker.Find(SExitDoor) as TD3Door).IsOpen, 'the exit is closed before the message');
  Click('tim_func_static_2418', LOCK_BUTTON_Y);
  // trigger_relay_41 (2 s), trigger_relay_308 (1.5 s): the lights, the monsters, trigger_once_57
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the lobby');
  PassArmed('trigger_once_57', OBJECTIVE_FRAMES);
  Assert.IsFalse(IsDoorLocked('func_door_1680'), 'the gui unlocks it');
  OpenDoor('func_door_1680');
  Clear('behind func_door_1680');
end;

procedure TTestD3GameComm1Walk.MeetSwann;
begin
  OpenDoor('func_door_1663');
  Touch('tim_trigger_once_5');
  Clear('the satellite control');
  TouchIfThere('trigger_once_91');
  // trigger_aftertheyleave, at the end of their way, calls the guards and arms trigger_once_92
  PassArmed('trigger_once_92', SWANN_FRAMES);
  Pass(['trigger_once_27']);
  TakePda('item_pda_1');
  Pass(['trigger_once_89', 'trigger_once_80']);
  WaitForObjective('item_objective_headtotower', OBJECTIVE_FRAMES);
  PassArmed('trigger_once_94', OBJECTIVE_FRAMES);
  OpenDoor('func_door_1667');
  PassArmed('trigger_once_62', DOOR_FRAMES);
  Pass(['trigger_once_90']);
  Assert.IsNull(Walker.Find('char_swann_1'), 'Swann has left');
  Assert.IsNull(Walker.Find('char_campbell_bfg_1'), 'Campbell has left');
  PassArmed('trigger_once_70', DOOR_FRAMES);
  PassArmed('trigger_once_71', DOOR_FRAMES);
end;

procedure TTestD3GameComm1Walk.WalkEngineeringDoor;
begin
  PassArmed('trigger_once_60', DOOR_FRAMES);
  Pass(['trigger_once_61']);
  Assert.IsTrue(IsDoorLocked('func_door_1671'), 'the door of Engineering is locked');
  // pda_door.gui: the PDA of Seamus Blake
  Click('func_static_4383', PDA_DOOR_Y);
  Assert.IsFalse(IsDoorLocked('func_door_1671'), 'the PDA unlocks it');
  OpenDoor('func_door_1671');
  Pass(['trigger_once_45', 'trigger_once_63']);
  OpenDoor('func_door_1681');
  Pass(['trigger_once_81', 'trigger_once_65']);
end;

procedure TTestD3GameComm1Walk.WalkPipes;
begin
  Click('mal_func_static_2942');
  WaitForLift(SPipesLift, PIPES_UPPER_FLOOR);
  RideLift(SPipesLift, 0.5, PIPES_LOWER_FLOOR);
  Pass(['trigger_once_19', 'trigger_once_18']);
  OpenDoor('func_door_1683');
  Clear('behind func_door_1683');
  Pass(['trigger_once_21']);
  OpenDoor('func_door_1691');
  Pass(['trigger_once_39', 'trigger_once_95']);
  Click('func_static_5159', HATCH_Y);
  WaitForDoorOpen('func_door_1731', DOOR_FRAMES);
end;

procedure TTestD3GameComm1Walk.WalkDrills;
begin
  Pass(['trigger_once_97']);
  PassArmed('trigger_once_96', DOOR_FRAMES);
  Pass(['trigger_once_52']);
  PassArmed('trigger_once_98', DOOR_FRAMES);
  PassArmed('trigger_once_99', DOOR_FRAMES);
  OpenDoor('func_door_1685');
  Pass(['trigger_once_54', 'trigger_once_46']);
  OpenDoorNear('func_door_1703');
  Clear('behind func_door_1703');
  Touch('trigger_once_76');
  Clear('after trigger_once_76');
  WaitFor('func_door_1703 unlocked',
    function: Boolean
    begin
      Result := not IsDoorLocked('func_door_1703');
    end, AIRLOCK_FRAMES);
  OpenDoor('func_door_1687');
  Pass(['trigger_once_16', 'trigger_once_106']);
end;

procedure TTestD3GameComm1Walk.WalkMachines;
begin
  OpenDoor('func_door_1675');
  Pass(['trigger_once_107', 'trigger_once_108']);
  Click('func_static_4793');
  WaitForLift(SMachinesLift, MACHINES_FLOOR);
  RideLift(SMachinesLift, 0.5, PIPES_UPPER_FLOOR);
  Pass(['trigger_once_66', 'trigger_once_102']);
  OpenDoor('func_door_1711');
  Clear('behind func_door_1711');
end;

procedure TTestD3GameComm1Walk.WalkAnnex;
begin
  Pass(['trigger_once_115']);
  OpenDoor('func_door_1689');
  Pass(['trigger_once_68', 'trigger_once_22']);
  OpenDoor('func_door_1707');
  Pass(['trigger_once_114', 'trigger_once_112']);
end;

procedure TTestD3GameComm1Walk.FollowSentryTo(const ADoor: AnsiString);
begin
  Resupply;
  RaiseMachinegun;
  Assert.IsTrue(Walker.Follow(SSentry,
    function: Boolean
    begin
      if Walker.Player.Health < WOUNDED_HEALTH then
        Resupply;
      Result := not IsDoorLocked(ADoor);
    end, SENTRY_FRAMES), 'the sentry unlocks ' + string(ADoor));
  Report('the sentry unlocks ' + string(ADoor));
end;

procedure TTestD3GameComm1Walk.LeadSentry;
var
  LDoor: AnsiString;
begin
  for LDoor in TArray<AnsiString>.Create('func_door_1709', 'func_door_1721', 'func_door_1720', 'func_door_1713') do
    Assert.IsTrue(IsDoorLocked(LDoor), string(LDoor) + ' waits for the sentry');
  Click('func_static_4764', SENTRY_BUTTON_Y);
  WaitFor('the sentry is out',
    function: Boolean
    begin
      Result := Assigned(Walker.Find(SSentry));
    end, DOOR_FRAMES);
  FollowSentryTo('func_door_1709');
  FollowSentryTo('func_door_1721');
  FollowSentryTo('func_door_1720');
  FollowSentryTo('func_door_1713');
end;

procedure TTestD3GameComm1Walk.WalkToTheTower;
begin
  OpenDoor('func_door_1713');
  Pass(['trigger_once_23', 'trigger_once_79']);
  OpenDoor('func_door_1717');
  Pass(['trigger_once_43']);
  Click('mal_func_static_1577');
  WaitForLift(STowerLift, ANNEX_FLOOR);
  // the lift passes through tim_trigger_once_10, that arms the break of the floor below
  RideLift(STowerLift, TOP_BUTTON_Y, TOWER_FLOOR);
  Assert.IsNull(Walker.Find('tim_trigger_once_10'), 'tim_trigger_once_10 touched in the lift');
  TakePda('item_pda_2');
  OpenDoor('func_door_1740');
  OpenDoor('func_door_1732');
  Pass(['trigger_once_84']);
end;

procedure TTestD3GameComm1Walk.SendMessage;
var
  LTriggers: TArray<AnsiString>;
begin
  Touch('tim_trigger_once_6');
  Walker.RunFrames(TERMINAL_ON_FRAMES);
  Click('func_static_5152');
  Walker.RunFrames(TERMINAL_FRAMES);
  Click('func_static_5152', TRANSMIT_Y, TRANSMIT_X);
  Walker.RunFrames(TALK_FRAMES);
  LTriggers := Walker.Player.LevelTriggers.TriggersOf(SRecycling2);
  Assert.AreEqual(1, Integer(Length(LTriggers)), 'target_leveltrigger_2 leaves one trigger');
  Assert.AreEqual(SMessageSent, string(LTriggers[0]), 'for the message sent');
  WaitForObjective('item_objective_4', MESSAGE_FRAMES);
  Clear('the satellite control of the tower');
end;

// trigger_once_41 is over the pit of the machine that runs on its rail (oval_main, damage 100): TouchTrigger looks for
// a floor under the trigger and finds the bottom of the pit. The player is put at the height of the doors.
procedure TTestD3GameComm1Walk.CrossMachinePit;
var
  LFeet: TIdVec3;
begin
  LFeet := PlaceOf('trigger_once_41');
  LFeet.Z := Walker.Find('func_door_1729').GetPhysics.GetAbsBoundsMin.Z + 1;
  Walker.Player.Teleport(LFeet, TIdAngles.Create(0, 0, 0), nil);
  Assert.IsTrue(Walker.WaitUntil(
    function: Boolean
    begin
      Result := not Assigned(Walker.Find('trigger_once_41'));
    end, CROSS_FRAMES), 'trigger_once_41 touched');
  Report(Format('over the pit, the feet from %.0f to %.0f', [LFeet.Z, Walker.Player.GetPhysics.GetOrigin.Z]));
end;

procedure TTestD3GameComm1Walk.WalkBack;
begin
  RideLift(STowerLift, MID_BUTTON_Y, ANNEX_FLOOR);
  // the floor breaks: the way back is the maintenance floor, whose button asks for the PDA of the tower
  PassArmed('trigger_once_26', DOOR_FRAMES);
  Click('mal_func_static_1577');
  WaitForLift(STowerLift, ANNEX_FLOOR);
  RideLift(STowerLift, BOTTOM_BUTTON_Y, MAINTENANCE_FLOOR);
  Pass(['trigger_once_40', 'trigger_once_85']);
  OpenDoor('func_door_1729');
  CrossMachinePit;
  OpenDoor('func_door_1727');
  Clear('after trigger_once_41');
  Pass(['trigger_once_104', 'trigger_once_105']);
  Click('func_static_4570');
  WaitForLift(SGarageLift, MAINTENANCE_FLOOR);
  RideLift(SGarageLift, TOP_BUTTON_Y, SKYWAY_FLOOR);
  PassArmed('trigger_once_87', DOOR_FRAMES);
end;

procedure TTestD3GameComm1Walk.WalkExit;
begin
  Clear('the lobby again');
  Click(SExitDoorGui);
  WaitForDoorOpen(SExitDoor, EXIT_FRAMES);
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the airlock of the exit');
  AssertNoUnsupportedEventsBut([]);
  LeaveBy('func_static_5309', SRecycling1);
end;

procedure TTestD3GameComm1Walk.FollowLevelTrigger;
begin
  Assert.AreEqual(1, Integer(Length(Walker.Player.LevelTriggers.TriggersOf(SRecycling2))), 'carried to recycling1');
  // recycling1 is not walked here: only its end
  Walker.Find(SEndLevel).PostEventMS(Walker.Game.GetEvents.Activate, 0, [TD3Entity.EntityArg(Walker.Player)]);
  WaitFor('recycling2 runs',
    function: Boolean
    begin
      Result := string(Walker.Engine.Session.MapName) = SRecycling2Map;
    end, CHANGE_FRAMES);
  Walker.RunFrames(CHANGE_FRAMES);
  Assert.IsNull(Walker.Find(SMessageSentRemoves), 'bertchange1 was activated: map_recycling2::change2 removes it');
  Assert.IsNotNull(Walker.Find(SMessageSentKeeps), 'bertchange2 was not');
  Report('the trigger of comm1 in recycling2');
end;

procedure TTestD3GameComm1Walk.SuComm1DovrebbeArrivareARecycling1SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkAirlock;
  WalkGarage;
  WalkSkyway;
  WalkLobby;
  MeetSwann;
  WalkEngineeringDoor;
  WalkPipes;
  WalkDrills;
  WalkMachines;
  WalkAnnex;
  LeadSentry;
  WalkToTheTower;
  SendMessage;
  WalkBack;
  WalkExit;
  FollowLevelTrigger;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameComm1Walk);

end.
