//------------------------------------------------------------------------------
//
//  RAD: Recreation of the game "Radix - beyond the void"
//       powered by the DelphiDoom engine
//
//  Copyright (C) 1995 by Epic MegaGames, Inc.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Menu font
//
//------------------------------------------------------------------------------
//  Site: https://sourceforge.net/projects/rad-x/
//------------------------------------------------------------------------------

unit mn_font;

{$I Doom32.inc}

interface

uses
  r_defs;

type
  menupos_t = record  // stile-ok: S06 historic name of the record
    x, y: integer;
  end;

//==============================================================================
//
// M_SmallStringWidth
//
//==============================================================================
function M_SmallStringWidth(const AStr: string): integer;

//==============================================================================
//
// M_SmallStringWidthNarrow
//
//==============================================================================
function M_SmallStringWidthNarrow(const AStr: string): integer;

//==============================================================================
//
// M_SmallStringHeight
//
//==============================================================================
function M_SmallStringHeight(const AStr: string): integer;

//==============================================================================
//
// M_WriteSmallText
//
//==============================================================================
function M_WriteSmallText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteSmallTextNarrow
//
//==============================================================================
function M_WriteSmallTextNarrow(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteSmallTextCenter
//
//==============================================================================
function M_WriteSmallTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteSmallWhiteText
//
//==============================================================================
function M_WriteSmallWhiteText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteSmallWhiteTextCenter
//
//==============================================================================
function M_WriteSmallWhiteTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_BigStringWidth
//
//==============================================================================
function M_BigStringWidth(const AStr: string; const AFont_array: Ppatch_tPArray): integer;

//==============================================================================
//
// M_WriteBigText
//
//==============================================================================
function M_WriteBigText(AX, AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextCenter
//
//==============================================================================
function M_WriteBigTextCenter(AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextRed
//
//==============================================================================
function M_WriteBigTextRed(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextRedCenter
//
//==============================================================================
function M_WriteBigTextRedCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextGray
//
//==============================================================================
function M_WriteBigTextGray(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextGrayCenter
//
//==============================================================================
function M_WriteBigTextGrayCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextOrange
//
//==============================================================================
function M_WriteBigTextOrange(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;

//==============================================================================
//
// M_WriteBigTextOrangeCenter
//
//==============================================================================
function M_WriteBigTextOrangeCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TRadixMenuFontRoutines = class sealed
  public
    /// <summary>Find string width from hu_font chars</summary>
    class function M_SmallStringWidth(const AStr: string): integer; static;

    /// <summary>Width of a string in the narrow small font</summary>
    class function M_SmallStringWidthNarrow(const AStr: string): integer; static;

    /// <summary>Find string height from hu_font chars</summary>
    class function M_SmallStringHeight(const AStr: string): integer; static;

    /// <summary>Write a string using the hu_font</summary>
    class function M_WriteSmallText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a string in the narrow small font</summary>
    class function M_WriteSmallTextNarrow(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the small font</summary>
    class function M_WriteSmallTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a string in the white small font</summary>
    class function M_WriteSmallWhiteText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the white small font</summary>
    class function M_WriteSmallWhiteTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Write a string using the big_fontX</summary>
    class function M_BigStringWidth(const AStr: string; const AFont_array: Ppatch_tPArray): integer; static;

    /// <summary>Writes a string in the big font</summary>
    class function M_WriteBigText(AX, AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the big font</summary>
    class function M_WriteBigTextCenter(AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a string in the red big font</summary>
    class function M_WriteBigTextRed(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the red big font</summary>
    class function M_WriteBigTextRedCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a string in the gray big font</summary>
    class function M_WriteBigTextGray(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the gray big font</summary>
    class function M_WriteBigTextGrayCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a string in the orange big font</summary>
    class function M_WriteBigTextOrange(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t; static;

    /// <summary>Writes a centred string in the orange big font</summary>
    class function M_WriteBigTextOrangeCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t; static;
  end;

implementation

uses
  d_delphi,
  hu_stuff,
  radix_fonts,
  v_video,
  w_wad,
  z_zone;

function M_SmallStringWidth(const AStr: string): integer;
begin
  Result := TRadixMenuFontRoutines.M_SmallStringWidth(AStr);
end;

function M_SmallStringWidthNarrow(const AStr: string): integer;
begin
  Result := TRadixMenuFontRoutines.M_SmallStringWidthNarrow(AStr);
end;

function M_SmallStringHeight(const AStr: string): integer;
begin
  Result := TRadixMenuFontRoutines.M_SmallStringHeight(AStr);
end;

function M_WriteSmallText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteSmallText(AX, AY, AStr, AScn);
end;

function M_WriteSmallTextNarrow(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteSmallTextNarrow(AX, AY, AStr, AScn);
end;

function M_WriteSmallTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteSmallTextCenter(AY, AStr, AScn);
end;

function M_WriteSmallWhiteText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteSmallWhiteText(AX, AY, AStr, AScn);
end;

function M_WriteSmallWhiteTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteSmallWhiteTextCenter(AY, AStr, AScn);
end;

function M_BigStringWidth(const AStr: string; const AFont_array: Ppatch_tPArray): integer;
begin
  Result := TRadixMenuFontRoutines.M_BigStringWidth(AStr, AFont_array);
end;

function M_WriteBigText(
  AX, AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigText(AX, AY, AFont_array, AStr, AScn);
end;

function M_WriteBigTextCenter(
  AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextCenter(AY, AFont_array, AStr, AScn);
end;

function M_WriteBigTextRed(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextRed(AX, AY, AStr, AScn);
end;

function M_WriteBigTextRedCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextRedCenter(AY, AStr, AScn);
end;

function M_WriteBigTextGray(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextGray(AX, AY, AStr, AScn);
end;

function M_WriteBigTextGrayCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextGrayCenter(AY, AStr, AScn);
end;

function M_WriteBigTextOrange(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextOrange(AX, AY, AStr, AScn);
end;

function M_WriteBigTextOrangeCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  Result := TRadixMenuFontRoutines.M_WriteBigTextOrangeCenter(AY, AStr, AScn);
end;

//==============================================================================
// M_SmallStringWidth
//
// Find string width from hu_font chars
//
//==============================================================================
class function TRadixMenuFontRoutines.M_SmallStringWidth(const AStr: string): integer;
var
  LIndex: integer;
  LC: integer;
begin
  result := 0;
  for LIndex := 1 to Length(AStr) do
  begin
    LC := Ord(toupper(AStr[LIndex])) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
      result := result + 4
    else
      result := result + hu_font[LC].width;
  end;
end;

//==============================================================================
//
// M_SmallStringWidthNarrow
//
//==============================================================================
class function TRadixMenuFontRoutines.M_SmallStringWidthNarrow(const AStr: string): integer;
var
  LIndex: integer;
  LC: integer;
begin
  result := 0;
  for LIndex := 1 to Length(AStr) do
  begin
    LC := Ord(toupper(AStr[LIndex])) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
      result := result + 3
    else
      result := result + hu_font[LC].width;
  end;
end;

//==============================================================================
// M_SmallStringHeight
//
// Find string height from hu_font chars
//
//==============================================================================
class function TRadixMenuFontRoutines.M_SmallStringHeight(const AStr: string): integer;
var
  LIndex: integer;
  LHeight: integer;
begin
  LHeight := hu_font[0].height;

  result := LHeight;
  for LIndex := 1 to Length(AStr) do
    if AStr[LIndex] = #13 then
      result := result + LHeight;
end;

//==============================================================================
// M_WriteSmallText
//
// Write a string using the hu_font
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteSmallText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    V_DrawPatch(LCx, LCy, AScn, hu_font[LC], false);
    LCx := LCx + LW;
  end;

  result.x := LCx;
  result.y := LCy;
end;

//==============================================================================
//
// M_WriteSmallTextNarrow
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteSmallTextNarrow(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 10;
      continue;
    end;

    LC := Ord(toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 3;
      continue;
    end;

    LW := hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    V_DrawPatch(LCx, LCy, AScn, hu_font[LC], false);
    LCx := LCx + LW;
  end;

  result.x := LCx;
  result.y := LCy;
end;

//==============================================================================
//
// M_WriteSmallTextCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteSmallTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
var
  LIndex, LX, LW: integer;
  LLst: TDStringList;
begin
  LLst := TDStringList.Create;
  LLst.Text := AStr;
  for LIndex := 0 to LLst.Count - 1 do
  begin
    LW := M_SmallStringWidth(LLst.Strings[LIndex]);
    LX := (320 - LW) div 2;
    M_WriteSmallText(LX, AY, LLst.Strings[LIndex], AScn);
    AY := AY + 14;
  end;
  LLst.Free;
end;

//==============================================================================
//
// M_WriteSmallWhiteText
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteSmallWhiteText(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
  LOldtranslation: PByteArray;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  LOldtranslation := v_translation;
  v_translation := TWadRoutines.W_CacheLumpName('TRN_MENU', PU_STATIC);
  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    V_DrawPatch(LCx, LCy, AScn, hu_font[LC], false);
    LCx := LCx + LW;
  end;
  Z_ChangeTag(v_translation, PU_CACHE);
  v_translation := LOldtranslation;

  result.x := LCx;
  result.y := LCy;
end;

//==============================================================================
//
// M_WriteSmallWhiteTextCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteSmallWhiteTextCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
var
  LIndex, LX, LW: integer;
  LLst: TDStringList;
begin
  LLst := TDStringList.Create;
  LLst.Text := AStr;
  for LIndex := 0 to LLst.Count - 1 do
  begin
    LW := M_SmallStringWidth(LLst.Strings[LIndex]);
    LX := (320 - LW) div 2;
    M_WriteSmallWhiteText(LX, AY, LLst.Strings[LIndex], AScn);
    AY := AY + 14;
  end;
  LLst.Free;
end;

//==============================================================================
// M_BigStringWidth
//
// Write a string using the big_fontX
//
//==============================================================================
class function TRadixMenuFontRoutines.M_BigStringWidth(const AStr: string; const AFont_array: Ppatch_tPArray): integer;
var
  LIndex: integer;
  LC: integer;
begin
  result := 0;
  for LIndex := 1 to Length(AStr) do
  begin
    LC := Ord(toupper(AStr[LIndex])) - Ord(BIG_FONTSTART);
    if (LC < 0) or (LC >= BIG_FONTSIZE) then
      result := result + 4
    else
      result := result + AFont_array[LC].width;
  end;
end;

//==============================================================================
//
// M_WriteBigText
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigText(AX, AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 14;
      continue;
    end;

    LC := Ord(toupper(Chr(LC))) - Ord(BIG_FONTSTART);
    if (LC < 0) or (LC >= BIG_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := AFont_array[LC].width;
    if (LCx + LW) > 320 then
      break;
    V_DrawPatch(LCx, LCy, AScn, AFont_array[LC], false);
    LCx := LCx + LW;
  end;

  result.x := LCx;
  result.y := LCy;
end;

//==============================================================================
//
// M_WriteBigTextCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextCenter(AY: integer; const AFont_array: Ppatch_tPArray; const AStr: string; const AScn: integer): menupos_t;
var
  LIndex, LX, LW: integer;
  LLst: TDStringList;
begin
  LLst := TDStringList.Create;
  LLst.Text := AStr;
  for LIndex := 0 to LLst.Count - 1 do
  begin
    LW := M_BigStringWidth(LLst.Strings[LIndex], AFont_array);
    LX := (320 - LW) div 2;
    M_WriteBigText(LX, AY, AFont_array, LLst.Strings[LIndex], AScn);
    AY := AY + 14;
  end;
  LLst.Free;
end;

//==============================================================================
//
// M_WriteBigTextRed
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextRed(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigText(AX, AY, @big_fontA, AStr, AScn);
end;

//==============================================================================
//
// M_WriteBigTextRedCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextRedCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigTextCenter(AY, @big_fontA, AStr, AScn);
end;

//==============================================================================
//
// M_WriteBigTextGray
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextGray(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigText(AX, AY, @big_fontB, AStr, AScn);
end;

//==============================================================================
//
// M_WriteBigTextGrayCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextGrayCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigTextCenter(AY, @big_fontB, AStr, AScn);
end;

//==============================================================================
//
// M_WriteBigTextOrange
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextOrange(AX, AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigText(AX, AY, @big_fontC, AStr, AScn);
end;

//==============================================================================
//
// M_WriteBigTextOrangeCenter
//
//==============================================================================
class function TRadixMenuFontRoutines.M_WriteBigTextOrangeCenter(AY: integer; const AStr: string; const AScn: integer): menupos_t;
begin
  result := M_WriteBigTextCenter(AY, @big_fontC, AStr, AScn);
end;

end.

