{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - game/alphalabs1 of the real  }
{  data walked through its triggers and scripts                                }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. The player is moved only from one trigger to the     }
{  next, opens the doors by walking to them, clicks the guis and shoots; the   }
{  doors, the monsters, the cinematic and the end of the level are what the    }
{  scripts and the entities of the map do. No oracle: the expected effects     }
{  are read from alphalabs1.map and map_alphalabs1.script, not from a run of   }
{  the original.                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AlphaLabs1Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>
  ///   Alpha Labs Sector 1 walked as a player walks it, from the big door of the entrance to the elevator of the exit
  /// </summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameAlphaLabs1Walk = class(TD3LevelWalkSteps)
  strict private
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure RaiseBestWeapon;
    procedure Resupply;
    procedure Clear(const AStep: string);
    procedure ClearAndRecover(const AStep: string);
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure StartLevel;
    procedure WalkEntrance;
    procedure OpenCabinet;
    procedure WalkEnergyPlasma;
    procedure WalkGasLine;
    procedure WalkMaggotRoom;
    procedure WalkStorage;
    procedure WalkHydrocon;
    procedure WalkExit;
  public
    /// <summary>
    ///   alphalabs1 from the start to the elevator, that loads game/alphalabs2. The player has the weapons and the PDA
    ///   that the map keeps for a game started on it (the entity <c>devmap</c>), ammunition and armor as from the
    ///   levels before (<c>StartLevel</c>), then what he finds on the way and, before each fight and when he is
    ///   wounded in one, health, armor and ammunition (<c>Resupply</c>): he does not dodge nor retreat
    /// </summary>
    [Test]
    procedure SuAlphaLabs1DovrebbeArrivareAdAlphaLabs2SeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Item, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SAlphaLabs1 = 'game/alphalabs1';
  SAlphaLabs2 = 'game/alphalabs2';
  SMachineGun = 'weapon_machinegun';
  SShotgun = 'weapon_shotgun';
  START_FRAMES = 100;
  // the intro of the maggots (432 frames of animation at 24 per second, then the walk of the player)
  INTRO_FRAMES = 3000;
  DOOR_FRAMES = 240;
  SHOTGUN_SLOT = 2;
  MACHINEGUN_SLOT = 3;
  RAISE_FRAMES = 240;
  FIGHT_FRAMES = 4000;
  QUIET_FRAMES = 90;
  ROUND_FRAMES = 180;
  LONG_FIGHT_ROUNDS = 40;
  WOUNDED_HEALTH = 60;
  // trigger_relay_204 (10 s) after the blood of the control room
  INFLUENCE_FRAMES = 1200;
  // trigger_relay_190 (6 s)
  EARTHQUAKE_FRAMES = 900;
  // the middle of the buttons: TextButton1 of securitystation.gui, ButtonPadLine of gasline.gui, TextTitle2 of
  // pda_door.gui and of opengate.gui, Button of smdoor.gui
  STATION_BUTTON_Y = 0.70;
  GAS_BUTTON_Y = 0.54;
  GAS_BUTTON_X = 0.34;
  PDA_BUTTON_Y = 0.63;
  GATE_BUTTON_Y = 0.43;
  HATCH_BUTTON_X = 0.26;
  // the keys of cabinet.gui: 7 and 2 are one over the other
  CABINET_ROW_1_Y = 0.54;
  CABINET_ROW_2_Y = 0.685;
  CABINET_5_X = 0.17;
  CABINET_7_2_X = 0.5;
  CABINET_FRAMES = 300;
  // func_door::locked of the scripts: lock( 2 ) and lock( 0 )
  LOCKED = 2;

procedure TTestD3GameAlphaLabs1Walk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.ClickGui(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

procedure TTestD3GameAlphaLabs1Walk.RaiseBestWeapon;
begin
  if Walker.Player.Inventory.HasAmmoForWeapon(SMachineGun) > 0 then
    Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES)
  else if Walker.Player.Inventory.HasAmmoForWeapon(SShotgun) > 0 then
    Walker.RaiseWeapon(SHOTGUN_SLOT, RAISE_FRAMES);
end;

// The player of the test does not dodge nor retreat: he gets what he would save by moving (as in AlphaLabs3Walk).
procedure TTestD3GameAlphaLabs1Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in TArray<AnsiString>.Create('health', 'item_armor_security', 'ammo_clip_large', 'ammo_shells_large') do
    Walker.Give(LItem);
end;

procedure TTestD3GameAlphaLabs1Walk.Clear(const AStep: string);
var
  LRound: Integer;
  LOver: Boolean;
begin
  Resupply;
  LOver := False;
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
  Walker.PickUpDropped;
  RaiseBestWeapon;
end;

procedure TTestD3GameAlphaLabs1Walk.ClearAndRecover(const AStep: string);
begin
  Clear(AStep);
  // what he left behind, the nearest first
  HealWith(['item_medkit_15', 'item_medkit_6', 'item_medkit_small_8', 'item_medkit_small_9', 'item_medkit_small_3',
    'item_medkit_9', 'item_medkit_small_10', 'item_medkit_2', 'item_medkit_14', 'item_medkit_small_5', 'item_medkit_5',
    'item_medkit_8', 'item_medkit_16', 'item_medkit_small_1', 'item_medkit_small_4', 'item_medkit_12']);
end;

procedure TTestD3GameAlphaLabs1Walk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
var
  LDoor: TD3Door;
begin
  LDoor := Walker.Find(ADoor) as TD3Door;
  DefendUntil(string(ADoor) + ' unlocked',
    function: Boolean
    begin
      Result := LDoor.IsLocked = 0;
    end, AMaxFrames);
end;

procedure TTestD3GameAlphaLabs1Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameAlphaLabs1Walk.StartLevel;
var
  LItem: AnsiString;
begin
  Walker.Start(SAlphaLabs1, START_FRAMES);
  Report('the start of alphalabs1');
  // idPlayer::Spawn with the devmap key (the command devmap): the entity devmap gives the weapons of this point of
  // the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  // and what a player brings from the four levels before (their items, not taken here)
  for LItem in TArray<AnsiString>.Create('ammo_clip_large', 'ammo_clip_large', 'ammo_clip_large', 'ammo_clip_large',
    'ammo_clip_large', 'ammo_clip_large', 'ammo_shells_large', 'ammo_shells_large', 'item_armor_security',
    'item_armor_security') do
    Walker.Give(LItem);
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(SHOTGUN_SLOT), 'the shotgun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Walker.Guide := 'char_swann_1';

  Report('the weapons of devmap');
end;

procedure TTestD3GameAlphaLabs1Walk.WalkEntrance;
var
  LTitle: AnsiString;
begin
  // the big door (enter_alphalabs1.gui): open, it triggers trigger_once_79, that gives the objective
  TouchIfThere('trigger_once_73');
  LTitle := Walker.Find('mal_item_objective_3').SpawnArgs.GetString('objectivetitle');
  ClickGui('func_static_5380');
  WaitForDoorOpen('func_static_4214', DOOR_FRAMES);
  WaitFor('mal_item_objective_3 given',
    function: Boolean
    begin
      Result := HasObjective(LTitle);
    end, DOOR_FRAMES * 2);

  // the security station: trigger_once_14 wakes the zombies (trigger_relay_49), its computer (securitystation.gui)
  // unlocks the next door and arms trigger_once_5
  Touch('trigger_once_14');
  Clear('the security station');
  PickUpAll(['item_armor_security_11', 'item_armor_security_8', 'item_armor_shard_32', 'item_armor_shard_33']);
  Assert.AreEqual(LOCKED, (Walker.Find('tim_func_door_178') as TD3Door).IsLocked, 'tim_func_door_178 is locked');
  ClickGui('func_static_5012', STATION_BUTTON_Y);
  WaitForDoorUnlocked('tim_func_door_178', DOOR_FRAMES);
  Touch('trigger_once_5');
  TouchIfThere('trigger_once_41');
  OpenDoor('tim_func_door_178');
  Clear('the door of the security station');
end;

procedure TTestD3GameAlphaLabs1Walk.OpenCabinet;
var
  LItem: TD3Item;
begin
  Assert.IsTrue(Walker.PressKey('func_static_2027', 1, CABINET_ROW_2_Y, CABINET_7_2_X), 'the key 7');
  Assert.IsTrue(Walker.PressKey('func_static_2027', 1, CABINET_ROW_2_Y, CABINET_5_X), 'the key 5');
  Assert.IsTrue(Walker.PressKey('func_static_2027', 1, CABINET_ROW_1_Y, CABINET_7_2_X), 'the key 2');
  LItem := Walker.Find('item_medkit_11') as TD3Item;
  WaitFor('the cabinet gives its items',
    function: Boolean
    begin
      Result := LItem.CanPickUp;
    end, CABINET_FRAMES);
end;

procedure TTestD3GameAlphaLabs1Walk.WalkEnergyPlasma;
var
  LStatus: Integer;
begin
  // the corridor: trigger_once_27 and trigger_once_8 wake the guards, trigger_once_35 the zombie
  TouchIfThere('trigger_once_27');
  TouchIfThere('trigger_once_8');
  Clear('the guards of the corridor');
  Touch('trigger_once_35');
  PickUpAll(['ammo_clip_small_5', 'ammo_clip_small_10']);
  HealWith(['item_medkit_10']);
  Clear('the zombie of the corridor');

  // the EPD: the imp behind the door, trigger_once_42 wakes two guards, trigger_once_45 the imp of the stairs
  Touch('trigger_once_76');
  OpenDoor('mal_func_static_1452');
  Touch('trigger_once_42');
  Clear('the door of the EPD');
  OpenDoor('door4_1');
  Clear('the other door of the EPD');
  HealWith(['item_medkit_13']);
  TouchIfThere('trigger_once_3');
  Clear('the pit of the EPD');
  PickUpAll(['ammo_shells_small_5']);
  TouchIfThere('trigger_once_45');
  Clear('the imp of trigger_once_45');
  TouchIfThere('trigger_once_46');
  Clear('the wall of trigger_once_46');

  // the control room from the other side: trigger_once_61 locks its doors while the blood comes, trigger_relay_203
  // unlocks them 10 seconds later
  TouchIfThere('trigger_once_75');
  TouchIfThere('trigger_once_71');
  TouchIfThere('trigger_once_30');
  Clear('the corridor of the control room');
  // the storage cabinet (code 752): cabinet.gui -> cabinet_trigger_relay_146 gives its items 1.5 seconds later
  OpenCabinet;
  PickUpAll(['ammo_clip_large_13']);
  HealWith(['item_medkit_small_2', 'item_medkit_10', 'item_medkit_13']);
  OpenDoor('mal_func_static_abc');
  TouchIfThere('trigger_once_43');
  Clear('the guard of the control room');
  TouchIfThere('trigger_once_61');
  Assert.AreEqual(LOCKED, (Walker.Find('mal_func_door_2') as TD3Door).IsLocked, 'target_lock_3 locks the room');
  WaitForDoorUnlocked('mal_func_door_2', INFLUENCE_FRAMES);
  Clear('the blood of the control room');
  HealWith(['item_medkit_small_2', 'item_medkit_10', 'item_medkit_13', 'item_medkit_small_4', 'item_medkit_11']);
  TouchIfThere('mal_trigger_once_4');
  TouchIfThere('trigger_once_72');
  Clear('the imp of mal_trigger_once_4');
  HealWith(['item_medkit_small_2', 'item_medkit_small_4', 'item_medkit_11']);
  TouchIfThere('trigger_once_36');
  PickUpAll(['item_armor_security_3']);

  // the gate of the plasma tube (opengate.gui -> trigger_multiple_1 -> toggle_gate)
  ClickGui('func_static_4089', GATE_BUTTON_Y);
  WaitForDoorOpen('gatedoor_right', DOOR_FRAMES);
  Clear('the guard of trigger_relay_52');
  TouchIfThere('trigger_once_53');
  Clear('the guard of trigger_once_53');
  PickUpAll(['item_armor_security_6']);
  HealWith(['item_medkit_small_4', 'item_medkit_10', 'item_medkit_13', 'item_medkit_11', 'item_medkit_12']);

  // through the tube while the beam is off (turkey_baster: 8 seconds off, 4 on)
  for LStatus := 0 to 1 do
    DefendUntil('the plasma ' + BoolToStr(LStatus = 1, True),
      function: Boolean
      begin
        Result := Walker.Find('func_beam_1').IsHidden = (LStatus = 1);
      end, DOOR_FRAMES * 4);
  Touch('trigger_once_50');
  ClickGui('func_static_95', 0.5, HATCH_BUTTON_X);
  WaitForDoorOpen('func_door_54', DOOR_FRAMES);
  TouchIfThere('trigger_once_78');
  TouchIfThere('trigger_once_31');
  Clear('behind the hatch');
end;

procedure TTestD3GameAlphaLabs1Walk.WalkGasLine;
begin
  Touch('trigger_once_4');
  Clear('the maggot of trigger_once_4');
  OpenDoor('door_21');
  TouchIfThere('trigger_once_74');
  HealWith(['item_medkit_4']);
  Touch('mal_trigger_once_8');
  Clear('the imp of mal_trigger_once_8');
  HealWith(['item_medkit_4', 'item_medkit_small_1']);
  TouchIfThere('mal_trigger_once_10');
  Clear('the zombies of mal_trigger_once_10');

  // the burning gas: gasline.gui -> trigger_relay_53 switches trigger_hurt_1 and its flames off
  PickUpAll(['ammo_clip_small_4']);
  HealWith(['item_medkit_small_1']);
  Touch('item_pda_6');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  ClickGui('func_static_5252', GAS_BUTTON_Y, GAS_BUTTON_X);
  Walker.RunFrames(START_FRAMES);
  TouchIfThere('trigger_once_32');
  Clear('the zombie of trigger_once_32');
  TouchIfThere('trigger_once_16');
  Clear('the zombies of trigger_once_16');
  TouchIfThere('trigger_once_47');
  Clear('the first zombie of the dark');
  TouchIfThere('trigger_once_48');
  Clear('the zombies of the dark');
  PickUpAll(['ammo_shells_large_1']);
  HealWith(['item_medkit_16', 'item_medkit_8']);
  TouchIfThere('trigger_once_54');
  Clear('the imp of trigger_once_54');
  HealWith(['item_medkit_11', 'item_medkit_12']);
  PickUpAll(['ammo_shells_small_4']);
  OpenDoor('func_door_163');
  Clear('the door of the fire');

  // the trap: tim_trigger_once_28 wakes a guard, 10 seconds later trigger_relay_153 opens the closet behind
  Touch('tim_trigger_once_28');
  Clear('the guard of tim_trigger_once_28');
  HealWith(['item_medkit_11', 'item_medkit_12', 'item_medkit_5']);
  WaitForDoorOpen('func_door_165', DOOR_FRAMES * 4);
  Clear('the closet of trigger_relay_153');
  TouchIfThere('trigger_once_55');
  TouchIfThere('trigger_once_51');
  Clear('the guards of the closet');
  PickUpAll(['ammo_clip_small_6', 'ammo_clip_small_7', 'ammo_shells_small_6']);
  HealWith(['item_medkit_5']);
end;

procedure TTestD3GameAlphaLabs1Walk.WalkMaggotRoom;
var
  LSkipped: Integer;
  LTrigger: TD3Entity;
begin
  // the blood room: its cinematic, then four maggots (trigger_count_1) keep the door locked
  OpenDoor('tim_func_door_212');
  HealWith(['item_medkit_14']);
  LSkipped := Walker.CinematicsSkipped;
  LTrigger := Walker.Find('trigger_once_12');
  Assert.IsNotNull(LTrigger, 'trigger_once_12');
  Walker.StandIn('trigger_once_12', 1);
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES, LSkipped), 'the cinematic of the maggots');
  Report('the cinematic of the maggots');
  Assert.IsTrue((Walker.Find('tim_func_door_212') as TD3Door).IsLocked <> 0, 'target_lock_1 locks the blood room');
  WaitForDoorUnlocked('tim_func_door_212', FIGHT_FRAMES);
  Clear('the maggots');
  HealWith(['item_medkit_14']);

  // trigger_count_1 has armed trigger_once_13: the wall breaks, the way out
  Touch('trigger_once_13');
  Clear('the wall of trigger_once_13');
  OpenDoor('tim_func_door_214');
  Touch('trigger_once_7');
  Clear('the zombies of trigger_once_7');
