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
//  Radix: the state of Radix in the saved games (the part of p_saveg that Rad-X
//  changed). The saved game of the engine is the one of Doom, untouched: what
//  Radix keeps beside player_t, line_t and the thinkers of Doom (the craft of
//  each pilot, the triggers and the actions of the level, the walls that can
//  be shot, the shots in flight) goes in a file beside it, with the name of
//  the saved game and ".radix" after it (TRadixSaveGameCodec).
//  A saved game without that file (one of before, or the file was deleted) is
//  loaded as the level it is of, with the state of Radix of a level that starts.
//
//------------------------------------------------------------------------------

unit radix_saveg;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Radix.SaveGame.Types,
  DelphiDoom.MathCore.Intf;

const
  RADIXSAVEEXTENSION = '.radix';

//==============================================================================
//
// RX_SaveGame
// The extension of G_DoSaveGameInFile (G_ConfigureSaveGameExtension): writes
// the state of Radix beside the saved game that the engine has just written
//
//==============================================================================
procedure RX_SaveGame(const AFilename: string);

//==============================================================================
//
// RX_LoadGame
// The extension of G_DoLoadGame: the engine has loaded the level again and read
// its saved game. Puts back the two thinkers of Radix (the engine frees the
// thinkers it does not know) and the state of the file beside the saved game
//
//==============================================================================
procedure RX_LoadGame(const AFilename: string);

//==============================================================================
//
// RX_ScriptSaveGame, RX_ScriptLoadGame
// The steps "save" and "load" of a script of commands (-autoscript): the
// routines of the menus of the engine for the saved game of a slot
//
//==============================================================================
procedure RX_ScriptSaveGame(ASlot: integer);

procedure RX_ScriptLoadGame(ASlot: integer);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixSaveGameRoutines = class sealed
  private
    class function RX_Random: IGameRandom; static;
    class procedure RX_ResetCrafts; static;
    class function RX_CollectState: TRadixSaveState; static;
    class procedure RX_ApplyState(const AState: TRadixSaveState); static;
    class function RX_StateLogLine: string; static;

  public
    /// <summary>
    ///   The random numbers of the game, given by the composition root: where they
    ///   are goes in the file and comes back from it. Without it saving and loading
    ///   are an I_Error
    /// </summary>
    class procedure RX_ConfigureSaveGame(const ARandom: IGameRandom); static;

    /// <summary>
    ///   The extension of G_DoSaveGameInFile (G_ConfigureSaveGameExtension): writes
    ///   the state of Radix beside the saved game that the engine has just written
    /// </summary>
    class procedure RX_SaveGame(const AFilename: string); static;

    /// <summary>
    ///   The extension of G_DoLoadGame: the engine has loaded the level again and read
    ///   its saved game. Puts back the two thinkers of Radix (the engine frees the
    ///   thinkers it does not know) and the state of the file beside the saved game
    /// </summary>
    class procedure RX_LoadGame(const AFilename: string); static;

    /// <summary>
    ///   RX_ScriptSaveGame, RX_ScriptLoadGame
    ///   The steps "save" and "load" of a script of commands (-autoscript): the
    ///   routines of the menus of the engine for the saved game of a slot
    /// </summary>
    class procedure RX_ScriptSaveGame(ASlot: integer); static;

    /// <summary>Loads a saved game on request of a parity script</summary>
    class procedure RX_ScriptLoadGame(ASlot: integer); static;
  end;

implementation

uses
  SysUtils,
  Classes,
  doomdef,
  d_player,
  g_game,
  i_system,
  radix_playerstate,
  radix_pilot,
  radix_briefing,
  radix_logic,
  radix_map_extra,
  radix_walls,
  radix_statelog,
  DelphiDoom.Radix.Types,
  DelphiDoom.Radix.SaveGame.Codec,
  DelphiDoom.Radix.Messages;

// the arrays of the records of the file are as long as the ones of the game
{$IF (NUMRADIXWEAPONS <> RADIX_SAVE_WEAPONS) or (Ord(NUMRADIXPOWERUPS) <> RADIX_SAVE_POWERUPS)}
  {$MESSAGE ERROR 'radix_saveg: the weapons or the power ups of the saved game are not the ones of the game'}
{$IFEND}
{$IF TRadixMessages.COUNT <> RADIX_SAVE_MESSAGES}
  {$MESSAGE ERROR 'radix_saveg: the messages of the saved game are not the ones of the game'}
{$IFEND}

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRadixSaveGameData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      radix_random: IGameRandom = nil;
  end;

