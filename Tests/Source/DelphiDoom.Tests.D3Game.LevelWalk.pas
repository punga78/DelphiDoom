{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the levels of the real data  }
{  walked through their triggers and scripts                                   }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. The player is moved only from one trigger to the     }
{  next (or behind the character that leads him), talks to the characters,     }
{  opens the doors by walking to them, closes the PDA and clicks the guis; the }
{  doors, the characters, the cinematics and the end of the level are what the }
{  scripts and the entities of the map do. Every step checks an effect read    }
{  from the map. No oracle: the expected effects are read from the .map and    }
{  the .script files, not from a run of the original.                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelWalk;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalker;

type
  /// <summary>
  ///   The levels of Doom 3 walked as a player walks them: from trigger to trigger, talking to the characters,
  ///   clicking the guis, waiting for the doors and the cinematics of the scripts
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameLevelWalk = class
  strict private
    FBase: string;
    FWalker: TD3LevelWalker;
    class function Base: string; static;
    procedure Report(const AStep: string);
    procedure Touch(const AName: AnsiString; const AMaxFrames: Integer = 150);
    procedure TouchIfThere(const AName: AnsiString);
    procedure Talk(const AName: AnsiString);
    procedure OpenDoor(const AName: AnsiString);
    procedure WaitFor(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    procedure LeaveBy(const AEntityName, ANextMap: AnsiString);
    procedure AssertNoUnsupportedEventsBut(const AKnown: array of string);
    procedure WalkMarsCity1;
    procedure WalkUnderground;
    procedure WalkMarsCity2;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   mars_city1 from the end of the intro to the elevator of the exit: the guards of the hangar, the checkpoint
    ///   of the bioscanner (the guard of its window follows his conversation, the bioscanner runs, the door opens and
    ///   shuts behind the player), the reception, the PDA of the kitchen, the sergeant (his cinematic and the
    ///   sentry that leads the player to the exit) and the gui of the elevator, through the triggers and the scripts
    ///   of the level
    /// </summary>
    [Test]
    procedure SuMarsCity1DovrebbeArrivareAllUscitaSeguendoGliScript;
    /// <summary>
    ///   mc_underground from the elevator to the invasion: the security check gives the weapons back, the way through
    ///   the people of the level to the old communications, the door that starts the invasion and the zombie of the
    ///   room killed with the pistol, through the triggers and the scripts of the level (the map is loaded with
    ///   +map: nothing of mc_underground asks for what mars_city1 gives)
    /// </summary>
    [Test]
    procedure SuMcUndergroundDovrebbeArrivareAllInvasioneSeguendoGliScript;
    /// <summary>
    ///   mars_city2 from the start: the player brings the pistol of mc_underground (given by the test: the map is
    ///   loaded with +map), picks up the weapons of the start and fights his way through the triggers and the
    ///   scripts of the level
    /// </summary>
    [Test]
    procedure SuMarsCity2DovrebbeAttraversareIlPrimoTrattoSeguendoGliScript;
  end;

implementation

uses
  System.IOUtils, System.StrUtils, System.RegularExpressions, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Trigger.Multi, DelphiDoom.D3Host.Session;

const
  SPak = 'base\pak000.pk4';
  SMarsCity = 'game/mars_city1';
  SUnderground = 'game/mc_underground';
  SMarsCity2 = 'game/mars_city2';
  START_FRAMES = 100;
  INTRO_FRAMES = 7000;
  TALK_FRAMES = 60;
  DOOR_FRAMES = 240;
  // the guard of the window of the checkpoint talks through his path before he enables the footprints
  CHECKPOINT_FRAMES = 1500;
  SENTRY_FRAMES = 6000;
  LEAVE_FRAMES = 120;
  // the guard of the security check of mc_underground talks before he enables trigger_once_96
  CHECK_FRAMES = 4000;
  PISTOL_SLOT = 1;
  // def_weapon3 of player_doommarine
  MACHINEGUN_SLOT = 3;
  RAISE_FRAMES = 240;
  FIGHT_FRAMES = 1500;
  ARRIVED_DISTANCE = 64.0;
  TELEPORT_DISTANCE = 1.0;
  // func_door::locked of the scripts: lock( 2 ) and lock( 0 )
  LOCKED = 2;
  SUnsupported = 'script event ''([^'']+)'' is not supported';

class function TTestD3GameLevelWalk.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3GameLevelWalk.Setup;
begin
  FBase := Base;
  FWalker := nil;
  if FBase <> '' then
    FWalker := TD3LevelWalker.Create(FBase);
end;

procedure TTestD3GameLevelWalk.TearDown;
begin
  FreeAndNil(FWalker);
end;

procedure TTestD3GameLevelWalk.Report(const AStep: string);
var
  LLine: string;
begin
  FWalker.Log(AStep);
  for LLine in FWalker.NewProblems do
    FWalker.Log('    ' + LLine);
end;

procedure TTestD3GameLevelWalk.Touch(const AName: AnsiString; const AMaxFrames: Integer);
begin
  Assert.IsNotNull(FWalker.Find(AName), string(AName) + ' is there');
  Assert.IsTrue(FWalker.TouchTrigger(AName, AMaxFrames), string(AName) + ' touched (gone)');
  Report('touch ' + string(AName));
end;

procedure TTestD3GameLevelWalk.TouchIfThere(const AName: AnsiString);
begin
  // a trigger next to the one before may have been touched on the way
  if Assigned(FWalker.Find(AName)) then
    Touch(AName)
  else
    Report(string(AName) + ' touched on the way');
end;

procedure TTestD3GameLevelWalk.Talk(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.Talk(AName), string(AName) + ': the focus on the character');
  FWalker.RunFrames(TALK_FRAMES);
  Report('talk to ' + string(AName));
end;

procedure TTestD3GameLevelWalk.OpenDoor(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.OpenDoor(AName, DOOR_FRAMES), string(AName) + ' opened by its trigger');
  Report('open ' + string(AName));
end;

procedure TTestD3GameLevelWalk.WaitFor(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
begin
  Assert.IsTrue(FWalker.WaitUntil(ACondition, AMaxFrames), AStep);
  Report(AStep);
end;

procedure TTestD3GameLevelWalk.LeaveBy(const AEntityName, ANextMap: AnsiString);
var
  LWalker: TD3LevelWalker;
  LNextMap: string;
begin
  Assert.IsTrue(FWalker.ClickGui(AEntityName), string(AEntityName) + ': the focus on its gui');
  LWalker := FWalker;
  LNextMap := 'maps/' + string(ANextMap);
  Assert.IsTrue(FWalker.WaitUntil(
    function: Boolean
    begin
      Result := string(LWalker.Engine.Session.MapName) = LNextMap;
    end, LEAVE_FRAMES), string(AEntityName) + ': the session command ''' +
    string(FWalker.Engine.Session.GameCommand) + '''');
  Assert.AreEqual(Ord(ssInGame), Ord(FWalker.Engine.Session.Status), 'the next map runs');
  Report('left by ' + string(AEntityName));
end;

procedure TTestD3GameLevelWalk.AssertNoUnsupportedEventsBut(const AKnown: array of string);
var
  LMatch: TMatch;
  LKnown: string;
  LFound: Boolean;
begin
  for LMatch in TRegEx.Matches(FWalker.Output, SUnsupported) do
  begin
    LFound := False;
    for LKnown in AKnown do
      LFound := LFound or (LMatch.Groups[1].Value = LKnown);
    Assert.IsTrue(LFound, 'an event of the scripts without a handler: ' + LMatch.Groups[1].Value);
  end;
end;

procedure TTestD3GameLevelWalk.WalkMarsCity1;
var
  LWalker: TD3LevelWalker;
  LExit, LSarge: TD3Entity;
  LDoor: TD3Door;
  LStepOn: TD3TriggerMulti;
  LSkipped, LPdas: Integer;
begin
  LWalker := FWalker;
  FWalker.Start(SMarsCity, START_FRAMES);
  // the intro: trigger_relay_21 -> startcamera1 -> the cameras, skipped as ESC does, then info_player_teleport_1
  Assert.IsTrue(FWalker.WaitForCinematic(INTRO_FRAMES, 0), 'the intro');
  FWalker.RunFrames(START_FRAMES);
  LExit := FWalker.Find('info_player_teleport_1');
  Assert.IsTrue((FWalker.Player.GetPhysics.GetOrigin - LExit.GetPhysics.GetOrigin).Length < TELEPORT_DISTANCE,
    'the player at the end of the intro');
  Report('the intro');

  // the hangar: the tips, the security guard with the PDA and the civilian
  Touch('trigger_facing_1');
  Touch('trigger_once_13');
  FWalker.RunFrames(START_FRAMES * 2);
  Talk('marscity_security_goggles_pda_2');
  Touch('trigger_once_33');
  Touch('trigger_once_23');
  TouchIfThere('fredciv1trigger');
  FWalker.RunFrames(START_FRAMES);
  Talk('marscity_civilian1_1');
  Touch('trigger_facing_5');

  // the checkpoint: trigger_once_15 locks the doors (bioscan_lockdoors) and wakes the guard of the window, whose
  // path_conversation_8 enables the footprints; on them the guard follows checkinalt1
  // (idTarget_CallObjectFunction: follow_alternate_path1), scans (bioscan_go) and opens the door (cleared_relay ->
  // bioscan_opendoor); trigger_once_21 shuts it behind the player (bioscan_noreturn)
  Touch('trigger_once_20');
  Touch('trigger_once_15');
  LDoor := FWalker.Find('func_door_9') as TD3Door;
  Assert.AreEqual(LOCKED, LDoor.IsLocked, 'bioscan_lockdoors locks func_door_9');
  LStepOn := FWalker.Find('stepontrigger') as TD3TriggerMulti;
  WaitFor('path_conversation_8 enables the footprints',
    function: Boolean
    begin
      Result := not LStepOn.TriggerFirst;
    end, CHECKPOINT_FRAMES);
  Touch('stepontrigger');
  WaitFor('the bioscanner opens func_door_9',
    function: Boolean
    begin
      Result := LDoor.IsOpen and (LDoor.IsLocked = 0);
    end, CHECKPOINT_FRAMES);
  Touch('trigger_once_21');
  Assert.AreEqual(LOCKED, LDoor.IsLocked, 'bioscan_noreturn locks func_door_9 again');

  // the reception: its cinematic (skipped) and the primary objective
  Touch('trigger_once_36');
  Touch('trigger_facing_2');
  TouchIfThere('trigger_once_34');
  OpenDoor('tim_func_door_71');
  LSkipped := FWalker.CinematicsSkipped;
  Touch('reception_trigger');
  WaitFor('the cinematic of the reception',
    function: Boolean
    begin
      Result := (LWalker.CinematicsSkipped > LSkipped) and not LWalker.InCinematic;
    end, INTRO_FRAMES);
  // the end of the cinematic puts the player at info_player_teleport_recep, inside trigger_once_30
  TouchIfThere('trigger_once_30');
  WaitFor('the primary objective of trigger_relay_32',
    function: Boolean
    begin
      Result := LWalker.Player.Journal.PrimaryObjective <> '';
    end, START_FRAMES);

  // through Mars City to the sergeant: the PDA of the kitchen opens the PDA (the first one, idPlayer::GivePDA), that
  // the player closes
  Touch('trigger_once_25');
  Touch('trigger_once_3');
  Touch('trigger_once_4');
  Touch('trigger_once_8');
  FWalker.RunFrames(START_FRAMES * 3);
  Touch('trigger_once_7');
  Touch('trigger_once_5');
  Touch('trigger_once_28');
  Touch('trigger_once_9');
  LPdas := FWalker.Player.Journal.Pdas.Count;
  Touch('item_pda_53');
  Assert.AreEqual(LPdas + 1, FWalker.Player.Journal.Pdas.Count, 'the PDA of the kitchen');
  Assert.IsTrue(FWalker.ClosePda(START_FRAMES), 'the PDA closed');
  Touch('trigger_facing_3');
  Touch('trigger_multiple_10');
  Touch('trigger_once_14');
  Touch('maintconvo1');
  Touch('trigger_once_38');
  Touch('trigger_once_12');
  FWalker.RunFrames(START_FRAMES * 2);
  Talk('tim_char_marine_helmet_p90_1');
  Touch('trigger_once_17');
  Touch('trigger_once_29');
  Touch('trigger_once_31');
  FWalker.RunFrames(START_FRAMES * 3);

  // the sergeant: his door (trigger_relay_38: the cinematic), its frame command teleports the player to sargetele
  // (sentrytrig), the sentry leads him back to the basement doors that the cinematic has unlocked
  LSkipped := FWalker.CinematicsSkipped;
  OpenDoor('tim_func_door_180');
  LSarge := FWalker.Find('sargetele');
  WaitFor('the cinematic of the sergeant and sentrytrig',
    function: Boolean
    begin
      Result := (LWalker.CinematicsSkipped > LSkipped) and not LWalker.InCinematic and
        ((LWalker.Player.GetPhysics.GetOrigin - LSarge.GetPhysics.GetOrigin).Length < ARRIVED_DISTANCE);
    end, INTRO_FRAMES);
  Assert.IsTrue(FWalker.Follow('sentry_leader',
    function: Boolean
    begin
      Result := (LWalker.Find('sentry_leader').GetPhysics.GetOrigin -
        LWalker.Find('sentry_destination').GetPhysics.GetOrigin).Length < ARRIVED_DISTANCE;
    end, SENTRY_FRAMES), 'the sentry leads the player to sentry_destination');
  Report('the sentry at sentry_destination');
  // the second objective (item_objectivecomplete_2): on the way of the sentry, or by the basement doors
  TouchIfThere('trigger_once_32');

  // the exit: the tip of the PDA (trigger_relay_42 of the PDA of the kitchen enabled trigger_once_35), then the gui
  // of the elevator
  TouchIfThere('trigger_once_39');
  Touch('trigger_once_35');
  Assert.IsTrue(FWalker.ClosePda(START_FRAMES), 'no PDA open');
  LeaveBy('func_static_4315', SUnderground);
end;

procedure TTestD3GameLevelWalk.SuMarsCity1DovrebbeArrivareAllUscitaSeguendoGliScript;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  WalkMarsCity1;
  // the mouse of trigger_once_14 runs on a spline (func_splinemover): the splines of the movers are not ported
  AssertNoUnsupportedEventsBut(['startSpline', 'removeInitialSplineAngles']);
end;

procedure TTestD3GameLevelWalk.WalkUnderground;
var
  LWalker: TD3LevelWalker;
  LSkipped: Integer;
  LZombie: TD3Entity;
  LObjective: AnsiString;
begin
  LWalker := FWalker;
  FWalker.Start(SUnderground, START_FRAMES);
  Report('the start of mc_underground');

  // the security check: out of the elevator trigger_once_74 wakes the guard of the window (talktrigger), his path
  // enables trigger_once_96 (trigger_relay_219) where the player waits: the weapons come back
  // (target_enableweapons_1) with the pistol of the locker (trigger_relay_255: weapon_pistol_1)
  Assert.IsTrue(FWalker.Player.Weapons.HiddenWeapon, 'no_Weapons at the start');
  Touch('trigger_once_74');
  Touch('trigger_once_96', CHECK_FRAMES);
  WaitFor('the weapons and the pistol given back',
    function: Boolean
    begin
      Result := not LWalker.Player.Weapons.HiddenWeapon and LWalker.Player.Inventory.HasWeapon(PISTOL_SLOT);
    end, START_FRAMES);

  // to the old communications: Daniel and his crane, Charles, Todd, Ian, Mark Ryan
  Touch('trigger_once_115');
  Touch('trigger_once_73');
  Touch('trigger_once_109');
  Touch('trigger_once_102');
  Touch('trigger_once_97');
  FWalker.RunFrames(START_FRAMES);
  Talk('charles');
  Touch('trigger_once_134');
  Touch('trigger_once_133');
  Touch('trigger_once_135');
  Assert.IsTrue(FWalker.ClosePda(START_FRAMES), 'no PDA open');
  Touch('trigger_once_78');
  FWalker.RunFrames(START_FRAMES);
  Talk('todd');
  Touch('trigger_once_94');
  FWalker.RunFrames(START_FRAMES);
  Talk('ian');
  Touch('trigger_once_110');
  Touch('trigger_once_106');
  Touch('trigger_once_114');
  Touch('trigger_once_76');
  Touch('trigger_once_93');
  FWalker.RunFrames(START_FRAMES);
  Talk('underground_security_helmet_mark_3');
  Touch('trigger_once_122');
  Touch('trigger_once_83');
  Touch('trigger_once_131');
  Touch('trigger_once_138');

  // the invasion: the door of the old communications starts it (trigger_relay_244: the cameras, skipped), then
  // postinvasion_relay (after_invasion) and the zombie of the room, whose death gives the next objective
  // (return_objective_relay -> target_primaryobjective_2)
  LSkipped := FWalker.CinematicsSkipped;
  OpenDoor('func_door_74');
  WaitFor('the cinematic of the invasion',
    function: Boolean
    begin
      Result := (LWalker.CinematicsSkipped > LSkipped) and not LWalker.InCinematic;
    end, INTRO_FRAMES);
  LZombie := FWalker.Find('comm_zombie');
  Assert.IsNotNull(LZombie, 'comm_zombie');
  WaitFor('the zombie of the old communications shown by the invasion',
    function: Boolean
    begin
      Result := not LZombie.IsHidden;
    end, INTRO_FRAMES);
  Assert.IsTrue(FWalker.RaiseWeapon(PISTOL_SLOT, RAISE_FRAMES), 'the pistol raised');
  LObjective := FWalker.Player.Journal.PrimaryObjective;
  Assert.IsTrue(FWalker.Fight('comm_zombie', FIGHT_FRAMES), 'comm_zombie killed by the pistol');
  Assert.IsTrue(FWalker.Player.Health > 0, 'the player survives the zombie');
  WaitFor('the objective of return_objective_relay',
    function: Boolean
    begin
      Result := LWalker.Player.Journal.PrimaryObjective <> LObjective;
    end, START_FRAMES * 3);
end;

procedure TTestD3GameLevelWalk.SuMcUndergroundDovrebbeArrivareAllInvasioneSeguendoGliScript;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  WalkUnderground;
  // not ported (docs\PENDING_ISSUES.md, #299): the cover of the zombies (moveToCover, getClosestHiddenTarget: the
  // AAS search for a hidden place and idAI::EntityCanSeePos) and idEntity::Teleport of restorePosition (the crane
  // of the invasion); testAnimMove is ported since mars_city2
  AssertNoUnsupportedEventsBut(['getClosestHiddenTarget', 'moveToCover', 'restorePosition']);
end;

procedure TTestD3GameLevelWalk.WalkMarsCity2;
var
  LWalker: TD3LevelWalker;
  LHatch: TD3Door;
begin
  LWalker := FWalker;
  FWalker.Start(SMarsCity2, START_FRAMES);
  Report('the start of mars_city2');
  // what the player brings from mc_underground: the pistol and its clips
  FWalker.Give('weapon_pistol');
  FWalker.Give('ammo_clip_small');
  Report('the pistol of mc_underground');
  // the weapons of the airlock (the flashlight of player_doommarine is his already: idItem leaves it there)
  Touch('tim_weapon_machinegun_1');
  Touch('tim_weapon_shotgun_2');
  Assert.IsTrue(FWalker.Player.Inventory.HasWeapon(MACHINEGUN_SLOT), 'the machinegun');
  // the start is next to trigger_once_2
  TouchIfThere('trigger_once_2');
  TouchIfThere('trigger_once_75');

  // the zombie of the airlock: trigger_once_49 wakes monster_zsec_pistol_2, whose death enables trigger_once_15
  Touch('trigger_once_49');
  Assert.IsTrue(FWalker.RaiseWeapon(MACHINEGUN_SLOT, RAISE_FRAMES), 'the machinegun raised');
  Assert.IsTrue(FWalker.Fight('monster_zsec_pistol_2', FIGHT_FRAMES), 'monster_zsec_pistol_2 killed');
  Assert.IsTrue(FWalker.Player.Health > 0, 'the player survives the zombie');
  Report('the zombie of the airlock');

  // trigger_once_15 -> trigger_relay_95: the hatch opens and the ladder comes down (lower_airlock_ladder)
  LHatch := FWalker.Find('tim_func_door_231') as TD3Door;
  Touch('trigger_once_15');
  WaitFor('the hatch of the airlock opens',
    function: Boolean
    begin
      Result := LHatch.IsOpen;
    end, DOOR_FRAMES);

  // up the ladder: the maintenance man in the ceiling, then the bridge that blows up (trigger_once_8 ->
  // trigger_relay_96: func_explosion_1, removed two seconds later)
  Touch('trigger_once_4');
  TouchIfThere('trigger_once_42');
  TouchIfThere('trigger_once_22');
  Assert.IsNotNull(FWalker.Find('func_explosion_1'), 'func_explosion_1 spawned');
  Touch('trigger_once_8');
  WaitFor('the bridge blows up (func_explosion_1 removed)',
    function: Boolean
    begin
      Result := not Assigned(LWalker.Find('func_explosion_1'));
    end, START_FRAMES * 2);

  // down to the lab: trigger_once_3 shows the zombie of the corridor and (trigger_relay_123) drops func_door_249,
  // behind which trigger_relay_124 wakes the zombie without a limb
  TouchIfThere('trigger_once_55');
  TouchIfThere('trigger_once_53');
  Touch('trigger_once_3');
  Assert.IsTrue(FWalker.Fight('monster_zombie_labcoat_pipe_2', FIGHT_FRAMES), 'the zombie of the corridor killed');
  Assert.IsTrue(FWalker.Fight('monster_zombie_labcoat_limb_1', FIGHT_FRAMES), 'the zombie behind the door killed');
  Assert.IsTrue(FWalker.Player.Health > 0, 'the player survives the zombies');
  Report('the zombies of the lab');
end;

procedure TTestD3GameLevelWalk.SuMarsCity2DovrebbeAttraversareIlPrimoTrattoSeguendoGliScript;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  WalkMarsCity2;
  // the warning on mrdr_speaker_shutter1 stays: no .def of the data has the entityDef sound_lightsout_shutter, and
  // idGameLocal::SpawnEntityDef gives the same "Unknown classname"
  AssertNoUnsupportedEventsBut([]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameLevelWalk);

end.
