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

unit r_col_sk;

{$I Doom32.inc}

interface

//==============================================================================
// R_DrawSkyColumnLow
//
// Sky column drawing functions
// Sky column drawers
//
//==============================================================================

//==============================================================================
//
// R_DrawSkyColumn
//
//==============================================================================

//==============================================================================
//
// R_DrawSkyColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawSkyColumnUltra
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColSkDrawers = class sealed
  public
    /// <summary>
    ///   Draws a sky column in the 8 bit screen at the low quality detail: from dc_yl to dc_yh at column dc_x of the
    ///   screen, it samples dc_source (the sky texture column) once every three rows and writes each sample to three
    ///   rows, then finishes the remaining rows one by one. The texture row is chosen per game (Hexen, Strife and the
    ///   others differ).
    /// </summary>
    class procedure R_DrawSkyColumnLow; static;
    /// <summary>
    ///   Draws a sky column in the 8 bit screen at the standard detail: one texture sample per screen row from dc_yl
    ///   to dc_yh at column dc_x, reading dc_source and starting from the texture position given by dc_texturemid and
    ///   the view center (in Hexen from the sky top). Used in the column drawing phase for the sky.
    /// </summary>
    class procedure R_DrawSkyColumn; static;
    /// <summary>
    ///   Draws a sky column in the 32 bit screen buffer (ylookupl) for the high resolution textures: the texture step
    ///   is scaled by dc_texturefactorbits and rows come from dc_source with the sky height rules of each game. Used
    ///   in the column drawing phase for the sky.
    /// </summary>
    class procedure R_DrawSkyColumnHi; static;
    /// <summary>
    ///   Same as the high resolution sky column drawer, writing to the 32 bit screen buffer, but it averages the
    ///   colors of two neighbouring texture rows (separate red, green and blue) for a smoother sky.
    /// </summary>
    class procedure R_DrawSkyColumnUltra; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_draw,
  r_main,
  r_column;

//==============================================================================
// R_DrawSkyColumnLow
//
// Sky Column
//
//==============================================================================
class procedure TRendererColSkDrawers.R_DrawSkyColumnLow;
var
  LCount: integer;
  LI: integer;
  LBdest: byte;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSpot: integer;
  LSwidth: integer;
begin
  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
{$IFDEF HEXEN}
  LFrac := TRendererColumnDrawers.dc_yl * TRendererColumnDrawers.dc_iscale + TRendererMain.skytopy * FRACUNIT;
{$ELSE}
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
{$ENDIF}
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
  // Invert Sky Texture if below horizont level
{$IF DEFINED(HEXEN)}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 199 then
      LSpot := 399 - LSpot;
{$ELSEIF DEFINED(STRIFE)}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);
{$ENDIF}

    LBdest := TRendererColumnDrawers.dc_source[LSpot];
    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  LFracstep := TRendererColumnDrawers.dc_iscale;
  for LI := 0 to LCount do
  begin
{$IF DEFINED(HEXEN)}
  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 199 then
      LSpot := 399 - LSpot;

{$ELSEIF DEFINED(STRIFE)}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$ELSE}
  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);

{$ENDIF}
    LDest^ := TRendererColumnDrawers.dc_source[LSpot];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;

end;

//==============================================================================
//
// R_DrawSkyColumn
//
//==============================================================================
class procedure TRendererColSkDrawers.R_DrawSkyColumn;
var
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  spot: integer;
  swidth: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
{$IFDEF HEXEN}
  frac := TRendererColumnDrawers.dc_yl * fracstep + TRendererMain.skytopy * FRACUNIT;
{$ELSE}
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
{$ENDIF}
  swidth := TGameDefState.SCREENWIDTH;

  {$I R_DrawSkyColumnMedium.inc}
end;

//==============================================================================
//
// R_DrawSkyColumnHi
//
//==============================================================================
class procedure TRendererColSkDrawers.R_DrawSkyColumnHi;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  spot: integer;
  swidth: integer;
{$IF DEFINED(HERETIC)}
  and_mask: integer;
  factor: integer;
{$ELSEIF DEFINED(HEXEN)}
  sky_max: integer;
  sky_sub: integer;
  shift: integer;
{$ELSE}
  and_mask: integer;
{$ENDIF}
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

{$IF DEFINED(HERETIC)}
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  factor := 1 shl TRendererColumnDrawers.dc_texturefactorbits;
  fracstep := fracstep * factor;
  frac := frac * factor;
  and_mask := 128 * factor - 1;
{$ELSEIF DEFINED(HEXEN)}
  shift := (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  fracstep := TRendererColumnDrawers.dc_iscale * shift;
  frac := TRendererColumnDrawers.dc_yl * fracstep + TRendererMain.skytopy * (FRACUNIT * 61 div 50) * shift;
  sky_max := 256 * shift - 1;
  sky_sub := 512 * shift - 1;
{$ELSE}
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  and_mask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;
{$ENDIF}

  swidth := TGameDefState.SCREENWIDTH32PITCH;
{$IFDEF HEXEN}

{$ENDIF}
  {$I R_DrawSkyColumnHi.inc}
end;

//==============================================================================
//
// R_DrawSkyColumnUltra
//
//==============================================================================
class procedure TRendererColSkDrawers.R_DrawSkyColumnUltra;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  cfrac2: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  spot: integer;
  swidth: integer;
{$IF DEFINED(HERETIC)}
  and_mask: integer;
  factor: integer;
{$ELSEIF DEFINED(HEXEN)}
{$ELSE}
  and_mask: integer;
{$ENDIF}

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;
  factor1: fixed_t;

{$IFDEF HEXEN}
  sky_max: integer;
  sky_sub: integer;
  shift: integer;
{$ENDIF}
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

{$IF DEFINED(HERETIC)}
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep - FRACUNIT div 2;

  factor := 1 shl TRendererColumnDrawers.dc_texturefactorbits;
  fracstep := fracstep * factor;
  frac := frac * factor;
  and_mask := 128 * factor - 1;
{$ELSEIF DEFINED(HEXEN)}
  shift := (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  fracstep := TRendererColumnDrawers.dc_iscale * shift;
  frac := TRendererColumnDrawers.dc_yl * fracstep + TRendererMain.skytopy * (FRACUNIT * 61 div 50) * shift;
  sky_max := 256 * shift - 1;
  sky_sub := 512 * shift - 1;
{$ELSE}
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep - FRACUNIT div 2;

  fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  and_mask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;
{$ENDIF}

  swidth := TGameDefState.SCREENWIDTH32PITCH;

  {$I R_DrawSkyColumnUltra.inc}
end;

end.
