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
//  Speed Haste: the text of the display and of the screens. The fonts are the
//  ones of SPEEDH.JCL (SFNTAnnn..SFNTEnnn small, BFNTAnnn big, one lump for
//  each character from 33 to 127), five colors of the small one.
//
//------------------------------------------------------------------------------

unit speed_text;

{$I Doom32.inc}

interface

uses
  r_defs;

const
  // the small fonts of the game, by color
  SPEED_FONT_A = 0;
  SPEED_FONT_B = 1;
  SPEED_FONT_C = 2;
  SPEED_FONT_D = 3;
  SPEED_FONT_E = 4;

//==============================================================================
//
// SH_TextWidth
// How wide the text is, in pixels of the 320x200 screen
//
//==============================================================================
function SH_TextWidth(const AText: string): integer;

//==============================================================================
//
// SH_DrawText
// Writes the text with its top left corner at (x, y) on the screen scrn; the
// result is the x after the last character
//
//==============================================================================
function SH_DrawText(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer): integer;

//==============================================================================
//
// SH_DrawTextRight
// As SH_DrawText, with the right end of the text at x
//
//==============================================================================
procedure SH_DrawTextRight(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);

//==============================================================================
//
// SH_DrawTextCenter
// As SH_DrawText, with the text centered on x
//
//==============================================================================
procedure SH_DrawTextCenter(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedTextRoutines = class sealed
  strict private
    class procedure SH_LoadGlyphs; static;
    class function SH_Glyph(const AFont: integer; const AChar: char): Ppatch_t; static;
  public
    /// <summary>The width of the text in pixels of the 320x200 screen</summary>
    class function SH_TextWidth(const AText: string): integer; static;
    /// <summary>Writes the text from its top left corner; the result is the x after the last character</summary>
    class function SH_DrawText(const AX, AY: integer; const AText: string; const AFont: integer;
      const AScreen: integer): integer; static;
    /// <summary>Writes the text with its right end at x</summary>
    class procedure SH_DrawTextRight(const AX, AY: integer; const AText: string; const AFont: integer;
      const AScreen: integer); static;
    /// <summary>Writes the text centered on x</summary>
    class procedure SH_DrawTextCenter(const AX, AY: integer; const AText: string; const AFont: integer;
      const AScreen: integer); static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  v_video,
  w_wad,
  z_zone;

const
  FIRST_CHAR = 33;
  LAST_CHAR = 127;
  FONT_COUNT = 5;
  SPACE_WIDTH = 5;
  CHAR_SPACING = 1;
  FONT_LETTERS = 'ABCDE';

var
  glyphs: array[0..FONT_COUNT - 1, FIRST_CHAR..LAST_CHAR] of Ppatch_t;
  glyphs_loaded: boolean = false;

function SH_TextWidth(const AText: string): integer;
begin
  Result := TSpeedTextRoutines.SH_TextWidth(AText);
end;

function SH_DrawText(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer): integer;
begin
  Result := TSpeedTextRoutines.SH_DrawText(AX, AY, AText, AFont, AScreen);
end;

procedure SH_DrawTextRight(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);
begin
  TSpeedTextRoutines.SH_DrawTextRight(AX, AY, AText, AFont, AScreen);
end;

procedure SH_DrawTextCenter(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);
begin
  TSpeedTextRoutines.SH_DrawTextCenter(AX, AY, AText, AFont, AScreen);
end;

//==============================================================================
//
// SH_LoadGlyphs
//
//==============================================================================
class procedure TSpeedTextRoutines.SH_LoadGlyphs;
var
  LFontIndex, LCode, LLump: integer;
begin
  glyphs_loaded := true;
  for LFontIndex := 0 to FONT_COUNT - 1 do
    for LCode := FIRST_CHAR to LAST_CHAR do
    begin
      LLump := TWadRoutines.W_CheckNumForName(Format('SFNT%s%.3d', [FONT_LETTERS[LFontIndex + 1], LCode]));
      if LLump >= 0 then
        glyphs[LFontIndex, LCode] := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC)
      else
        glyphs[LFontIndex, LCode] := nil;
    end;
end;

//==============================================================================
//
// SH_Glyph
//
//==============================================================================
class function TSpeedTextRoutines.SH_Glyph(const AFont: integer; const AChar: char): Ppatch_t;
var
  LCode: integer;
begin
  Result := nil;
  if not glyphs_loaded then
    SH_LoadGlyphs;
  LCode := Ord(UpCase(AChar));
  if (LCode < FIRST_CHAR) or (LCode > LAST_CHAR) or (AFont < 0) or (AFont >= FONT_COUNT) then
    exit;
  Result := glyphs[AFont, LCode];
end;

//==============================================================================
//
// SH_TextWidth
//
//==============================================================================
class function TSpeedTextRoutines.SH_TextWidth(const AText: string): integer;
var
  LIndex: integer;
  LPatch: Ppatch_t;
begin
  Result := 0;
  for LIndex := 1 to Length(AText) do
  begin
    LPatch := SH_Glyph(0, AText[LIndex]);
    if not Assigned(LPatch) then
      Result := Result + SPACE_WIDTH
    else
      Result := Result + LPatch.width + CHAR_SPACING;
  end;
end;

//==============================================================================
//
// SH_DrawText
//
//==============================================================================
class function TSpeedTextRoutines.SH_DrawText(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer): integer;
var
  LIndex: integer;
  LPatch: Ppatch_t;
begin
  Result := AX;
  for LIndex := 1 to Length(AText) do
  begin
    LPatch := SH_Glyph(AFont, AText[LIndex]);
    if not Assigned(LPatch) then
      Result := Result + SPACE_WIDTH
    else
    begin
      V_DrawPatch(Result, AY, AScreen, LPatch, false);
      Result := Result + LPatch.width + CHAR_SPACING;
    end;
  end;
end;

//==============================================================================
//
// SH_DrawTextRight
//
//==============================================================================
class procedure TSpeedTextRoutines.SH_DrawTextRight(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);
begin
  SH_DrawText(AX - SH_TextWidth(AText), AY, AText, AFont, AScreen);
end;

//==============================================================================
//
// SH_DrawTextCenter
//
//==============================================================================
class procedure TSpeedTextRoutines.SH_DrawTextCenter(const AX, AY: integer; const AText: string; const AFont: integer;
  const AScreen: integer);
begin
  SH_DrawText(AX - SH_TextWidth(AText) div 2, AY, AText, AFont, AScreen);
end;

end.
