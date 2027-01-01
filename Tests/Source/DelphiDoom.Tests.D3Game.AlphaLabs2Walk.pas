{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - game/alphalabs2 of the real  }
{  data walked through its triggers and scripts                                }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. The player is moved only from one trigger to the     }
{  next, opens the doors by walking to them, clicks the guis and shoots; the   }
{  doors, the monsters, the scientist, the lift and the end of the level are   }
{  what the scripts and the entities of the map do. No oracle: the expected    }
{  effects are read from alphalabs2.map and map_alphalabs2.script, not from a  }
{  run of the original.                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AlphaLabs2Walk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>
  ///   Alpha Labs Sector 2 walked as a player walks it, from the elevator of the start to the airlock of the exit
  /// </summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameAlphaLabs2Walk = class(TD3LevelWalkSteps)
  strict private
    procedure ClickGui(const AName: AnsiString; const AButtonY: Single = 0.5; const AButtonX: Single = 0.5);
    procedure Resupply;
    procedure Clear(const AStep: string);
    procedure WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
    procedure WaitUntilGone(const AName: AnsiString; const AMaxFrames: Integer);
    procedure StartLevel;
    procedure WalkEntrance;
    procedure WalkOffices;
    procedure WalkMachineRoom;
    procedure WalkBrokenFloor;
    procedure WalkLift;
    procedure WalkWithScientist;
    procedure WalkTrites;
    procedure WalkExit;
  public
    /// <summary>
    ///   alphalabs2 from the start to the airlock, that loads game/alphalabs3. The player has the weapons that the
    ///   map keeps for a game started on it (the entity <c>devmap</c>), ammunition and armor as from the levels
    ///   before; the test gives him health and ammunition again at some points (<c>Resupply</c>)
    /// </summary>
    [Test]
    procedure SuAlphaLabs2DovrebbeArrivareAdAlphaLabs3SeguendoGliScript;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.LevelWalker;

const
  SAlphaLabs2 = 'game/alphalabs2';
  SAlphaLabs3 = 'game/alphalabs3';
  SHealth = 'health';
  SArmor = 'item_armor_security';
  SBullets = 'ammo_clip_large';
  SShells = 'ammo_shells_large';
  SHOTGUN_SLOT = 2;
  MACHINEGUN_SLOT = 3;
  WOUNDED_HEALTH = 50;
  QUIET_FRAMES = 90;
  ROUND_FRAMES = 180;
  LONG_FIGHT_ROUNDS = 40;
  SHOT_FRAMES = 120;
  // trigger_relay_143: the doors of the elevator 4.5 s after the start
  ELEVATOR_FRAMES = 600;
  // move_soldier: the fourth of seven steps
  SOLDIER_FRAMES = 1800;
  // translift: 8 s from a floor to the other
  LIFT_FRAMES = 900;
  // the scientist walks to the other end of the dark corridor
  GUIDE_FRAMES = 24000;
  // exit_ladder_move of the script: about 60 s
  LADDER_FRAMES = 6000;
  // trigger_relay_161 opens the door of the airlock after 2 s
  AIRLOCK_FRAMES = 600;
  LADDER_BUTTON_X = 0.59;
  LADDER_BUTTON_Y = 0.53;

procedure TTestD3GameAlphaLabs2Walk.ClickGui(const AName: AnsiString; const AButtonY, AButtonX: Single);
begin
  Assert.IsTrue(Walker.ClickGui(AName, 1, AButtonY, AButtonX), string(AName) + ': the focus on its gui');
  Report('click ' + string(AName));
end;

procedure TTestD3GameAlphaLabs2Walk.Resupply;
var
  LItem: AnsiString;
begin
  for LItem in [SHealth, SArmor, SBullets, SBullets, SShells] do
    Walker.Give(LItem);
  Report('resupplied by the test');
end;

procedure TTestD3GameAlphaLabs2Walk.Clear(const AStep: string);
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

procedure TTestD3GameAlphaLabs2Walk.WaitForDoorUnlocked(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameAlphaLabs2Walk.WaitForDoorOpen(const ADoor: AnsiString; const AMaxFrames: Integer);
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

procedure TTestD3GameAlphaLabs2Walk.WaitUntilGone(const AName: AnsiString; const AMaxFrames: Integer);
var
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  DefendUntil(string(AName) + ' gone',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find(AName));
    end, AMaxFrames);
end;

procedure TTestD3GameAlphaLabs2Walk.StartLevel;
var
  LItem: AnsiString;
begin
  Walker.Start(SAlphaLabs2, START_FRAMES);
  Report('the start of alphalabs2');
  // idPlayer::Spawn with the devmap key (the command devmap): the weapons of this point of the game
  Walker.Find('devmap').ActivateTargets(Walker.Player);
  Walker.RunFrames(START_FRAMES);
  // and what a player brings from the levels before (their items, not taken here)
  for LItem in [SBullets, SBullets, SBullets, SBullets, SShells, SShells, SArmor, SArmor] do
    Walker.Give(LItem);
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'no PDA open');
  Assert.IsTrue(Walker.Player.Inventory.HasWeapon(SHOTGUN_SLOT), 'the shotgun');
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Report('the weapons of devmap');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkEntrance;
var
  LDoor: TD3Door;
