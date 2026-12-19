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
//  Speed Haste: the display of the race (speed_hud of the fork): the rev
//  gauge with the speed and the gear, the lap, the position, the time of the
//  race, the numbers of the start and the picture of the result.
//  ST_ConfigureReplacement (st_stuff) puts SH_HudDrawer in the place of the
//  status bar of Doom (the fork had emptied it).
//
//------------------------------------------------------------------------------

unit speed_hud;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.Racing.Types,
  DelphiDoom.Engine.Speed.RaceEvents;

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old name stays in the interface as a one line delegate
  /// </summary>
  TSpeedHudRoutines = class sealed
  strict private
    class function SH_HudPatch(const AName: string): Ppatch_t; static;
    class function SH_HudNearestColor(const AColor: integer): byte; static;
    class procedure SH_HudLoad; static;
    class function SH_HudDrawNumber(const AX, AY: integer; const AValue: integer): integer; static;
    class procedure SH_HudDrawLine(AX0, AY0, AX1, AY1: integer; const AColor: byte); static;
    class procedure SH_HudDrawGauge(const ACar: PRacingCarState); static;
    class procedure SH_HudDrawRaceInfo(const ACar: PRacingCarState); static;
    class procedure SH_HudDrawBanners(const AEvents: TEngineSpeedRaceEvents); static;
  public
    /// <summary>Draws the display of the car of the console player over the view</summary>
    class procedure SH_HudDrawer; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  doomdef,
  g_game,
  m_fixed,
  p_tick,
  v_data,
  v_video,
  w_wad,
  z_zone,
  speed_race,
  speed_text,
  DelphiDoom.Racing.Intf,
  DelphiDoom.Racing.RaceState.Intf,
  DelphiDoom.Racing.RaceController,
  DelphiDoom.Racing.TextFormat;

const
  SCN_HUD = SCN_TMP; // 320x200, drawn again at every frame
  HUD_WIDTH = 320;
  HUD_HEIGHT = 200;
  // how long the number of the start stays on the screen (the states of MT_RACESTART: 37 tics)
  COUNTDOWN_TICS = 36;
  FINAL_LAP_TICS = 105;
  // where the gauge sits (its top left corner) and where the needle turns
  GAUGE_X = 250;
  GAUGE_Y = 138;
  GAUGE_CENTER_X = 32;
  GAUGE_CENTER_Y = 29;
  GAUGE_RADIUS = 22;
  // the needle goes round three quarters of a circle: 0 rpm at the lower left, the maximum at the lower right
  GAUGE_START_DEGREES = 225;
  GAUGE_SWEEP_DEGREES = 270;
  NEEDLE_COLOR_RGB = $0000FF;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSpeedHudData = class sealed
  public
    class var
      hud_loaded: boolean;
      hud_gauge: Ppatch_t;
      hud_digits: array[0..9] of Ppatch_t;
      hud_gearmarks: array[0..7] of Ppatch_t;
      hud_gearcolumn: Ppatch_t;
      hud_labellap: Ppatch_t;
      hud_labelpos: Ppatch_t;
      hud_labeltime: Ppatch_t;
      hud_positions: array[0..4] of Ppatch_t;
      hud_countdown: array[0..3] of Ppatch_t;
      hud_finallap: Ppatch_t;
      hud_youwin: Ppatch_t;
      hud_gameover: Ppatch_t;
      hud_needlecolor: byte;
  end;

//==============================================================================
//
// SH_HudPatch
// A picture of the game by its name, nil when the data do not have it
//
//==============================================================================
class function TSpeedHudRoutines.SH_HudPatch(const AName: string): Ppatch_t;
var
  LLump: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName(AName);
  if LLump < 0 then
    Result := nil
  else
    Result := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
end;

//==============================================================================
//
// SH_HudNearestColor
// The index of the palette of the game that is nearest to a color
//
//==============================================================================
class function TSpeedHudRoutines.SH_HudNearestColor(const AColor: integer): byte;
var
  LPalette: PByteArray;
  LIndex, LBest, LDistance, LRed, LGreen, LBlue: integer;
