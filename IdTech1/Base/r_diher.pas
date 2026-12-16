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
//  DESCRIPTION:
//   JVAL: Emulates different colormaps in 32 bit color textures.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_diher;

{$I Doom32.inc}

interface

uses
  d_delphi;

const
  DIHERBITS = 5;
  DIHERRANGE = 1 shl DIHERBITS;
  DIHERSHIFT = 8 - DIHERBITS;

type
  // stile-ok: S06 historical name, shared with the colormaps and the texture caches
  dihertable_t = array[0..DIHERRANGE - 1, 0..DIHERRANGE - 1, 0..DIHERRANGE - 1] of Cardinal;
  // stile-ok: S06 historical name
  Pdihertable_t = ^dihertable_t;

type
  /// <summary>The tables that emulate a colormap on the colours of the 32 bit textures</summary>
  TRendererDiher = class sealed
  public
    class var
      diher_precalc: array[0..255] of array[0..255] of byte;
  public
    /// <summary>Fills the table that turns every colour into its dithered colour of the palette APalette</summary>
    class procedure R_CreateDiherTable(const ADiherTable: Pdihertable_t; const APalette: PLongWordArray); static;
{$IFDEF OPENGL}
    /// <summary>The colour and the density of the fog that looks like the colormap of APalette</summary>
    class procedure R_GetColormapFogColors(var ARed, AGreen, ABlue, ADensity: float;
      const APalette: PLongWordArray); static;
{$ENDIF}
    /// <summary>Fills diher_precalc; to be called before R_CreateDiherTable</summary>
    class procedure R_InitNonUniformDiherFactor; static;
  strict private
    class function R_DiherFactorToByte(const AFactor: Double): Byte; static;
    class function R_GetDiherFactor(const ABefore, AAfter: Byte): Byte; static;
{$IFDEF OPENGL}
    class function R_GetDiherFactorDouble(const ABefore, AAfter: Byte): Double; static;
{$ENDIF}
  end;

implementation

uses
  v_video;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererDiherData = class sealed
  public
    class var
      non_uniform_table: array[0..255] of Double;
  end;

//==============================================================================
// R_InitNonUniformDiherFactor
//
// JVAL
// Maps double from [0.0 to 256.0] to 8 bits (1 byte) with non uniform way
//
//==============================================================================
class procedure TRendererDiher.R_InitNonUniformDiherFactor;
const
  BYTEBITS = 6;
var
  LValue: double;
  LX, LY: integer;
  LByte: byte;
  LRounded: integer;
begin
  TRendererDiherData.non_uniform_table[0] := 0.0;

  LByte := 1;
  while LByte < 255 do
  begin
    LX := LByte shr BYTEBITS;
    LY := LByte and (1 shl BYTEBITS - 1);
    LValue := LX + LY / (1 shl BYTEBITS);
    if LValue > 2.0 then
      LValue := LValue * LValue / 2.0;
    if LValue > 4.0 then
      LValue := LValue * LValue / 4.0;
    if LValue > 6.0 then
      LValue := LValue * LValue / 6;
    if LValue > 12.544908 then
      LValue := LValue * LValue / 12.544908;
    TRendererDiherData.non_uniform_table[LByte] := LValue;
    inc(LByte);
  end;
  TRendererDiherData.non_uniform_table[255] := 256.0;

  for LX := 0 to 255 do
    for LY := 0 to 255 do
    begin
      LValue := TRendererDiherData.non_uniform_table[LX];
      LRounded := Round(LY * LValue);
      if LRounded <= 0 then
        LByte := 0
      else if LRounded >= 255 then
        LByte := 255
      else
        LByte := LRounded;
      diher_precalc[LX, LY] := LByte;
    end;
end;

//==============================================================================
//
// R_DiherFactorToByte
//
//==============================================================================
class function TRendererDiher.R_DiherFactorToByte(const AFactor: Double): Byte;
var
  LLow, LHigh, LMiddle: integer;
  LBelow, LAbove: Double;
