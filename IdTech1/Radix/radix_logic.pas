{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the triggers and the actions of a level            }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of radix_logic.pas of Rad-X (RX_RunTriggers, RX_RunTrigger,            }
{  RX_RunActions), of the loading of RGRID, RMAPGRID, RACTION and RTRIGGER of  }
{  its P_SetupLevel, of RX_PlayerMessage (radix_player.pas), of                }
{  P_PlaneTranspoMove (p_user.pas) and of G_ExitRadixLevel (g_game.pas).       }
{                                                                              }
{  The state of the triggers and of the actions is TRadixTriggerLogic of       }
{  IdTech1\Radix. Rad-X ran triggers and actions from P_Ticker; here a thinker of }
{  the level does it (P_Ticker is not touched), as radix_pilot does. What      }
{  Rad-X kept in player_t for the actions is in radixlevelplayers              }
{                                                                              }
{******************************************************************************}

unit radix_logic;

{$I Doom32.inc}

interface

uses
  SysUtils,
  d_think,
  doomdef,
  d_player,
  m_fixed,
  tables,
  p_mobj_h,
  DelphiDoom.Radix.Intf,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.LevelLogic.Types,
  DelphiDoom.Radix.TriggerLogic,
  DelphiDoom.Radix.Messages;

type
  Pradixaction_t = PRadixLevelAction;
  Pradixtrigger_t = PRadixLevelTrigger;

  // What the actions of a level keep for each player (fields of the player_t of Rad-X)
  radixlevelplayer_t = record  // stile-ok: S06 historic name of the record
    mo: Pmobj_t;                      // The body at the last tic: another one is a pilot born again
    messagetime: array[0..TRadixMessages.COUNT - 1] of integer; // leveltime of the last show
    secondaryobjective: boolean;
    planetranspo_start_x: fixed_t;    // JVAL: 20200313 - Radix (RA_PlaneTranspo)
    planetranspo_start_y: fixed_t;
    planetranspo_start_z: fixed_t;
    planetranspo_start_a: angle_t;
    planetranspo_target_x: fixed_t;
    planetranspo_target_y: fixed_t;
    planetranspo_target_z: fixed_t;
    planetranspo_target_a: angle_t;
    planetranspo_start_tics: integer;
    planetranspo_tics: integer;
  end;
  Pradixlevelplayer_t = ^radixlevelplayer_t;

var
  // The triggers and the actions of the level; nil before the first level is loaded
  radixlogic: TRadixTriggerLogic = nil;
  radixplayer: integer; // The player that activates a radix trigger
  radixlevelplayers: array[0..MAXPLAYERS - 1] of radixlevelplayer_t;
  levelhassecondaryobjective: boolean = false; // JVAL: 20200314 - Radix secondary objective
  totalradixkills: integer = 0; // JVAL: 20200429 - The enemies of the map of Radix
  // The level (1 based) that the action that ended this one named (E1M9 names the fifth);
  // 0 when the next level is the one the engine goes to
  radixnamedlevel: integer = 0;

const
  // the places of the lumps of Radix after the lumps of a map of Doom (ML_R???? of Rad-X)
  RADIX_LUMP_RMAP = 1;
  RADIX_LUMP_RTHINGS = 2;
  RADIX_LUMP_RGRID = 3;
  RADIX_LUMP_RMAPGRID = 4;
  RADIX_LUMP_RACTION = 5;
  RADIX_LUMP_RTRIGGER = 6;

//==============================================================================
//
// RX_ConfigureLevelLogic
// Gives the unit the reader of the lumps of Radix of a level. The composition
// root calls it; without it RX_LoadLevelLogic is an I_Error
//
//==============================================================================
procedure RX_ConfigureLevelLogic(const AReader: IRadixLevelLumpReader);

//==============================================================================
//
// RX_ReadThingExtras
// The lump RTHINGS of the level whose last lump of Doom (BLOCKMAP) is
// lastdoomlump; nothing when the lump is not there or is not good
//
//==============================================================================
function RX_ReadThingExtras(const ALastdoomlump: integer): TArray<TRadixDoomThingExtra>;

