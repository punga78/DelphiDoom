//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Speed Haste: the race on the engine of Doom (SH_InitRace, SH_InitLevelCars,
//  SH_MoveCarAI and SH_MoveCarPlayer of the fork). The code of Doom is not
//  touched and mobj_t does not grow: the state of every car is the one of
//  TRacingRaceController (Games\Racing), and a thinker of the level that sits at
//  the HEAD of the thinker list does at every tic
//   - copy the position of the object of each car into its state,
//   - tick the race (the drivers, the physics, the positions, the lights),
//   - put the momentum and the angle back into the objects.
//  It runs after P_PlayerThink (that has already added the walking thrust and
//  turned the player: both are overwritten here) and before the thinkers of the
//  objects, that move the cars with the collisions of Doom: the order of the
//  fork, where SH_MoveCarAI came first in P_MobjThinker.
//
//------------------------------------------------------------------------------

unit speed_race;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Racing.Types,
  DelphiDoom.Racing.Intf,
  DelphiDoom.Racing.RaceController,
  DelphiDoom.Engine.Speed.RaceEvents,
  d_think,
  p_mobj_h;

//==============================================================================
//
// SH_ConfigureRace
// Gives the race its log and its random numbers (ComposeEngine, once)
//
//==============================================================================
procedure SH_ConfigureRace(const ALog: ILog; const ARandom: IGameRandom);

//==============================================================================
//
// SH_StartLevel
// The level has been loaded: builds the race of the circuit from the points of
// its path, makes the cars of the starting grid, and adds the thinker
//
//==============================================================================
procedure SH_StartLevel(const APath: TArray<TRacingPathThing>);

//==============================================================================
//
// SH_EndLevel
// Forgets the race of the level (the objects go with the level)
//
//==============================================================================
procedure SH_EndLevel;

//==============================================================================
//
// SH_Race
// The controller of the race of this level, nil when there is none
//
//==============================================================================
function SH_Race: TRacingRaceController;

//==============================================================================
//
// SH_RaceEvents
// What the display needs to know about the race (nil when there is none)
//
//==============================================================================
function SH_RaceEvents: TEngineSpeedRaceEvents;

//==============================================================================
//
// SH_RaceSettings
// The laps, the time and the state of the race of this level (nil when there is none)
//
//==============================================================================
function SH_RaceSettings: IRacingRaceState;

//==============================================================================
//
// SH_Random
// The random numbers of the race (the saved game keeps where they are)
//
//==============================================================================
function SH_Random: IGameRandom;

//==============================================================================
//
// SH_ScoreTable
// The table of the best times (the file SPEED.REC of the data folder)
//
//==============================================================================
function SH_ScoreTable: IRacingScoreTable;

//==============================================================================
//
// SH_SaveRecords
// Writes the table of the best times to its file
//
//==============================================================================
procedure SH_SaveRecords;

//==============================================================================
//
// SH_RebindCars
// The objects of the cars after a saved game has been loaded (the engine made them again): the player
// has its own, the cars of the computer take the objects of the grid in the order of the thinkers
//
//==============================================================================
procedure SH_RebindCars;

//==============================================================================
//
// SH_AddRaceThinker
// Puts the thinker of the race at the head of the list when the level does not have it
//
//==============================================================================
procedure SH_AddRaceThinker;