begin
  if AFactor <= TRendererDiherData.non_uniform_table[0] then
  begin
    Result := 0;
    exit;
  end;
  if AFactor >= TRendererDiherData.non_uniform_table[255] then
  begin
    Result := 255;
    exit;
  end;

  LLow := 0;
  LHigh := 255;
  while LLow <= LHigh do
  begin
    LMiddle := (LLow + LHigh) shr 1;
    if TRendererDiherData.non_uniform_table[LMiddle] < AFactor then
    begin
      LLow := LMiddle + 1;
      if TRendererDiherData.non_uniform_table[LLow] >= AFactor then
      begin
        LBelow := AFactor - TRendererDiherData.non_uniform_table[LMiddle];
        LAbove := TRendererDiherData.non_uniform_table[LLow] - AFactor;
        if LBelow < LAbove then
          Result := LMiddle
        else
          Result := LLow;
        exit;
      end;
    end
    else
    begin
      if TRendererDiherData.non_uniform_table[LMiddle] = AFactor then
      begin
        Result := LMiddle;
        exit;
      end;
      LHigh := LMiddle - 1;
    end;
  end;

  // JVAL: Avoid compiler warning
  Result := 0;
end;

//==============================================================================
//
// R_GetDiherFactor
//
//==============================================================================
class function TRendererDiher.R_GetDiherFactor(const ABefore, AAfter: Byte): Byte;
var
  LBefore, LAfter: integer;
begin
  if AAfter = 0 then
  begin
    Result := 0;
    exit;
  end;

  if ABefore = 0 then
    LBefore := 1
  else
    LBefore := ABefore;
  LAfter := AAfter;

  Result := R_DiherFactorToByte(LAfter / LBefore);
end;

{$IFDEF OPENGL}

//==============================================================================
//
// R_GetDiherFactorDouble
//
//==============================================================================
class function TRendererDiher.R_GetDiherFactorDouble(const ABefore, AAfter: Byte): Double;
var
  LBefore, LAfter: integer;
begin
  if AAfter = 0 then
  begin
    Result := 0.0;
    exit;
  end;

  if ABefore = 0 then
    LBefore := 1
  else
    LBefore := ABefore;
  LAfter := AAfter;

  Result := (LAfter / LBefore);
end;
{$ENDIF}

//==============================================================================
//
// R_CreateDiherTable
//
//==============================================================================
class procedure TRendererDiher.R_CreateDiherTable(const ADiherTable: Pdihertable_t; const APalette: PLongWordArray);
var
  LBlue, LGreen, LRed: integer;
  LBlueBits, LGreenBits, LRedBits: Cardinal;
  LColor: Cardinal;
  LBlueValue, LGreenValue, LRedValue: Byte; // Actual diher table colors
  LBlueNear, LGreenNear, LRedNear: Byte; // Palette aproximates for diher table colors
begin
  for LBlue := 0 to DIHERRANGE - 1 do // Blue color
  begin
    LBlueBits := (LBlue shl DIHERSHIFT) shl 16;
    LBlueValue := LBlue shl DIHERSHIFT;
    for LGreen := 0 to DIHERRANGE - 1 do // Green color
    begin
      LGreenBits := (LGreen shl DIHERSHIFT) shl 8;
      LGreenValue := LGreen shl DIHERSHIFT;
      for LRed := 0 to DIHERRANGE - 1 do // Red color
      begin
        LRedBits := (LRed shl DIHERSHIFT);
        LRedValue := LRed shl DIHERSHIFT;
        LColor := APalette[TVideoRoutines.V_FindAproxColorIndex(APalette, LBlueBits + LGreenBits + LRedBits)];
        LBlueNear := LColor shr 16;
        LGreenNear := (LColor shr 8) and $FF;
        LRedNear := LColor and $FF; // JVAL: Just "LRedNear := LColor;" should work OK
        ADiherTable[LBlue, LGreen, LRed] :=
          diher_precalc[R_GetDiherFactor(LRedValue, LRedNear)][LRedValue] +
          (diher_precalc[R_GetDiherFactor(LGreenValue, LGreenNear)][LGreenValue] shl 8) +
          (diher_precalc[R_GetDiherFactor(LBlueValue, LBlueNear)][LBlueValue] shl 16);
      end;
    end;
  end;