begin
  // the doors of the elevator (trigger_relay_143), then the soldier pulled into the dark
  WaitForDoorOpen('func_door_258', ELEVATOR_FRAMES);
  TouchIfThere('trigger_once_98');
  Touch('trigger_once_30');
  LDoor := Walker.Find('tim_func_door_202') as TD3Door;
  WaitFor('move_soldier locks the way out',
    function: Boolean
    begin
      Result := LDoor.IsLocked <> 0;
    end, SOLDIER_FRAMES);
  TouchIfThere('trigger_once_34');
  Clear('the soldier');
  // spawn_imp_entrance: the imp; its death (trigger_once_31) unlocks the door (unlock_start_door)
  Touch('trigger_once_18');
  WaitForDoorUnlocked('tim_func_door_202', FIGHT_FRAMES);
  Clear('the imps of the entrance');
  PickUpAll(['item_armor_shard_10', 'item_armor_shard_11', 'item_armor_shard_12', 'ammo_clip_small_1',
    'ammo_clip_small_2']);
  HealWith(['item_medkit_12', 'item_medkit_small_2', 'item_medkit_small_3']);
  OpenDoor('tim_func_door_202');
  TouchIfThere('trigger_once_104');
  TouchIfThere('trigger_once_23');
  Clear('the imp of trigger_once_23');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkOffices;
begin
  Resupply;
  Touch('trigger_once_48');
  Clear('the guard of trigger_once_48');
  TouchIfThere('trigger_once_11');
  Clear('the trapdoor of trigger_once_11');
  TouchIfThere('trigger_once_50');
  Clear('the imp of trigger_once_50');
  TouchIfThere('trigger_once_9');
  Clear('the zombies of trigger_once_9');
  OpenDoor('tim_func_door_208');
  Touch('item_pda_32');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  Clear('the office');

  // the door of the maggot: its death breaks the glass and pulls the air out (relay_57 .. 59, relay_170)
  OpenDoor('tim_func_door_212');
  Clear('the maggot of the corridor');
  OpenDoor('tim_func_door_218');
  Clear('the door of the corridor');
  OpenDoor('tim_func_door_220');
  TouchIfThere('trigger_once_52');
  Clear('the imp of trigger_once_52');
  HealWith(['item_medkit_2']);
  TouchIfThere('trigger_once_54');
  Clear('the guard of trigger_once_54');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkMachineRoom;
var
  LTitle: AnsiString;
begin
  Resupply;
  OpenDoor('tim_func_door_196');
  Clear('the machine room');
  OpenDoor('tim_func_door_194');
  Clear('the marines');
  // the maggot and two guards: dead (trigger_count_5), the radio calls and 9 s later gives the objective
  LTitle := Walker.Find('item_objective_1').SpawnArgs.GetString('objectivetitle');
  Touch('trigger_once_13');
  Clear('the ambush of trigger_once_13');
  Touch('item_pda_7');
  Assert.IsTrue(Walker.ClosePda(START_FRAMES), 'the PDA closed');
  PickUpAll(['item_armor_security_7']);
  DefendUntil('the objective of the radio',
    function: Boolean
    begin
      Result := HasObjective(LTitle);
    end, FIGHT_FRAMES);
  OpenDoor('mal_func_door_3');
  Clear('the door of the machine room');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkBrokenFloor;