end;

procedure TTestD3GameAlphaLabs1Walk.WalkStorage;
begin
  PickUpAll(['weapon_machinegun_5', 'weapon_shotgun_9']);
  HealWith(['item_medkit_2', 'item_medkit_small_10']);
  TouchIfThere('trigger_once_56');
  TouchIfThere('trigger_once_58');
  OpenDoor('mal_func_static_1635');
  Clear('the guards of trigger_relay_158');
  HealWith(['item_medkit_small_5']);

  // under the stairs: the maggots and the boxes, then up by the storage
  OpenDoor('tim_func_door_179');
  TouchIfThere('trigger_once_60');
  TouchIfThere('trigger_once_59');
  TouchIfThere('trigger_once_67');
  Clear('the room of trigger_once_67');
  TouchIfThere('trigger_once_33');
  Clear('the guard of trigger_once_33');
  PickUpAll(['ammo_clip_large_4']);
  HealWith(['item_medkit_9', 'item_medkit_small_3']);
  TouchIfThere('trigger_once_68');
  OpenDoor('tim_func_door_218');
  Clear('the door of the upper storage');
  HealWith(['item_medkit_small_3', 'item_medkit_9', 'item_medkit_2']);
  TouchIfThere('trigger_once_69');
  TouchIfThere('trigger_once_20');
  Clear('the imps of trigger_once_20');
  PickUpAll(['item_armor_security_4']);
  HealWith(['item_medkit_9', 'item_medkit_2', 'item_medkit_small_10', 'item_medkit_14']);

  // the bridge that falls behind the player (trigger_once_65: moveable_base_3 .. 10)
  TouchIfThere('trigger_once_66');
  TouchIfThere('trigger_once_65');
  OpenDoor('func_door_157');
  Clear('the door of the earthquake');

  // trigger_once_40: the earthquake locks the doors (target_lock_2), two imps come 6 seconds later
  // (trigger_relay_190) and trigger_relay_193 unlocks them
  PickUpAll(['ammo_clip_small_2', 'ammo_clip_small_3']);
  Touch('trigger_once_40');
  Assert.AreEqual(LOCKED, (Walker.Find('func_door_158') as TD3Door).IsLocked, 'target_lock_2 locks func_door_158');
  WaitForDoorUnlocked('func_door_160', EARTHQUAKE_FRAMES);
  ClearAndRecover('the imps of the earthquake');
  HealWith(['item_medkit_2', 'item_medkit_small_10', 'item_medkit_14']);