begin
  Result := 0;
  LPalette := TWadRoutines.W_CacheLumpName('PLAYPAL', PU_STATIC);
  LBest := MAXINT;
  LRed := AColor and $FF;
  LGreen := (AColor shr 8) and $FF;
  LBlue := (AColor shr 16) and $FF;
  for LIndex := 16 to 239 do
  begin
    LDistance := (LRed - LPalette[LIndex * 3]) * (LRed - LPalette[LIndex * 3]) +
      (LGreen - LPalette[LIndex * 3 + 1]) * (LGreen - LPalette[LIndex * 3 + 1]) +
      (LBlue - LPalette[LIndex * 3 + 2]) * (LBlue - LPalette[LIndex * 3 + 2]);
    if LDistance < LBest then
    begin
      LBest := LDistance;
      Result := LIndex;
    end;
  end;
end;

//==============================================================================
//
// SH_HudLoad
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudLoad;
var
  LIndex: integer;
begin
  TSpeedHudData.hud_loaded := true;
  TSpeedHudData.hud_gauge := SH_HudPatch('MREVO1');
  for LIndex := 0 to 9 do
    TSpeedHudData.hud_digits[LIndex] := SH_HudPatch('MFMW' + IntToStr(LIndex));
  for LIndex := 0 to 7 do
    TSpeedHudData.hud_gearmarks[LIndex] := SH_HudPatch('MG' + IntToStr(LIndex));
  TSpeedHudData.hud_gearcolumn := SH_HudPatch('MGEAR');
  TSpeedHudData.hud_labellap := SH_HudPatch('MLAP');
  TSpeedHudData.hud_labelpos := SH_HudPatch('MPOS');
  TSpeedHudData.hud_labeltime := SH_HudPatch('MTIME');
  for LIndex := 0 to 4 do
    TSpeedHudData.hud_positions[LIndex] := SH_HudPatch('RACEPOS' + IntToStr(LIndex));
  for LIndex := 0 to 3 do
    TSpeedHudData.hud_countdown[LIndex] := SH_HudPatch('RACE_' + IntToStr(LIndex));
  TSpeedHudData.hud_finallap := SH_HudPatch('RFINLAP');
  TSpeedHudData.hud_youwin := SH_HudPatch('YOUWIN');
  TSpeedHudData.hud_gameover := SH_HudPatch('GAMEOVER');
  TSpeedHudData.hud_needlecolor := SH_HudNearestColor(NEEDLE_COLOR_RGB);
end;

//==============================================================================
//
// SH_HudDrawNumber
// A number with the digits of the game, its right end at x; the result is
// the x of its left end
//
//==============================================================================
class function TSpeedHudRoutines.SH_HudDrawNumber(const AX, AY: integer; const AValue: integer): integer;
var
  LText: string;
  LIndex, LTotal: integer;
  LPatch: Ppatch_t;
  LCursorX: integer;
begin
  LText := IntToStr(abs(AValue));
  LTotal := 0;
  for LIndex := 1 to Length(LText) do
  begin
    LPatch := TSpeedHudData.hud_digits[Ord(LText[LIndex]) - Ord('0')];
    if Assigned(LPatch) then
      LTotal := LTotal + LPatch.width;
  end;
  LCursorX := AX - LTotal;
  Result := LCursorX;
  for LIndex := 1 to Length(LText) do
  begin
    LPatch := TSpeedHudData.hud_digits[Ord(LText[LIndex]) - Ord('0')];
    if Assigned(LPatch) then
    begin
      TVideoRoutines.V_DrawPatch(LCursorX, AY, SCN_HUD, LPatch, false);
      LCursorX := LCursorX + LPatch.width;
    end;
  end;
end;

//==============================================================================
//
// SH_HudDrawLine
// A line of one color on the screen of the display (Bresenham)
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudDrawLine(AX0, AY0, AX1, AY1: integer; const AColor: byte);
var
  LDeltaX, LDeltaY, LStepX, LStepY, LError, LDoubleError: integer;
begin
  LDeltaX := abs(AX1 - AX0);
  LDeltaY := -abs(AY1 - AY0);
  if AX0 < AX1 then
    LStepX := 1
  else
    LStepX := -1;
  if AY0 < AY1 then
    LStepY := 1
  else
    LStepY := -1;
  LError := LDeltaX + LDeltaY;
  while true do
  begin
    if (AX0 >= 0) and (AX0 < HUD_WIDTH) and (AY0 >= 0) and (AY0 < HUD_HEIGHT) then
      TVideoDataRoutines.screens[SCN_HUD][AY0 * HUD_WIDTH + AX0] := AColor;
    if (AX0 = AX1) and (AY0 = AY1) then
      break;
    LDoubleError := 2 * LError;
    if LDoubleError >= LDeltaY then
    begin
      LError := LError + LDeltaY;
      AX0 := AX0 + LStepX;
    end;
    if LDoubleError <= LDeltaX then
    begin
      LError := LError + LDeltaX;
      AY0 := AY0 + LStepY;
    end;
  end;
