{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - game/admin walked from its   }
{  start to its exit with its own scripts                                      }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. The sequence of the triggers comes from the map and  }
{  its script; the player is moved from one trigger to the next, and the       }
{  doors, the guis, the monsters and the scripts do the rest.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelWalkAdmin;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>game/admin (Administration) walked as a player walks it, on the real data</summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameLevelWalkAdmin = class(TD3LevelWalkSteps)
  strict private
    procedure Resupply;
    procedure SurviveLong(const AStep: string);
    procedure WalkStart;
    procedure WalkHall;
    procedure WalkExitWithoutPda;
    procedure WalkDoorBreak;
    procedure WalkControlRoom;
    procedure WalkUpperFloor;
    procedure WalkExit;
    function IsDoorLocked(const AName: AnsiString): Boolean;
  public
    /// <summary>
    ///   admin from the elevator to the gui of the exit: the conversation overheard, the hall, the door that wants
    ///   the PDA of Banks, the imps that break the door, the control room (the pinky behind the glass; its gui
    ///   unlocks two doors), the upper floor with the PDA, the way back and the exit, that starts game/alphalabs1
    /// </summary>
    [Test]
    procedure SuAdminDovrebbeArrivareAAlphaLabs1SeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SAdmin = 'game/admin';
  SAlphaLabs1 = 'game/alphalabs1';
  // the restorePosition of the arms of the archives (map_admin1::main) is the work of another branch
  SRestorePosition = 'restorePosition';
  // the effect of an imp that teleports in (idEntityFx::StartFx is not ported): nothing waits for it
  SStartFx = 'startFx';
  MACHINEGUN_SLOT = 3;
  SHealth = 'health';
  SArmor = 'item_armor_security';
  SBullets = 'ammo_clip_large';
  SShells = 'ammo_shells_large';
  GLASS_FRAMES = 3000;
  // Btn2 of admin_pda_door.gui (250 .. 361 of 480) and TextButton1 of admincontrol.gui (266 .. 420 of 480)
  PDA_DOOR_BUTTON_Y = 0.636;
  CONTROL_BUTTON_Y = 0.71;
  // trigger_relay_37 and tim_trigger_relay_11: 2 s
  RELAY_FRAMES = 240;
  // the long fights, a second and a half at a time
  ROUND_FRAMES = 180;
  LONG_FIGHT_ROUNDS = 30;
  QUIET_FRAMES = 90;
  WOUNDED_HEALTH = 50;
  // tim_trigger_relay_11 names tim_func_door_175 too, that the map does not have; 3 s to open
  EXIT_DOOR = 'xfunc_static_4212';
  EXIT_DOOR_FRAMES = 480;
  // the medkits that a player in good health may have left behind
  MEDKITS: array [0 .. 7] of AnsiString = ('tim_item_medkit_4', 'tim_item_medkit_9', 'tim_item_medkit_2',
    'tim_item_medkit_3', 'tim_item_medkit_6', 'tim_item_medkit_5', 'item_medkit_3', 'item_medkit_4');
  // the inv_name of item_pda_2 and the gui_parm7 of the door of the exit (#str_02650)
  BANKS_PDA = 'Director William Banks';

function TTestD3GameLevelWalkAdmin.IsDoorLocked(const AName: AnsiString): Boolean;
begin
  Result := (Walker.Find(AName) as TD3Door).IsLocked <> 0;
end;

// The player of the test shoots standing still: he does not dodge, retreat nor use the way back to heal. Before the
// long fights, and when he is hurt during them, he gets what he would save by moving; without it he dies on the
// stairs of the library.
procedure TTestD3GameLevelWalkAdmin.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in [SHealth, SArmor, SBullets, SBullets, SShells] do
    Walker.Give(LItem);
  Report('resupplied by the test');
end;

procedure TTestD3GameLevelWalkAdmin.SurviveLong(const AStep: string);
var
  LRound: Integer;
  LOver: Boolean;
begin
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
end;

procedure TTestD3GameLevelWalkAdmin.WalkStart;
var
  LWalker: TD3LevelWalker;
  LAmmo: AnsiString;
begin
  LWalker := Walker;
  Walker.Start(SAdmin, START_FRAMES);
  // what the player carries from mars_city2, the same weapons of the relay devmap of the map
  Walker.Give('weapon_pistol');
  Walker.Give('weapon_shotgun');
  Walker.Give('weapon_machinegun');
  for LAmmo in [SBullets, SBullets, SBullets, SShells, SShells, SArmor] do
    Walker.Give(LAmmo);
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun is raised');
  Report('start');
  TouchIfThere('trigger_once_4');
  WaitFor('the doors of the elevator open',
    function: Boolean
    begin
      Result := (LWalker.Find('func_door_242') as TD3Door).IsOpen;
    end, 2 * DOOR_FRAMES);
  // Swann and Campbell talk to Banks (three cameras, skipped)
  Touch('trigger_once_21');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES), 'the conversation overheard ends');
  Report('the conversation overheard');