begin
  Resupply;
  OpenDoor('mal_func_static_1639');
  Clear('the first door of the storage');
  OpenDoor('mal_func_door_1');
  Clear('the storage');
  PickUpAll(['ammo_clip_small_28']);
  // the panel of the floor (idDamagable, one of health): a shot breaks it, its targets let it fall and remove it
  Walker.StandIn('item_medkit_13', 1);
  Assert.IsTrue(Walker.Fight('func_damagable_1', SHOT_FRAMES), 'the panel of the floor is broken');
  WaitUntilGone('func_damagable_1', DOOR_FRAMES);
  HealWith(['item_medkit_13', 'item_medkit_small_4', 'item_medkit_small_5']);
end;

procedure TTestD3GameAlphaLabs2Walk.WalkLift;
var
  LLift: TD3Entity;
  LTop: Single;
begin
  Resupply;
  // the panel calls the lift, the one on it (liftmove.gui) goes down: the maggot and the imp of the shaft
  ClickGui('da_func_static_2455');
  ClickGui('translift');
  LLift := Walker.Find('translift');
  Assert.IsNotNull(LLift, 'the lift');
  LTop := LLift.GetPhysics.GetOrigin.Z;
  TouchIfThere('trigger_once_40');
  TouchIfThere('trigger_once_58');
  DefendUntil('the lift goes down',
    function: Boolean
    begin
      Result := LLift.GetPhysics.GetOrigin.Z < LTop - 100;
    end, LIFT_FRAMES);
  Clear('the shaft of the lift');
  TouchIfThere('trigger_once_57');
  Clear('the imp of the gallery');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkWithScientist;
var
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  Resupply;
  OpenDoor('func_door_183');
  TouchIfThere('trigger_once_29');
  Clear('the door of the dark');
  // he cowers while the player has an enemy: without the dormancy (g_dormancy 0) also one left far behind counts
  Assert.IsTrue(Walker.Hunt(FIGHT_FRAMES), 'no enemy left behind');
  Resupply;
  // he talks, then he leads the player with his lamp to the other end
  TouchIfThere('scientist_trigger_1');
  TouchIfThere('scientist_trigger_2');
  Report('the scientist');
  Assert.IsTrue(Walker.Follow('alphalabs2_scientist1_1',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find('trigger_once_entityname_7'));
    end, GUIDE_FRAMES), 'the scientist leads the player to the end of the dark');
  Report('the end of the dark');
  Clear('the death of the scientist');
  PickUpAll(['weapon_chaingun_1', 'item_backpack_1', 'item_armor_security_6', 'ammo_clip_small_23',
    'ammo_clip_small_24']);
  HealWith(['item_medkit_15', 'item_medkit_8', 'item_medkit_16']);
  // the chaingun comes up when it is taken, and its barrels do not turn with the trigger pulled a frame in two
  Assert.IsTrue(Walker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun again');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkTrites;
var
  LWalker: TD3LevelWalker;
begin
  LWalker := Walker;
  Resupply;
  OpenDoor('func_door_188');
  TouchIfThere('trigger_once_51');
  TouchIfThere('trigger_once_100');
  TouchIfThere('trigger_once_102');
  TouchIfThere('trigger_once_103');
  TouchIfThere('trigger_once_47');
  Clear('the corridor of trigger_once_47');
  PickUpAll(['ammo_clip_small_17', 'ammo_clip_small_18']);
  HealWith(['item_medkit_10', 'item_medkit_11']);
  TouchIfThere('trigger_once_1');
  Clear('the trites of trigger_once_1');
  TouchIfThere('trigger_once_8');
  Clear('the trite of trigger_once_8');
  // ladder.gui: the ladder comes down while the trites attack
  ClickGui('func_static_5089', LADDER_BUTTON_Y, LADDER_BUTTON_X);
  DefendUntil('the ladder is down',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find('exit_ladder_clip'));
    end, LADDER_FRAMES);
  Clear('the trites of the ladder');
end;

procedure TTestD3GameAlphaLabs2Walk.WalkExit;
begin
  ClickGui('func_static_5265');
  WaitForDoorOpen('func_door_255', AIRLOCK_FRAMES);
  Walker.RunFrames(START_FRAMES);
  LeaveBy('func_static_5253', SAlphaLabs3);
end;

procedure TTestD3GameAlphaLabs2Walk.SuAlphaLabs2DovrebbeArrivareAdAlphaLabs3SeguendoGliScript;
begin
  if not HasData then
    Exit;
  StartLevel;
  WalkEntrance;
  WalkOffices;
  WalkMachineRoom;
  WalkBrokenFloor;
  WalkLift;
  WalkWithScientist;
  WalkTrites;
  WalkExit;
  AssertNoUnsupportedEventsBut([]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAlphaLabs2Walk);

end.