//==============================================================================
//
// RX_LoadLevelLogic
// Reads RGRID, RMAPGRID, RACTION and RTRIGGER and adds the thinker that runs
// them. To call after RMAP is read and the things of the map are spawned
//
//==============================================================================
procedure RX_LoadLevelLogic(const ALastdoomlump: integer);

//==============================================================================
//
// RX_SpawnLevelLogicThinker
// Adds the thinker that runs the triggers and the actions; nothing when the
// level already has it. RX_LoadLevelLogic calls it, and the loading of a saved
// game after the engine has freed the thinkers it does not know
//
//==============================================================================
procedure RX_SpawnLevelLogicThinker;

//==============================================================================
//
// RX_ActivateAndRunTrigger
// What a wall, a kill count or a moving surface do to a trigger
//
//==============================================================================
procedure RX_ActivateAndRunTrigger(const ATrig_id: integer);

//==============================================================================
//
// RX_PlayerMessage
// Shows the message of a level to a player; false when it was shown a moment ago
//
//==============================================================================
function RX_PlayerMessage(const AP: Pplayer_t; const AMsgid: integer): boolean;

//==============================================================================
//
// RX_SoundName
// The name of SNDINFO of the sound of RADIX.DAT with that number; '' when the
// number is not a sound
//
//==============================================================================
function RX_SoundName(const ARadix_snd: integer): string;

//==============================================================================
//
// RX_SoundDuration
// Returns duration of sound in tics, -1 when it is not known
//
//==============================================================================
function RX_SoundDuration(const ARadix_snd: integer): integer;

//==============================================================================
//
// RX_ExitLevel
// G_ExitRadixLevel of Rad-X: -1 ends the episode, 0 goes to the next level,
// 9 to the secret level, another number to that level
//
//==============================================================================
procedure RX_ExitLevel(const ANextlevel: integer);

type
  radixlevellogic_t = record  // stile-ok: S05, S06 historic record beside the class of the routines
    thinker: thinker_t;
  end;
  Pradixlevellogic_t = ^radixlevellogic_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TRadixLogicRoutines = class sealed
  strict private
    class function RX_LumpBytes(const ALumpnum: integer; const ALumpname: string): TBytes; static;
    class procedure RX_PlaneTranspoMove(const AP: Pplayer_t; const ALp: Pradixlevelplayer_t); static;
    class procedure RX_RunTriggers; static;
    class procedure RX_RunActions; static;
    class procedure T_RadixLevelLogic(ATh: Pradixlevellogic_t); static;
    class procedure RX_MarkMissileWalls; static;

  public
    /// <summary>
    ///   Gives the unit the reader of the lumps of Radix of a level. The composition
    ///   root calls it; without it RX_LoadLevelLogic is an I_Error
    /// </summary>
    class procedure RX_ConfigureLevelLogic(const AReader: IRadixLevelLumpReader); static;

    /// <summary>
    ///   The lump RTHINGS of the level whose last lump of Doom (BLOCKMAP) is
    ///   lastdoomlump; nothing when the lump is not there or is not good
    /// </summary>
    class function RX_ReadThingExtras(const ALastdoomlump: integer): TArray<TRadixDoomThingExtra>; static;

    /// <summary>
    ///   Reads RGRID, RMAPGRID, RACTION and RTRIGGER and adds the thinker that runs
    ///   them. To call after RMAP is read and the things of the map are spawned
    /// </summary>
    class procedure RX_LoadLevelLogic(const ALastdoomlump: integer); static;

    /// <summary>
    ///   Adds the thinker that runs the triggers and the actions; nothing when the
    ///   level already has it. RX_LoadLevelLogic calls it, and the loading of a saved
    ///   game after the engine has freed the thinkers it does not know
    /// </summary>
    class procedure RX_SpawnLevelLogicThinker; static;

    /// <summary>What a wall, a kill count or a moving surface do to a trigger</summary>
    class procedure RX_ActivateAndRunTrigger(const ATrig_id: integer); static;

    /// <summary>Shows the message of a level to a player; false when it was shown a moment ago</summary>
    class function RX_PlayerMessage(const AP: Pplayer_t; const AMsgid: integer): boolean; static;

    /// <summary>
    ///   The name of SNDINFO of the sound of RADIX.DAT with that number; '' when the
    ///   number is not a sound
    /// </summary>
    class function RX_SoundName(const ARadix_snd: integer): string; static;

    /// <summary>Returns duration of sound in tics, -1 when it is not known</summary>
    class function RX_SoundDuration(const ARadix_snd: integer): integer; static;

    /// <summary>
    ///   G_ExitRadixLevel of Rad-X: -1 ends the episode, 0 goes to the next level,
    ///   9 to the secret level, another number to that level
    /// </summary>
    class procedure RX_ExitLevel(const ANextlevel: integer); static;
  end;