end;

procedure TTestD3GameLevelWalkAdmin.WalkHall;
begin
  PickUpAll(['item_armor_shard_17', 'item_armor_shard_18', 'item_armor_shard_25', 'item_armor_shard_26']);
  Touch('tim_trigger_once_4');
  Survive('the hall');
  HealWith(['item_medkit_5']);
  TouchIfThere('trigger_once_28');
  PickUpAll(['ammo_clip_large_15', 'ammo_shells_small_4', 'tim_ammo_clip_large_4']);
  OpenDoor('tim_func_door_109');
  Touch('tim_trigger_once_30');
  Survive('behind the first door');
  HealWith(['item_medkit_5', 'item_medkit_1']);
  Touch('trigger_once_23');
  Survive('the corridor');
  HealWith(['item_medkit_5', 'item_medkit_1']);
  OpenDoor('tim_func_door_114');
  TouchIfThere('tim_trigger_once_6');
  TouchIfThere('trigger_once_29');
  Survive('the office');
  PickUpAll(['item_armor_security_10', 'ammo_clip_large_14', 'ammo_shells_small_3']);
  HealWith(['tim_item_medkit_5']);
  OpenDoor('tim_func_door_116');
  Touch('tim_trigger_once_39');
  TouchIfThere('tim_trigger_once_32');
  Survive('the large room');
  PickUpAll(['ammo_shells_small_1', 'item_armor_security_14']);
  HealWith(['tim_item_medkit_5']);
  Touch('trigger_once_44');
  Survive('the meeting room');
  HealWith(['tim_item_medkit_5', 'item_medkit_3', 'item_medkit_4']);
  Touch('trigger_once_20');
  Survive('the marine');
  // the large room, the office and the meeting room again: armor and ammunition
  PickUpAll(['item_armor_security_9', 'ammo_shells_large_1', 'item_armor_shard_3', 'item_armor_shard_4',
    'item_armor_shard_6', 'item_armor_shard_19', 'item_armor_shard_20', 'item_armor_security_6',
    'ammo_clip_large_13', 'tim_ammo_shells_small_4', 'tim_ammo_shells_small_5']);
end;

procedure TTestD3GameLevelWalkAdmin.WalkExitWithoutPda;
var
  LObjectives: Integer;
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  LObjectives := Walker.Player.Journal.Objectives.Count;
  Assert.IsFalse(Walker.Player.Journal.PdaSecurity.Contains(BANKS_PDA), 'no PDA of Banks yet');
  Assert.IsTrue(Walker.ClickGui('func_static_2042', 1, PDA_DOOR_BUTTON_Y), 'the gui of the door of the exit');
  WaitFor('item_objective_banks',
    function: Boolean
    begin
      Result := LWalker.Player.Journal.Objectives.Count = LObjectives + 1;
    end, RELAY_FRAMES);
  Assert.IsTrue(IsDoorLocked(EXIT_DOOR), 'the door of the exit stays locked without the PDA');
end;

procedure TTestD3GameLevelWalkAdmin.WalkDoorBreak;
begin
  Resupply;
  Touch('trigger_once_10');
  Touch('trigger_once_2_door_break');
  Walker.RunFrames(RELAY_FRAMES);
  SurviveLong('the imps that break the door');
  HealWith(['item_medkit_5', 'item_medkit_1', 'tim_item_medkit_5', 'item_medkit_3', 'item_medkit_4']);
  Touch('trigger_once_34');
  Survive('the east corridor');
  OpenDoor('func_door_245');
  Touch('tim_trigger_once_13');
  Survive('the lights go out');
  PickUpAll(['ammo_clip_small_3', 'ammo_clip_small_4', 'ammo_clip_small_5']);
  TouchIfThere('tim_trigger_once_27');
  HealWith(['tim_item_medkit_6', 'tim_item_medkit_2']);
  OpenDoor('tim_func_door_130');
  Survive('the way to the control room');
end;