end;

{$IFDEF OPENGL}

//==============================================================================
//
// R_GetColormapFogColors
//
//==============================================================================
class procedure TRendererDiher.R_GetColormapFogColors(var ARed, AGreen, ABlue, ADensity: float;
  const APalette: PLongWordArray);
var
  LBlue, LGreen, LRed: integer;
  LBlueBits, LGreenBits, LRedBits: Cardinal;
  LColor: Cardinal;
  LBlueValue, LGreenValue, LRedValue: Byte; // Actual diher table colors
  LBlueNear, LGreenNear, LRedNear: Byte; // Palette aproximates for diher table colors
  LRedFactor, LGreenFactor, LBlueFactor: Double;
  LMax: Double;
begin
  LRedFactor := 0.0;
  LGreenFactor := 0.0;
  LBlueFactor := 0.0;
  for LBlue := 0 to DIHERRANGE - 1 do
  begin
    LBlueBits := (LBlue shl DIHERSHIFT) shl 16;
    LBlueValue := LBlue shl DIHERSHIFT;
    for LGreen := 0 to DIHERRANGE - 1 do
    begin
      LGreenBits := (LGreen shl DIHERSHIFT) shl 8;
      LGreenValue := LGreen shl DIHERSHIFT;
      for LRed := 0 to DIHERRANGE - 1 do
      begin
        LRedBits := (LRed shl DIHERSHIFT);
        LRedValue := LRed shl DIHERSHIFT;
        LColor := APalette[TVideoRoutines.V_FindAproxColorIndex(APalette, LBlueBits + LGreenBits + LRedBits)];
        LBlueNear := LColor shr 16;
        LGreenNear := (LColor shr 8) and $FF;
        LRedNear := LColor and $FF; // JVAL: Just "LRedNear := LColor;" should work OK
        LBlueFactor := LBlueFactor + R_GetDiherFactorDouble(LRedValue, LRedNear);
        LGreenFactor := LGreenFactor + R_GetDiherFactorDouble(LGreenValue, LGreenNear);
        LRedFactor := LRedFactor + R_GetDiherFactorDouble(LBlueValue, LBlueNear);
      end;
    end;
  end;

  LRedFactor := (LRedFactor / (DIHERRANGE * DIHERRANGE * DIHERRANGE));
  LGreenFactor := (LGreenFactor / (DIHERRANGE * DIHERRANGE * DIHERRANGE));
  LBlueFactor := (LBlueFactor / (DIHERRANGE * DIHERRANGE * DIHERRANGE));

  LMax := LRedFactor + LGreenFactor + LBlueFactor;

  if LMax < 0.0001 then
  begin
    ARed := 0.0;
    AGreen := 0.0;
    ABlue := 0.0;
    ADensity := 6.0;
    exit;
  end;

  LRedFactor := LRedFactor / LMax;
  LGreenFactor := LGreenFactor / LMax;
  LBlueFactor := LBlueFactor / LMax;

  ADensity := 5.0;
  if LRedFactor < 1.0 then
    ADensity := ADensity + 2 * (1 - LRedFactor)
  else
    LRedFactor := 1.0;
  ARed := LRedFactor;

  if LGreenFactor < 1.0 then
    ADensity := ADensity + 2 * (1 - LGreenFactor)
  else
    LGreenFactor := 1.0;
  AGreen := LGreenFactor;

  if LBlueFactor < 1.0 then
    ADensity := ADensity + 2 * (1 - LBlueFactor)
  else
    LBlueFactor := 1.0;
  ABlue := LBlueFactor;
end;
{$ENDIF}

end.