//==============================================================================
//
// SH_RaceLog
// A line in the log of the game
//
//==============================================================================
procedure SH_RaceLog(const AText: string);

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedRaceRoutines = class sealed
  strict private
    type
      TSpeedRaceThinker = record
        thinker: thinker_t;
      end;
      PSpeedRaceThinker = ^TSpeedRaceThinker;
    class procedure SH_LoadRecords; static;
    class function SH_ToRacingSkill: TRacingSkill; static;
    class function SH_ParmInt(const AOption: string; const ADefault: integer): integer; static;
    class function SH_ControllerPlayerInput: TRacingPlayerInput; static;
    class procedure T_SpeedRace(ARace: PSpeedRaceThinker); static;
    class function SH_FindCarMobj(AKey: cardinal): pointer; static;
    class procedure SH_NewCar(const AMobj: Pmobj_t; const ATrack: IRacingTrack; const ACarInfo: integer;
      const ACarId: integer; const AIsPlayer: boolean; var ACar: TRacingCarState); static;
  public
    /// <summary>Gives the race its log and its random numbers</summary>
    class procedure SH_ConfigureRace(const ALog: ILog; const ARandom: IGameRandom); static;
    /// <summary>Builds the race of the level that has been loaded</summary>
    class procedure SH_StartLevel(const APath: TArray<TRacingPathThing>); static;
    /// <summary>Forgets the race of the level</summary>
    class procedure SH_EndLevel; static;
    /// <summary>The controller of the race of this level, nil when there is none</summary>
    class function SH_Race: TRacingRaceController; static;
    /// <summary>What the display needs to know about the race, nil when there is none</summary>
    class function SH_RaceEvents: TEngineSpeedRaceEvents; static;
    /// <summary>The laps, the time and the state of the race, nil when there is none</summary>
    class function SH_RaceSettings: IRacingRaceState; static;
    /// <summary>The random numbers of the race</summary>
    class function SH_Random: IGameRandom; static;
    /// <summary>The table of the best times, read from its file the first time</summary>
    class function SH_ScoreTable: IRacingScoreTable; static;
    /// <summary>Writes the table of the best times to its file</summary>
    class procedure SH_SaveRecords; static;
    /// <summary>Gives the cars their objects again after a saved game has been loaded</summary>
    class procedure SH_RebindCars; static;
    /// <summary>Puts the thinker of the race at the head of the list when the level does not have it</summary>
    class procedure SH_AddRaceThinker; static;
    /// <summary>A line in the log of the game</summary>
    class procedure SH_RaceLog(const AText: string); static;
  end;

implementation

uses
  SysUtils,
  Classes,
  d_delphi,
  doomdef,
  doomdata,
  d_player,
  d_ticcmd,
  g_game,
  m_argv,
  m_fixed,
  tables,
  info_common,
  info_h,
  p_mobj,
  p_tick,
  w_wad,
  z_zone,
  DelphiDoom.Racing.Factory,
  DelphiDoom.Racing.PlayerEventRelay,
  DelphiDoom.Racing.CarData,
  DelphiDoom.MathCore.Types,
  DelphiDoom.Engine.Speed.Geometry,
  DelphiDoom.Engine.Speed.Effects,
  speed_controls,
  speed_statelog;

const
  LAPS_OPTION = '-laps';
  CAR_OPTION = '-car';
  MANUAL_OPTION = '-manual';
  PRACTICE_OPTION = '-practice';
  DEFAULT_PLAYER_CAR = 1;
  GROUND_LUMP_FORMAT = 'FMAP%.2d';
  RECORDS_FILE = 'SPEED.REC';

var
  race_log: ILog = nil;
  race_random: IGameRandom = nil;
  // the objects and the services of the race of this level
  race_controller: TRacingRaceController = nil;
  race_events: IRacingRaceEvents = nil;
  race_events_object: TEngineSpeedRaceEvents = nil;
  race_effects: IRacingEffects = nil;
  race_effects_object: TEngineSpeedEffects = nil;
  race_settings: IRacingRaceSettings = nil;
  race_scores: IRacingScoreTable = nil;
  race_cars: array[0..RACING_MAX_CARS - 1] of Pmobj_t;
  // the ground map is a lump of the level: the zone keeps it until the level ends
  race_ground_map: System.PByte = nil;
  // -speedcrash tic: the tic of the level at which the thinker writes through a nil pointer, -1 for never
  race_crashtic: integer = -1;
  race_crashpointer: pointer = nil;

procedure SH_ConfigureRace(const ALog: ILog; const ARandom: IGameRandom);
begin
  TSpeedRaceRoutines.SH_ConfigureRace(ALog, ARandom);
end;

procedure SH_StartLevel(const APath: TArray<TRacingPathThing>);
begin
  TSpeedRaceRoutines.SH_StartLevel(APath);
end;

procedure SH_EndLevel;
begin
  TSpeedRaceRoutines.SH_EndLevel;
end;

function SH_Race: TRacingRaceController;
begin
  Result := TSpeedRaceRoutines.SH_Race;
end;

function SH_RaceEvents: TEngineSpeedRaceEvents;
begin
  Result := TSpeedRaceRoutines.SH_RaceEvents;
end;

function SH_RaceSettings: IRacingRaceState;
begin
  Result := TSpeedRaceRoutines.SH_RaceSettings;
end;

function SH_Random: IGameRandom;
begin
  Result := TSpeedRaceRoutines.SH_Random;
