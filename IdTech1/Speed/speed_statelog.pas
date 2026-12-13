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
//  Speed Haste: a log of the race for the tests at runtime (-speedstate file).
//  Every second of the game (35 tics) a line says the tic, the state of the
//  race and, for each car, the position in the race, the laps, where it is and
//  how fast it goes. Nothing without the option.
//
//------------------------------------------------------------------------------

unit speed_statelog;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Racing.Types,
  DelphiDoom.Racing.RaceController;

//==============================================================================
//
// SH_StateLogTick
// To call once at every tic of a level, after the race has ticked
//
//==============================================================================
procedure SH_StateLogTick(const AController: TRacingRaceController);

//==============================================================================
//
// SH_StateLogPath
// The points of the path of the level, one line each: the tool that writes the
// scripts of a race reads them
//
//==============================================================================
procedure SH_StateLogPath(const APath: TArray<TRacingPathThing>);

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedStateLogRoutines = class sealed
  strict private
    class procedure SH_StateLogOpen; static;
  public
    /// <summary>Writes the line of the tic, once a second, when the log is asked for</summary>
    class procedure SH_StateLogTick(const AController: TRacingRaceController); static;
    /// <summary>Writes the points of the path of the level, one line each</summary>
    class procedure SH_StateLogPath(const APath: TArray<TRacingPathThing>); static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  m_argv,
  p_tick,
  DelphiDoom.Racing.CarData;

const
  STATELOG_OPTION = '-speedstate';
  LOG_PERIOD = 35;

var
  statelog_checked: boolean = false;
  statelog_open: boolean = false;
  statelog_file: TextFile;
  statelog_lasttic: integer = -1;

procedure SH_StateLogTick(const AController: TRacingRaceController);
begin
  TSpeedStateLogRoutines.SH_StateLogTick(AController);
end;

procedure SH_StateLogPath(const APath: TArray<TRacingPathThing>);
begin
  TSpeedStateLogRoutines.SH_StateLogPath(APath);
end;

//==============================================================================
//
// SH_StateLogOpen
//
//==============================================================================
class procedure TSpeedStateLogRoutines.SH_StateLogOpen;
var
  LParm: integer;
begin
  statelog_checked := true;
  LParm := M_CheckParm(STATELOG_OPTION);
  if (LParm <= 0) or (LParm >= myargc - 1) then
    exit;
  AssignFile(statelog_file, myargv[LParm + 1]);
  {$I-}
  Rewrite(statelog_file);
  {$I+}
  statelog_open := IOResult = 0;
end;

//==============================================================================
//
// SH_StateLogTick
//
//==============================================================================
class procedure TSpeedStateLogRoutines.SH_StateLogTick(const AController: TRacingRaceController);
var
  LIndex: integer;
  LLine: string;
  LCar: PRacingCarState;
begin
  if not statelog_checked then
    SH_StateLogOpen;
  if not statelog_open then
    exit;
  if (TTickState.LevelTime mod LOG_PERIOD <> 0) or (TTickState.LevelTime = statelog_lasttic) then
    exit;
  statelog_lasttic := TTickState.LevelTime;

  LLine := Format('tic %d', [TTickState.LevelTime]);
  for LIndex := 0 to AController.Count - 1 do
  begin
    LCar := AController.Cars[LIndex];
    LLine := LLine + Format(' | %s%d p%d l%d x%d y%d v%d g%d', [
      decide(LCar.IsPlayer, 'P', 'c'), LIndex, LCar.RacePosition, LCar.LapsCompleted,
      LCar.X div 65536, LCar.Y div 65536, LCar.EngineSpeed div RACING_KMH_TO_FIXED, LCar.Gear]);
  end;
  writeln(statelog_file, LLine);
  flush(statelog_file);
end;

//==============================================================================
//
// SH_StateLogPath
//
//==============================================================================
class procedure TSpeedStateLogRoutines.SH_StateLogPath(const APath: TArray<TRacingPathThing>);
var
  LIndex: integer;
begin
  if not statelog_checked then
    SH_StateLogOpen;
  if not statelog_open then
    exit;
  for LIndex := 0 to High(APath) do
    writeln(statelog_file, Format('path %d x %d y %d angle %d speed %d', [LIndex, APath[LIndex].X, APath[LIndex].Y,
      APath[LIndex].Angle, APath[LIndex].Speed]));
  flush(statelog_file);
end;

end.
