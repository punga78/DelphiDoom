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
//   3D floors software rendering.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_3dfloors;

interface

uses
  d_delphi,
  m_fixed,
  r_visplanes,
  r_defs;

const
  MAXVISPLANES3D = $10000;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRenderer3dFloors = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      maxvisplane3d: Integer = -1;
    class var
      hasExtraFloors: Boolean;
      viewsubsector: Psubsector_t;
      spritelights2: PBytePArray;
      walllights2: PBytePArray;
      dc_colormap2: PByteArray;
      dc_colormap322: PLongWordArray;
      dc_llindex2: integer;
      dc_lightlevel2: integer;
      visplanes3d: array[0..MAXVISPLANES3D - 1] of visplane3d_t;
      lastvisplane3d: integer;
      curmidvis: Pvisplane3d_t; // JVAL: 3d Floors
      seglooplightlevel1, seglooplightlevel2: integer;
      segloopcolormap1, segloopcolormap2: PByteArray;
  public
    //==============================================================================
    //
    // R_RenderThickSideRange
    //
    //==============================================================================
    /// <summary>
    ///   Draws the masked thick side (the side of a 3D floor control sector) of drawseg ds for columns x1 to x2. Does
    ///   nothing if ds has no midsec; picks the one or two range version, normal or double precision according to the
    ///   ds data. Called during masked rendering.
    /// </summary>
    class procedure R_RenderThickSideRange(const ds: Pdrawseg_t; const x1, x2: integer); static;
    //==============================================================================
    //
    // R_StoreThickSideRange
    //
    //==============================================================================
    /// <summary>
    ///   During wall rendering, stores in ds the 3D floor side to draw later: sets maskedtexture and the column
    ///   array, the control sector midsec, its side and the vertical ranges (with light and fog) that are not hidden.
    ///   Handles control sectors on both sides or on the back only.
    /// </summary>
    class procedure R_StoreThickSideRange(const ds: Pdrawseg_t; const frontsector, backsector: Psector_t); static;
    //==============================================================================
    //
    // R_3dVisplaneFromSubsector
    //
    //==============================================================================
    /// <summary>
    ///   Called from the BSP traversal for each subsector in a sector with a 3D floor. Takes the lightlevel of the
    ///   control sector into floorlightlevel^, builds the clipped visplane of the virtual floor or ceiling and stores
    ///   it in the visplane3d list (curmidvis). Does nothing without control sector.
    /// </summary>
    class procedure R_3dVisplaneFromSubsector(const ssector: Psubsector_t; const floorlightlevel: Psmallint); static;
    //==============================================================================
    //
    // R_DrawFFloors
    //
    //==============================================================================
    /// <summary>
    ///   Draws the stored 3D floor visplanes, from the last to the first, skipping those flagged SRF_DONOTDRAW, after
    ///   starting the depth buffer. Single thread version, called after the walls of the frame.
    /// </summary>
    class procedure R_DrawFFloors; static;
    //==============================================================================
    //
    // R_DrawFFloorsMultiThread
    //
    //==============================================================================
    /// <summary>
    ///   Same as R_DrawFFloors but, after drawing the planes, also flashes the depth buffer spans with the worker
    ///   threads (R_FlashSpansToDepthBufferMT).
    /// </summary>
    class procedure R_DrawFFloorsMultiThread; static;
    //==============================================================================
    //
    // R_ClearVisPlanes3d
    //
    //==============================================================================
    /// <summary>
    ///   Frees the buffers (top, bottom, real top and bottom) of every allocated 3D visplane and resets
    ///   maxvisplane3d, since they depend on the screen width; called when the display mode changes.
    /// </summary>
    class procedure R_ClearVisPlanes3d; static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.X87,
{$ENDIF}
  doomtype,
  doomdef,
  p_setup,
  r_column,
  r_data,
  r_draw,
  r_hires,
  r_main,
  r_plane,
  r_segs,
  r_things,
  r_utils,
  r_clipper,
  r_cliputils,
  r_depthbuffer,
  r_zbuffer,
  tables,
  z_zone;

type
  ffpoint_t = record
    x, y: integer;
  end;
  Pffpoint_t = ^ffpoint_t;
  ffpoint_tArray = array[0..MAXSUBSECTORPOINTS - 1] of ffpoint_t;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRenderer3dFloorsLocal = class sealed
  public
    class var
      ffpoints: ffpoint_tArray;
  public
    class procedure R_DoRenderThickSideRange1_DBL(const ds: Pdrawseg_t; const x1, x2: integer); static;
    class procedure R_DoRenderThickSideRange2_DBL(const ds: Pdrawseg_t; const x1, x2: integer); static;
    class procedure R_DoRenderThickSideRange1(const ds: Pdrawseg_t; const x1, x2: integer); static;
    class procedure R_DoRenderThickSideRange2(const ds: Pdrawseg_t; const x1, x2: integer); static;
    class function R_NewVisPlane3d: Pvisplane3d_t; static;
  end;

//==============================================================================
//
// R_StoreThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloors.R_StoreThickSideRange(const ds: Pdrawseg_t; const frontsector, backsector: Psector_t);
var
  hicut, lowcut: fixed_t; // JVAL: 3d Floors
  backmidsec, frontmidsec: Psector_t; // JVAL: 3d Floors
  ceil1, floor1: integer;