end;

function SH_ScoreTable: IRacingScoreTable;
begin
  Result := TSpeedRaceRoutines.SH_ScoreTable;
end;

procedure SH_SaveRecords;
begin
  TSpeedRaceRoutines.SH_SaveRecords;
end;

procedure SH_RebindCars;
begin
  TSpeedRaceRoutines.SH_RebindCars;
end;

procedure SH_AddRaceThinker;
begin
  TSpeedRaceRoutines.SH_AddRaceThinker;
end;

procedure SH_RaceLog(const AText: string);
begin
  TSpeedRaceRoutines.SH_RaceLog(AText);
end;

//==============================================================================
//
// SH_ConfigureRace
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_ConfigureRace(const ALog: ILog; const ARandom: IGameRandom);
begin
  race_log := ALog;
  race_random := ARandom;
end;

//==============================================================================
//
// SH_Race
//
//==============================================================================
class function TSpeedRaceRoutines.SH_Race: TRacingRaceController;
begin
  Result := race_controller;
end;

//==============================================================================
//
// SH_RaceSettings
//
//==============================================================================
class function TSpeedRaceRoutines.SH_RaceSettings: IRacingRaceState;
begin
  Result := race_settings;
end;

//==============================================================================
//
// SH_Random
//
//==============================================================================
class function TSpeedRaceRoutines.SH_Random: IGameRandom;
begin
  Result := race_random;
end;

//==============================================================================
//
// SH_LoadRecords
// The file of the records, if there is one that has the right size
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_LoadRecords;
var
  LStream: TFileStream;
  LBytes: TBytes;
  LFileName: string;
