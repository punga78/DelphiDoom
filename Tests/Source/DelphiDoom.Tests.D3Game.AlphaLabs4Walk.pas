{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a walk through alphalabs4    }
{                                                                              }
{  game/alphalabs4 on the real data, from the start to the gui that loads      }
{  game/enpro: the fragchamber, the bridges of the EFR, the vagary. Skipped    }
{  without the data.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AlphaLabs4Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>Alpha Labs Sector 4 walked as a player walks it, the vagary included</summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameAlphaLabs4Walk = class(TD3LevelWalkSteps)
  strict private
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure Clear(const AStep: string);
    procedure TouchAndClear(const ATrigger: AnsiString);
    procedure TouchArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
    procedure PassDoor(const ADoor: AnsiString);
    function IsDoorLocked(const AName: AnsiString): Boolean;
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure StartLevel;
    procedure RideLiftDown;
    procedure WalkEntrance;
    procedure WalkFragchamber;
    procedure WalkOffices;
    procedure WalkAmbush;
    procedure SwitchLightsOff;
    procedure WalkDarkSide;
    procedure WalkDucts;
    procedure WalkImps;
    procedure WalkTrites;
    procedure WalkLastCorridor;
    procedure MeetSwann;
    procedure KillVagary;
    procedure PutBackTheThrownObjects;
    procedure WalkExit;
  public
    /// <summary>
    ///   alphalabs4 from the start to the gui that loads game/enpro, on the way of the bridges (the lower button of
    ///   the console of the EFR). The player has the weapons that the map keeps for a game started on it (the entity
    ///   <c>devmap</c>); he shoots standing still, so the test gives him health, armor and ammunition before and
    ///   during the fights (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuAlphaLabs4DovrebbeArrivareAEnproSeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SAlphaLabs4 = 'game/alphalabs4';
  SEnpro = 'game/enpro';
  SVagary = 'vagaryaftercin';
  SScientist = 'fragchamber_npc';
  SLift = 'func_elevator_1';
  SLastBridge = 'sectionbridge6_part6';
  MACHINEGUN_SLOT = 3;
  // the long fights, a second and a half at a time
  ROUND_FRAMES = 180;
  LONG_FIGHT_ROUNDS = 40;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 60;
  // the lower button of the console of the fragchamber: open the doors (the upper one kills the scientist)
  CHAMBER_OPEN_Y = 0.73;
  // the lower button of the console of the EFR: the lights off, the bridges out
  LIGHTS_OFF_Y = 0.53;
  LIGHTS_OFF_X = 0.67;
  // trigger_relay_3, 4 and 263, then the door takes 2.75 s
  ENTRANCE_FRAMES = 1200;
  // floorPos_2 - floorPos_1 of func_elevator_1 is 192
  LIFT_TRAVEL: Single = 190;
  // the scientist walks out of the chamber to the office
  SCIENTIST_FRAMES = 3600;
  // the six bridges come out one after the other
  BRIDGES_FRAMES = 6000;
  BRIDGE_STILL_FRAMES = 60;
  // 1.5 s, two imps, 2 s, the third one; three more at their death
  ARMED_FRAMES = 3600;
  CINEMATIC_FRAMES = 1200;
  CAMPBELL_FRAMES = 3600;
  VAGARY_ROUNDS = 80;
  // trigger_relay_272, then the door takes 2.75 s
  EXIT_FRAMES = 1200;

procedure TTestD3GameAlphaLabs4Walk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.PressKey(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in LevelWalkAdmin).
procedure TTestD3GameAlphaLabs4Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

procedure TTestD3GameAlphaLabs4Walk.Clear(const AStep: string);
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

procedure TTestD3GameAlphaLabs4Walk.TouchAndClear(const ATrigger: AnsiString);
begin
  Resupply;
  TouchIfThere(ATrigger);
  Clear('the monsters of ' + string(ATrigger));
end;

// A trigger that another one arms (triggerFirst): touched until it goes, with the fights of the meantime
procedure TTestD3GameAlphaLabs4Walk.TouchArmed(const ATrigger: AnsiString; const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  LEnd := Walker.Frames + AMaxFrames;
  while Assigned(Walker.Find(ATrigger)) and (Walker.Frames < LEnd) do
  begin
    Clear('before ' + string(ATrigger));
    if not Assigned(Walker.Find(ATrigger)) or Walker.TouchTrigger(ATrigger, START_FRAMES) then
      Break;
  end;
  Assert.IsNull(Walker.Find(ATrigger), string(ATrigger) + ' armed and touched');
  Report('touch ' + string(ATrigger));
end;

procedure TTestD3GameAlphaLabs4Walk.PassDoor(const ADoor: AnsiString);
begin
  Assert.IsFalse(IsDoorLocked(ADoor), string(ADoor) + ' is not locked');
  OpenDoor(ADoor);
end;

function TTestD3GameAlphaLabs4Walk.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

procedure TTestD3GameAlphaLabs4Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameAlphaLabs4Walk.StartLevel;
var
  LItem: AnsiString;
begin
  Walker.Start(SAlphaLabs4, START_FRAMES);
  Report('the start of alphalabs4');
  // idPlayer::Spawn with the devmap key: the entity devmap gives the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  for LItem in TArray<AnsiString>.Create('ammo_clip_large', 'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
  Resupply;
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkEntrance;
var
  LObjective: AnsiString;
begin
  LObjective := Walker.Find('item_objective_1').SpawnArgs.GetString('objectivetitle');
  // the airlock opens by itself (trigger_relay_3, trigger_relay_4, trigger_relay_263)
  WaitForDoorOpen('func_door_255', ENTRANCE_FRAMES);
  WaitFor('item_objective_1 given',
    function: Boolean
    begin
      Result := HasObjective(LObjective);
    end, ENTRANCE_FRAMES);
  Touch('trigger_once_96');
  PassDoor('func_door_391');
  PassDoor('func_door_422');
  RideLiftDown;
end;

procedure TTestD3GameAlphaLabs4Walk.RideLiftDown;
var
  LFloor: Single;
begin
  LFloor := Walker.Find(SLift).GetPhysics.GetOrigin.Z;
  ClickGui(SLift);
  WaitFor('the lift is down',
    function: Boolean
    begin
      Result := Walker.Find(SLift).GetPhysics.GetOrigin.Z < LFloor - LIFT_TRAVEL;
    end, DOOR_FRAMES * 2);
  Walker.RunFrames(START_FRAMES);
  Assert.IsTrue(Walker.Player.GetPhysics.GetOrigin.Z < LFloor - LIFT_TRAVEL / 2, 'the player went down with the lift');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkFragchamber;
var
  LDoor: TD3Door;
begin
  Assert.IsTrue(IsDoorLocked('chamber_door2a'), 'the chamber is closed');
  TouchIfThere('trigger_once_73');
  Assert.IsTrue(Walker.Find(SScientist).Health > 0, 'the scientist is alive');
  ClickGui('guicon1', CHAMBER_OPEN_Y);
  LDoor := Walker.Find('chamber_door2a') as TD3Door;
  WaitFor('the doors of the chamber open',
    function: Boolean
    begin
      Result := LDoor.IsOpen;
    end, ENTRANCE_FRAMES);
  Assert.IsTrue(Walker.Find(SScientist).Health > 0, 'the scientist is saved');
  Assert.IsFalse(IsDoorLocked('func_door_423'), 'no punishment');
  Assert.IsTrue(IsDoorLocked('func_door_394'), 'the office is locked');
  // the scientist walks to it and unlocks it (path_corner_12, trigger_relay_215)
  WaitFor('func_door_394 unlocked',
    function: Boolean
    begin
      Result := not IsDoorLocked('func_door_394');
    end, SCIENTIST_FRAMES);
  Assert.IsNull(Walker.Find(SScientist), 'the scientist has left');
  PassDoor('func_door_394');
  Touch('trigger_once_76');
  Touch('item_pda_33');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Clear('the office');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkOffices;
begin
  // the doors of the chamber close behind the player
  Touch('trigger_once_54');
  Walker.RunFrames(DOOR_FRAMES);
  Assert.IsTrue(IsDoorLocked('chamber_door2a'), 'chamber_closedoors');
  PassDoor('func_door_428');
  TouchAndClear('trigger_once_51');
  TouchAndClear('trigger_once_78');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkAmbush;
begin
  TouchAndClear('trigger_once_66');
  TouchAndClear('trigger_once_52');
  PassDoor('func_door_432');
  TouchAndClear('trigger_once_80');
  PassDoor('func_door_434');
  Touch('item_pda_8');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Clear('the control room of the EFR');
end;

procedure TTestD3GameAlphaLabs4Walk.SwitchLightsOff;
var
  LStart, LLast: TIdVec3;
  LSince: Integer;
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  Assert.IsTrue(IsDoorLocked('func_door_367'), 'the way on is locked');
  Assert.IsNotNull(Walker.Find(SLastBridge), SLastBridge + ' is there');
  LStart := Walker.Center(Walker.Find(SLastBridge));
  LLast := LStart;
  LSince := Walker.Frames;
  ClickGui('func_static_5333', LIGHTS_OFF_Y, LIGHTS_OFF_X);
  WaitFor('func_door_367 unlocked',
    function: Boolean
    begin
      Result := not IsDoorLocked('func_door_367');
    end, DOOR_FRAMES);
  Assert.IsFalse(IsDoorLocked('func_door_401'), 'the other door of the bridges is open');
  Clear('the guards of dark_backstab');
  DefendUntil('the last bridge is out',
    function: Boolean
    var
      LPlace: TIdVec3;
    begin
      LPlace := LWalker.Center(LWalker.Find(SLastBridge));
      if (LPlace - LLast).Length > 0.01 then
      begin
        LLast := LPlace;
        LSince := LWalker.Frames;
      end;
      Result := ((LLast - LStart).Length > 1) and (LWalker.Frames - LSince > BRIDGE_STILL_FRAMES);
    end, BRIDGES_FRAMES);
end;

procedure TTestD3GameAlphaLabs4Walk.WalkDarkSide;
begin
  TouchAndClear('dark_door_open');
  TouchAndClear('dark_b2');
  TouchAndClear('dark_triteclimb');
  PassDoor('func_door_367');
  TouchIfThere('trigger_once_83');
  TouchAndClear('trigger_once_55');
  TouchAndClear('trigger_once_65');
  PassDoor('func_door_402');
  TouchAndClear('trigger_once_92');
  PassDoor('func_door_401');
  TouchIfThere('trigger_once_86');
  TouchAndClear('trigger_once_45');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkDucts;
begin
  TouchAndClear('trigger_once_56');
  TouchAndClear('trigger_once_57');
  TouchAndClear('trigger_once_59');
  TouchAndClear('trigger_once_60');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkImps;
var
  LEnd: Integer;
begin
  TouchAndClear('trigger_once_93');
  Touch('trigger_once_94');
  // the plasma gun closes the door behind (target_lock_5) and calls six imps (trigger_relay_257): when they are dead
  // trigger_count_4 opens the door and arms trigger_once_95
  Touch('weapon_plasmagun_3');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun again');
  Assert.IsTrue(IsDoorLocked('func_door_448'), 'the door is locked behind the player');
  LEnd := Walker.Frames + ARMED_FRAMES;
  while IsDoorLocked('func_door_448') and (Walker.Frames < LEnd) do
  begin
    Clear('the imps of the plasma gun');
    Walker.RunFrames(DOOR_FRAMES);
  end;
  Assert.IsFalse(IsDoorLocked('func_door_448'), 'six imps are dead');
  TouchArmed('trigger_once_95', ARMED_FRAMES);
  Clear('the guards of trigger_once_95');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkTrites;
begin
  PassDoor('func_door_404');
  TouchAndClear('trigger_once_62');
  TouchAndClear('trigger_once_102');
  PassDoor('func_door_374');
  PassDoor('func_door_377');
  TouchAndClear('trigger_once_71');
  TouchAndClear('trigger_once_70');
  TouchAndClear('trigger_once_69');
end;

procedure TTestD3GameAlphaLabs4Walk.WalkLastCorridor;
begin
  PassDoor('func_door_365');
  TouchAndClear('trigger_once_64');
  TouchAndClear('trigger_once_63');
  TouchAndClear('trigger_once_72');
  TouchAndClear('trigger_once_90');
  PassDoor('func_door_406');
  Clear('the corridor of func_door_406');
  MeetSwann;
  PassDoor('func_door_412');
  Clear('the room before the vagary');
end;

procedure TTestD3GameAlphaLabs4Walk.MeetSwann;
begin
  // behind it Swann and Campbell run to the exit and lock it (swannrelay, trigger_relay_270); four trites drop where
  // the vagary will stand (duffy_trigger_relay_277): it waits until the place is free
  PassDoor('func_door_443');
  DefendUntil('exit_door locked by Campbell',
    function: Boolean
    begin
      Result := IsDoorLocked('exit_door');
    end, CAMPBELL_FRAMES);
  Clear('the trites of func_door_443');
end;

procedure TTestD3GameAlphaLabs4Walk.KillVagary;
var
  LVagary: TD3Entity;
  LSkipped, LRound: Integer;
begin
  LVagary := Walker.Find(SVagary);
  Assert.AreEqual('idAI_Vagary', string(LVagary.GetClassname), 'its class');
  Assert.IsTrue(LVagary.IsHidden, 'the vagary waits for its cinematic');
  LSkipped := Walker.CinematicsSkipped;
  // func_door_438 starts trigger_relay_291: the cinematic, then the player at playervagteleport
  Assert.IsFalse(IsDoorLocked('func_door_438'), 'the door of the vagary');
  Walker.OpenDoor('func_door_438', DOOR_FRAMES);
  Assert.IsTrue(Walker.WaitForCinematic(CINEMATIC_FRAMES, LSkipped), 'the cinematic of the vagary');
  Report('the cinematic of the vagary');
  WaitFor('the vagary is there',
    function: Boolean
    begin
      Result := not LVagary.IsHidden;
    end, CINEMATIC_FRAMES);
  for LRound := 1 to VAGARY_ROUNDS do
  begin
    Resupply;
    Walker.FightOff(QUIET_FRAMES, ROUND_FRAMES);
    Assert.IsTrue(Walker.Player.Health > 0, 'the player survives the vagary');
    if LVagary.Health <= 0 then
      Break;
  end;
  Assert.IsTrue(LVagary.Health <= 0, 'the vagary is dead');
  Report('the vagary is dead');
end;

// Where the vagary throws them is up to the fight: one that lies before the gui of the airlock would stop the player.
procedure TTestD3GameAlphaLabs4Walk.PutBackTheThrownObjects;
var
  LName: AnsiString;
  LObject: TD3Entity;
begin
  for LName in TArray<AnsiString>.Create('moveable_base_2', 'moveable_base_5', 'moveable_base_6', 'moveable_base_7',
    'moveable_base_9', 'moveable_base_10', 'moveable_base_11') do
  begin
    LObject := Walker.Find(LName);
    if Assigned(LObject) then
      LObject.SetOrigin(LObject.SpawnArgs.GetVector('origin'));
  end;
end;

procedure TTestD3GameAlphaLabs4Walk.WalkExit;
begin
  // its death unlocks the airlock (trigger_relay_272), the gui opens it
  WaitFor('exit_door unlocked',
    function: Boolean
    begin
      Result := not IsDoorLocked('exit_door');
    end, EXIT_FRAMES);
  // the lamps of the gui turn green
  Walker.RunFrames(DOOR_FRAMES);
  PutBackTheThrownObjects;
  ClickGui('func_static_5266');
  WaitForDoorOpen('exit_door', EXIT_FRAMES);
  Clear('the exit');
  LeaveBy('func_static_5283', SEnpro);
end;

procedure TTestD3GameAlphaLabs4Walk.SuAlphaLabs4DovrebbeArrivareAEnproSeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkEntrance;
  WalkFragchamber;
  WalkOffices;
  WalkAmbush;
  SwitchLightsOff;
  WalkDarkSide;
  WalkDucts;
  WalkImps;
  WalkTrites;
  WalkLastCorridor;
  KillVagary;
  WalkExit;
  AssertNoUnsupportedEventsBut([]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAlphaLabs4Walk);

end.
