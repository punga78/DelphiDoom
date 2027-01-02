{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through recycling2    }
{                                                                              }
{  game/recycling2 on the real data, from the airlock to the gui that loads    }
{  game/monorail: the pump of Betruger, the storage corridors, the gas vent,   }
{  the lift, the mancubus room, the cage, the toxic room. The two choices of   }
{  comm1 (the message sent or cancelled) and a game started on the map, with   }
{  no choice, in the first room. Skipped without the data.                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Recycling2Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.AI, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>The recycling sector 2 walked as a player does, and its first room after each choice of comm1</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameRecycling2Walk = class(TD3LevelWalkSteps)
  strict private
    procedure Click(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure RaiseMachinegun;
    function MonsterInSight: TD3AI;
    function LeaveMonster(const AMonster: TD3AI): Boolean;
    procedure Clear(const AStep: string);
    procedure ShootBarrelsNear(const AName: AnsiString);
    procedure Pass(const ATriggers: array of AnsiString);
    procedure PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
    procedure TakePda(const AName: AnsiString);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    procedure WaitForObjective(const AItem: AnsiString);
    function PlaceOf(const AName: AnsiString): TIdVec3;
    procedure OpenDoorNear(const ADoor: AnsiString);
    procedure WaitForLift(const ALift: AnsiString; const AFloor: Single);
    function AimAtMiddleOf(const AGui: AnsiString): Boolean;
    procedure RideLift(const ALift: AnsiString; const APlace: TIdVec3; const AFloor: Single);
    procedure TakeWeapons;
    procedure StartLevel;
    procedure AssertChoiceIsThere(const AIsSent, AIsCancelled: Boolean);
    function StartPump: Integer;
    procedure WalkFirstRoom;
    procedure WalkStorage;
    procedure WalkOffices;
    procedure WalkLowerFloor;
    procedure VentGas;
    procedure WalkUnderHall;
    procedure RideTheLift;
    procedure WalkMancubusRoom;
    procedure RideTheCage;
    procedure WalkToxicRoom;
    procedure WalkExit;
  public
    /// <summary>
    ///   recycling2 from the start to the gui that loads game/monorail, after the message of comm1 was sent. The player
    ///   has the weapons that the map keeps for a game started on it (the entity <c>devmap</c>); he shoots standing
    ///   still, so the test gives him health, armor and ammunition before and during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuRecycling2DovrebbeArrivareAMonorailSeguendoGliScript;
    /// <summary>
    ///   The message cancelled in comm1: the player carries its trigger from recycling1, and the pump of the first room
    ///   opens the way sooner
    /// </summary>
    [Test]
    procedure SuRecycling2ColMessaggioAnnullatoDovrebbeAprireLaPrimaStanzaPrima;
    /// <summary>A game started on the map, with no choice: both the sequences of the pump run</summary>
    [Test]
    procedure SuRecycling2SenzaSceltaDovrebberoPartireEntrambeLeSequenze;
  end;

implementation

uses
  System.Math, DelphiDoom.D3Game.Entity, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.EntityGuiTrace.Intf, DelphiDoom.D3Render.GuiTrace.Intf;

const
  SRecycling1 = 'game/recycling1';
  SRecycling2 = 'game/recycling2';
  SRecycling2Level = 'recycling2';
  SRecycling2Map = 'maps/game/recycling2';
  SMonorail = 'game/monorail';
  SEndLevel = 'open_exit_door';
  // the choices of comm1 (target_leveltrigger) and what each of them removes: change2 and change1 of the script
  SMessageSent = 'bertchange1';
  SMessageCancelled = 'bertchange2';
  SInfluenceOfCancelled = 'btrigger1';
  SInfluenceOfSent = 'btrigger2';
  SSequenceOfCancelled = 'firstroom_on1';
  SSequenceOfSent = 'firstroom_on2';
  SPumpScreen = 'mainscreen';
  SAirlockDoor = 'func_door_444';
  SPumpDoor = 'func_door_115';
  SLift = 'lift';
  SCage = 'elev1';
  SWalkway = 'walkway_anchor';
  SMessageGuiParm = 'gui_parm1';
  // the key team of the player (the monsters are of team 1)
  PLAYER_TEAM = 0;
  MACHINEGUN_SLOT = 3;
  // the long fights, two seconds at a time
  ROUND_FRAMES = 120;
  LONG_FIGHT_ROUNDS = 90;
  // as many rounds with no harm to the monster nor to the player
  USELESS_ROUNDS = 2;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 75;
  // moveable_explodingbarrel_1 .. 12; the radius of damage_explodingbarrel is 140
  BARREL_COUNT = 12;
  BARREL_REACH = 200.0;
  BARREL_NEAR = 300.0;
  BARREL_FRAMES = 120;
  // trigger_relay_256 and trigger_relay_216 (4 s), then the door takes 2.75 s
  AIRLOCK_FRAMES = 600;
  // firstroom_on1 (39 s) and firstroom_on2 (47 s)
  CANCELLED_SECONDS = 39;
  SENT_SECONDS = 47;
  SECONDS_TOLERANCE = 1.5;
  // a game frame is 16 ms
  FRAMES_PER_SECOND = 62.5;
  PUMP_FRAMES = 3600;
  // the second sequence of a game with no choice ends 8 s after the first
  SECOND_SEQUENCE_FRAMES = 600;
  CHANGE_FRAMES = 120;
  // the middle of the player from the face of a door
  DOOR_NEAR = 20.0;
  LIFT_NEAR = 2.0;
  LIFT_FRAMES = 900;
  // the feet of the player on the lift, from its origin: on the plate in front of the stand, in the middle of the cage
  LIFT_PLACE: TIdVec3 = (X: 0; Y: -44; Z: 2);
  CAGE_PLACE: TIdVec3 = (X: 0; Y: 0; Z: -62);
  SETTLE_FRAMES = 30;
  // the views tried inside a lift, and how far from the middle of its gui he may press
  VIEW_STEP = 3;
  MOST_PITCH = 60;
  GUI_REACH = 75.0;
  GUI_TOLERANCE = 0.2;
  // the origin of the floor of a lift and the feet of the player on it
  LIFT_STANDING_HEIGHT = 70.0;
  LIFT_TOP = -60.0;
  LIFT_BOTTOM = -440.0;
  CAGE_TOP = 96.0;
  CAGE_BOTTOM = -508.0;
  CAGE_FALL = 612.0;
  VENT_X = 0.41;
  VENT_Y = 0.69;
  // tim_trigger_relay_1
  VENT_FRAMES = 600;
  ARMED_FRAMES = 1800;
  // the three mancubi, then walkway_fall
  MANCUBUS_FRAMES = 14400;
  // walkway_fall: it ends 18 degrees down
  WALKWAY_COSINE = 0.97;
  CINEMATIC_FRAMES = 3600;
  // trigger_relay_1a and trigger_relay_7a (2 s each)
  TOXIC_FRAMES = 900;

procedure TTestD3GameRecycling2Walk.Click(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.PressKey(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameRecycling2Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

// An item on the way or an empty clip changes the weapon: FightOff presses the button every other frame, and the
// barrel of the chaingun never gets to its speed.
procedure TTestD3GameRecycling2Walk.RaiseMachinegun;
begin
  if Walker.Player.Weapons.CurrentWeapon <> MACHINEGUN_SLOT then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES);
end;

// The nearest living monster that the player sees, as FightOff chooses it
function TTestD3GameRecycling2Walk.MonsterInSight: TD3AI;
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
      (TD3AI(LEntity).Team = PLAYER_TEAM) then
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

// A monster that he sees but his bullets do not reach, and that does not hurt him (one behind a grating, one that
// waits for its trigger): the player shoots what is nearer and goes on.
function TTestD3GameRecycling2Walk.LeaveMonster(const AMonster: TD3AI): Boolean;
var
  LRange: Single;
  LEnemy: TObject;
begin
  LEnemy := AMonster.Enemy.GetEnemy;
  LRange := Walker.ShootingRange;
  Walker.ShootingRange := (Walker.Center(AMonster) - Walker.Player.View.FirstPersonViewOrigin).Length - 1;
  try
    Result := Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
  finally
    Walker.ShootingRange := LRange;
  end;
  if Result then
    Walker.Log(Format('%s left: health %d, has an enemy %s', [string(AMonster.GetName), AMonster.Health,
      BoolToStr(Assigned(LEnemy), True)]));
end;

procedure TTestD3GameRecycling2Walk.Clear(const AStep: string);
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
    LMonster := MonsterInSight;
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
  end;
  Assert.IsTrue(LOver, AStep + ': the fight is over');
  Report(AStep);
end;

// The player stands and shoots where a trigger is: a barrel near it would explode next to him. A player shoots it from
// afar: here it takes its damage without a shot, when he is out of its reach (as in EnproWalk).
procedure TTestD3GameRecycling2Walk.ShootBarrelsNear(const AName: AnsiString);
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

procedure TTestD3GameRecycling2Walk.Pass(const ATriggers: array of AnsiString);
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

// A trigger that something else arms (triggerFirst): touched until it goes
procedure TTestD3GameRecycling2Walk.PassArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  ShootBarrelsNear(ATrigger);
  LEnd := Walker.Frames + AMaxFrames;
  while Assigned(Walker.Find(ATrigger)) and (Walker.Frames < LEnd) do
    if not Walker.TouchTrigger(ATrigger, TALK_FRAMES) then
      Clear('before ' + string(ATrigger));
  Assert.IsNull(Walker.Find(ATrigger), string(ATrigger) + ' armed and touched');
  Clear('after ' + string(ATrigger));
end;

procedure TTestD3GameRecycling2Walk.TakePda(const AName: AnsiString);
begin
  Touch(AName);
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
end;

function TTestD3GameRecycling2Walk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameRecycling2Walk.WaitFighting(const AStep: string; const ACondition: TFunc<Boolean>;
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

procedure TTestD3GameRecycling2Walk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameRecycling2Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameRecycling2Walk.WaitForObjective(const AItem: AnsiString);
var
  LTitle: AnsiString;
begin
  LTitle := Walker.Find(AItem).SpawnArgs.GetString('objectivetitle');
  WaitFor('the objective of ' + string(AItem),
    function: Boolean
    begin
      Result := HasObjective(LTitle);
    end, DOOR_FRAMES);
end;

function TTestD3GameRecycling2Walk.PlaceOf(const AName: AnsiString): TIdVec3;
var
  LEntity: TD3Entity;
begin
  LEntity := Walker.Find(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' is there');
  Result := LEntity.GetPhysics.GetOrigin;
end;

// A door with a thin trigger (triggersize 32): OpenDoor stands too far from it. The player goes to its faces.
procedure TTestD3GameRecycling2Walk.OpenDoorNear(const ADoor: AnsiString);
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
    // a monster may have opened it: its bounds are up in the frame
    if LDoor.IsOpen then
      Break;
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

procedure TTestD3GameRecycling2Walk.WaitForLift(const ALift: AnsiString; const AFloor: Single);
begin
  WaitFor(Format('%s at %.0f', [string(ALift), AFloor]),
    function: Boolean
    begin
      Result := Abs(PlaceOf(ALift).Z - AFloor) < LIFT_NEAR;
    end, LIFT_FRAMES);
  // its doors open
  Walker.RunFrames(DOOR_FRAMES);
end;

// The player stands still and turns his view until it meets the middle of the gui of the entity: false if he does not
// see it within his reach.
function TTestD3GameRecycling2Walk.AimAtMiddleOf(const AGui: AnsiString): Boolean;
var
  LTrace: ID3EntityGuiTrace;
  LPoint: TD3GuiPoint;
  LEye: TIdVec3;
  LAngles, LBestAngles: TIdAngles;
  LYaw, LPitch: Integer;
  LMiss, LBest: Single;
begin
  Assert.IsTrue(Supports(Walker.Game, ID3EntityGuiTrace, LTrace), 'the trace of the guis');
  LEye := Walker.Player.View.FirstPersonViewOrigin;
  LBestAngles := Walker.Player.ViewAngles;
  LBest := GUI_TOLERANCE;
  for LYaw := 0 to (360 div VIEW_STEP) - 1 do
    for LPitch := -(MOST_PITCH div VIEW_STEP) to MOST_PITCH div VIEW_STEP do
    begin
      LAngles := TIdAngles.Create(LPitch * VIEW_STEP, LYaw * VIEW_STEP, 0);
      LPoint := LTrace.GuiTrace(Walker.Find(AGui).EntityNumber, LEye, LEye + LAngles.ToForward * GUI_REACH);
      if not LPoint.IsHit or (LPoint.GuiId <> 1) then
        Continue;
      LMiss := Max(Abs(LPoint.X - 0.5), Abs(LPoint.Y - 0.5));
      if LMiss < LBest then
      begin
        LBest := LMiss;
        LBestAngles := LAngles;
      end;
    end;
  Result := LBest < GUI_TOLERANCE;
  Walker.Player.ViewAngles := LBestAngles;
end;

// The gui of these lifts is used from inside: the place that the walker finds may be in front of the lift.
procedure TTestD3GameRecycling2Walk.RideLift(const ALift: AnsiString; const APlace: TIdVec3; const AFloor: Single);
begin
  Walker.Player.Teleport(PlaceOf(ALift) + APlace, TIdAngles.Create(0, 0, 0), nil);
  Walker.RunFrames(SETTLE_FRAMES);
  Assert.IsTrue(AimAtMiddleOf(ALift), string(ALift) + ': its gui seen from inside');
  Walker.RunFrames(2);
  Assert.IsTrue(Walker.Player.Focus.GuiEntity = Walker.Find(ALift), string(ALift) + ': the focus on its gui');
  Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  Walker.RunFrames(1);
  Walker.Engine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Report('click ' + string(ALift));
  WaitForLift(ALift, AFloor);
  Assert.IsTrue(Abs(Walker.Player.GetPhysics.GetOrigin.Z - AFloor) < LIFT_STANDING_HEIGHT,
    'the player went with ' + string(ALift));
end;

procedure TTestD3GameRecycling2Walk.TakeWeapons;
begin
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameRecycling2Walk.StartLevel;
begin
  Walker.Start(SRecycling2, START_FRAMES);
  Report('the start of recycling2');
  TakeWeapons;
end;

procedure TTestD3GameRecycling2Walk.AssertChoiceIsThere(const AIsSent, AIsCancelled: Boolean);
const
  CANCELLED_PARM = 1;
  SENT_PARM = 2;
var
  LParm: Integer;
begin
  Assert.AreEqual(AIsSent, Assigned(Walker.Find(SInfluenceOfSent)), SInfluenceOfSent);
  Assert.AreEqual(AIsSent, Assigned(Walker.Find(SSequenceOfSent)), SSequenceOfSent);
  Assert.AreEqual(AIsCancelled, Assigned(Walker.Find(SInfluenceOfCancelled)), SInfluenceOfCancelled);
  Assert.AreEqual(AIsCancelled, Assigned(Walker.Find(SSequenceOfCancelled)), SSequenceOfCancelled);
  LParm := CANCELLED_PARM;
  if not AIsCancelled then
    LParm := SENT_PARM;
  Assert.AreEqual(LParm, Walker.Find(SPumpScreen).SpawnArgs.GetInt(SMessageGuiParm, '0'), 'the film of the pump');
end;

// The frames between the button of the pump and the door of the storage
function TTestD3GameRecycling2Walk.StartPump: Integer;
begin
  Assert.IsTrue(IsDoorLocked(SPumpDoor), 'the door of the storage is locked');
  Click(SPumpScreen);
  Result := Walker.Frames;
  WaitFor('the sequence of the pump ends',
    function: Boolean
    begin
      Result := not IsDoorLocked(SPumpDoor);
    end, PUMP_FRAMES);
  Result := Walker.Frames - Result;
  Report(Format('%s unlocked after %.1f s', [SPumpDoor, Result / FRAMES_PER_SECOND]));
end;

procedure TTestD3GameRecycling2Walk.WalkFirstRoom;
begin
  WaitForDoorOpen(SAirlockDoor, AIRLOCK_FRAMES);
  Walker.RunFrames(DOOR_FRAMES);
  Pass(['trigger_once_84', 'trigger_once_66']);
  TakePda('item_pda_47');
  Assert.AreEqual(SENT_SECONDS, StartPump / FRAMES_PER_SECOND, SECONDS_TOLERANCE, 'the message was sent: 47 s');
  Clear('the room of the pump');
  PassArmed('trigger_once_47', DOOR_FRAMES);
  PassArmed('trigger_once_43', DOOR_FRAMES);
end;

procedure TTestD3GameRecycling2Walk.WalkStorage;
begin
  Assert.IsTrue(IsDoorLocked('storage_door_1'), 'the storage is closed');
  OpenDoor(SPumpDoor);
  Clear('behind ' + SPumpDoor);
  // the imp of this door, dead, unlocks the storage and arms trigger_once_44
  WaitForDoorUnlocked('storage_door_1', ARMED_FRAMES);
  PassArmed('trigger_once_44', ARMED_FRAMES);
  Pass(['trigger_once_88']);
  OpenDoor('func_door_103');
  Clear('behind func_door_103');
  Pass(['trigger_once_56', 'trigger_once_87', 'trigger_once_40', 'trigger_once_32']);
  WaitForObjective('item_objective_4');
  Assert.IsTrue(IsDoorLocked('func_door_97'), 'the exit is locked');
  Assert.IsTrue(IsDoorLocked('func_door_101'), 'the door of the toxic room is locked');
end;

procedure TTestD3GameRecycling2Walk.WalkOffices;
begin
  Pass(['trigger_once_75']);
  OpenDoorNear('func_door_52');
  Clear('behind func_door_52');
  Pass(['trigger_once_60', 'trigger_once_89']);
  OpenDoorNear('func_door_111');
  Clear('behind func_door_111');
  Pass(['trigger_once_1', 'trigger_once_52']);
end;

procedure TTestD3GameRecycling2Walk.WalkLowerFloor;
begin
  Pass(['trigger_once_24']);
  PassArmed('trigger_once_82', DOOR_FRAMES);
  Assert.IsTrue(IsDoorLocked('func_door_53'), 'func_door_53 waits for trigger_once_10');
  Pass(['trigger_once_10']);
  Assert.IsFalse(IsDoorLocked('func_door_53'), 'trigger_once_10 unlocks it');
  Pass(['trigger_once_93', 'trigger_once_99', 'trigger_once_26', 'trigger_once_63', 'trigger_once_64',
    'trigger_once_55', 'trigger_once_102', 'tim_trigger_once_1']);
  WaitForObjective('item_objective_1');
  OpenDoor('func_door_91');
  Clear('behind func_door_91');
  Pass(['trigger_once_73']);
end;

procedure TTestD3GameRecycling2Walk.VentGas;
begin
  Assert.IsTrue(IsDoorLocked('func_door_57'), 'the door behind the gas is locked');
  Click('func_static_1551', VENT_Y, VENT_X);
  WaitForDoorUnlocked('func_door_57', VENT_FRAMES);
  Clear('the gas is vented');
  // the hole in the wall behind the panel that the imp throws away
  Pass(['trigger_once_98']);
  OpenDoor('func_door_92');
  PassArmed('trigger_once_50', VENT_FRAMES);
  PassArmed('trigger_once_46', VENT_FRAMES);
  PassArmed('trigger_once_65', VENT_FRAMES);
end;

procedure TTestD3GameRecycling2Walk.WalkUnderHall;
begin
  OpenDoor('func_door_57');
  Pass(['trigger_once_71', 'trigger_once_90']);
  OpenDoor('func_door_93');
  Pass(['trigger_once_68', 'trigger_once_13', 'trigger_once_94']);
  Assert.IsTrue(IsDoorLocked('func_door_110'), 'func_door_110 waits for trigger_once_34');
  Pass(['trigger_once_34']);
  Assert.IsFalse(IsDoorLocked('func_door_110'), 'trigger_once_34 unlocks it');
  OpenDoor('func_door_110');
  Pass(['trigger_once_36', 'trigger_once_85', 'trigger_once_83']);
  OpenDoor('func_door_113');
  Pass(['trigger_once_91']);
end;

procedure TTestD3GameRecycling2Walk.RideTheLift;
begin
  Click('da_func_static_2455');
  WaitForLift(SLift, LIFT_TOP);
  RideLift(SLift, LIFT_PLACE, LIFT_BOTTOM);
  Assert.IsNull(Walker.Find('trigger_once_54'), 'trigger_once_54 touched in the lift');
  Clear('out of the lift');
  Pass(['trigger_once_78', 'trigger_once_61', 'trigger_once_69', 'trigger_once_59', 'trigger_once_100']);
end;

procedure TTestD3GameRecycling2Walk.WalkMancubusRoom;
var
  LSkipped: Integer;
  LLevel: TIdMat3;
begin
  LLevel := Walker.Find(SWalkway).GetPhysics.GetAxis;
  LSkipped := Walker.CinematicsSkipped;
  TouchIfThere('trigger_once_30');
  Assert.IsTrue(Walker.WaitForCinematic(CINEMATIC_FRAMES, LSkipped), 'the mancubus comes in');
  Report('the cinematic of the mancubus');
  Clear('the first mancubus');
  Pass(['trigger_once_70']);
  // trigger_relay_12 counts the three mancubi: it removes the obstacle of the ramp, and the walkway falls
  WaitFighting('the three mancubi are dead',
    function: Boolean
    begin
      Result := not Assigned(Walker.Find('monster_demon_mancubus_2')) and
        not Assigned(Walker.Find('monster_demon_mancubus_3')) and
        not Assigned(Walker.Find('monster_demon_mancubus_4'));
    end, MANCUBUS_FRAMES);
  WaitFor('the walkway falls',
    function: Boolean
    begin
      Result := Walker.Find(SWalkway).GetPhysics.GetAxis.Rows[2] * LLevel.Rows[2] < WALKWAY_COSINE;
    end, DOOR_FRAMES);
  Clear('the cherubs of the walkway');
  Pass(['trigger_once_97', 'trigger_once_92']);
  OpenDoor('func_door_109');
  Pass(['trigger_once_38', 'trigger_once_103']);
end;

procedure TTestD3GameRecycling2Walk.RideTheCage;
begin
  Click('func_static_5289');
  WaitForLift(SCage, CAGE_BOTTOM);
  RideLift(SCage, CAGE_PLACE, CAGE_TOP);
  Assert.IsNull(Walker.Find('trigger_once_67'), 'trigger_once_67 touched in the cage');
  Assert.IsNull(Walker.Find('trigger_once_53'), 'trigger_once_53 touched in the cage');
  Clear('out of the cage');
  Pass(['trigger_once_79']);
  // map_recycling2::elev_crash
  WaitForLift(SCage, CAGE_TOP - CAGE_FALL);
end;

procedure TTestD3GameRecycling2Walk.WalkToxicRoom;
begin
  Resupply;
  Click('func_static_1840');
  Resupply;
  Click('func_static_1839');
  Resupply;
  Click('func_static_1838');
  WaitForDoorUnlocked('func_door_101', TOXIC_FRAMES);
  Clear('the toxic room');
  TakePda('item_pda_46');
end;

procedure TTestD3GameRecycling2Walk.WalkExit;
begin
  Pass(['trigger_once_11']);
  OpenDoor('func_door_101');
  Assert.IsFalse(IsDoorLocked('func_door_97'), 'trigger_once_11 unlocks the exit');
  Click('func_static_3720');
  WaitForDoorOpen('func_door_97', DOOR_FRAMES);
  Walker.RunFrames(DOOR_FRAMES);
  Clear('the exit');
  AssertNoUnsupportedEventsBut([]);
  LeaveBy('func_static_5253', SMonorail);
end;

procedure TTestD3GameRecycling2Walk.SuRecycling2DovrebbeArrivareAMonorailSeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  // what idPlayer::Spawn does with the trigger carried from comm1 (Comm1Walk follows it up to this map)
  Walker.Find(SMessageSent).PostEventMS(Walker.Game.GetEvents.Activate, 0, [TD3Entity.EntityArg(Walker.Player)]);
  Walker.RunFrames(START_FRAMES);
  AssertChoiceIsThere(True, False);
  WalkFirstRoom;
  WalkStorage;
  WalkOffices;
  WalkLowerFloor;
  VentGas;
  WalkUnderHall;
  RideTheLift;
  WalkMancubusRoom;
  RideTheCage;
  WalkToxicRoom;
  WalkExit;
end;

procedure TTestD3GameRecycling2Walk.SuRecycling2ColMessaggioAnnullatoDovrebbeAprireLaPrimaStanzaPrima;
begin
  if not HasData then
    Exit;
  Walker.Start(SRecycling1, START_FRAMES);
  // target_leveltrigger of comm1, for the message cancelled; recycling1 is not walked here: only its end
  Walker.Player.LevelTriggers.Add(SRecycling2Level, SMessageCancelled);
  Walker.Find(SEndLevel).PostEventMS(Walker.Game.GetEvents.Activate, 0, [TD3Entity.EntityArg(Walker.Player)]);
  WaitFor('recycling2 runs',
    function: Boolean
    begin
      Result := string(Walker.Engine.Session.MapName) = SRecycling2Map;
    end, CHANGE_FRAMES);
  Walker.RunFrames(START_FRAMES);
  TakeWeapons;
  AssertChoiceIsThere(False, True);
  Assert.AreEqual(CANCELLED_SECONDS, StartPump / FRAMES_PER_SECOND, SECONDS_TOLERANCE,
    'the message was cancelled: 39 s');
  Clear('the room of the pump');
end;

procedure TTestD3GameRecycling2Walk.SuRecycling2SenzaSceltaDovrebberoPartireEntrambeLeSequenze;
begin
  if not HasData then
    Exit;
  StartLevel;
  AssertChoiceIsThere(True, True);
  Assert.AreEqual(CANCELLED_SECONDS, StartPump / FRAMES_PER_SECOND, SECONDS_TOLERANCE, 'the shorter sequence opens');
  Assert.IsNotNull(Walker.Find('trigger_once_43'), 'the shorter sequence arms trigger_once_43');
  // firstroom_on2 activates the trigger armed by firstroom_on1: it goes with no one in it
  WaitFighting('the longer sequence ends too',
    function: Boolean
    begin
      Result := not Assigned(Walker.Find('trigger_once_43'));
    end, SECOND_SEQUENCE_FRAMES);
  Assert.IsFalse(IsDoorLocked(SPumpDoor), 'the door stays unlocked');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameRecycling2Walk);

end.
