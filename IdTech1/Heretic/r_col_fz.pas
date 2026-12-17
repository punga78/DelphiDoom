//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_col_fz;

{$I Doom32.inc}

interface

//==============================================================================
// R_DrawFuzzColumn
//
// The Spectre/Invisibility effect.
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn32
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnHi
//
//==============================================================================

//
// Spectre/Invisibility.
//
const
  FUZZTABLE = 50;
  FUZZOFF = 1;

  fuzzoffset: array[0..FUZZTABLE - 1] of integer = (
    FUZZOFF,-FUZZOFF, FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF,
    FUZZOFF, FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF,
    FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF,-FUZZOFF,-FUZZOFF,-FUZZOFF,
    FUZZOFF,-FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF,
    FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF,-FUZZOFF, FUZZOFF,
    FUZZOFF,-FUZZOFF,-FUZZOFF,-FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF,
    FUZZOFF, FUZZOFF,-FUZZOFF, FUZZOFF, FUZZOFF,-FUZZOFF, FUZZOFF
  );

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColFzDrawers = class sealed
  public
    class var
      sfuzzoffset: array[0..FUZZTABLE - 1] of integer;
      fuzzpos: integer;
  public
    /// <summary>Fills sfuzzoffset for the width of the screen</summary>
    class procedure R_InitFuzzTable; static;
    /// <summary>The spectre and invisibility column in 8 bit: copies the pixels above and below</summary>
    class procedure R_DrawFuzzColumn; static;
    /// <summary>The spectre column in 32 bit: darkens the pixels above and below</summary>
    class procedure R_DrawFuzzColumn32; static;
    /// <summary>The spectre column in the high detail 32 bit mode</summary>
    class procedure R_DrawFuzzColumnHi; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  r_data,
  r_draw,
  r_column,
  r_hires;

//==============================================================================
// R_DrawFuzzColumn
//
// Framebuffer postprocessing.
// Creates a fuzzy image by copying pixels
//  from adjacent ones to left and right.
// Used with an all black colormap, this
//  could create the SHADOW effect,
//  i.e. spectres and invisible players.
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn;
var
  LCount: integer;
  LIndex: integer;
  LDest: PByteArray;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for LIndex := 0 to LCount do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    LDest[0] := TRendererData.colormaps[6 * 256 + LDest[sfuzzoffset[fuzzpos]]];

    // Clamp table lookup index.
    inc(fuzzpos);
    if fuzzpos = FUZZTABLE then
      fuzzpos := 0;

    LDest := @LDest[TGameDefState.SCREENWIDTH];

  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn32
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn32;
var
  LCount: integer;
  LIndex: integer;
  LDest: PLongWordArray;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for LIndex := 0 to LCount do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    LDest[0] := TRendererHires.R_ColorLight(LDest[sfuzzoffset[fuzzpos]], $C000);

    // Clamp table lookup index.
    inc(fuzzpos);
    if fuzzpos = FUZZTABLE then
      fuzzpos := 0;

    LDest := @LDest[TGameDefState.SCREENWIDTH];

  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnHi
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumnHi;
var
  LCount: integer;
  LIndex: integer;
  LDest: PLongWord;
  LPitch: integer;

  LRed1, LGreen1, LBlue1: byte;
  LColor, LRed, LGreen, LBlue: Cardinal;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LPitch := TGameDefState.SCREENWIDTH32PITCH;
  for LIndex := 0 to LCount do
  begin
    LColor := LDest^;
    {$I R_FuzzLight.inc}

    LDest := PLongWord(NativeInt(LDest) + LPitch);

  end;
end;

//==============================================================================
//
// R_InitFuzzTable
//
//==============================================================================
class procedure TRendererColFzDrawers.R_InitFuzzTable;
var
  LIndex: integer;
begin
  for LIndex := 0 to FUZZTABLE - 1 do
    sfuzzoffset[LIndex] := fuzzoffset[LIndex] * TGameDefState.SCREENWIDTH;
end;

end.
