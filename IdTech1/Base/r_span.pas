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

unit r_span;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_flatinfo,
  tables; // JVAL: 20200221 - Texture angle

//==============================================================================
// R_DrawSpanLow
//
// Span blitting for rows, floor/ceiling.
// No Sepctre effect needed.
//
//==============================================================================

//==============================================================================
//
// R_DrawSpanMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawSpanMedium_Ripple
//
//==============================================================================

type
  /// <summary>
  ///   The registers of the spans that the bodies shared with the threaded drawers read without the class name
  ///   (issue #277: the former unit variables, in their order and at their addresses). Not sealed: the classes of
  ///   the span drawers derive from it; in the threaded drawers the same names are locals
  /// </summary>
  TRendererSpanRegisters = class(TRendererFlatInfo)
  public
    class var
      ds_xfrac: fixed_t;
      ds_yfrac: fixed_t;
      ds_xstep: fixed_t;
      ds_ystep: fixed_t;
      // Flat size
      ds_size: integer;
  end;

  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  // stile-ok: S05 the registers stay in this unit, at the address of the former variables, before their drawers
  TRendererSpanDrawers = class sealed(TRendererSpanRegisters)
  public
    class var
      ds_y: integer;
      ds_x1: integer;
      ds_x2: integer;
      ds_colormap: PByteArray;
      ds_angle: angle_t;  // JVAL: 20200221 - Texture angle
      ds_anglex: fixed_t; // JVAL: 20201229 - Texture angle rover
      ds_angley: fixed_t; // JVAL: 20201229 - Texture angle rover
      ds_sine: float;     // JVAL: 20200225 - Texture angle
      ds_cosine: float;   // JVAL: 20200225 - Texture angle
      ds_viewsine: float;     // JVAL: 20200225 - Texture angle
      ds_viewcosine: float;   // JVAL: 20200225 - Texture angle
      ds_tviewx: fixed_t; // JVAL: 20220329 - Texture angle
      ds_tviewy: fixed_t; // JVAL: 20220329 - Texture angle
      // start of a 64*64 tile image
      ds_source: PByteArray;
  public
    /// <summary>
    ///   Draws a horizontal floor or ceiling span in 8 bit low detail (blocky pixels, each texel covers several
    ///   screen pixels), from ds_x1 to ds_x2 on row ds_y, with the flat chosen by ds_size and ds_scale; the ripple
    ///   variant is used when a ripple table is active.
    /// </summary>
    class procedure R_DrawSpanLow; static;
    /// <summary>
    ///   Draws an 8 bit span of a flat from ds_x1 to ds_x2 on row ds_y at normal resolution, stepping through the
    ///   64x64 flat with ds_xfrac, ds_yfrac and the steps and mapping each texel through ds_colormap. Does nothing
    ///   for an empty span.
    /// </summary>
    class procedure R_DrawSpanMedium; static;
    /// <summary>
    ///   Same as R_DrawSpanMedium but with the water ripple effect: the ripple table (TRendererRipple.ds_ripple)
    ///   displaces the texture coordinates per pixel.
    /// </summary>
    class procedure R_DrawSpanMedium_Ripple; static;
  end;

implementation

uses
  r_draw,
  r_ripple;

//==============================================================================
// R_DrawSpanLow
//
// R_DrawSpan
// With DOOM style restrictions on view orientation,
//  the floors and ceilings consist of horizontal slices
//  or spans with constant z depth.
// However, rotation around the world z axis is possible,
//  thus this mapping, while simpler and faster than
//  perspective correct texture mapping, has to traverse
//  the texture at an angle in all but a few cases.
// In consequence, flats are not stored by column (like walls),
//  and the inner loop has to step in texture space u and v.
//
// Draws the actual span (Low resolution).
//
//==============================================================================
class procedure TRendererSpanDrawers.R_DrawSpanLow;
var
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LDest: PByte;
  LBdest: byte;
  LDs_xstep2: fixed_t;
  LDs_ystep2: fixed_t;
  LCount: integer;
  LI: integer;
  LSpot: integer;
  L_shift, L_and1, L_and2: integer;
  LRpl: PIntegerArray;
  LRpl_shift, LRpl_factor: Integer;
