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
//  Radix: the end of an episode (the part of f_finale.pas that Rad-X changed):
//  the text "EndEpisode<n>Text" of RADIX.DAT typed over a flight among the
//  stars. F_ConfigureReplacement (f_finale) puts these three procedures in
//  the place of the finale of Doom. As in Rad-X the text stays on the screen:
//  the menu is the way out.
//  Difference from Rad-X: the stars come from a generator of their own with a
//  fixed seed (Rad-X used the one of the run time library).
//
//------------------------------------------------------------------------------

unit radix_finale;

{$I Doom32.inc}

interface

type
  starinfo_t = record  // stile-ok: S06 historic name of the record
    x, y, z: integer;
    velocity: integer;
    color: byte;
  end;
  Pstarinfo_t = ^starinfo_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TRadixFinaleRoutines = class sealed
  strict private
    class function RX_StarRandom(const ARange: integer): integer; static;
    class procedure RX_NewStar(const AIndex: integer; const APstar: Pstarinfo_t); static;
    class procedure RX_StarAnimationTicker; static;
    class procedure RX_StarAnimationDrawer; static;

  public
    /// <summary>Starts the finale of an episode</summary>
    class procedure RX_Finale_Start; static;

    /// <summary>One tic of the finale</summary>
    class procedure RX_Finale_Ticker; static;

    /// <summary>Draws the finale</summary>
    class procedure RX_Finale_Drawer; static;
  end;

implementation

uses
  d_delphi,
  g_game,
  hu_stuff,
  s_sound,
  sounddata,
  v_data,
  v_video,
  w_wad;

const
  TEXTSPEED = 3;
  STARS_MAX_Z = 2048;
  STARS_MAX_VELOCITY = 32;
  NUMSTARS = 200;
  NUMSTARCOLORS = 32;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixFinaleData = class sealed
  public
    class var
      finaletext: string;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      starseed: Cardinal = 20200502;
    class var
      finalecount: integer;
      starsinitialized: boolean;
      starinfo: array[0..NUMSTARS - 1] of starinfo_t;
      starcolors: array[0..NUMSTARCOLORS - 1] of byte;
  end;

//==============================================================================
//
// RX_StarRandom
// 0..range - 1
//
//==============================================================================
class function TRadixFinaleRoutines.RX_StarRandom(const ARange: integer): integer;
begin
  {$Q-}{$R-}
  TRadixFinaleData.starseed := TRadixFinaleData.starseed * 1664525 + 1013904223;
  result := integer((TRadixFinaleData.starseed shr 8) mod Cardinal(ARange));
end;

//==============================================================================
//
// RX_Finale_Start
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_Finale_Start;
var
  LLumpname: string;
  LLump: integer;
begin
  TSoundRoutines.S_ChangeMusic(Ord(mus_intro), true);

  TDelphiRoutines.sprintf(LLumpname, 'EndEpisode%dText', [TGameSession.GameEpisode]);
  LLump := TWadRoutines.W_CheckNumForName(LLumpname);
  if LLump >= 0 then
    TRadixFinaleData.finaletext := TWadRoutines.W_TextLumpNum(LLump)
  else
    TRadixFinaleData.finaletext := 'The End';
  TRadixFinaleData.finalecount := 0;
end;

//==============================================================================
//
// RX_NewStar
// A star is born on the border of the screen
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_NewStar(const AIndex: integer; const APstar: Pstarinfo_t);
begin
  case AIndex mod 8 of
    0:
      begin
        APstar.x := -RX_StarRandom(160);
        APstar.y := -100;
      end;
    1:
      begin
        APstar.x := RX_StarRandom(160);
        APstar.y := -100;
      end;
    2:
      begin
        APstar.x := 160;
        APstar.y := -RX_StarRandom(100);
      end;
    3:
      begin
        APstar.x := 160;
        APstar.y := RX_StarRandom(100);
      end;
    4:
      begin
        APstar.x := RX_StarRandom(160);
        APstar.y := 100;
      end;
    5:
      begin
        APstar.x := -RX_StarRandom(160);
        APstar.y := 100;
      end;
    6:
      begin
        APstar.x := -160;
        APstar.y := RX_StarRandom(100);
      end;
  else
    begin
      APstar.x := -160;
      APstar.y := -RX_StarRandom(100);
    end;
  end;
  APstar.velocity := STARS_MAX_VELOCITY + RX_StarRandom(STARS_MAX_VELOCITY);
  APstar.color := RX_StarRandom(NUMSTARCOLORS div 8);
end;

//==============================================================================
//
// RX_StarAnimationTicker
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_StarAnimationTicker;
var
  LIndex: integer;
  LPstar: Pstarinfo_t;