implementation

uses
  d_delphi,
  d_event,
  d_main,
  g_game,
  i_system,
  p_tick,
  w_wad,
  z_zone,
  radix_actions,
  radix_forcefield,
  radix_grid,
  radix_map_extra,
  radix_physics,
  radix_walls,
  DelphiDoom.Radix.Types,
  DelphiDoom.Radix.SoundPart,
  DelphiDoom.Radix.Action.Rules;

const
  SOUND_DURATION_UNKNOWN = -2;

var
  radix_levellumpreader: IRadixLevelLumpReader = nil;
  radixsoundnames: TArray<string>;
  radixsounddurations: array[0..TRadixMessages.SOUND_COUNT - 1] of integer;

procedure RX_ConfigureLevelLogic(const AReader: IRadixLevelLumpReader);
begin
  TRadixLogicRoutines.RX_ConfigureLevelLogic(AReader);
end;

function RX_ReadThingExtras(const ALastdoomlump: integer): TArray<TRadixDoomThingExtra>;
begin
  Result := TRadixLogicRoutines.RX_ReadThingExtras(ALastdoomlump);
end;

procedure RX_LoadLevelLogic(const ALastdoomlump: integer);
begin
  TRadixLogicRoutines.RX_LoadLevelLogic(ALastdoomlump);
end;

procedure RX_SpawnLevelLogicThinker;
begin
  TRadixLogicRoutines.RX_SpawnLevelLogicThinker;
end;

procedure RX_ActivateAndRunTrigger(const ATrig_id: integer);
begin
  TRadixLogicRoutines.RX_ActivateAndRunTrigger(ATrig_id);
end;

function RX_PlayerMessage(const AP: Pplayer_t; const AMsgid: integer): boolean;
begin
  Result := TRadixLogicRoutines.RX_PlayerMessage(AP, AMsgid);
end;

function RX_SoundName(const ARadix_snd: integer): string;
begin
  Result := TRadixLogicRoutines.RX_SoundName(ARadix_snd);
end;

function RX_SoundDuration(const ARadix_snd: integer): integer;
begin
  Result := TRadixLogicRoutines.RX_SoundDuration(ARadix_snd);
end;

procedure RX_ExitLevel(const ANextlevel: integer);
begin
  TRadixLogicRoutines.RX_ExitLevel(ANextlevel);
end;

//==============================================================================
//
// RX_ConfigureLevelLogic
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_ConfigureLevelLogic(const AReader: IRadixLevelLumpReader);
begin
  radix_levellumpreader := AReader;
end;

//==============================================================================
//
// RX_LumpBytes
// The bytes of a lump of Radix of the level; nothing when the lump at that
// place has another name
//
//==============================================================================
class function TRadixLogicRoutines.RX_LumpBytes(const ALumpnum: integer; const ALumpname: string): TBytes;
var
  LLump: integer;
begin
  result := nil;
  LLump := RX_RadixLump(ALumpnum, ALumpname);
  if LLump < 0 then
    exit;
  SetLength(result, TWadRoutines.W_LumpLength(LLump));
  if Length(result) > 0 then
    TWadRoutines.W_ReadLump(LLump, @result[0]);
end;