begin
  if (backsector.midsec >= 0) and (frontsector.midsec >= 0) then
  begin
    if frontsector.floorheight > backsector.floorheight then
      lowcut :=  frontsector.floorheight
    else
      lowcut :=  backsector.floorheight;
    if frontsector.ceilingheight < backsector.ceilingheight then
      hicut := frontsector.ceilingheight
    else
      hicut := backsector.ceilingheight;
    backmidsec := @TSetupBaseRoutines.sectors[backsector.midsec];
    frontmidsec := @TSetupBaseRoutines.sectors[frontsector.midsec];
    if (backmidsec.ceilingheight < lowcut) or (backmidsec.floorheight > hicut) then
    else if (frontmidsec.ceilingheight < lowcut) or (frontmidsec.floorheight > hicut) then
    else if (backmidsec.ceilingheight > frontsector.ceilingheight) or (backmidsec.floorheight < frontsector.floorheight) then
    else if (frontmidsec.ceilingheight = backmidsec.ceilingheight) and (frontmidsec.floorheight = backmidsec.floorheight) then
    else
    begin
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      ds.thicksidecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
      ds.midsec := backmidsec;
      ds.midside := @TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[backsector.midline].sidenum[0]];
      ceil1 := TDelphiRoutines.MinI(frontsector.ceilingheight, backmidsec.ceilingheight);
      floor1 := TDelphiRoutines.MaxI(frontsector.floorheight, backmidsec.floorheight);
      // Store clipping info. (In case of multiple midfloors -> overlapping ranges intersection problem)
      if (frontmidsec.ceilingheight <= floor1) or (frontmidsec.floorheight >= ceil1) then
      begin
        ds.midsiderange.count := 1;
        ds.midsiderange.ceilingheight[0] := ceil1;
        ds.midsiderange.floorheight[0] := floor1;
        if ceil1 <= frontmidsec.floorheight then
        begin
          ds.midsiderange.lightlevel[0] := frontmidsec.lightlevel;
          ds.midsiderange.fog[0] := frontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end
        else
        begin
          ds.midsiderange.lightlevel[0] := frontsector.lightlevel;
          ds.midsiderange.fog[0] := frontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
      end
      else if (frontmidsec.ceilingheight > floor1) and (frontmidsec.floorheight < ceil1) then
      begin
        ds.midsiderange.count := 0;
        if frontmidsec.ceilingheight < ceil1 then
        begin
          inc(ds.midsiderange.count);
          ds.midsiderange.ceilingheight[0] := ceil1;
          ds.midsiderange.floorheight[0] := frontmidsec.ceilingheight;
          ds.midsiderange.lightlevel[0] := frontsector.lightlevel;
          ds.midsiderange.fog[0] := frontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
        if frontmidsec.floorheight > floor1 then
        begin
          ds.midsiderange.ceilingheight[ds.midsiderange.count] := frontmidsec.floorheight;
          ds.midsiderange.floorheight[ds.midsiderange.count] := floor1;
          ds.midsiderange.lightlevel[ds.midsiderange.count] := frontmidsec.lightlevel;
          ds.midsiderange.fog[ds.midsiderange.count] := frontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
          inc(ds.midsiderange.count);
        end;
      end
      else
      begin
        ds.midsiderange.count := 1;
        if frontmidsec.ceilingheight >= ceil1 then
        begin
          ds.midsiderange.ceilingheight[0] := frontmidsec.floorheight;
          ds.midsiderange.floorheight[0] := floor1;
          ds.midsiderange.lightlevel[0] := frontmidsec.lightlevel;
          ds.midsiderange.fog[0] := frontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end
        else
        begin
          ds.midsiderange.ceilingheight[0] := ceil1;
          ds.midsiderange.floorheight[0] := frontmidsec.ceilingheight;
          ds.midsiderange.lightlevel[0] := frontsector.lightlevel;
          ds.midsiderange.fog[0] := frontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
      end;
    end;
  end
  else if backsector.midsec >= 0 then
  begin
    backmidsec := @TSetupBaseRoutines.sectors[backsector.midsec];
    if (backmidsec.ceilingheight <= frontsector.floorheight) or (backmidsec.floorheight >= frontsector.ceilingheight) then
    else
    begin
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      ds.thicksidecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
      ds.midsec := backmidsec;
      ds.midside := @TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[backsector.midline].sidenum[0]];
      ds.midsiderange.count := 1;
      ds.midsiderange.ceilingheight[0] := TDelphiRoutines.MaxI(frontsector.ceilingheight, backmidsec.ceilingheight);
      ds.midsiderange.floorheight[0] := TDelphiRoutines.MinI(frontsector.floorheight, backmidsec.floorheight);
      ds.midsiderange.lightlevel[0] := frontsector.lightlevel;
      ds.midsiderange.fog[0] := frontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
    end;
  end;
end;

//==============================================================================
// R_DoRenderThickSideRange1_DBL
//
// R_RenderThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange1_DBL(const ds: Pdrawseg_t; const x1, x2: integer);
var
  index: integer;
  lightnum: integer;
  texnum: integer;
  i: integer;
  texturecolumn: integer;
  curline: Pseg_t;
  mid: Psector_t;
  midside: Pside_t;
  roverscale_dbl, roverstep_dbl: Double;
  texscale_dbl, texstep_dbl: Double;
  spryscale_dbl: Double;
  sprtopscreen_dbl: Double;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  mid := ds.midsec;
  midside := ds.midside; //@sides[mid.midline.sidenum[0]];
  curline := ds.curline;
  texnum := TRendererData.texturetranslation[midside.midtexture];

  TRendererData.R_GetDCs(texnum, 0); // JVAL Also precache external texture if not loaded

  lightnum := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
    inc(lightnum, curline.fakecontrastlight);

  if lightnum < 0 then
    lightnum := 0
  else if lightnum >= LIGHTLEVELS then
    lightnum := LIGHTLEVELS - 1;

  TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[0]; // JVAL: Mars fog sectors
  if TRendererColumnDrawers.dc_fog then // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[lightnum]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[lightnum];

  TRendererColumnDrawers.dc_llindex := lightnum;

{$IFDEF CPUX86}
  spryscale_dbl := ds.scale_dbl + (x1 - ds.x1) * ds.scalestep_dbl;
{$ELSE}
  spryscale_dbl := TX87Double.MultiplyAdd(ds.scale_dbl, x1 - ds.x1, ds.scalestep_dbl);
{$ENDIF}
  TRendererThings.mfloorclip := ds.sprbottomclip;
  TRendererThings.mceilingclip := ds.sprtopclip;
  TRendererSegs.maskedtexturecol := ds.thicksidecol;

  // find positioning
  TRendererColumnDrawers.dc_texturemid := mid.ceilingheight - TRendererMain.viewz;

  if TRendererMain.fixedcolormap <> nil then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