const
  SStateOfAnotherLevel = 'the state is of the level %d of the episode %d, the saved game of %d of %d';
  SStateSizes = 'the state has %d players and %d walls, the level %d and %d';
  SStateWithoutLogic = 'the state has actions and triggers, the level has none';

procedure RX_SaveGame(const AFilename: string);
begin
  TRadixSaveGameRoutines.RX_SaveGame(AFilename);
end;

procedure RX_LoadGame(const AFilename: string);
begin
  TRadixSaveGameRoutines.RX_LoadGame(AFilename);
end;

procedure RX_ScriptSaveGame(ASlot: integer);
begin
  TRadixSaveGameRoutines.RX_ScriptSaveGame(ASlot);
end;

procedure RX_ScriptLoadGame(ASlot: integer);
begin
  TRadixSaveGameRoutines.RX_ScriptLoadGame(ASlot);
end;

//==============================================================================
//
// RX_ConfigureSaveGame
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_ConfigureSaveGame(const ARandom: IGameRandom);
begin
  TRadixSaveGameData.radix_random := ARandom;
end;

//==============================================================================
//
// RX_Random
//
//==============================================================================
class function TRadixSaveGameRoutines.RX_Random: IGameRandom;
begin
  if not Assigned(TRadixSaveGameData.radix_random) then
    I_Error('RX_ConfigureSaveGame() was not called: the random numbers are missing');
  result := TRadixSaveGameData.radix_random;
end;

//==============================================================================
//
// RX_ResetCrafts
// Without the state of a saved game the crafts are the ones of a level that starts
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_ResetCrafts;
var
  LIndex: integer;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    TRadixPlayerStateRoutines.RX_ResetPlayerState(@TGameSession.Players[LIndex]);
end;

//==============================================================================
//
// RX_CollectState
//
//==============================================================================
class function TRadixSaveGameRoutines.RX_CollectState: TRadixSaveState;
var
  LIndex, LSecondIndex: integer;
  LRp: Pradixplayer_t;
  LLp: Pradixlevelplayer_t;
