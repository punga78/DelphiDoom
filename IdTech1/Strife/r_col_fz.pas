//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_col_fz;

{$I Doom32.inc}

interface

//==============================================================================
//
// R_DrawFuzzColumn1
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnTL
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn1Hi
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2Hi
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnHiTL
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn1Hi32
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2Hi32
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColFzDrawers = class sealed
  public
    /// <summary>
    ///   8-bit translucent column drawer: blends the lit textured pixel into the destination through the translucency
    ///   table, destination index in the high byte.
    /// </summary>
    class procedure R_DrawFuzzColumn1; static;
    /// <summary>
    ///   8-bit translucent column drawer: blends like the first variant but with the lit texel and destination indices
    ///   swapped in the translucency table.
    /// </summary>
    class procedure R_DrawFuzzColumn2; static;
    /// <summary>
    ///   8-bit translucent column drawer that also applies the sprite color translation table before blending.
    /// </summary>
    class procedure R_DrawFuzzColumnTL; static;
    /// <summary>
    ///   32-bit translucent column drawer blending the lit texel at a quarter weight over the destination.
    /// </summary>
    class procedure R_DrawFuzzColumn1Hi; static;
    /// <summary>
    ///   32-bit translucent column drawer blending the lit texel at a three-quarter weight over the destination.
    /// </summary>
    class procedure R_DrawFuzzColumn2Hi; static;
    /// <summary>
    ///   32-bit translucent column drawer that applies the color translation table and blends the texel at a
    ///   three-quarter weight.
    /// </summary>
    class procedure R_DrawFuzzColumnHiTL; static;
    /// <summary>
    ///   32-bit translucent column drawer with light level and texture factor support, texel at quarter weight (ONE
    ///   variant of the shared include).
    /// </summary>
    class procedure R_DrawFuzzColumn1Hi32; static;
    /// <summary>
    ///   32-bit translucent column drawer with light level and texture factor support, texel at three-quarter weight
    ///   (non-ONE variant of the shared include).
    /// </summary>
    class procedure R_DrawFuzzColumn2Hi32; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_draw,
  r_main,
  r_column,
  r_precalc;

//==============================================================================
// R_DrawFuzzColumn1
//
// Framebuffer postprocessing.
// Creates a fuzzy image by copying pixels
//  from adjacent ones to left and right.
// Used with an all black colormap, this
//  could create the SHADOW effect,
//  i.e. spectres and invisible players.
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1; // DrawTLColumn
var
  LCount: integer;
  LI: integer;
  LDest: PByteArray;
  LFrac, LFracstep: fixed_t;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  for LI := 0 to LCount do
  begin
    LDest[0] := TRendererDraw.xlatab[(LDest[0] shl 8) +
      TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(LFrac shr FRACBITS) and 127]]];

    LDest := @LDest[TGameDefState.SCREENWIDTH];
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn2
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2; // DrawMVisTLColumn
var
  LCount: integer;
  LI: integer;
  LDest: PByteArray;
  LFrac, LFracstep: fixed_t;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  for LI := 0 to LCount do
  begin
    LDest[0] := TRendererDraw.xlatab[LDest[0] +
      (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(LFrac shr FRACBITS) and 127]] shl 8)];

    LDest := @LDest[TGameDefState.SCREENWIDTH];
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnTL
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumnTL;
var
  LCount: integer;
  LI: integer;
  LDest: PByteArray;
  LFrac, LFracstep: fixed_t;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  for LI := 0 to LCount do
  begin
    LDest[0] := TRendererDraw.xlatab[(LDest[0] shl 8) +
      TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(LFrac shr FRACBITS) and 127]]]];

    LDest := @LDest[TGameDefState.SCREENWIDTH];
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn1Hi
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1Hi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCfrac2: fixed_t;
  LFactor1: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;

begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LCfrac2 := FRACUNIT div 4;
  LFactor1 := FRACUNIT - 1 - LCfrac2;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;

    LR := ((LR2 * LCfrac2) + (LR1 * LFactor1)) shr FRACBITS;
    LG := ((LG2 * LCfrac2) + (LG1 * LFactor1)) shr FRACBITS;
    LB := ((LB2 * LCfrac2) + (LB1 * LFactor1)) and $FF0000;

    LDestl^ := LR + LG shl 8 + LB;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn2Hi
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2Hi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCfrac2: fixed_t;
  LFactor1: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;

begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LCfrac2 := 3 * (FRACUNIT div 4);
  LFactor1 := FRACUNIT - 1 - LCfrac2;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;

    LR := ((LR2 * LCfrac2) + (LR1 * LFactor1)) shr FRACBITS;
    LG := ((LG2 * LCfrac2) + (LG1 * LFactor1)) shr FRACBITS;
    LB := ((LB2 * LCfrac2) + (LB1 * LFactor1)) and $FF0000;

    LDestl^ := LR + LG shl 8 + LB;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnHiTL
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumnHiTL;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCfrac2: fixed_t;
  LFactor1: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;

begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LCfrac2 := 3 * (FRACUNIT div 4);
  LFactor1 := FRACUNIT - 1 - LCfrac2;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;

    LR := ((LR2 * LCfrac2) + (LR1 * LFactor1)) shr FRACBITS;
    LG := ((LG2 * LCfrac2) + (LG1 * LFactor1)) shr FRACBITS;
    LB := ((LB2 * LCfrac2) + (LB1 * LFactor1)) and $FF0000;

    LDestl^ := LR + LG shl 8 + LB;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn1Hi32
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1Hi32;
{$DEFINE ONE}
{$I R_DrawFuzzColumnHi32.inc}

//==============================================================================
//
// R_DrawFuzzColumn2Hi32
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2Hi32;
{$UNDEF ONE}
{$I R_DrawFuzzColumnHi32.inc}

end.