begin
  LDest := @((TRendererDraw.ylookup[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  case TRendererSpanRegisters.ds_size of
  FS64x64:
    begin
      if TRendererFlatInfo.ds_scale = ds512x512 then
      begin
        L_shift := 7;
        L_and1 := 261632;
        L_and2 := 511;
        LXfrac := TRendererSpanRegisters.ds_xfrac * 8;
        LYfrac := TRendererSpanRegisters.ds_yfrac * 8;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 24;
        LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 24;
      end
      else if TRendererFlatInfo.ds_scale = ds256x256 then
      begin
        L_shift := 8;
        L_and1 := 65280;
        L_and2 := 255;
        LXfrac := TRendererSpanRegisters.ds_xfrac * 4;
        LYfrac := TRendererSpanRegisters.ds_yfrac * 4;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 12;
        LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 12;
      end
      else if TRendererFlatInfo.ds_scale = ds128x128 then
      begin
        L_shift := 9;
        L_and1 := 16256;
        L_and2 := 127;
        LXfrac := TRendererSpanRegisters.ds_xfrac * 2;
        LYfrac := TRendererSpanRegisters.ds_yfrac * 2;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 6;
        LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 6;
      end
      else
      begin
        L_shift := 10;
        L_and1 := 4032;
        L_and2 := 63;
        LXfrac := TRendererSpanRegisters.ds_xfrac;
        LYfrac := TRendererSpanRegisters.ds_yfrac;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
        LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
      end;
    end;
  FS128x128:
    begin
      L_shift := 9;
      L_and1 := 16256;
      L_and2 := 127;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  FS256x256:
    begin
      L_shift := 8;
      L_and1 := 65280;
      L_and2 := 255;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  FS512x512:
    begin
      L_shift := 7;
      L_and1 := 261632;
      L_and2 := 511;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  FS1024x1024:
    begin
      L_shift := 6;
      L_and1 := 1047552;
      L_and2 := 1023;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  FS2048x2048:
    begin
      L_shift := 5;
      L_and1 := 4192256;
      L_and2 := 2047;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  else
    begin
      L_shift := 4;
      L_and1 := 16773120;
      L_and2 := 4095;
      LXfrac := TRendererSpanRegisters.ds_xfrac;
      LYfrac := TRendererSpanRegisters.ds_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := TRendererSpanRegisters.ds_xstep * 3;
      LDs_ystep2 := TRendererSpanRegisters.ds_ystep * 3;
    end;
  end;

  if Assigned(TRendererRipple.ds_ripple) then
  begin
    LRpl := TRendererRipple.ds_ripple;

    case TRendererSpanRegisters.ds_size of
    FS64x64:
      if TRendererFlatInfo.ds_scale = ds512x512 then
      begin
        LRpl_shift := 19;
        LRpl_factor := 8;
      end
      else if TRendererFlatInfo.ds_scale = ds256x256 then
      begin
        LRpl_shift := 18;
        LRpl_factor := 4;
      end
      else if TRendererFlatInfo.ds_scale = ds128x128 then
      begin
        LRpl_shift := 17;
        LRpl_factor := 2;
      end
      else
      begin
        LRpl_shift := 16;
        LRpl_factor := 1;
      end;
    else
      begin
        LRpl_shift := 16;
        LRpl_factor := 1;
      end;
    end;

    LCount := (ds_x2 - ds_x1) div 3;
    if LCount < 0 then
      exit;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac + LRpl_factor * LRpl[(Cardinal(LXfrac) shr LRpl_shift) and 127]) shr L_shift) and (L_and1) or
              (Cardinal(LXfrac + LRpl_factor * LRpl[(Cardinal(LYfrac) shr LRpl_shift) and 127]) shr FRACBITS) and L_and2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LBdest := ds_colormap[ds_source[LSpot]];
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep2;
      LYfrac := LYfrac + LDs_ystep2;
    end;

    LCount := (ds_x2 - ds_x1) mod 3;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr L_shift) and (L_and1) or (Cardinal(LXfrac) shr FRACBITS) and L_and2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LDest^ := ds_colormap[ds_source[LSpot]];
      inc(LDest);

      LXfrac := LXfrac + TRendererSpanRegisters.ds_xstep;
      LYfrac := LYfrac + TRendererSpanRegisters.ds_ystep;
    end;

  end
  else
  begin
    LCount := (ds_x2 - ds_x1) div 3;
    if LCount < 0 then
      exit;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr L_shift) and (L_and1) or (Cardinal(LXfrac) shr FRACBITS) and L_and2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LBdest := ds_colormap[ds_source[LSpot]];
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep2;
      LYfrac := LYfrac + LDs_ystep2;
    end;

    LCount := (ds_x2 - ds_x1) mod 3;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr L_shift) and (L_and1) or (Cardinal(LXfrac) shr FRACBITS) and L_and2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LDest^ := ds_colormap[ds_source[LSpot]];
      inc(LDest);

      LXfrac := LXfrac + TRendererSpanRegisters.ds_xstep;
      LYfrac := LYfrac + TRendererSpanRegisters.ds_ystep;
    end;
  end;
end;

//==============================================================================
// R_DrawSpanMedium
//
// Draws the actual span (Medium resolution).
//
//==============================================================================
class procedure TRendererSpanDrawers.R_DrawSpanMedium;
var
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LDest: PByte;
  LCount: integer;
  LI: integer;
  LSpot: integer;
begin
  LDest := @((TRendererDraw.ylookup[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  // We do not check for zero spans here?
  LCount := ds_x2 - ds_x1;
  if LCount < 0 then
    exit;

  {$UNDEF RIPPLE}
  {$I R_DrawSpanMedium.inc}
end;

//==============================================================================
//
// R_DrawSpanMedium_Ripple
//
//==============================================================================
class procedure TRendererSpanDrawers.R_DrawSpanMedium_Ripple;
var
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LDest: PByte;
  LCount: integer;
  LI: integer;
  LSpot: integer;
  LRpl: PIntegerArray;
begin
  LDest := @((TRendererDraw.ylookup[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  // We do not check for zero spans here?
  LCount := ds_x2 - ds_x1;
  if LCount < 0 then
    exit;

  LRpl := TRendererRipple.ds_ripple;
  {$DEFINE RIPPLE}
  {$I R_DrawSpanMedium.inc}
end;

end.
