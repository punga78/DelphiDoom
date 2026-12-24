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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_draw_additive;

{$I Doom32.inc}

interface

//==============================================================================
// R_DrawColumnAddLowest
//
// Alpha column drawers (transparency effects)
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddLow
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi_SmallStep
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererAdditiveDrawers = class sealed
  public
    /// <summary>
    ///   Draws an additive (translucent glow) column in the 8 bit screen at lowest detail: skips odd dc_x, steps the
    ///   texture three rows at a time, adds the colormapped source to the screen with curadd8table and writes each
    ///   result as two pixels wide and three rows high.
    /// </summary>
    class procedure R_DrawColumnAddLowest; static;
    /// <summary>
    ///   Draws an additive column in the 8 bit screen at low detail: steps the texture three rows at a time, adds the
    ///   lit source color to the screen pixel with curadd8table and writes the result to three consecutive rows.
    /// </summary>
    class procedure R_DrawColumnAddLow; static;
    /// <summary>
    ///   Draws an additive column in the 8 bit screen at full vertical detail, from dc_yl to dc_yh at dc_x: each
    ///   screen pixel becomes curadd8table of itself and the lit source color (dc_colormap, dc_source).
    /// </summary>
    class procedure R_DrawColumnAddMedium; static;
    /// <summary>
    ///   Draws an additive column in the 32 bit screen, from dc_yl to dc_yh at dc_x: the source color lit by
    ///   dc_colormap32 is added to the screen pixel, with the strength given by dc_alpha, clamping each channel.
    /// </summary>
    class procedure R_DrawColumnAddHi; static;
    /// <summary>
    ///   Variant of R_DrawColumnAddHi for columns whose texture step is small, where one source texel covers several
    ///   screen rows: it reads the source texels in sequence and lights each one once, then adds it to the 32 bit
    ///   screen with dc_alpha.
    /// </summary>
    class procedure R_DrawColumnAddHi_SmallStep; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_column,
  r_draw,
  r_precalc,
  r_trans8,
  r_main;

//==============================================================================
//
// R_DrawColumnAddLowest
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddLowest;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(TRendererColumnDrawers.dc_x) then
    exit;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddLow
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddLow;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMedium
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddMedium;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac < LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.curadd8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddHi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LAddfactor: fixed_t;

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

  LAddfactor := TRendererColumnDrawers.dc_alpha;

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
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LR := LR2 + LR1;
    if LR > 255 then
      LR := 255;
    LG := LG2 + LG1;
    if LG > 255 then
      LG := 255;
    LB := LB2 + LB1;
    if LB > 255 then
      LB := 255;

    LDestl^ := LR + LG shl 8 + LB shl 16;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererAdditiveDrawersData = class sealed
  public
    class var
      addbuf32: array[0..255] of Cardinal;
  end;

//==============================================================================
//
// R_DrawColumnAddHi_SmallStep
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddHi_SmallStep;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LAddfactor: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;
  LPb: PByte;
  LPl, LPl2: PLongWord;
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

  LAddfactor := TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;

  if (LFrac >= 0) and (LFraclimit < 256 * FRACUNIT) then
  begin
    LPl := @TRendererAdditiveDrawersData.addbuf32[Cardinal(LFrac) shr FRACBITS];
    LPl2 := @TRendererAdditiveDrawersData.addbuf32[Cardinal(LFraclimit) shr FRACBITS + 1];
    LPb := @TRendererColumnDrawers.dc_source[Cardinal(LFrac) shr FRACBITS];
    if LAddfactor < FRACUNIT then
    begin
      while LPl <> LPl2 do
      begin
        LPl^ := TRendererColumnDrawers.dc_colormap32[LPb^];
        PByteArray(LPl)[0] := (PByteArray(LPl)[0] * LAddfactor) shr FRACBITS;
        PByteArray(LPl)[1] := (PByteArray(LPl)[1] * LAddfactor) shr FRACBITS;
        PByteArray(LPl)[2] := (PByteArray(LPl)[2] * LAddfactor) shr FRACBITS;
        Inc(LPl);
        Inc(LPb);
      end;
    end
    else
    begin
      while LPl <> LPl2 do
      begin
        LPl^ := TRendererColumnDrawers.dc_colormap32[LPb^];
        Inc(LPl);
        Inc(LPb);
      end;
    end;
    while LFrac < LFraclimit do
    begin
      LPl := @TRendererAdditiveDrawersData.addbuf32[Cardinal(LFrac) shr FRACBITS];
      PByteArray(LDestl)[0] := TRendererPrecalc.add32_c[PByteArray(LPl)[0] + PByteArray(LDestl)[0]];
      PByteArray(LDestl)[1] := TRendererPrecalc.add32_c[PByteArray(LPl)[1] + PByteArray(LDestl)[1]];
      PByteArray(LDestl)[2] := TRendererPrecalc.add32_c[PByteArray(LPl)[2] + PByteArray(LDestl)[2]];

      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);
    end;
  end
  else while LFrac < LFraclimit do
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
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LR := LR2 + LR1;
    if LR > 255 then
      LR := 255;
    LG := LG2 + LG1;
    if LG > 255 then
      LG := 255;
    LB := LB2 + LB1;
    if LB > 255 then
      LB := 255;

    LDestl^ := LR + LG shl 8 + LB shl 16;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

end.