begin
  race_scores := TRacingFactory.CreateScoreTable;
  LFileName := M_SaveFileName(RECORDS_FILE);
  if not FileExists(LFileName) then
    exit;
  LStream := TFileStream.Create(LFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(LBytes, LStream.Size);
    if Length(LBytes) > 0 then
      LStream.ReadBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
  if not race_scores.LoadFromBytes(LBytes) then
    race_log.Warning(Format('Speed Haste: %s has the wrong size, the records are cleared'#13#10, [LFileName]));
end;

//==============================================================================
//
// SH_ScoreTable
//
//==============================================================================
class function TSpeedRaceRoutines.SH_ScoreTable: IRacingScoreTable;
begin
  if not Assigned(race_scores) then
    SH_LoadRecords;
  Result := race_scores;
end;

//==============================================================================
//
// SH_SaveRecords
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_SaveRecords;
var
  LStream: TFileStream;
  LBytes: TBytes;
begin
  if not Assigned(race_scores) then
    exit;
  LBytes := race_scores.SaveToBytes;
  LStream := TFileStream.Create(M_SaveFileName(RECORDS_FILE), fmCreate);
  try
    LStream.WriteBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
end;

//==============================================================================
//
// SH_RaceEvents
//
//==============================================================================
class function TSpeedRaceRoutines.SH_RaceEvents: TEngineSpeedRaceEvents;
begin
  Result := race_events_object;
end;

//==============================================================================
//
// SH_EndLevel
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_EndLevel;
begin
  FreeAndNil(race_controller);
  race_events := nil;
  race_events_object := nil;
  race_effects := nil;
  race_effects_object := nil;
  race_settings := nil;
  race_ground_map := nil;
  TDelphiRoutines.ZeroMemory(@race_cars, SizeOf(race_cars));
end;

//==============================================================================
//
// SH_ToRacingSkill
// The skill of the level, for the computer drivers
//
//==============================================================================
class function TSpeedRaceRoutines.SH_ToRacingSkill: TRacingSkill;
begin
  case TGameSession.GameSkill of
    sk_baby: Result := TRacingSkill.Baby;
    sk_easy: Result := TRacingSkill.Easy;
    sk_medium: Result := TRacingSkill.Medium;
    sk_hard: Result := TRacingSkill.Hard;
  else
    Result := TRacingSkill.Nightmare;
  end;
end;

//==============================================================================
//
// SH_ParmInt
//
//==============================================================================
class function TSpeedRaceRoutines.SH_ParmInt(const AOption: string; const ADefault: integer): integer;
var
  LParm: integer;
begin
  Result := ADefault;
  LParm := M_CheckParm(AOption);
  if (LParm > 0) and (LParm < myargc - 1) then
    Result := StrToIntDef(myargv[LParm + 1], ADefault);
end;

//==============================================================================
//
// SH_ControllerPlayerInput
// What the console player asks of the car at this tic
//
//==============================================================================
class function TSpeedRaceRoutines.SH_ControllerPlayerInput: TRacingPlayerInput;
var
  LCommand: Pticcmd_t;
begin
  LCommand := @TGameSession.Players[TGameSession.ConsolePlayer].cmd;
  Result.AngleTurn := LCommand.angleturn;
  Result.ForwardMove := LCommand.forwardmove;
  // the transmission is automatic: the gear buttons are not read yet
  Result.Buttons := 0;
  if LCommand.jump_crouch and SHCMD_GEARUP <> 0 then
    Result.Buttons := Result.Buttons or RACING_BUTTON_GEAR_UP
  else if LCommand.jump_crouch and SHCMD_GEARDOWN <> 0 then
    Result.Buttons := Result.Buttons or RACING_BUTTON_GEAR_DOWN;
end;

//==============================================================================
//
// T_SpeedRace
//
//==============================================================================
class procedure TSpeedRaceRoutines.T_SpeedRace(ARace: PSpeedRaceThinker);
var
  LIndex: integer;
  LMobj: Pmobj_t;
  LCar: PRacingCarState;
begin
  if not Assigned(race_controller) then
    exit;

  // a test of the report of the exceptions of the loop (-speedcrash tic): a real access violation
  if (race_crashtic >= 0) and (TTickState.LevelTime = race_crashtic) then
    PInteger(race_crashpointer)^ := 1;

  for LIndex := 0 to race_controller.Count - 1 do
  begin
    LMobj := race_cars[LIndex];
    if not Assigned(LMobj) then
      continue;
    LCar := race_controller.Cars[LIndex];
    LCar.X := LMobj.x;
    LCar.Y := LMobj.y;
    LCar.Z := LMobj.z;
  end;

  race_controller.Tick(TTickState.LevelTime, SH_ControllerPlayerInput);

  for LIndex := 0 to race_controller.Count - 1 do
  begin
    LMobj := race_cars[LIndex];
    if not Assigned(LMobj) then
      continue;
    LCar := race_controller.Cars[LIndex];
    LMobj.momx := LCar.MomentumX;
    LMobj.momy := LCar.MomentumY;
    LMobj.angle := LCar.Angle;
  end;

  SH_StateLogTick(race_controller);
end;

//==============================================================================
//
// SH_AddRaceThinker
// At the head of the list, before the objects (see the description of the unit)
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_AddRaceThinker;
var
  LRace: PSpeedRaceThinker;
  LThinker: Pthinker_t;
begin
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @T_SpeedRace then
      exit;
    LThinker := LThinker.next;
  end;

  LRace := Z_Malloc(SizeOf(TSpeedRaceThinker), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LRace.thinker);
  LRace.thinker._function.acp1 := @T_SpeedRace;
  // out of the tail, in after the head
  LRace.thinker.prev.next := LRace.thinker.next;
  LRace.thinker.next.prev := LRace.thinker.prev;
  LRace.thinker.next := TTickState.ThinkerCap.next;
  LRace.thinker.prev := @TTickState.ThinkerCap;
  TTickState.ThinkerCap.next.prev := @LRace.thinker;
  TTickState.ThinkerCap.next := @LRace.thinker;
end;

//==============================================================================
//
// SH_FindCarMobj
// The object of the car that has a key (nil when there is none)
//
//==============================================================================
class function TSpeedRaceRoutines.SH_FindCarMobj(AKey: cardinal): pointer;
var
  LIndex: integer;
begin
  Result := nil;
  for LIndex := 0 to RACING_MAX_CARS - 1 do
    if Assigned(race_cars[LIndex]) and (race_cars[LIndex].key = AKey) then
    begin
      Result := race_cars[LIndex];
      exit;
    end;
end;

//==============================================================================
//
// SH_RaceLog
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_RaceLog(const AText: string);
begin
  if Assigned(race_log) then
    race_log.Info(AText + #13#10);
end;

//==============================================================================
//
// SH_RebindCars
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_RebindCars;
var
  LThinker: Pthinker_t;
  LMobj: Pmobj_t;
  LAiCars: array[0..RACING_MAX_CARS - 1] of Pmobj_t;
  LAiCount, LIndex, LNextAi: integer;
begin
  if not Assigned(race_controller) then
    exit;
  LAiCount := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMobj := Pmobj_t(LThinker);
      if (LMobj.info.doomednum = 241) and (LAiCount < RACING_MAX_CARS) then
      begin
        LAiCars[LAiCount] := LMobj;
        inc(LAiCount);
      end;
    end;
    LThinker := LThinker.next;
  end;
  TDelphiRoutines.ZeroMemory(@race_cars, SizeOf(race_cars));
  LNextAi := 0;
  for LIndex := 0 to race_controller.Count - 1 do
    if race_controller.Cars[LIndex].IsPlayer then
      race_cars[LIndex] := TGameSession.Players[TGameSession.ConsolePlayer].mo
    else if LNextAi < LAiCount then
    begin
      race_cars[LIndex] := LAiCars[LNextAi];
      inc(LNextAi);
    end;
end;

//==============================================================================
//
// SH_NewCar
// The state of a car at the start of the race: on its place of the grid, behind
// the line (the first crossing of it is the start: -1 laps)
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_NewCar(const AMobj: Pmobj_t; const ATrack: IRacingTrack; const ACarInfo: integer;
  const ACarId: integer; const AIsPlayer: boolean; var ACar: TRacingCarState);
var
  LPath: PRacingPath;
begin
  TDelphiRoutines.ZeroMemory(@ACar, SizeOf(ACar));
  ACar.X := AMobj.x;
  ACar.Y := AMobj.y;
  ACar.Z := AMobj.z;
  ACar.OldX := AMobj.x;
  ACar.OldY := AMobj.y;
  ACar.Angle := AMobj.angle;
  ACar.CarInfo := ACarInfo;
  ACar.CarId := ACarId;
  ACar.Key := AMobj.key;
  ACar.IsPlayer := AIsPlayer;
  ACar.LapsCompleted := -1;
  LPath := ATrack.GetPath(ATrack.GetNextPath(ACar.X, ACar.Y));
  ACar.CurrentPath := LPath.Id;
  ACar.PreviousPath := LPath.Previous;
  ACar.DestinationAngle := LPath.Angle;
  ACar.DestinationSpeed := LPath.Speed;
end;

//==============================================================================
//
// SH_StartLevel
//
//==============================================================================
class procedure TSpeedRaceRoutines.SH_StartLevel(const APath: TArray<TRacingPathThing>);
var
  LPoints: TArray<TRacingPathPoint>;
  LIndex, LCount, LLump, LPlayerCar, LCarId: integer;
  LGround: IRacingGround;
  LGeometry: IRacingGeometry;
  LTrack: IRacingTrack;
  LPhysics: IRacingPhysics;
  LAiDriver: IRacingDriver;
  LRelay: TRacingPlayerEventRelay;
  LRelayRef: IRacingPlayerEvents;
  LThinker: Pthinker_t;
  LMobj: Pmobj_t;
  LAiCars: array[0..RACING_MAX_CARS - 1] of Pmobj_t;
  LAiCount: integer;
  LCarIds: TArray<Integer>;
  LState: TRacingCarState;
  LPlayer: Pplayer_t;
begin
  SH_EndLevel;
  if (Length(APath) = 0) or not Assigned(race_random) or not Assigned(race_log) then
    exit;

  race_crashtic := SH_ParmInt('-speedcrash', -1);
  race_settings := TRacingFactory.CreateRaceState;
  race_settings.SetNumLaps(SH_ParmInt(LAPS_OPTION, speed_laps));
  if (M_CheckParm(MANUAL_OPTION) > 0) or (speed_transmission = 1) then
    race_settings.SetTransmissionType(RACING_TRANSMISSION_MANUAL)
  else
    race_settings.SetTransmissionType(RACING_TRANSMISSION_AUTOMATIC);
  race_settings.SetCarType(TRacingCarType.Any);
  if M_CheckParm(PRACTICE_OPTION) > 0 then
    race_settings.SetGameType(TRacingGameType.Practice)
  else
    race_settings.SetGameType(TRacingGameType(speed_gametype));
  race_settings.SetSkill(SH_ToRacingSkill);
  race_settings.SetEpisode(TGameSession.GameEpisode);
  race_settings.SetMap(TGameSession.GameMap);
  race_settings.SetStatus(TRacingStatus.Waiting);

  SetLength(LPoints, Length(APath));
  for LIndex := 0 to High(APath) do
  begin
    LPoints[LIndex].X := APath[LIndex].X * FRACUNIT;
    LPoints[LIndex].Y := APath[LIndex].Y * FRACUNIT;
    // the things of the map face a multiple of 45 degrees
    LPoints[LIndex].Angle := TAngle(ANG45 * (APath[LIndex].Angle div 45));
    LPoints[LIndex].Speed := APath[LIndex].Speed;
  end;

  LGeometry := TEngineSpeedGeometry.Create;
  race_effects_object := TEngineSpeedEffects.Create(SH_FindCarMobj);
  race_effects := race_effects_object;
  race_events_object := TEngineSpeedRaceEvents.Create(race_log, SH_FindCarMobj);
  race_events := race_events_object;

  LGround := TRacingFactory.CreateGround(race_random);
  LLump := TWadRoutines.W_CheckNumForName(Format(GROUND_LUMP_FORMAT, [TGameSession.GameMap - 1]));
  if LLump >= 0 then
  begin
    race_ground_map := System.PByte(TWadRoutines.W_CacheLumpNum(LLump, PU_LEVEL));
    LGround.SetMap(race_ground_map, TWadRoutines.W_LumpLength(LLump));
  end
  else
    race_log.Warning('Speed Haste: the level has no map of the ground: the cars drive on asphalt'#13#10);

  LTrack := TRacingFactory.CreateTrack(race_settings, LGeometry);
  LTrack.Load(LPoints);
  LPhysics := TRacingFactory.CreatePhysics(race_settings, LGround, LGeometry,
    TRacingFactory.CreateParticles(LGround, race_settings, race_effects),
    TRacingFactory.CreateCarSounds(race_effects), LTrack);
  LAiDriver := TRacingFactory.CreateAiDriver(race_settings, LTrack, LGeometry);
  LRelay := TRacingPlayerEventRelay.Create;
  LRelayRef := LRelay;
  if not Assigned(race_scores) then
    SH_LoadRecords;
  race_controller := TRacingRaceController.Create(race_settings, LTrack, LPhysics, LAiDriver,
    TRacingFactory.CreatePlayerDriver(race_settings, LTrack, LAiDriver, LRelayRef), LRelay,
    race_events, race_scores, 'PILOT');

  // the places of the grid: the objects that the actors of the map made for the things 241
  LAiCount := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMobj := Pmobj_t(LThinker);
      if (LMobj.info.doomednum = 241) and (LAiCount < RACING_MAX_CARS - 1) then
      begin
        LAiCars[LAiCount] := LMobj;
        inc(LAiCount);
      end;
    end;
    LThinker := LThinker.next;
  end;

  LPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];
  LPlayerCar := SH_ParmInt(CAR_OPTION, speed_car);
  if (LPlayerCar < 0) or (LPlayerCar >= RACING_CAR_COUNT) then
    LPlayerCar := DEFAULT_PLAYER_CAR;
  LCarIds := TRacingFactory.CreateGridAssigner(race_random).Assign(LAiCount, TRacingCarType.Any, [LPlayerCar]);

  LCount := 0;
  if TGameSession.PlayerInGame[TGameSession.ConsolePlayer] and Assigned(LPlayer.mo) then
  begin
    SH_NewCar(LPlayer.mo, LTrack, LPlayerCar, 0, true, LState);
    race_controller.AddCar(LState);
    race_cars[LCount] := LPlayer.mo;
    inc(LCount);
  end;
  for LIndex := 0 to LAiCount - 1 do
  begin
    LMobj := LAiCars[LIndex];
    LCarId := LCarIds[LIndex];
    SH_NewCar(LMobj, LTrack, LCarId, LCount, false, LState);
    race_controller.AddCar(LState);
    race_cars[LCount] := LMobj;
    // the picture of the car: the state after the first one, one for each car
    TMobjBaseRoutines.P_SetMobjState(LMobj, statenum_t(LMobj.info.spawnstate + LCarId));
    inc(LCount);
  end;

  SH_StateLogPath(APath);
  SH_AddRaceThinker;
  race_log.Info(Format('Speed Haste: %d cars on the grid, %d laps, car of the player %d (%s)'#13#10,
    [LCount, race_settings.NumLaps, LPlayerCar, RACING_CAR_DATA[LPlayerCar].Name]));
end;

end.