end;

procedure TTestD3GameAlphaLabs1Walk.WalkHydrocon;
begin
  PickUpAll(['weapon_machinegun_2', 'weapon_machinegun_4', 'ammo_clip_small_13', 'ammo_shells_small_6',
    'ammo_clip_small_7']);
  OpenDoor('func_door_160');
  TouchIfThere('trigger_once_23');
  ClearAndRecover('the zombie of trigger_once_23');
  PickUpAll(['ammo_clip_large_3']);
  // upstairs: Kreitman and the PDA of Lipsitz, whose clearance opens tim_func_door_183
  TouchIfThere('trigger_once_77');
  Touch('item_pda_1');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  TouchIfThere('trigger_once_28');
  Clear('the zombie of trigger_once_28');
  PickUpAll(['item_armor_security_5']);
  HealWith(['item_medkit_15', 'item_medkit_small_8']);

  // the office in front of the hydrocon
  OpenDoor('tim_func_door_185');
  TouchIfThere('trigger_once_2');
  ClearAndRecover('the office of trigger_once_2');
  PickUpAll(['item_armor_security_2']);
  HealWith(['item_medkit_6']);

  // the clearance (pda_door.gui -> trigger_relay_56)
  Assert.AreEqual(LOCKED, (Walker.Find('tim_func_door_183') as TD3Door).IsLocked, 'tim_func_door_183 is locked');
  ClickGui('tim_func_static_2388', PDA_BUTTON_Y);
  WaitForDoorUnlocked('tim_func_door_183', DOOR_FRAMES);
  OpenDoor('tim_func_door_183');
  ClearAndRecover('the door of the clearance');
  TouchIfThere('trigger_once_29');
  ClearAndRecover('the corridor of trigger_once_29');

  // the hydrocon: the maggots (trigger_count_6) unlock tim_func_door_190
  OpenDoor('tim_func_door_187');
  TouchIfThere('trigger_once_24');
  TouchIfThere('trigger_once_25');
  WaitForDoorUnlocked('tim_func_door_190', FIGHT_FRAMES);
  ClearAndRecover('the maggots of the hydrocon');
  OpenDoor('tim_func_door_190');
  ClearAndRecover('behind the hydrocon');
