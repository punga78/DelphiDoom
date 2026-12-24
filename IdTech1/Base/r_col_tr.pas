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

unit r_col_tr;

{$I Doom32.inc}

interface

//==============================================================================
// R_DrawTranslatedColumn
//
// Draw with color translation tables,
//  for player sprite rendering,
//  Green/Red/Blue/Indigo shirts.
//
//==============================================================================

//==============================================================================
//
// R_DrawTranslatedColumnHi
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColTrDrawers = class sealed
  public
    /// <summary>
    ///   8 bit column drawer for sprites with color translation (player shirts and recolored monsters): from dc_yl to
    ///   dc_yh each source pixel goes through dc_translation and dc_colormap and is written to the 8 bit screen, one
    ///   row per step of dc_iscale.
    /// </summary>
    class procedure R_DrawTranslatedColumn; static;
    /// <summary>
    ///   Truecolor version of R_DrawTranslatedColumn: the source pixel goes through dc_translation and the 32 bit
    ///   colormap and is written to the 32 bit screen buffer.
    /// </summary>
    class procedure R_DrawTranslatedColumnHi; static;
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
//
// R_DrawTranslatedColumn
// Used to draw player sprites
//  with the green colorramp mapped to others.
// Could be used with different translation
//  tables, e.g. the lighter colored version
//  of the BaronOfHell, the HellKnight, uses
//  identical sprites, kinda brightened up.
//
//==============================================================================
class procedure TRendererColTrDrawers.R_DrawTranslatedColumn;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LI: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  // FIXME. As above.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks familiar.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Here we do an additional index re-mapping.
  for LI := 0 to LCount do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    LDest^ := TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    inc(LDest, TGameDefState.SCREENWIDTH);

    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawTranslatedColumnHi
//
//==============================================================================
class procedure TRendererColTrDrawers.R_DrawTranslatedColumnHi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LI: integer;
  LSwidth: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  // FIXME. As above.
  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks familiar.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  // Here we do an additional index re-mapping.
  for LI := 0 to LCount do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    LDestl^ := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

    inc(LFrac, LFracstep);
  end;
end;

end.