procedure TTestD3GameLevelWalkAdmin.WalkControlRoom;
var
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  Assert.IsTrue(IsDoorLocked('tim_func_door_156'), 'the door of the library is locked');
  Assert.IsTrue(IsDoorLocked('tim_func_door_110'), 'the door to the hall is locked');
  Assert.IsTrue(Walker.ClickGui('tim_func_static_2258', 1, CONTROL_BUTTON_Y), 'the gui of the control room');
  Assert.IsTrue(Walker.WaitForCinematic(INTRO_FRAMES), 'the pinky at the glass');
  WaitFor('the control room unlocks the doors',
    function: Boolean
    begin
      Result := not IsDoorLocked('tim_func_door_156') and not IsDoorLocked('tim_func_door_110');
    end, RELAY_FRAMES);
  // admin_doorframe_pinkyattack shakes the door for 13.5 s, then the pinky comes through the glass
  DefendUntil('the pinky that breaks the glass',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find('monster_demon_pinky_4')) or
        (LWalker.Find('monster_demon_pinky_4').Health <= 0);
    end, GLASS_FRAMES);
  // func_remove_10 took the trigger of the radio at the locked door of the library
  Assert.IsNull(Walker.Find('trigger_once_31'), 'trigger_once_31 removed by the relay of the control room');
  HealWith(['tim_item_medkit_3']);
  PickUpAll(['item_armor_shard_21', 'item_armor_shard_22']);
end;

procedure TTestD3GameLevelWalkAdmin.WalkUpperFloor;
begin
  Resupply;
  OpenDoor('tim_func_door_156');
  SurviveLong('the library');
  HealWith(['tim_item_medkit_3', 'tim_item_medkit_6', 'tim_item_medkit_2']);
  PickUpAll(['ammo_clip_small_6', 'ammo_clip_small_8', 'tim_ammo_shells_small_3']);
  Resupply;
  Touch('trigger_once_17');
  SurviveLong('the stairs');
  TouchIfThere('trigger_once_18');
  Survive('the upper floor');
  Resupply;
  Touch('tim_trigger_once_20');
  SurviveLong('the pinky of the offices');
  HealWith(['tim_item_medkit_9', 'tim_item_medkit_4', 'tim_item_medkit_2']);
  PickUpAll(['item_armor_shard_7', 'item_armor_shard_8', 'item_armor_shard_9', 'item_armor_shard_13',
    'item_armor_shard_14', 'item_armor_shard_15', 'item_armor_shard_16', 'item_armor_security_11']);
  TouchIfThere('trigger_once_45');
  TouchIfThere('trigger_once_30');
  OpenDoor('tim_func_door_151');
  PickUpAll(['tim_item_armor_security_2', 'tim_ammo_shells_small_1', 'tim_ammo_clip_large_7']);
  Touch('tim_trigger_once_12');
  Survive('the bridge');
  OpenDoor('tim_func_door_133');
  TouchIfThere('trigger_once_35');
  Touch('trigger_once_25');
  Survive('the upper offices');
  OpenDoor('tim_func_door_135');
  TouchIfThere('trigger_once_32');
  Survive('the door of Banks');
  Touch('trigger_once_37');
  Touch('item_pda_2');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Assert.IsTrue(Walker.Player.Journal.PdaSecurity.Contains(BANKS_PDA), 'the PDA of Banks gives its clearance');
  PickUpAll(['ammo_clip_small_7', 'tim_ammo_shells_small_2', 'item_armor_security_7']);
  Report('the PDA of Banks');
end;

procedure TTestD3GameLevelWalkAdmin.WalkExit;
var
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  Walker.RunFrames(TALK_FRAMES);
  Survive('with the PDA');
  TouchIfThere('tim_trigger_once_33');
  OpenDoor('tim_func_door_165_upstairs');
  Survive('the upper corridor');
  Resupply;
  TouchIfThere('tim_trigger_once_31');
  SurviveLong('the server room again');
  HealWith(MEDKITS);
  OpenDoor('tim_func_door_110');
  TouchIfThere('tim_trigger_once_36');
  Survive('the hall again');
  Resupply;
  TouchIfThere('tim_trigger_once_5');
  SurviveLong('the guards of the hall');
  TouchIfThere('trigger_once_14');
  Survive('the large room again');
  HealWith(MEDKITS);
  Assert.IsTrue(Walker.ClickGui('func_static_2042', 1, PDA_DOOR_BUTTON_Y), 'the gui of the door of the exit');
  WaitFor('the PDA opens the door of the exit',
    function: Boolean
    begin
      Result := (LWalker.Find(EXIT_DOOR) as TD3Door).IsOpen;
    end, EXIT_DOOR_FRAMES);
  LeaveBy('func_static_5380', SAlphaLabs1);
end;

procedure TTestD3GameLevelWalkAdmin.SuAdminDovrebbeArrivareAAlphaLabs1SeguendoGliScript;
begin
  if not HasData then
    Exit;
  WalkStart;
  WalkHall;
  WalkExitWithoutPda;
  WalkDoorBreak;
  WalkControlRoom;
  WalkUpperFloor;
  WalkExit;
  AssertNoUnsupportedEventsBut([SRestorePosition, SStartFx]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameLevelWalkAdmin);

end.