{$IFDEF CPUX86}
  texscale_dbl := TRendererColumnDrawers.dc_texturemid / FRACUNIT * ds.scale_dbl;
{$ELSE}
  texscale_dbl := TX87Double.Multiply(TRendererColumnDrawers.dc_texturemid / FRACUNIT, ds.scale_dbl);
{$ENDIF}

  // draw the columns
  roverscale_dbl := (mid.ceilingheight - mid.floorheight) / FRACUNIT;
{$IFDEF CPUX86}
  roverstep_dbl := roverscale_dbl * ds.scalestep_dbl;
{$ELSE}
  roverstep_dbl := TX87Double.Multiply(roverscale_dbl, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  roverscale_dbl := roverscale_dbl * ds.scale_dbl + (x1 - ds.x1) * roverstep_dbl;
{$ELSE}
  roverscale_dbl := TX87Double.ProductPlusCount(roverscale_dbl, ds.scale_dbl, x1 - ds.x1,
      roverstep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  texstep_dbl := TRendererColumnDrawers.dc_texturemid / FRACUNIT * ds.scalestep_dbl;
{$ELSE}
  texstep_dbl := TX87Double.Multiply(TRendererColumnDrawers.dc_texturemid / FRACUNIT, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  texscale_dbl := texscale_dbl + (x1 - ds.x1) * texstep_dbl;
{$ELSE}
  texscale_dbl := TX87Double.MultiplyAdd(texscale_dbl, x1 - ds.x1, texstep_dbl);
{$ENDIF}
  // Thick side gets row offset from control line
  TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + midside.rowoffset + midside.midrowoffset;
  for i := x1 to x2 do
  begin
    TRendererColumnDrawers.dc_x := i;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if TRendererMain.fixedcolormap = nil then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if spryscale_dbl > 256 * FRACUNIT then
            index := (TDelphiRoutines._SHR(trunc(spryscale_dbl), HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            index := (TDelphiRoutines._SHR(trunc(spryscale_dbl), HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if index >= HLL_MAXLIGHTSCALE then
            index := HLL_MAXLIGHTSCALE - 1
          else if index < 0 then
            index := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, index];
        end;
        index := TDelphiRoutines._SHR(trunc(spryscale_dbl), LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if index >=  MAXLIGHTSCALE then
          index := MAXLIGHTSCALE - 1
        else if index < 0 then
          index := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[index];
        if TRendererHires.videomode = vm32bit then
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
      end;

{$IFDEF CPUX86}
      sprtopscreen_dbl := TRendererMain.centeryfrac - texscale_dbl;
{$ELSE}
      sprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -texscale_dbl);
{$ENDIF}

      if (spryscale_dbl < 4) and (spryscale_dbl > -4) then
      begin
        if spryscale_dbl > 0 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else
          TRendererColumnDrawers.dc_iscale := - MAXINT div 2
      end
      else
      begin
{$IFDEF CPUX86}
        TRendererColumnDrawers.dc_iscale := trunc($100000000 / spryscale_dbl);
{$ELSE}
        TRendererColumnDrawers.dc_iscale := TX87Double.TruncQuotient($100000000, spryscale_dbl);
{$ENDIF}
        if TRendererColumnDrawers.dc_iscale > MAXINT div 2 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else if TRendererColumnDrawers.dc_iscale < -MAXINT div 2 then
          TRendererColumnDrawers.dc_iscale := -MAXINT div 2
      end;
      if (TRendererColumnDrawers.dc_iscale < 4) and (TRendererColumnDrawers.dc_iscale > -4) then
      begin
        if TRendererColumnDrawers.dc_iscale > 0 then
          TRendererColumnDrawers.dc_iscale := 4
        else
          TRendererColumnDrawers.dc_iscale := -4
      end;

      texturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((sprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(sprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((sprtopscreen_dbl + roverscale_dbl) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(sprtopscreen_dbl, roverscale_dbl, FRACUNIT);
{$ENDIF}
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_mod := 0;
          TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
          TRendererData.R_GetDCs(texnum, texturecolumn);
        end
        else
        begin
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(texnum, texturecolumn);
        end;
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] := MAXSHORT;
    end;
{$IFDEF CPUX86}
    spryscale_dbl := spryscale_dbl + ds.scalestep_dbl;
{$ELSE}
    spryscale_dbl := TX87Double.Add(spryscale_dbl, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    roverscale_dbl := roverscale_dbl + roverstep_dbl;
{$ELSE}
    roverscale_dbl := TX87Double.Add(roverscale_dbl, roverstep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    texscale_dbl := texscale_dbl + texstep_dbl;
{$ELSE}
    texscale_dbl := TX87Double.Add(texscale_dbl, texstep_dbl);
{$ENDIF}
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange2_DBL
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange2_DBL(const ds: Pdrawseg_t; const x1, x2: integer);
var
  index: integer;
  lightnum: array[0..1] of integer;
  texnum: integer;
  i: integer;
  texturecolumn: integer;
  curline: Pseg_t;
  midside: Pside_t;
  roverscale_dbl, roverstep_dbl: array[0..1] of Double;
  texscale_dbl, texstep_dbl: array[0..1] of Double;
  texturemid: array[0..1] of fixed_t;
  spryscale_dbl: Double;
  sprtopscreen_dbl: Double;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  midside := ds.midside; //@sides[mid.midline.sidenum[0]];
  curline := ds.curline;
  texnum := TRendererData.texturetranslation[midside.midtexture];

  TRendererData.R_GetDCs(texnum, 0); // JVAL Also precache external texture if not loaded

  lightnum[0] := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;
  lightnum[1] := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[1]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
  begin
    inc(lightnum[0], curline.fakecontrastlight);
    inc(lightnum[1], curline.fakecontrastlight);
  end;

  if lightnum[0] < 0 then
    lightnum[0] := 0
  else if lightnum[0] >= LIGHTLEVELS then
    lightnum[0] := LIGHTLEVELS - 1;
  if lightnum[1] < 0 then
    lightnum[1] := 0
  else if lightnum[1] >= LIGHTLEVELS then
    lightnum[1] := LIGHTLEVELS - 1;

  if ds.midsiderange.fog[0] then  // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[lightnum[0]]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[lightnum[0]];

  if ds.midsiderange.fog[1] then  // JVAL: Mars fog sectors
    TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[lightnum[1]]
  else
    TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[lightnum[1]];

  TRendererColumnDrawers.dc_llindex := lightnum[0];
  TRenderer3dFloors.dc_llindex2 := lightnum[1];

{$IFDEF CPUX86}
  spryscale_dbl := ds.scale_dbl + (x1 - ds.x1) * ds.scalestep_dbl;
{$ELSE}
  spryscale_dbl := TX87Double.MultiplyAdd(ds.scale_dbl, x1 - ds.x1, ds.scalestep_dbl);
{$ENDIF}
  TRendererThings.mfloorclip := ds.sprbottomclip;
  TRendererThings.mceilingclip := ds.sprtopclip;
  TRendererSegs.maskedtexturecol := ds.thicksidecol;

  // find positioning
  texturemid[0] := ds.midsiderange.ceilingheight[0] - TRendererMain.viewz;
  texturemid[1] := ds.midsiderange.ceilingheight[1] - TRendererMain.viewz;

  if TRendererMain.fixedcolormap <> nil then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

{$IFDEF CPUX86}
  texscale_dbl[0] := texturemid[0] / FRACUNIT * ds.scale_dbl;
{$ELSE}
  texscale_dbl[0] := TX87Double.Multiply(texturemid[0] / FRACUNIT, ds.scale_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  texscale_dbl[1] := texturemid[1] / FRACUNIT * ds.scale_dbl;
{$ELSE}
  texscale_dbl[1] := TX87Double.Multiply(texturemid[1] / FRACUNIT, ds.scale_dbl);
{$ENDIF}

  // draw the columns
  roverscale_dbl[0] := (ds.midsiderange.ceilingheight[0] - ds.midsiderange.floorheight[0]) / FRACUNIT;
  roverscale_dbl[1] := (ds.midsiderange.ceilingheight[1] - ds.midsiderange.floorheight[1]) / FRACUNIT;
{$IFDEF CPUX86}
  roverstep_dbl[0] := roverscale_dbl[0] * ds.scalestep_dbl;
{$ELSE}
  roverstep_dbl[0] := TX87Double.Multiply(roverscale_dbl[0], ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  roverstep_dbl[1] := roverscale_dbl[1] * ds.scalestep_dbl;
{$ELSE}
  roverstep_dbl[1] := TX87Double.Multiply(roverscale_dbl[1], ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  roverscale_dbl[0] := roverscale_dbl[0] * ds.scale_dbl + (x1 - ds.x1) * roverstep_dbl[0];
{$ELSE}
  roverscale_dbl[0] := TX87Double.ProductPlusCount(roverscale_dbl[0], ds.scale_dbl, x1 - ds.x1,
      roverstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
  roverscale_dbl[1] := roverscale_dbl[1] * ds.scale_dbl + (x1 - ds.x1) * roverstep_dbl[1];
{$ELSE}
  roverscale_dbl[1] := TX87Double.ProductPlusCount(roverscale_dbl[1], ds.scale_dbl, x1 - ds.x1,
      roverstep_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
  texstep_dbl[0] := texturemid[0] / FRACUNIT * ds.scalestep_dbl;
{$ELSE}
  texstep_dbl[0] := TX87Double.Multiply(texturemid[0] / FRACUNIT, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  texstep_dbl[1] := texturemid[1] / FRACUNIT * ds.scalestep_dbl;
{$ELSE}
  texstep_dbl[1] := TX87Double.Multiply(texturemid[1] / FRACUNIT, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  texscale_dbl[0] := texscale_dbl[0] + (x1 - ds.x1) * texstep_dbl[0];
{$ELSE}
  texscale_dbl[0] := TX87Double.MultiplyAdd(texscale_dbl[0], x1 - ds.x1, texstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
  texscale_dbl[1] := texscale_dbl[1] + (x1 - ds.x1) * texstep_dbl[1];
{$ELSE}
  texscale_dbl[1] := TX87Double.MultiplyAdd(texscale_dbl[1], x1 - ds.x1, texstep_dbl[1]);
{$ENDIF}
  // Thick side gets row offset from control line
  texturemid[0] := texturemid[0] + midside.rowoffset + midside.midrowoffset;
  texturemid[1] := texturemid[1] + midside.rowoffset + midside.midrowoffset;
  for i := x1 to x2 do
  begin
    TRendererColumnDrawers.dc_x := i;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if TRendererMain.fixedcolormap = nil then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if spryscale_dbl > 256 * FRACUNIT then
            index := (TDelphiRoutines._SHR(trunc(spryscale_dbl), HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            index := (TDelphiRoutines._SHR(trunc(spryscale_dbl), HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if index >= HLL_MAXLIGHTSCALE then
            index := HLL_MAXLIGHTSCALE - 1
          else if index < 0 then
            index := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, index];
          TRenderer3dFloors.dc_lightlevel2 := TRendererMain.scalelightlevels[TRenderer3dFloors.dc_llindex2, index];
        end;
        index := TDelphiRoutines._SHR(trunc(spryscale_dbl), LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if index >=  MAXLIGHTSCALE then
          index := MAXLIGHTSCALE - 1
        else if index < 0 then
          index := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[index];
        TRenderer3dFloors.dc_colormap2 := TRenderer3dFloors.walllights2[index];
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
          TRenderer3dFloors.dc_colormap322 := TRendererMain.R_GetColormap32(TRenderer3dFloors.dc_colormap2);
        end;
      end;

{$IFDEF CPUX86}
      sprtopscreen_dbl := TRendererMain.centeryfrac - texscale_dbl[0];
{$ELSE}
      sprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -texscale_dbl[0]);
{$ENDIF}

      if (spryscale_dbl < 4) and (spryscale_dbl > -4) then
      begin
        if spryscale_dbl > 0 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else
          TRendererColumnDrawers.dc_iscale := - MAXINT div 2
      end
      else
      begin
{$IFDEF CPUX86}
        TRendererColumnDrawers.dc_iscale := trunc($100000000 / spryscale_dbl);
{$ELSE}
        TRendererColumnDrawers.dc_iscale := TX87Double.TruncQuotient($100000000, spryscale_dbl);
{$ENDIF}
        if TRendererColumnDrawers.dc_iscale > MAXINT div 2 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else if TRendererColumnDrawers.dc_iscale < -MAXINT div 2 then
          TRendererColumnDrawers.dc_iscale := -MAXINT div 2
      end;
      if (TRendererColumnDrawers.dc_iscale < 4) and (TRendererColumnDrawers.dc_iscale > -4) then
      begin
        if TRendererColumnDrawers.dc_iscale > 0 then
          TRendererColumnDrawers.dc_iscale := 4
        else
          TRendererColumnDrawers.dc_iscale := -4
      end;

      texturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((sprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(sprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((sprtopscreen_dbl + roverscale_dbl[0]) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(sprtopscreen_dbl, roverscale_dbl[0], FRACUNIT);
{$ENDIF}
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererHires.videomode = vm32bit then
      begin
        TRendererColumnDrawers.dc_mod := 0;
        TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
        TRendererData.R_GetDCs(texnum, texturecolumn);
      end
      else
      begin
        TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(texnum, texturecolumn);
      end;
      TRendererColumnDrawers.dc_texturemid := texturemid[0];

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[0]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      if TRendererMain.fixedcolormap = nil then
      begin
        TRendererColumnDrawers.dc_lightlevel := TRenderer3dFloors.dc_lightlevel2;
        TRendererColumnDrawers.dc_colormap := TRenderer3dFloors.dc_colormap2;
        TRendererColumnDrawers.dc_colormap32 := TRenderer3dFloors.dc_colormap322;
      end;
{$IFDEF CPUX86}
      sprtopscreen_dbl := TRendererMain.centeryfrac - texscale_dbl[1];
{$ELSE}
      sprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -texscale_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((sprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(sprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((sprtopscreen_dbl + roverscale_dbl[1]) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(sprtopscreen_dbl, roverscale_dbl[1], FRACUNIT);
{$ENDIF}
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_texturemid := texturemid[1];
        TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[1]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] := MAXSHORT;
    end;
{$IFDEF CPUX86}
    spryscale_dbl := spryscale_dbl + ds.scalestep_dbl;
{$ELSE}
    spryscale_dbl := TX87Double.Add(spryscale_dbl, ds.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    roverscale_dbl[0] := roverscale_dbl[0] + roverstep_dbl[0];
{$ELSE}
    roverscale_dbl[0] := TX87Double.Add(roverscale_dbl[0], roverstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
    roverscale_dbl[1] := roverscale_dbl[1] + roverstep_dbl[1];
{$ELSE}
    roverscale_dbl[1] := TX87Double.Add(roverscale_dbl[1], roverstep_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
    texscale_dbl[0] := texscale_dbl[0] + texstep_dbl[0];
{$ELSE}
    texscale_dbl[0] := TX87Double.Add(texscale_dbl[0], texstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
    texscale_dbl[1] := texscale_dbl[1] + texstep_dbl[1];
{$ELSE}
    texscale_dbl[1] := TX87Double.Add(texscale_dbl[1], texstep_dbl[1]);
{$ENDIF}
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange1
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange1(const ds: Pdrawseg_t; const x1, x2: integer);
var
  index: integer;
  lightnum: integer;
  texnum: integer;
  i: integer;
  texturecolumn: integer;
  curline: Pseg_t;
  mid: Psector_t;
  midside: Pside_t;
  roverscale, roverstep: fixed_t;
  texscale, texstep: fixed_t;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  mid := ds.midsec;
  midside := ds.midside; //@sides[mid.midline.sidenum[0]];
  curline := ds.curline;
  texnum := TRendererData.texturetranslation[midside.midtexture];

  TRendererData.R_GetDCs(texnum, 0); // JVAL Also precache external texture if not loaded

  lightnum := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
    inc(lightnum, curline.fakecontrastlight);

  if lightnum < 0 then
    lightnum := 0
  else if lightnum >= LIGHTLEVELS then
    lightnum := LIGHTLEVELS - 1;

  TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[0]; // JVAL: Mars fog sectors
  if TRendererColumnDrawers.dc_fog then // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[lightnum]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[lightnum];

  TRendererColumnDrawers.dc_llindex := lightnum;

  TRendererSegs.rw_scalestep := ds.scalestep;
  TRendererThings.spryscale := ds.scale1 + (x1 - ds.x1) * TRendererSegs.rw_scalestep;
  TRendererThings.mfloorclip := ds.sprbottomclip;
  TRendererThings.mceilingclip := ds.sprtopclip;
  TRendererSegs.maskedtexturecol := ds.thicksidecol;

  // find positioning
  TRendererColumnDrawers.dc_texturemid := mid.ceilingheight - TRendererMain.viewz;

  if TRendererMain.fixedcolormap <> nil then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  texscale := TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, ds.scale1);

  // draw the columns
  roverscale := (mid.ceilingheight - mid.floorheight) div FRACUNIT;
  roverstep := roverscale * ds.scalestep;
  roverscale := roverscale * ds.scale1 + (x1 - ds.x1) * roverstep;
  texstep := TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, ds.scalestep);
  texscale := texscale + (x1 - ds.x1) * texstep;
  // Thick side gets row offset from control line
  TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + midside.rowoffset + midside.midrowoffset;
  for i := x1 to x2 do
  begin
    TRendererColumnDrawers.dc_x := i;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if TRendererMain.fixedcolormap = nil then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if TRendererThings.spryscale > 256 * FRACUNIT then
            index := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            index := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if index >= HLL_MAXLIGHTSCALE then
            index := HLL_MAXLIGHTSCALE - 1
          else if index < 0 then
            index := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, index];
        end;
        index := TDelphiRoutines._SHR(TRendererThings.spryscale, LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if index >=  MAXLIGHTSCALE then
          index := MAXLIGHTSCALE - 1
        else if index < 0 then
          index := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[index];
        if TRendererHires.videomode = vm32bit then
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - texscale;
      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererThings.spryscale);

      texturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + roverscale) div FRACUNIT; // JVAL: use  +FRACUNIT to prevent some glitches
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_mod := 0;
          TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
          TRendererData.R_GetDCs(texnum, texturecolumn);
        end
        else
        begin
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(texnum, texturecolumn);
        end;
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] := MAXSHORT;
    end;
    TRendererThings.spryscale := TRendererThings.spryscale + TRendererSegs.rw_scalestep;
    roverscale := roverscale + roverstep;
    texscale := texscale + texstep;
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange2
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange2(const ds: Pdrawseg_t; const x1, x2: integer);
var
  index: integer;
  lightnum: array[0..1] of integer;
  texnum: integer;
  i: integer;
  texturecolumn: integer;
  curline: Pseg_t;
  mid: Psector_t;
  midside: Pside_t;
  roverscale, roverstep: array[0..1] of fixed_t;
  texscale, texstep: array[0..1] of fixed_t;
  texturemid: array[0..1] of fixed_t;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  mid := ds.midsec;
  midside := ds.midside; //@sides[mid.midline.sidenum[0]];
  curline := ds.curline;
  texnum := TRendererData.texturetranslation[midside.midtexture];

  TRendererData.R_GetDCs(texnum, 0); // JVAL Also precache external texture if not loaded

  lightnum[0] := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;
  lightnum[1] := TDelphiRoutines._SHR(Integer(ds.midsiderange.lightlevel[1]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
  begin
    inc(lightnum[0], curline.fakecontrastlight);
    inc(lightnum[1], curline.fakecontrastlight);
  end;

  if lightnum[0] < 0 then
    lightnum[0] := 0
  else if lightnum[0] >= LIGHTLEVELS then
    lightnum[0] := LIGHTLEVELS - 1;
  if lightnum[1] < 0 then
    lightnum[1] := 0
  else if lightnum[1] >= LIGHTLEVELS then
    lightnum[1] := LIGHTLEVELS - 1;

  if ds.midsiderange.fog[0] then  // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[lightnum[0]]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[lightnum[0]];

  if ds.midsiderange.fog[1] then  // JVAL: Mars fog sectors
    TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[lightnum[1]]
  else
    TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[lightnum[1]];

  TRendererColumnDrawers.dc_llindex := lightnum[0];
  TRenderer3dFloors.dc_llindex2 := lightnum[1];

  TRendererSegs.rw_scalestep := ds.scalestep;
  TRendererThings.spryscale := ds.scale1 + (x1 - ds.x1) * TRendererSegs.rw_scalestep;
  TRendererThings.mfloorclip := ds.sprbottomclip;
  TRendererThings.mceilingclip := ds.sprtopclip;
  TRendererSegs.maskedtexturecol := ds.thicksidecol;

  // find positioning
  texturemid[0] := ds.midsiderange.ceilingheight[0] - TRendererMain.viewz;
  texturemid[1] := ds.midsiderange.ceilingheight[1] - TRendererMain.viewz;

  if TRendererMain.fixedcolormap <> nil then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  texscale[0] := TEngineFixedRoutines.FixedMul(texturemid[0], ds.scale1);
  texscale[1] := TEngineFixedRoutines.FixedMul(texturemid[1], ds.scale1);

  // draw the columns
  roverscale[0] := (ds.midsiderange.ceilingheight[0] - ds.midsiderange.floorheight[0]) div FRACUNIT;
  roverscale[1] := (ds.midsiderange.ceilingheight[1] - ds.midsiderange.floorheight[1]) div FRACUNIT;
  roverstep[0] := roverscale[0] * ds.scalestep;
  roverstep[1] := roverscale[1] * ds.scalestep;
  roverscale[0] := roverscale[0] * ds.scale1 + (x1 - ds.x1) * roverstep[0];
  roverscale[1] := roverscale[1] * ds.scale1 + (x1 - ds.x1) * roverstep[1];
  texstep[0] := TEngineFixedRoutines.FixedMul(texturemid[0], ds.scalestep);
  texstep[1] := TEngineFixedRoutines.FixedMul(texturemid[1], ds.scalestep);
  texscale[0] := texscale[0] + (x1 - ds.x1) * texstep[0];
  texscale[1] := texscale[1] + (x1 - ds.x1) * texstep[1];
  // Thick side gets row offset from control line
  texturemid[0] := texturemid[0] + midside.rowoffset + midside.midrowoffset;
  texturemid[1] := texturemid[1] + midside.rowoffset + midside.midrowoffset;
  for i := x1 to x2 do
  begin
    TRendererColumnDrawers.dc_x := i;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if TRendererMain.fixedcolormap = nil then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if TRendererThings.spryscale > 256 * FRACUNIT then
            index := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            index := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if index >= HLL_MAXLIGHTSCALE then
            index := HLL_MAXLIGHTSCALE - 1
          else if index < 0 then
            index := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, index];
          TRenderer3dFloors.dc_lightlevel2 := TRendererMain.scalelightlevels[TRenderer3dFloors.dc_llindex2, index];
        end;
        index := TDelphiRoutines._SHR(TRendererThings.spryscale, LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if index >=  MAXLIGHTSCALE then
          index := MAXLIGHTSCALE - 1
        else if index < 0 then
          index := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[index];
        TRenderer3dFloors.dc_colormap2 := TRenderer3dFloors.walllights2[index];
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
          TRenderer3dFloors.dc_colormap322 := TRendererMain.R_GetColormap32(TRenderer3dFloors.dc_colormap2);
        end;
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - texscale[0];
      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererThings.spryscale);

      texturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + roverscale[0]) div FRACUNIT;  // JVAL: use  +FRACUNIT to prevent some glitches
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererHires.videomode = vm32bit then
      begin
        TRendererColumnDrawers.dc_mod := 0;
        TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
        TRendererData.R_GetDCs(texnum, texturecolumn);
      end
      else
      begin
        TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(texnum, texturecolumn);
      end;
      TRendererColumnDrawers.dc_texturemid := texturemid[0];

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[0]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - texscale[1];

      if TRendererMain.fixedcolormap = nil then
      begin
        TRendererColumnDrawers.dc_lightlevel := TRenderer3dFloors.dc_lightlevel2;
        TRendererColumnDrawers.dc_colormap := TRenderer3dFloors.dc_colormap2;
        TRendererColumnDrawers.dc_colormap32 := TRenderer3dFloors.dc_colormap322;
      end;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + roverscale[1]) div FRACUNIT;  // JVAL: use  +FRACUNIT to prevent some glitches
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_texturemid := texturemid[1];
        TRendererColumnDrawers.dc_fog := ds.midsiderange.fog[1]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] := MAXSHORT;
    end;
    TRendererThings.spryscale := TRendererThings.spryscale + TRendererSegs.rw_scalestep;
    roverscale[0] := roverscale[0] + roverstep[0];
    roverscale[1] := roverscale[1] + roverstep[1];
    texscale[0] := texscale[0] + texstep[0];
    texscale[1] := texscale[1] + texstep[1];
  end;
end;

//==============================================================================
//
// R_RenderThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloors.R_RenderThickSideRange(const ds: Pdrawseg_t; const x1, x2: integer);
begin
  if ds.midsec = nil then
    exit;

  if ds.midsiderange.count = 1 then
  begin
    if ds.use_double then
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange1_DBL(ds, x1, x2)
    else
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange1(ds, x1, x2)
  end
  else if ds.midsiderange.count = 2 then
  begin
    if ds.use_double then
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange2_DBL(ds, x1, x2)
    else
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange2(ds, x1, x2);
  end;
end;

//==============================================================================
//
// R_ClearVisPlanes3d
//
//==============================================================================
class procedure TRenderer3dFloors.R_ClearVisPlanes3d;
var
  i: integer;
begin
  for i := 0 to maxvisplane3d do
  begin
    TZoneRoutines.Z_Free(visplanes3d[i].vis.top);
    TZoneRoutines.Z_Free(visplanes3d[i].vis.bottom);
    TZoneRoutines.Z_Free(visplanes3d[i].vis);
    TZoneRoutines.Z_Free(visplanes3d[i].realtop);
    TZoneRoutines.Z_Free(visplanes3d[i].realbottom);
  end;
  maxvisplane3d := -1;
end;

//==============================================================================
//
// R_NewVisPlane3d
//
//==============================================================================
class function TRenderer3dFloorsLocal.R_NewVisPlane3d: Pvisplane3d_t;
begin
  if TRenderer3dFloors.lastvisplane3d = MAXVISPLANES3D then // JVAL: Do not overflow and crash
  begin
    result := nil;
    exit;
  end;

  if TRenderer3dFloors.lastvisplane3d > TRenderer3dFloors.maxvisplane3d then
  begin
    TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d].vis :=
      TZoneRoutines.Z_Malloc(SizeOf(visplane_t), PU_LEVEL, nil);
    TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d].vis.top := Pvisindex_tArray(
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH + 2) * SizeOf(visindex_t), PU_LEVEL, nil));
    TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d].vis.bottom := Pvisindex_tArray(
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH + 2) * SizeOf(visindex_t), PU_LEVEL, nil));
    TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d].realtop :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH) * SizeOf(smallint), PU_LEVEL, nil);
    TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d].realbottom :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH) * SizeOf(smallint), PU_LEVEL, nil);

    TRenderer3dFloors.maxvisplane3d := TRenderer3dFloors.lastvisplane3d;
  end;

  result := @TRenderer3dFloors.visplanes3d[TRenderer3dFloors.lastvisplane3d];
  inc(TRenderer3dFloors.lastvisplane3d);
end;

//==============================================================================
//
// R_3dVisplaneFromSubsector
//
//==============================================================================
class procedure TRenderer3dFloors.R_3dVisplaneFromSubsector(const ssector: Psubsector_t; const floorlightlevel: Psmallint);
var
  i, j: integer;
  seg: Pseg_t;
  h: fixed_t;
  p, p1, p2: Pffpoint_t;
  numffpoints: integer;
  plane: Pvisplane3d_t;
  vis: Pvisplane_t;
  mid: Psector_t;
  x1, x2, y: integer;
  ypos: int64;
  yfrac: int64;
  virtualfloor: boolean; // floor or ceiling ?
  dodraw: Boolean;
  top, bottom: integer;
  pic: integer;
  subjI: TPaths;
  clipI: TPaths;
  solutionI: TPaths;
  cnt: integer;
  ret: boolean;
  fovhangle: angle_t;
  x2stop: integer;
begin
  curmidvis := nil;
  if ssector.sector.midsec < 0 then
    exit;

  mid := @TSetupBaseRoutines.sectors[ssector.sector.midsec];

  // JVAL: Control sector transfer light to lower floor
  floorlightlevel^ := mid.lightlevel;

  dodraw := true;
  virtualfloor := true;
  if mid.floorheight > TRendererMain.viewz then
  begin
    h := mid.floorheight;
    pic := mid.floorpic;
    virtualfloor := false;
  end
  else if mid.ceilingheight < TRendererMain.viewz then
  begin
    h := mid.ceilingheight;
    pic := mid.ceilingpic;
  end
  else
  begin
    h := mid.ceilingheight;
    pic := 0;
    dodraw := false;
  end;

  // JVAL: Get Points from segs
  // SPEEDUP -> TO BE MOVED IN P_SETUP, ALONG WITH TClipper contruction ?
  SetLength(subjI, 1);
  SetLength(subjI[0], ssector.numlines);
  seg := @TSetupBaseRoutines.segs[ssector.firstline];
  for j := 0 to ssector.numlines - 1 do
  begin
    subjI[0][j] := TClipperUtils.R_MakeClipperPoint(seg.v1);
    Inc(seg);
  end;

  fovhangle := TRendererMain.fov * ANGLETOFINEUNIT div 2;
  // MOVE THIS TO R_RenderPlayerView ?
  SetLength(clipI, 1);
  SetLength(clipI[0], 4);
{$IFDEF CPUX86}
  clipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle + fovhangle + ANG1) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle + fovhangle + ANG1) * ANGLE_T_TO_RAD) * MINZ));
  clipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle - fovhangle - ANG1) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle - fovhangle - ANG1) * ANGLE_T_TO_RAD) * MINZ));
  clipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MAXZ));
  clipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MAXZ));