//==============================================================================
//
// RX_ReadThingExtras
//
//==============================================================================
class function TRadixLogicRoutines.RX_ReadThingExtras(const ALastdoomlump: integer): TArray<TRadixDoomThingExtra>;
begin
  result := nil;
  if not Assigned(radix_levellumpreader) then
    I_Error('RX_ReadThingExtras(): RX_ConfigureLevelLogic was not called');
  try
    result := radix_levellumpreader.ReadThingExtras(RX_LumpBytes(ALastdoomlump + RADIX_LUMP_RTHINGS, 'RTHINGS'));
  except
    on e: ERadixException do
      I_Warning('RX_ReadThingExtras(): %s'#13#10, [e.Message]);
  end;
end;

//==============================================================================
//
// RX_ActivateAndRunTrigger
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_ActivateAndRunTrigger(const ATrig_id: integer);
begin
  if Assigned(radixlogic) then
    radixlogic.ActivateAndRunTrigger(ATrig_id);
end;

//==============================================================================
//
// RX_PlayerMessage
//
//==============================================================================
class function TRadixLogicRoutines.RX_PlayerMessage(const AP: Pplayer_t; const AMsgid: integer): boolean;
var
  LLp: Pradixlevelplayer_t;
begin
  result := false;
  if not TRadixMessages.IsMessage(AMsgid) then
    exit;
  LLp := @radixlevelplayers[TDelphiRoutines.pDiff(AP, @TGameSession.Players[0], SizeOf(player_t))];
  if not TRadixActionRules.CanShowMessage(LLp.messagetime[AMsgid], TTickState.LevelTime) then
    exit;
  AP._message := ShortString(TRadixMessages.Get(AMsgid).Text);
  LLp.messagetime[AMsgid] := TTickState.LevelTime;
  result := true;
end;

//==============================================================================
//
// RX_SoundName
//
//==============================================================================
class function TRadixLogicRoutines.RX_SoundName(const ARadix_snd: integer): string;
begin
  if Length(radixsoundnames) = 0 then
    radixsoundnames := TRadixSoundPart.SoundNames;
  if (ARadix_snd >= 0) and (ARadix_snd < Length(radixsoundnames)) then
    result := TRadixMessages.SOUND_PREFIX + radixsoundnames[ARadix_snd]
  else
    result := '';
end;

//==============================================================================
//
// RX_SoundDuration
//
//==============================================================================
class function TRadixLogicRoutines.RX_SoundDuration(const ARadix_snd: integer): integer;
var
  LLump: integer;
  LWave: TBytes;
begin
  if (ARadix_snd < 0) or (ARadix_snd >= TRadixMessages.SOUND_COUNT) then
  begin
    result := -1;
    exit;
  end;

  result := radixsounddurations[ARadix_snd];
  if result <> SOUND_DURATION_UNKNOWN then
    exit;

  result := -1;
  LLump := TWadRoutines.W_CheckNumForName(TRadixActionRules.SoundLumpName(ARadix_snd));
  if LLump >= 0 then
  begin
    SetLength(LWave, TWadRoutines.W_LumpLength(LLump));
    if Length(LWave) > 0 then
    begin
      TWadRoutines.W_ReadLump(LLump, @LWave[0]);
      result := TRadixActionRules.WaveDurationTics(LWave);
    end;
  end;
  radixsounddurations[ARadix_snd] := result;
end;

//==============================================================================
//
// RX_ExitLevel
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_ExitLevel(const ANextlevel: integer);
var
  LEx: TRadixExit;
begin
  LEx := TRadixActionRules.ExitOf(ANextlevel, TGameSession.GameMap);
  case LEx.Kind of
    rekVictory:
      if TGameSession.GameMap = TRadixActionRules.LAST_MAP then
        G_ExitLevel // G_DoCompleted ends the episode
      else
        TGameSession.GameAction := ga_victory;
    rekSecretLevel:
      G_SecretExitLevel;
    rekNamedLevel:
      begin
        // G_DoCompleted knows only the levels of Doom (from the secret level of the first
        // episode it goes back to the fourth): the debriefing puts this level in its place
        radixnamedlevel := LEx.Map;
        G_ExitLevel;
      end;
  else
    G_ExitLevel;
  end;
end;

//==============================================================================
//
// RX_PlaneTranspoMove
// JVAL: 20200313 - New function (RA_PlaneTranspo action)
// The thinker runs after the code of the player: the momentum of the craft of
// this tic is the one of the transporter
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_PlaneTranspoMove(const AP: Pplayer_t; const ALp: Pradixlevelplayer_t);
var
  LPmo: Pmobj_t;
begin
  dec(ALp.planetranspo_tics);
  LPmo := AP.mo;
  if ALp.planetranspo_tics <= 0 then
  begin
    LPmo.momx := 0;
    LPmo.momy := 0;
    LPmo.momz := 0;
    LPmo.angle := ALp.planetranspo_target_a;
    exit;
  end;

  LPmo.momx := TRadixActionRules.TranspoMomentum(ALp.planetranspo_start_x, ALp.planetranspo_target_x,
    ALp.planetranspo_start_tics, ALp.planetranspo_tics);
  LPmo.momy := TRadixActionRules.TranspoMomentum(ALp.planetranspo_start_y, ALp.planetranspo_target_y,
    ALp.planetranspo_start_tics, ALp.planetranspo_tics);
  LPmo.momz := TRadixActionRules.TranspoMomentum(ALp.planetranspo_start_z, ALp.planetranspo_target_z,
    ALp.planetranspo_start_tics, ALp.planetranspo_tics);
  LPmo.angle := TRadixActionRules.TranspoAngle(ALp.planetranspo_start_a, ALp.planetranspo_target_a,
    ALp.planetranspo_tics, ALp.planetranspo_start_tics);
end;

//==============================================================================
// RX_RunTriggers
//
// JVAL: Handle radix triggers
// Note: No voodoo dolls
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_RunTriggers;
var
  LIndex: integer;
  LLp: Pradixlevelplayer_t;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] and (Assigned(TGameSession.Players[LIndex].mo)) then
    begin
      LLp := @radixlevelplayers[LIndex];
      if LLp.mo <> TGameSession.Players[LIndex].mo then
      begin
        // a new body: what P_SpawnPlayer of Rad-X cleared
        LLp.mo := TGameSession.Players[LIndex].mo;
        LLp.planetranspo_tics := 0;
        radixlogic.ResetPlayer(LIndex);
      end;
      radixplayer := LIndex;
      radixlogic.PlayerCrosses(LIndex, radixgrid, RX_PosInGrid(TGameSession.Players[LIndex].mo));
      if LLp.planetranspo_tics > 0 then
        RX_PlaneTranspoMove(@TGameSession.Players[LIndex], LLp);
    end;