begin
  result := Default(TRadixSaveState);
  result.Episode := TGameSession.GameEpisode;
  result.Map := TGameSession.GameMap;
  result.NamedLevel := TRadixLogicRoutines.radixnamedlevel;
  result.RandomIndexes[0] := RX_Random.MenuIndex;
  result.RandomIndexes[1] := RX_Random.PlayIndex;
  result.RandomIndexes[2] := RX_Random.NonCompatibleIndex;
  result.RandomIndexes[3] := RX_Random.SystemIndex;

  SetLength(result.Players, MAXPLAYERS);
  SetLength(result.LevelPlayers, MAXPLAYERS);
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    LRp := @TRadixPlayerStateRoutines.radixplayers[LIndex];
    result.Players[LIndex].Energy := LRp.energy;
    result.Players[LIndex].EnergyReserve := LRp.energy_reserve;
    result.Players[LIndex].Threat := Ord(LRp.threat);
    result.Players[LIndex].ScannerJam := Ord(LRp.scannerjam);
    result.Players[LIndex].PlasmaBombDown := Ord(LRp.plasmabombdown);
    result.Players[LIndex].Afterburner := Ord(LRp.afterburner);
    result.Players[LIndex].PlasmaEnergyCountdown := LRp.plasmaenergycountdown;
    result.Players[LIndex].EnergyWeaponFireTics := LRp.energyweaponfiretics;
    result.Players[LIndex].ThrustMomZ := LRp.thrustmomz;
    for LSecondIndex := 0 to RADIX_SAVE_POWERUPS - 1 do
      result.Players[LIndex].Powers[LSecondIndex] := LRp.radixpowers[LSecondIndex];
    result.Players[LIndex].PlasmaBombs := LRp.plasmabombs;
    result.Players[LIndex].NeutronCannonLevel := LRp.neutroncannonlevel;
    result.Players[LIndex].NeutronSpreaderLevel := LRp.neutronspreaderlevel;
    result.Players[LIndex].WeaponFlags := LRp.weaponflags;
    result.Players[LIndex].LastBonusTime := LRp.lastbonustime;
    result.Players[LIndex].GravityWave := LRp.gravitywave;
    result.Players[LIndex].CrossTic := LRp.pcrosstic;
    for LSecondIndex := 0 to RADIX_SAVE_WEAPONS - 1 do
      result.Players[LIndex].LastFire[LSecondIndex] := LRp.lastfire[LSecondIndex];
    result.Players[LIndex].PlasmaBombCount := LRp.plasmabombcount;
    result.Players[LIndex].FloorSlideTics := LRp.floorslidetics;

    LLp := @TRadixLogicRoutines.radixlevelplayers[LIndex];
    result.LevelPlayers[LIndex].HasBody := Ord(Assigned(LLp.mo));
    result.LevelPlayers[LIndex].SecondaryObjective := Ord(LLp.secondaryobjective);
    // the seconds of the hits against the walls (the debriefing counts seconds) in the spare word
    if TRadixPilotRoutines.radixwallhits[LIndex] div TICRATE > High(Word) then
      result.LevelPlayers[LIndex].Reserved := High(Word)
    else if TRadixPilotRoutines.radixwallhits[LIndex] > 0 then
      result.LevelPlayers[LIndex].Reserved := TRadixPilotRoutines.radixwallhits[LIndex] div TICRATE;
    for LSecondIndex := 0 to RADIX_SAVE_MESSAGES - 1 do
      result.LevelPlayers[LIndex].MessageTime[LSecondIndex] := LLp.messagetime[LSecondIndex];
    result.LevelPlayers[LIndex].TranspoStartX := LLp.planetranspo_start_x;
    result.LevelPlayers[LIndex].TranspoStartY := LLp.planetranspo_start_y;
    result.LevelPlayers[LIndex].TranspoStartZ := LLp.planetranspo_start_z;
    result.LevelPlayers[LIndex].TranspoStartAngle := LLp.planetranspo_start_a;
    result.LevelPlayers[LIndex].TranspoTargetX := LLp.planetranspo_target_x;
    result.LevelPlayers[LIndex].TranspoTargetY := LLp.planetranspo_target_y;
    result.LevelPlayers[LIndex].TranspoTargetZ := LLp.planetranspo_target_z;
    result.LevelPlayers[LIndex].TranspoTargetAngle := LLp.planetranspo_target_a;
    result.LevelPlayers[LIndex].TranspoStartTics := LLp.planetranspo_start_tics;
    result.LevelPlayers[LIndex].TranspoTics := LLp.planetranspo_tics;
  end;

  if Assigned(TRadixLogicRoutines.radixlogic) then
    TRadixLogicRoutines.radixlogic.CopyState(result.Actions, result.Triggers, result.LastTriggers);
  // a level without logic still has a last trigger for each player in the file
  if Length(result.LastTriggers) <> MAXPLAYERS then
    SetLength(result.LastTriggers, MAXPLAYERS);

  SetLength(result.Walls, Length(TRadixMapExtraRoutines.radixwallinfo));
  for LIndex := 0 to Length(TRadixMapExtraRoutines.radixwallinfo) - 1 do
  begin
    result.Walls[LIndex].Flags := TRadixMapExtraRoutines.radixwallinfo[LIndex].Flags;
    result.Walls[LIndex].HitPoints := TRadixMapExtraRoutines.radixwallinfo[LIndex].HitPoints;
    result.Walls[LIndex].Trigger := TRadixMapExtraRoutines.radixwallinfo[LIndex].Trigger;
  end;

  // the shots that were in flight are no more kept (the walls are damaged where a missile
  // explodes); the field stays in the file so that a saved game of before still loads
  result.Shots := nil;
end;

//==============================================================================
//
// RX_ApplyState
// Raises ERadixException for the state of another level; nothing is changed then
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_ApplyState(const AState: TRadixSaveState);
var
  LIndex, LSecondIndex: integer;
  LRp: Pradixplayer_t;
  LLp: Pradixlevelplayer_t;