begin
  if not TRadixFinaleData.starsinitialized then
  begin
    for LIndex := 0 to NUMSTARCOLORS - 1 do
      TRadixFinaleData.starcolors[LIndex] := TVideoRoutines.V_FindAproxColorIndex(@videopal, (LIndex * 6) shl 16 + (LIndex * 6) shl 8 + (LIndex * 6), 1, 252);
    for LIndex := 0 to NUMSTARS - 1 do
    begin
      LPstar := @TRadixFinaleData.starinfo[LIndex];
      RX_NewStar(LIndex, LPstar);
      LPstar.z := RX_StarRandom(STARS_MAX_Z) + 1;
    end;
    TRadixFinaleData.starsinitialized := true;
  end;

  // JVAL: 20200502 - Animate flight simulation
  for LIndex := 0 to NUMSTARS - 1 do
  begin
    LPstar := @TRadixFinaleData.starinfo[LIndex];
    LPstar.z := LPstar.z - LPstar.velocity;
    if LPstar.z <= 0 then
    begin
      RX_NewStar(LIndex, LPstar);
      LPstar.z := STARS_MAX_Z;
    end;
  end;
end;

//==============================================================================
//
// RX_Finale_Ticker
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_Finale_Ticker;
begin
  inc(TRadixFinaleData.finalecount);
  RX_StarAnimationTicker;
end;

//==============================================================================
//
// RX_StarAnimationDrawer
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_StarAnimationDrawer;
var
  LIndex: integer;
  LPstar: Pstarinfo_t;
  LZ: integer;
  LScreenx, LScreeny: integer;
begin
  if not TRadixFinaleData.starsinitialized then
    RX_StarAnimationTicker;

  TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * 200);
  for LIndex := 0 to NUMSTARS - 1 do
  begin
    LPstar := @TRadixFinaleData.starinfo[LIndex];
    LZ := LPstar.z;
    if LZ <= 0 then
      LZ := 1;
    LScreenx := 160 + round(LPstar.x * (1 - LZ / STARS_MAX_Z));
    LScreeny := 100 + round(LPstar.y * (1 - LZ / STARS_MAX_Z));
    if TDelphiRoutines.IsIntegerInRange(LScreenx, 0, 319) and TDelphiRoutines.IsIntegerInRange(LScreeny, 0, 199) then
      TVideoDataRoutines.screens[SCN_TMP][LScreeny * 320 + LScreenx] :=
        TRadixFinaleData.starcolors[TDelphiRoutines.GetIntegerInRange(round(LPstar.color + (1 - sqrt(LZ / STARS_MAX_Z)) * NUMSTARCOLORS),
          0, NUMSTARCOLORS - 1)];
  end;
end;

//==============================================================================
//
// RX_Finale_Drawer
//
//==============================================================================
class procedure TRadixFinaleRoutines.RX_Finale_Drawer;
var
  LW: integer;
  LCount: integer;
  LC: char;
  LC1: integer;
  LIndex: integer;
  LLen: integer;
  LCx: integer;
  LCy: integer;
  LCommahack: boolean;
begin
  RX_StarAnimationDrawer;

  // draw some of the text onto the screen
  LCx := 4;
  LCy := 4;
  LLen := Length(TRadixFinaleData.finaletext);
  LCount := (TRadixFinaleData.finalecount - 10) div TEXTSPEED;
  if LCount < 0 then
    LCount := 0
  else if LCount > LLen then
    LCount := LLen;
  for LIndex := 1 to LCount do
  begin
    LC := TRadixFinaleData.finaletext[LIndex];
    if LC = #13 then
      continue;
    if LC = #10 then
    begin
      LCx := 3;
      LCy := LCy + 8;
      continue;
    end;

    if LC = Chr($27) then
    begin
      // the font has no apostrophe: a comma, higher
      LC1 := Ord(',') - Ord(HU_FONTSTART);
      LCommahack := true;
    end
    else
    begin
      LCommahack := false;
      LC1 := Ord(TDelphiRoutines.toupper(LC)) - Ord(HU_FONTSTART);
      if (LC1 < 0) or (LC1 >= HU_FONTSIZE) then
      begin
        LCx := LCx + 3;
        continue;
      end;
    end;

    LW := THudRoutines.hu_font[LC1].width;
    if LCx + LW > 320 then
      continue;
    if LCommahack then
      TVideoRoutines.V_DrawPatch(LCx, LCy - 4, SCN_TMP, THudRoutines.hu_font[LC1], false)
    else
      TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, THudRoutines.hu_font[LC1], false);
    LCx := LCx + LW;
  end;

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
  TVideoRoutines.V_FullScreenStretch;
end;

end.