{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  clipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + fovhangle + ANG1), MINZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + fovhangle + ANG1), MINZ, false));
  clipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - fovhangle - ANG1), MINZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - fovhangle - ANG1), MINZ, false));
  clipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MAXZ, false));
  clipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MAXZ, false));
{$ENDIF}

  with TClipper.Create do
  try
    AddPaths(subjI, ptSubject, true);
    AddPaths(clipI, ptClip, true);
    ret := Execute(ctIntersection, solutionI, pftNonZero, pftNonZero);
  finally
    Free;
  end;

  SetLength(subjI[0], 0);
  SetLength(subjI, 0);
  SetLength(clipI[0], 0);
  SetLength(clipI, 0);

  if length(solutionI) = 0 then
    exit;

  // JVAL: Rebuild point list
  numffpoints := 0;
  if ret then
  begin
    cnt := Length(solutionI[0]);
    if cnt >= MAXSUBSECTORPOINTS then
      cnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
    for j := 0 to cnt - 1 do
    begin
      TRendererProjections.R_PointToScreenBufferEx(
        solutionI[0][j].x * POINTUNIT + TRendererMain.viewx,
        solutionI[0][j].y * POINTUNIT + TRendererMain.viewy,
        h,
        TRenderer3dFloorsLocal.ffpoints[numffpoints].x,
        TRenderer3dFloorsLocal.ffpoints[numffpoints].y
      );
      Inc(numffpoints);
    end;
    TRenderer3dFloorsLocal.ffpoints[numffpoints] := TRenderer3dFloorsLocal.ffpoints[0];
    Inc(numffpoints);
  end;

  if not ret then
  begin
    SetLength(solutionI[0], 0);
    SetLength(solutionI, 0);
    exit;
  end;

  plane := TRenderer3dFloorsLocal.R_NewVisPlane3d;
  if plane = nil then
  begin
    SetLength(solutionI[0], 0);
    SetLength(solutionI, 0);
    exit; // Ouch!
  end;

  vis := plane.vis;
  TDelphiRoutines.memset(@vis.top[-1], iVISEND, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
  TDelphiRoutines.memset(@vis.bottom[-1], 0, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
  TDelphiRoutines.memsetsi(plane.realtop, 32767, TGameDefState.SCREENWIDTH);
  TDelphiRoutines.memsetsi(plane.realbottom, -32768, TGameDefState.SCREENWIDTH);

  vis.height := h;
  vis.picnum := pic;
  // JVAL: Lower floor gets light from control sector
  if virtualfloor then
  // We are in upper floor, get light level from current sector
    vis.lightlevel := ssector.sector.lightlevel
  else
  // We are in lower floor, get light level from control sector
    vis.lightlevel := mid.lightlevel;
  vis.minx := TGameDefState.SCREENWIDTH;
  vis.maxx := -1;
{$IFDEF DOOM_OR_STRIFE}
  if virtualfloor then
  begin
    vis.xoffs := mid.ceiling_xoffs;
    vis.yoffs := mid.ceiling_yoffs;
  end
  else
  begin
    vis.xoffs := mid.floor_xoffs;
    vis.yoffs := mid.floor_yoffs;
  end;
{$ENDIF}

  // JVAL: 20201229 - Texture angle
  // If virtualfloor we take the angle from the mid ceiling
  // If not virtualfloor we take the angle from the mid floor
  if virtualfloor then
  begin
    vis.angle := mid.ceilingangle;
    vis.anglex := mid.ceilinganglex;
    vis.angley := mid.ceilingangley;
  end
  else
  begin
    vis.angle := mid.floorangle;
    vis.anglex := mid.flooranglex;
    vis.angley := mid.floorangley;
  end;

  vis.renderflags := mid.renderflags or SRF_FFLOOR;
  if virtualfloor then
  begin
    vis.renderflags := vis.renderflags and not (SRF_RIPPLE_FLOOR or SRF_FOG);
    if ssector.sector.renderflags and SRF_FOG <> 0 then
      vis.renderflags := vis.renderflags or SRF_FOG;  // JVAL: Mars fog sectors
  end
  else
    vis.renderflags := vis.renderflags and not SRF_RIPPLE_CEILING;

  if not dodraw then
    vis.renderflags := vis.renderflags or SRF_DONOTDRAW;

  for i := 0 to numffpoints - 2 do
  begin
    p1 := @TRenderer3dFloorsLocal.ffpoints[i];
    p2 := @TRenderer3dFloorsLocal.ffpoints[i + 1];
    if p1.x > p2.x then
    begin
      p := p1;
      p1 := p2;
      p2 := p;
    end;

    x1 := p1.x;
    if x1 < 0 then
      x1 := 0
    else if x1 >= TRendererDraw.viewwidth then
      x1 := TRendererDraw.viewwidth - 1;

    x2 := p2.x;
    if x2 < 0 then
    begin
      x2 := 0;
      x2stop := 0;
    end
    else if x2 >= TRendererDraw.viewwidth then
    begin
      x2 := TRendererDraw.viewwidth - 1;
      x2stop := x2
    end
    else
      x2stop := x2 + 1;

    if x1 < vis.minx then
      vis.minx := x1;
    if x1 > vis.maxx then
      vis.maxx := x1;
    if x2 < vis.minx then
      vis.minx := x2;
    if x2 > vis.maxx then
      vis.maxx := x2;

    if p1.x = p2.x then
      yfrac := 0
    else
      yfrac := TEngineFixedRoutines.FixedDivEx(p1.y - p2.y, p1.x - p2.x);

    ypos := int64(p1.y) * FRACUNIT + yfrac * (x1 - p1.x);
    repeat
      y := TDelphiRoutines.GetInt64InRange(ypos div FRACUNIT, -32000, 32000);
      if y < plane.realtop[x1] then
        plane.realtop[x1] := y;
      if y > plane.realbottom[x1] then
        plane.realbottom[x1] := y;

      if y < 0 then
        y := 0
      else if y >= TRendererDraw.viewheight then
        y := TRendererDraw.viewheight - 1;

      if y < vis.top[x1] then
        vis.top[x1] := y;
      if y > vis.bottom[x1] then
        vis.bottom[x1] := y;

      ypos := ypos + yfrac;
      Inc(x1);
    until x1 >= x2stop;
  end;

  // JVAL: Get clipping info of the other surface (floor/ceiling)
  if virtualfloor then
    h := mid.floorheight
  else
    h := mid.ceilingheight;

  numffpoints := 0;
  if ret then
  begin
    cnt := Length(solutionI[0]);
    if cnt >= MAXSUBSECTORPOINTS then
      cnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
    for j := 0 to cnt - 1 do
    begin
      TRendererProjections.R_PointToScreenBufferEx(
        solutionI[0][j].x * POINTUNIT + TRendererMain.viewx,
        solutionI[0][j].y * POINTUNIT + TRendererMain.viewy,
        h,
        TRenderer3dFloorsLocal.ffpoints[numffpoints].x,
        TRenderer3dFloorsLocal.ffpoints[numffpoints].y
      );
      Inc(numffpoints);
    end;
    TRenderer3dFloorsLocal.ffpoints[numffpoints] := TRenderer3dFloorsLocal.ffpoints[0];
    Inc(numffpoints);
  end;

  for i := 0 to numffpoints - 2 do
  begin
    p1 := @TRenderer3dFloorsLocal.ffpoints[i];
    p2 := @TRenderer3dFloorsLocal.ffpoints[i + 1];
    if p1.x > p2.x then
    begin
      p := p1;
      p1 := p2;
      p2 := p;
    end;

    x1 := p1.x;
    if x1 < 0 then
      x1 := 0
    else if x1 >= TRendererDraw.viewwidth then
      x1 := TRendererDraw.viewwidth - 1;

    x2 := p2.x;
    if x2 < 0 then
    begin
      x2stop := 0;
    end
    else if x2 >= TRendererDraw.viewwidth then
    begin
      x2 := TRendererDraw.viewwidth - 1;
      x2stop := x2
    end
    else
      x2stop := x2 + 1;

    if p1.x = p2.x then
      yfrac := 0
    else
      yfrac := TEngineFixedRoutines.FixedDivEx(p1.y - p2.y, p1.x - p2.x);

    ypos := int64(p1.y) * FRACUNIT + yfrac * (x1 - p1.x);
    repeat
      y := TDelphiRoutines.GetInt64InRange(ypos div FRACUNIT, -32000, 32000);
      if y < plane.realtop[x1] then
        plane.realtop[x1] := y;
      if y > plane.realbottom[x1] then
        plane.realbottom[x1] := y;

      ypos := ypos + yfrac;
      Inc(x1);
    until x1 >= x2stop;
  end;

  SetLength(solutionI[0], 0);
  SetLength(solutionI, 0);

  // Adjust plane to floorclip & ceilingclip
  for x1 := vis.minx to vis.maxx do
  begin
    if vis.top[x1] < vis.bottom[x1] then
    begin
      if vis.top[x1] > 0 then
        Dec(vis.top[x1]);
      if vis.bottom[x1] < TRendererDraw.viewheight - 1 then
        Inc(vis.bottom[x1]);
    end;

    top := TRendererPlane.ceilingclip[x1] + 1;
    bottom := TRendererPlane.floorclip[x1] - 1;

    if vis.top[x1] >= bottom then
    begin
      vis.top[x1] := 1;
      vis.bottom[x1] := 0;
    end
    else if vis.bottom[x1] <= top then
    begin
      vis.top[x1] := 1;
      vis.bottom[x1] := 0;
    end
    else
    begin
      if vis.bottom[x1] > bottom then
      begin
        vis.bottom[x1] := bottom;
      end;
      if vis.top[x1] < top then
      begin
        vis.top[x1] := top;
      end;
    end;
    if vis.top[x1] <= TRendererPlane.ceilingclip[x1] + 1 then
      if vis.bottom[x1] > TRendererPlane.ceilingclip[x1] then
        TRendererPlane.ceilingclip[x1] := vis.bottom[x1];
    if vis.bottom[x1] >= TRendererPlane.floorclip[x1] - 1 then
      if vis.top[x1] < TRendererPlane.floorclip[x1] then
        TRendererPlane.floorclip[x1] := vis.top[x1];
  end;

  plane.ssector := ssector; // JVAL: Mars fog sectors
  curmidvis := plane;
end;

//==============================================================================
//
// R_DrawFFloors
//
//==============================================================================
class procedure TRenderer3dFloors.R_DrawFFloors;  // JVAL: 3d Floors
var
  i: integer;
  pl: Pvisplane_t;
begin
  if lastvisplane3d = 0 then
    exit;

  TRendererDepthBuffer.R_StartDepthBuffer;
  for i := lastvisplane3d - 1 downto 0 do
  begin
    pl := visplanes3d[i].vis;
    if pl.renderflags and SRF_DONOTDRAW = 0 then
      TRendererPlane.R_DoDrawPlane(pl);
  end;
end;

//==============================================================================
//
// R_DrawFFloorsMultiThread
//
//==============================================================================
class procedure TRenderer3dFloors.R_DrawFFloorsMultiThread;  // JVAL: 3d Floors
var
  i: integer;
  pl: Pvisplane_t;
begin
  if lastvisplane3d = 0 then
    exit;

  TRendererDepthBuffer.R_StartDepthBuffer;
  for i := lastvisplane3d - 1 downto 0 do
  begin
    pl := visplanes3d[i].vis;
    if pl.renderflags and SRF_DONOTDRAW = 0 then
      TRendererPlane.R_DoDrawPlane(pl);
  end;
  TRendererDepthBuffer.R_FlashSpansToDepthBufferMT;
end;

end.