begin
  if (AState.Episode <> TGameSession.GameEpisode) or (AState.Map <> TGameSession.GameMap) then
    raise ERadixException.CreateFmt(SStateOfAnotherLevel,
      [AState.Map, AState.Episode, TGameSession.GameMap, TGameSession.GameEpisode]);
  if (Length(AState.Players) <> MAXPLAYERS) or (Length(AState.Walls) <> Length(TRadixMapExtraRoutines.radixwallinfo)) then
    raise ERadixException.CreateFmt(SStateSizes,
      [Length(AState.Players), Length(AState.Walls), MAXPLAYERS, Length(TRadixMapExtraRoutines.radixwallinfo)]);

  // the only part that can refuse comes first
  if Assigned(TRadixLogicRoutines.radixlogic) then
    TRadixLogicRoutines.radixlogic.RestoreState(AState.Actions, AState.Triggers, AState.LastTriggers)
  else if (Length(AState.Actions) <> 0) or (Length(AState.Triggers) <> 0) then
    raise ERadixException.Create(SStateWithoutLogic);

  TRadixLogicRoutines.radixnamedlevel := AState.NamedLevel;
  // the game goes on with the numbers it would have drawn
  RX_Random.MenuIndex := AState.RandomIndexes[0];
  RX_Random.PlayIndex := AState.RandomIndexes[1];
  RX_Random.NonCompatibleIndex := AState.RandomIndexes[2];
  RX_Random.SystemIndex := AState.RandomIndexes[3];
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    LRp := @TRadixPlayerStateRoutines.radixplayers[LIndex];
    LRp.energy := AState.Players[LIndex].Energy;
    LRp.energy_reserve := AState.Players[LIndex].EnergyReserve;
    LRp.threat := AState.Players[LIndex].Threat <> 0;
    LRp.scannerjam := AState.Players[LIndex].ScannerJam <> 0;
    LRp.plasmabombdown := AState.Players[LIndex].PlasmaBombDown <> 0;
    LRp.afterburner := AState.Players[LIndex].Afterburner <> 0;
    LRp.plasmaenergycountdown := AState.Players[LIndex].PlasmaEnergyCountdown;
    LRp.energyweaponfiretics := AState.Players[LIndex].EnergyWeaponFireTics;
    LRp.thrustmomz := AState.Players[LIndex].ThrustMomZ;
    for LSecondIndex := 0 to RADIX_SAVE_POWERUPS - 1 do
      LRp.radixpowers[LSecondIndex] := AState.Players[LIndex].Powers[LSecondIndex];
    LRp.plasmabombs := AState.Players[LIndex].PlasmaBombs;
    LRp.neutroncannonlevel := AState.Players[LIndex].NeutronCannonLevel;
    LRp.neutronspreaderlevel := AState.Players[LIndex].NeutronSpreaderLevel;
    LRp.weaponflags := AState.Players[LIndex].WeaponFlags;
    LRp.lastbonustime := AState.Players[LIndex].LastBonusTime;
    LRp.gravitywave := AState.Players[LIndex].GravityWave;
    // the target of the crosshair is found again at the next tic
    LRp.plinetarget := nil;
    LRp.pcrosstic := AState.Players[LIndex].CrossTic;
    for LSecondIndex := 0 to RADIX_SAVE_WEAPONS - 1 do
      LRp.lastfire[LSecondIndex] := AState.Players[LIndex].LastFire[LSecondIndex];
    LRp.plasmabombcount := AState.Players[LIndex].PlasmaBombCount;
    LRp.floorslidetics := AState.Players[LIndex].FloorSlideTics;

    LLp := @TRadixLogicRoutines.radixlevelplayers[LIndex];
    // the body that the engine has just loaded: with another one the logic would take the
    // pilot for one that is born again and forget its last trigger
    if (AState.LevelPlayers[LIndex].HasBody <> 0) and TGameSession.PlayerInGame[LIndex] then
      LLp.mo := TGameSession.Players[LIndex].mo
    else
      LLp.mo := nil;
    LLp.secondaryobjective := AState.LevelPlayers[LIndex].SecondaryObjective <> 0;
    TRadixPilotRoutines.radixwallhits[LIndex] := AState.LevelPlayers[LIndex].Reserved * TICRATE;
    for LSecondIndex := 0 to RADIX_SAVE_MESSAGES - 1 do
      LLp.messagetime[LSecondIndex] := AState.LevelPlayers[LIndex].MessageTime[LSecondIndex];
    LLp.planetranspo_start_x := AState.LevelPlayers[LIndex].TranspoStartX;
    LLp.planetranspo_start_y := AState.LevelPlayers[LIndex].TranspoStartY;
    LLp.planetranspo_start_z := AState.LevelPlayers[LIndex].TranspoStartZ;
    LLp.planetranspo_start_a := AState.LevelPlayers[LIndex].TranspoStartAngle;
    LLp.planetranspo_target_x := AState.LevelPlayers[LIndex].TranspoTargetX;
    LLp.planetranspo_target_y := AState.LevelPlayers[LIndex].TranspoTargetY;
    LLp.planetranspo_target_z := AState.LevelPlayers[LIndex].TranspoTargetZ;
    LLp.planetranspo_target_a := AState.LevelPlayers[LIndex].TranspoTargetAngle;
    LLp.planetranspo_start_tics := AState.LevelPlayers[LIndex].TranspoStartTics;
    LLp.planetranspo_tics := AState.LevelPlayers[LIndex].TranspoTics;
  end;

  for LIndex := 0 to Length(TRadixMapExtraRoutines.radixwallinfo) - 1 do
  begin
    TRadixMapExtraRoutines.radixwallinfo[LIndex].Flags := AState.Walls[LIndex].Flags;
    TRadixMapExtraRoutines.radixwallinfo[LIndex].HitPoints := AState.Walls[LIndex].HitPoints;
    TRadixMapExtraRoutines.radixwallinfo[LIndex].Trigger := AState.Walls[LIndex].Trigger;
  end;