end;

//==============================================================================
//
// RX_RunActions
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_RunActions;
var
  LIndex: integer;
  LCnt: integer;
begin
  LCnt := radixlogic.ActionCount;
  LIndex := radixlogic.NextRunnable(0);
  while LIndex < LCnt do
  begin
    RX_RunAction(radixlogic.Action(LIndex));
    LIndex := radixlogic.NextRunnable(LIndex + 1);
  end;
end;

//==============================================================================
//
// T_RadixLevelLogic
//
//==============================================================================
class procedure TRadixLogicRoutines.T_RadixLevelLogic(ATh: Pradixlevellogic_t);
begin
  if (not Assigned(radixlogic)) or (not Assigned(radixgrid)) then
    exit;

  RX_RunForceFields; // JVAL: 20200429 - Forcefields
  RX_IdleExplodeTick; // JVAL: 20200503 - P_VelocityHandler
  RX_RunTriggers; // JVAL: 20200305 - Run radix triggers
  RX_RunActions;  // JVAL: 20200305 - Run radix actions
end;

//==============================================================================
//
// RX_MarkMissileWalls
// The walls of the actions that fire missiles can be shot (P_LoadRadixSprites)
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_MarkMissileWalls;
var
  LWalls: TArray<integer>;
  LIndex: integer;
  LLl: integer;