end;

//==============================================================================
//
// SH_HudDrawGauge
// The rev gauge, its needle, the speed and the gear
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudDrawGauge(const ACar: PRacingCarState);
var
  LFraction: double;
  LDegrees: double;
  LNeedleX, LNeedleY, LMark: integer;
begin
  if Assigned(TSpeedHudData.hud_gauge) then
    TVideoRoutines.V_DrawPatch(GAUGE_X + TSpeedHudData.hud_gauge.leftoffset, GAUGE_Y + TSpeedHudData.hud_gauge.topoffset, SCN_HUD, TSpeedHudData.hud_gauge, false);

  LFraction := ACar.Rpm / RACING_MAX_RPM;
  if LFraction < 0 then
    LFraction := 0
  else if LFraction > 1 then
    LFraction := 1;
  LDegrees := GAUGE_START_DEGREES - GAUGE_SWEEP_DEGREES * LFraction;
  LNeedleX := GAUGE_X + GAUGE_CENTER_X + Round(GAUGE_RADIUS * Cos(LDegrees * Pi / 180));
  LNeedleY := GAUGE_Y + GAUGE_CENTER_Y - Round(GAUGE_RADIUS * Sin(LDegrees * Pi / 180));
  SH_HudDrawLine(GAUGE_X + GAUGE_CENTER_X, GAUGE_Y + GAUGE_CENTER_Y, LNeedleX, LNeedleY, TSpeedHudData.hud_needlecolor);

  // the speed in the box under the gauge
  SH_HudDrawNumber(GAUGE_X + 62, GAUGE_Y + 46, abs(ACar.EngineSpeed) div RACING_KMH_TO_FIXED);

  // the gear: the column of the numbers and the mark at the one in use (reverse, neutral, 1..6)
  if Assigned(TSpeedHudData.hud_gearcolumn) then
    TVideoRoutines.V_DrawPatch(GAUGE_X - 24 + TSpeedHudData.hud_gearcolumn.leftoffset, GAUGE_Y - 10 + TSpeedHudData.hud_gearcolumn.topoffset, SCN_HUD,
      TSpeedHudData.hud_gearcolumn, false);
  // the marks MG0..MG6 are the boxes of N and of the gears, MG7 the one of reverse
  if ACar.Gear >= 0 then
    LMark := ACar.Gear
  else
    LMark := 7;
  if (LMark >= 0) and (LMark <= 7) and Assigned(TSpeedHudData.hud_gearmarks[LMark]) then
    TVideoRoutines.V_DrawPatch(GAUGE_X - 24 + 1 + TSpeedHudData.hud_gearmarks[LMark].leftoffset,
      GAUGE_Y - 10 + (ACar.Gear + 1) * 9 + TSpeedHudData.hud_gearmarks[LMark].topoffset, SCN_HUD, TSpeedHudData.hud_gearmarks[LMark], false);
end;

//==============================================================================
//
// SH_HudDrawRaceInfo
// The lap, the position and the time
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudDrawRaceInfo(const ACar: PRacingCarState);
var
  LRace: IRacingRaceState;
  LLap, LX: integer;