end;

//==============================================================================
//
// RX_SaveGame
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_SaveGame(const AFilename: string);
var
  LData: TBytes;
  LF: TFileStream;
begin
  try
    LData := TRadixSaveGameCodec.Encode(RX_CollectState);
    LF := TFileStream.Create(AFilename + RADIXSAVEEXTENSION, fmCreate);
    try
      if Length(LData) > 0 then
        LF.WriteBuffer(LData[0], Length(LData));
    finally
      LF.Free;
    end;
  except
    on e: Exception do
      I_Warning('RX_SaveGame(): %s: %s'#13#10, [AFilename + RADIXSAVEEXTENSION, e.Message]);
  end;
end;

//==============================================================================
//
// RX_LoadGame
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_LoadGame(const AFilename: string);
var
  LData: TBytes;
  LF: TFileStream;
begin
  // the engine has loaded the level again and its briefing has started: a saved game is in the level
  TRadixBriefingRoutines.RB_Exit;
  // the level that the engine has loaded again has them, its saved game has freed them
  TRadixPilotRoutines.RX_SpawnPilotThinker;
  TRadixLogicRoutines.RX_SpawnLevelLogicThinker;

  if not FileExists(AFilename + RADIXSAVEEXTENSION) then
  begin
    I_Warning('RX_LoadGame(): %s not found: the craft and the level of Radix start again'#13#10,
      [AFilename + RADIXSAVEEXTENSION]);
    RX_ResetCrafts;
    exit;
  end;

  try
    LF := TFileStream.Create(AFilename + RADIXSAVEEXTENSION, fmOpenRead or fmShareDenyWrite);
    try
      SetLength(LData, LF.Size);
      if Length(LData) > 0 then
        LF.ReadBuffer(LData[0], Length(LData));
    finally
      LF.Free;
    end;
    RX_ApplyState(TRadixSaveGameCodec.Decode(LData));
  except
    on e: Exception do
    begin
      I_Warning('RX_LoadGame(): %s: %s'#13#10, [AFilename + RADIXSAVEEXTENSION, e.Message]);
      RX_ResetCrafts;
    end;
  end;
end;

//==============================================================================
//
// RX_ScriptSaveGame
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_ScriptSaveGame(ASlot: integer);
begin
  TGameRoutines.G_SaveGame(ASlot, 'AUTOSCRIPT');
end;

//==============================================================================
//
// RX_ScriptLoadGame
//
//==============================================================================
class procedure TRadixSaveGameRoutines.RX_ScriptLoadGame(ASlot: integer);
begin
  TGameRoutines.G_LoadGame(IntToStr(ASlot));
end;

//==============================================================================
//
// RX_StateLogLine
// The fingerprints of the parts of the state, for -radixstate
//
//==============================================================================
class function TRadixSaveGameRoutines.RX_StateLogLine: string;
var
  LState: TRadixSaveState;
  LPrints: TRadixSaveFingerprints;
  LIndex: integer;
  LHp: integer;
  LSuspended: integer;
begin
  LState := RX_CollectState;
  LPrints := TRadixSaveGameCodec.Fingerprints(LState);
  LHp := 0;
  for LIndex := 0 to Length(LState.Walls) - 1 do
    LHp := LHp + LState.Walls[LIndex].HitPoints;
  LSuspended := 0;
  for LIndex := 0 to Length(LState.Triggers) - 1 do
    if LState.Triggers[LIndex].Suspended <> 0 then
      inc(LSuspended);
  result := Format('lasttrigger=%d suspended=%d wallhp=%d shots=%d players=%.8x levelplayers=%.8x ' +
    'actions=%.8x triggers=%.8x walls=%.8x',
    [LState.LastTriggers[TGameSession.ConsolePlayer], LSuspended, LHp, Length(LState.Shots), LPrints.Players, LPrints.LevelPlayers,
     LPrints.Actions, LPrints.Triggers, LPrints.Walls]);
end;

initialization
  TRadixStateLogRoutines.RX_StateLogAddSource(@TRadixSaveGameRoutines.RX_StateLogLine);

end.