begin
  LWalls := radixlogic.MissileWalls;
  for LIndex := 0 to Length(LWalls) - 1 do
  begin
    LLl := LWalls[LIndex];
    if not RX_ValidLine(LLl) then
      continue;
    radixwallinfo[LLl].Flags := radixwallinfo[LLl].Flags or RWF_MISSILEWALL;
    if radixwallinfo[LLl].HitPoints <= 0 then
      radixwallinfo[LLl].HitPoints := RADIX_MISSILE_WALL_HIT_POINTS;
  end;
end;

//==============================================================================
//
// RX_SpawnLevelLogicThinker
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_SpawnLevelLogicThinker;
var
  LLogic: Pradixlevellogic_t;
  LThink: Pthinker_t;
begin
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @T_RadixLevelLogic then
      exit;
    LThink := LThink.next;
  end;

  LLogic := Z_Malloc(SizeOf(radixlevellogic_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LLogic.thinker);
  LLogic.thinker._function.acp1 := @T_RadixLevelLogic;
end;

//==============================================================================
//
// RX_LoadLevelLogic
//
//==============================================================================
class procedure TRadixLogicRoutines.RX_LoadLevelLogic(const ALastdoomlump: integer);
var
  LGrid: TRadixTriggerGridData;
  LMappoints: TArray<TRadixLevelMapPoint>;
  LActions: TArray<TRadixLevelAction>;
  LTriggers: TArray<TRadixLevelTrigger>;
  LIndex: integer;
begin
  if not Assigned(radix_levellumpreader) then
    I_Error('RX_LoadLevelLogic(): RX_ConfigureLevelLogic was not called');

  try
    LGrid := radix_levellumpreader.ReadGrid(RX_LumpBytes(ALastdoomlump + RADIX_LUMP_RGRID, 'RGRID'));
    LMappoints := radix_levellumpreader.ReadMapPoints(RX_LumpBytes(ALastdoomlump + RADIX_LUMP_RMAPGRID, 'RMAPGRID'));
    LActions := radix_levellumpreader.ReadActions(RX_LumpBytes(ALastdoomlump + RADIX_LUMP_RACTION, 'RACTION'));
    LTriggers := radix_levellumpreader.ReadTriggers(RX_LumpBytes(ALastdoomlump + RADIX_LUMP_RTRIGGER, 'RTRIGGER'));
  except
    on e: ERadixException do
    begin
      // a level without triggers and actions
      I_Warning('RX_LoadLevelLogic(): %s'#13#10, [e.Message]);
      LGrid := radix_levellumpreader.ReadGrid(nil);
      LMappoints := nil;
      LActions := nil;
      LTriggers := nil;
    end;
  end;

  RX_InitRadixGrid(LGrid, LMappoints);
  FreeAndNil(radixlogic);
  radixlogic := TRadixTriggerLogic.Create(LActions, LTriggers, MAXPLAYERS);

  levelhassecondaryobjective := radixlogic.HasActionOfKind(RADIX_ACTION_SECONDARY_OBJECTIVE);
  TDelphiRoutines.ZeroMemory(@radixlevelplayers, SizeOf(radixlevelplayers));
  radixplayer := TGameSession.ConsolePlayer;
  radixnamedlevel := 0;

  RX_MarkMissileWalls;
  RX_InitForceFields; // JVAL: 20200429 - Initalize forcefields

  RX_SpawnLevelLogicThinker;

  if devparm then
    printf('RX_LoadLevelLogic(): %d actions, %d triggers, grid %d x %d'#13#10,
      [radixlogic.ActionCount, radixlogic.TriggerCount, LGrid.Width, LGrid.Height]);
  for LIndex := 0 to radixlogic.ActionCount - 1 do
    if (radixlogic.Action(LIndex).ActionType < 0) or (radixlogic.Action(LIndex).ActionType >= RADIX_ACTION_KINDS) then
      I_Warning('RX_LoadLevelLogic(): The action %d has the unknown kind %d'#13#10,
        [LIndex, radixlogic.Action(LIndex).ActionType]);
end;

var
  sndinit: integer;

initialization
  for sndinit := 0 to TRadixMessages.SOUND_COUNT - 1 do
    radixsounddurations[sndinit] := SOUND_DURATION_UNKNOWN;

finalization
  FreeAndNil(radixlogic);

end.