begin
  LRace := TSpeedRaceRoutines.SH_RaceSettings;
  if not Assigned(LRace) then
    exit;

  LLap := ACar.LapsCompleted + 1;
  if LLap < 1 then
    LLap := 1;
  if LLap > LRace.NumLaps then
    LLap := LRace.NumLaps;

  if Assigned(TSpeedHudData.hud_labellap) then
    TVideoRoutines.V_DrawPatch(8 + TSpeedHudData.hud_labellap.leftoffset, 26 + TSpeedHudData.hud_labellap.topoffset, SCN_HUD, TSpeedHudData.hud_labellap, false);
  TSpeedTextRoutines.SH_DrawText(60, 24, Format('%d/%d', [LLap, LRace.NumLaps]), SPEED_FONT_B, SCN_HUD);

  if Assigned(TSpeedHudData.hud_labelpos) then
    TVideoRoutines.V_DrawPatch(8 + TSpeedHudData.hud_labelpos.leftoffset, 38 + TSpeedHudData.hud_labelpos.topoffset, SCN_HUD, TSpeedHudData.hud_labelpos, false);
  LX := TSpeedTextRoutines.SH_DrawText(86, 36, TRacingTextFormat.RacePosition(ACar.RacePosition), SPEED_FONT_B, SCN_HUD);
  TSpeedTextRoutines.SH_DrawText(LX, 36, Format(' of %d', [TSpeedRaceRoutines.SH_Race.Count]), SPEED_FONT_A, SCN_HUD);

  if Assigned(TSpeedHudData.hud_labeltime) then
    TVideoRoutines.V_DrawPatch(8 + TSpeedHudData.hud_labeltime.leftoffset, 50 + TSpeedHudData.hud_labeltime.topoffset, SCN_HUD, TSpeedHudData.hud_labeltime, false);
  TSpeedTextRoutines.SH_DrawText(56, 48, TRacingTextFormat.TicsToTime(LRace.RaceTime), SPEED_FONT_B, SCN_HUD);
end;

//==============================================================================
//
// SH_HudDrawBanners
// The numbers of the start, the last lap and the result
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudDrawBanners(const AEvents: TEngineSpeedRaceEvents);
var
  LPatch: Ppatch_t;
  LStep: integer;
begin
  LStep := AEvents.CountdownStep;
  // the start: Engines (0) has no picture, then 3, 2, 1 and GO (RACE_0 .. RACE_3 of the game are 3, 2, 1, GO!)
  if (LStep >= Ord(TRacingCountdownStep.Three)) and (TTickState.LevelTime - AEvents.CountdownTic < COUNTDOWN_TICS) then
  begin
    LPatch := TSpeedHudData.hud_countdown[4 - LStep];
    if Assigned(LPatch) then
      TVideoRoutines.V_DrawPatch(HUD_WIDTH div 2 + LPatch.leftoffset, HUD_HEIGHT div 2 + LPatch.topoffset, SCN_HUD, LPatch, false);
  end;

  if (AEvents.LapCompletedTic >= 0) and (TTickState.LevelTime - AEvents.LapCompletedTic < FINAL_LAP_TICS) and
     (TSpeedRaceRoutines.SH_Race.Cars[TSpeedRaceRoutines.SH_Race.PlayerIndex].LapsCompleted = TSpeedRaceRoutines.SH_RaceSettings.NumLaps - 1) and Assigned(TSpeedHudData.hud_finallap) then
    TVideoRoutines.V_DrawPatch(HUD_WIDTH div 2 + TSpeedHudData.hud_finallap.leftoffset, 60 + TSpeedHudData.hud_finallap.topoffset, SCN_HUD, TSpeedHudData.hud_finallap, false);

  case AEvents.Outcome of
    soWon: LPatch := TSpeedHudData.hud_youwin;
    soLost: LPatch := TSpeedHudData.hud_gameover;
  else
    LPatch := nil;
  end;
  if Assigned(LPatch) then
    TVideoRoutines.V_DrawPatch(HUD_WIDTH div 2 + LPatch.leftoffset, HUD_HEIGHT div 2 + LPatch.topoffset, SCN_HUD, LPatch, false);
end;

//==============================================================================
//
// SH_HudDrawer
//
//==============================================================================
class procedure TSpeedHudRoutines.SH_HudDrawer;
var
  LRace: TRacingRaceController;
  LEvents: TEngineSpeedRaceEvents;
  LCar: PRacingCarState;
begin
  LRace := TSpeedRaceRoutines.SH_Race;
  if not Assigned(LRace) or (LRace.PlayerIndex < 0) then
    exit;
  LEvents := TSpeedRaceRoutines.SH_RaceEvents;
  if not Assigned(LEvents) or (TGameSession.GameState <> GS_LEVEL) then
    exit;
  if not TSpeedHudData.hud_loaded then
    SH_HudLoad;

  // SCN_HUD is the temporary screen of the engine: the display is drawn again at every frame
  TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_HUD], HUD_WIDTH * HUD_HEIGHT);
  LCar := LRace.Cars[LRace.PlayerIndex];
  SH_HudDrawGauge(LCar);
  SH_HudDrawRaceInfo(LCar);
  SH_HudDrawBanners(LEvents);
  TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_HUD, HUD_WIDTH, HUD_HEIGHT, 0, 0, SCN_FG, true);
end;

end.