end;

procedure TTestD3GameAlphaLabs1Walk.WalkExit;
var
  LDoor: TD3Door;
  LTitle: AnsiString;
begin
  OpenDoor('tim_func_door_188');
  OpenDoor('tim_func_door_180');
  ClearAndRecover('the door of the viewing room');
  PickUpAll(['weapon_machinegun_3', 'ammo_clip_large_14']);
  TouchIfThere('trigger_once_52');
  // the second time that the door opens trigger_count_3 arms trigger_once_57, behind a player who comes back: not
  // on the way
  OpenDoor('tim_func_door_192');
  ClearAndRecover('the corridor of the last hydrocon');
  PickUpAll(['ammo_clip_small_8', 'ammo_clip_small_9', 'ammo_shells_small_7']);

  // the lobby of the exit: tim_trigger_once_24 locks it, the six maggots (trigger_count_7) unlock it
  OpenDoor('mal_func_static_1629');
  HealWith(['item_medkit_small_7']);
  Touch('tim_trigger_once_24');
  LDoor := Walker.Find('mal_func_static_1629') as TD3Door;
  Assert.AreEqual(LOCKED, LDoor.IsLocked, 'target_lock_4 locks the lobby');
  WaitForDoorUnlocked('mal_func_static_1629', FIGHT_FRAMES);
  ClearAndRecover('the maggots of the lobby');
  PickUpAll(['item_armor_security_10']);

  // the panel opens the elevator and ends the objective (trigger_relay_201), the gui inside ends the level
  // (tim_target_endlevel_1)
  LTitle := Walker.Find('item_objectivecomplete_1').SpawnArgs.GetString('objectivetitle');
  Assert.IsTrue(HasObjective(LTitle), 'the objective of the level is still open');
  ClickGui('func_static_5528');
  WaitForDoorOpen('lobby1right', DOOR_FRAMES);
  Walker.RunFrames(START_FRAMES);
  Assert.IsFalse(HasObjective(LTitle), 'item_objectivecomplete_1 ends the objective');
  LeaveBy('mal_func_static_1877', SAlphaLabs2);
end;

procedure TTestD3GameAlphaLabs1Walk.SuAlphaLabs1DovrebbeArrivareAdAlphaLabs2SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkEntrance;
  WalkEnergyPlasma;
  WalkGasLine;
  WalkMaggotRoom;
  WalkStorage;
  WalkHydrocon;
  WalkExit;
  AssertNoUnsupportedEventsBut([]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAlphaLabs1Walk);

end.
