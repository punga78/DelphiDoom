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

unit r_3dfloors;

{$I Doom32.inc}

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
    class procedure R_RenderThickSideRange(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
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
    class procedure R_StoreThickSideRange(const ADs: Pdrawseg_t; const AFrontsector, ABacksector: Psector_t); static;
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
    class procedure R_3dVisplaneFromSubsector(const ASsector: Psubsector_t; const AFloorlightlevel: Psmallint); static;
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
    class procedure R_DoRenderThickSideRange1_DBL(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
    class procedure R_DoRenderThickSideRange2_DBL(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
    class procedure R_DoRenderThickSideRange1(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
    class procedure R_DoRenderThickSideRange2(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
    class function R_NewVisPlane3d: Pvisplane3d_t; static;
  end;

//==============================================================================
//
// R_StoreThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloors.R_StoreThickSideRange(const ADs: Pdrawseg_t; const AFrontsector, ABacksector: Psector_t);
var
  LHicut, LLowcut: fixed_t; // JVAL: 3d Floors
  LBackmidsec, LFrontmidsec: Psector_t; // JVAL: 3d Floors
  LCeil1, LFloor1: integer;
begin
  if (ABacksector.midsec >= 0) and (AFrontsector.midsec >= 0) then
  begin
    if AFrontsector.floorheight > ABacksector.floorheight then
      LLowcut :=  AFrontsector.floorheight
    else
      LLowcut :=  ABacksector.floorheight;
    if AFrontsector.ceilingheight < ABacksector.ceilingheight then
      LHicut := AFrontsector.ceilingheight
    else
      LHicut := ABacksector.ceilingheight;
    LBackmidsec := @TSetupBaseRoutines.sectors[ABacksector.midsec];
    LFrontmidsec := @TSetupBaseRoutines.sectors[AFrontsector.midsec];
    if (LBackmidsec.ceilingheight < LLowcut) or (LBackmidsec.floorheight > LHicut) then
    else if (LFrontmidsec.ceilingheight < LLowcut) or (LFrontmidsec.floorheight > LHicut) then
    else if (LBackmidsec.ceilingheight > AFrontsector.ceilingheight) or (LBackmidsec.floorheight < AFrontsector.floorheight) then
    else if (LFrontmidsec.ceilingheight = LBackmidsec.ceilingheight) and (LFrontmidsec.floorheight = LBackmidsec.floorheight) then
    else
    begin
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      ADs.thicksidecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
      ADs.midsec := LBackmidsec;
      ADs.midside := @TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[ABacksector.midline].sidenum[0]];
      LCeil1 := TDelphiRoutines.MinI(AFrontsector.ceilingheight, LBackmidsec.ceilingheight);
      LFloor1 := TDelphiRoutines.MaxI(AFrontsector.floorheight, LBackmidsec.floorheight);
      // Store clipping info. (In case of multiple midfloors -> overlapping ranges intersection problem)
      if (LFrontmidsec.ceilingheight <= LFloor1) or (LFrontmidsec.floorheight >= LCeil1) then
      begin
        ADs.midsiderange.count := 1;
        ADs.midsiderange.ceilingheight[0] := LCeil1;
        ADs.midsiderange.floorheight[0] := LFloor1;
        if LCeil1 <= LFrontmidsec.floorheight then
        begin
          ADs.midsiderange.lightlevel[0] := LFrontmidsec.lightlevel;
          ADs.midsiderange.fog[0] := LFrontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end
        else
        begin
          ADs.midsiderange.lightlevel[0] := AFrontsector.lightlevel;
          ADs.midsiderange.fog[0] := AFrontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
      end
      else if (LFrontmidsec.ceilingheight > LFloor1) and (LFrontmidsec.floorheight < LCeil1) then
      begin
        ADs.midsiderange.count := 0;
        if LFrontmidsec.ceilingheight < LCeil1 then
        begin
          inc(ADs.midsiderange.count);
          ADs.midsiderange.ceilingheight[0] := LCeil1;
          ADs.midsiderange.floorheight[0] := LFrontmidsec.ceilingheight;
          ADs.midsiderange.lightlevel[0] := AFrontsector.lightlevel;
          ADs.midsiderange.fog[0] := AFrontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
        if LFrontmidsec.floorheight > LFloor1 then
        begin
          ADs.midsiderange.ceilingheight[ADs.midsiderange.count] := LFrontmidsec.floorheight;
          ADs.midsiderange.floorheight[ADs.midsiderange.count] := LFloor1;
          ADs.midsiderange.lightlevel[ADs.midsiderange.count] := LFrontmidsec.lightlevel;
          ADs.midsiderange.fog[ADs.midsiderange.count] := LFrontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
          inc(ADs.midsiderange.count);
        end;
      end
      else
      begin
        ADs.midsiderange.count := 1;
        if LFrontmidsec.ceilingheight >= LCeil1 then
        begin
          ADs.midsiderange.ceilingheight[0] := LFrontmidsec.floorheight;
          ADs.midsiderange.floorheight[0] := LFloor1;
          ADs.midsiderange.lightlevel[0] := LFrontmidsec.lightlevel;
          ADs.midsiderange.fog[0] := LFrontmidsec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end
        else
        begin
          ADs.midsiderange.ceilingheight[0] := LCeil1;
          ADs.midsiderange.floorheight[0] := LFrontmidsec.ceilingheight;
          ADs.midsiderange.lightlevel[0] := AFrontsector.lightlevel;
          ADs.midsiderange.fog[0] := AFrontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
        end;
      end;
    end;
  end
  else if ABacksector.midsec >= 0 then
  begin
    LBackmidsec := @TSetupBaseRoutines.sectors[ABacksector.midsec];
    if (LBackmidsec.ceilingheight <= AFrontsector.floorheight) or (LBackmidsec.floorheight >= AFrontsector.ceilingheight) then
    else
    begin
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      ADs.thicksidecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
      ADs.midsec := LBackmidsec;
      ADs.midside := @TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[ABacksector.midline].sidenum[0]];
      ADs.midsiderange.count := 1;
      ADs.midsiderange.ceilingheight[0] := TDelphiRoutines.MaxI(AFrontsector.ceilingheight, LBackmidsec.ceilingheight);
      ADs.midsiderange.floorheight[0] := TDelphiRoutines.MinI(AFrontsector.floorheight, LBackmidsec.floorheight);
      ADs.midsiderange.lightlevel[0] := AFrontsector.lightlevel;
      ADs.midsiderange.fog[0] := AFrontsector.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors
    end;
  end;
end;

//==============================================================================
// R_DoRenderThickSideRange1_DBL
//
// R_RenderThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange1_DBL(const ADs: Pdrawseg_t; const AX1, AX2: integer);
var
  LIndex: integer;
  LLightnum: integer;
  LTexnum: integer;
  LI: integer;
  LTexturecolumn: integer;
  LCurline: Pseg_t;
  LMid: Psector_t;
  LMidside: Pside_t;
  LRoverscale_dbl, LRoverstep_dbl: Double;
  LTexscale_dbl, LTexstep_dbl: Double;
  LSpryscale_dbl: Double;
  LSprtopscreen_dbl: Double;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  LMid := ADs.midsec;
  LMidside := ADs.midside; //@sides[mid.midline.sidenum[0]];
  LCurline := ADs.curline;
  LTexnum := TRendererData.texturetranslation[LMidside.midtexture];

  TRendererData.R_GetDCs(LTexnum, 0); // JVAL Also precache external texture if not loaded

  LLightnum := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
    inc(LLightnum, LCurline.fakecontrastlight);

  if LLightnum < 0 then
    LLightnum := 0
  else if LLightnum >= LIGHTLEVELS then
    LLightnum := LIGHTLEVELS - 1;

  TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[0]; // JVAL: Mars fog sectors
  if TRendererColumnDrawers.dc_fog then // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[LLightnum]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum];

  TRendererColumnDrawers.dc_llindex := LLightnum;

{$IFDEF CPUX86}
  LSpryscale_dbl := ADs.scale_dbl + (AX1 - ADs.x1) * ADs.scalestep_dbl;
{$ELSE}
  LSpryscale_dbl := TX87Double.MultiplyAdd(ADs.scale_dbl, AX1 - ADs.x1, ADs.scalestep_dbl);
{$ENDIF}
  TRendererThings.mfloorclip := ADs.sprbottomclip;
  TRendererThings.mceilingclip := ADs.sprtopclip;
  TRendererSegs.maskedtexturecol := ADs.thicksidecol;

  // find positioning
  TRendererColumnDrawers.dc_texturemid := LMid.ceilingheight - TRendererMain.viewz;

  if Assigned(TRendererMain.fixedcolormap) then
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
  LTexscale_dbl := TRendererColumnDrawers.dc_texturemid / FRACUNIT * ADs.scale_dbl;
{$ELSE}
  LTexscale_dbl := TX87Double.Multiply(TRendererColumnDrawers.dc_texturemid / FRACUNIT, ADs.scale_dbl);
{$ENDIF}

  // draw the columns
  LRoverscale_dbl := (LMid.ceilingheight - LMid.floorheight) / FRACUNIT;
{$IFDEF CPUX86}
  LRoverstep_dbl := LRoverscale_dbl * ADs.scalestep_dbl;
{$ELSE}
  LRoverstep_dbl := TX87Double.Multiply(LRoverscale_dbl, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LRoverscale_dbl := LRoverscale_dbl * ADs.scale_dbl + (AX1 - ADs.x1) * LRoverstep_dbl;
{$ELSE}
  LRoverscale_dbl := TX87Double.ProductPlusCount(LRoverscale_dbl, ADs.scale_dbl, AX1 - ADs.x1,
      LRoverstep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LTexstep_dbl := TRendererColumnDrawers.dc_texturemid / FRACUNIT * ADs.scalestep_dbl;
{$ELSE}
  LTexstep_dbl := TX87Double.Multiply(TRendererColumnDrawers.dc_texturemid / FRACUNIT, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LTexscale_dbl := LTexscale_dbl + (AX1 - ADs.x1) * LTexstep_dbl;
{$ELSE}
  LTexscale_dbl := TX87Double.MultiplyAdd(LTexscale_dbl, AX1 - ADs.x1, LTexstep_dbl);
{$ENDIF}
  // Thick side gets row offset from control line
  TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + LMidside.rowoffset + LMidside.midrowoffset;
  for LI := AX1 to AX2 do
  begin
    TRendererColumnDrawers.dc_x := LI;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if LSpryscale_dbl > 256 * FRACUNIT then
            LIndex := (TDelphiRoutines._SHR(trunc(LSpryscale_dbl), HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            LIndex := (TDelphiRoutines._SHR(trunc(LSpryscale_dbl), HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if LIndex >= HLL_MAXLIGHTSCALE then
            LIndex := HLL_MAXLIGHTSCALE - 1
          else if LIndex < 0 then
            LIndex := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, LIndex];
        end;
        LIndex := TDelphiRoutines._SHR(trunc(LSpryscale_dbl), LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if LIndex >=  MAXLIGHTSCALE then
          LIndex := MAXLIGHTSCALE - 1
        else if LIndex < 0 then
          LIndex := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[LIndex];
        if TRendererHires.videomode = vm32bit then
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
      end;

{$IFDEF CPUX86}
      LSprtopscreen_dbl := TRendererMain.centeryfrac - LTexscale_dbl;
{$ELSE}
      LSprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -LTexscale_dbl);
{$ENDIF}

      if (LSpryscale_dbl < 4) and (LSpryscale_dbl > -4) then
      begin
        if LSpryscale_dbl > 0 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else
          TRendererColumnDrawers.dc_iscale := - MAXINT div 2
      end
      else
      begin
{$IFDEF CPUX86}
        TRendererColumnDrawers.dc_iscale := trunc($100000000 / LSpryscale_dbl);
{$ELSE}
        TRendererColumnDrawers.dc_iscale := TX87Double.TruncQuotient($100000000, LSpryscale_dbl);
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

      LTexturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((LSprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(LSprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((LSprtopscreen_dbl + LRoverscale_dbl) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(LSprtopscreen_dbl, LRoverscale_dbl, FRACUNIT);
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
          TRendererData.R_GetDCs(LTexnum, LTexturecolumn);
        end
        else
        begin
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(LTexnum, LTexturecolumn);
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
    LSpryscale_dbl := LSpryscale_dbl + ADs.scalestep_dbl;
{$ELSE}
    LSpryscale_dbl := TX87Double.Add(LSpryscale_dbl, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    LRoverscale_dbl := LRoverscale_dbl + LRoverstep_dbl;
{$ELSE}
    LRoverscale_dbl := TX87Double.Add(LRoverscale_dbl, LRoverstep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    LTexscale_dbl := LTexscale_dbl + LTexstep_dbl;
{$ELSE}
    LTexscale_dbl := TX87Double.Add(LTexscale_dbl, LTexstep_dbl);
{$ENDIF}
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange2_DBL
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange2_DBL(const ADs: Pdrawseg_t; const AX1, AX2: integer);
var
  LIndex: integer;
  LLightnum: array[0..1] of integer;
  LTexnum: integer;
  LI: integer;
  LTexturecolumn: integer;
  LCurline: Pseg_t;
  LMidside: Pside_t;
  LRoverscale_dbl, LRoverstep_dbl: array[0..1] of Double;
  LTexscale_dbl, LTexstep_dbl: array[0..1] of Double;
  LTexturemid: array[0..1] of fixed_t;
  LSpryscale_dbl: Double;
  LSprtopscreen_dbl: Double;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  LMidside := ADs.midside; //@sides[mid.midline.sidenum[0]];
  LCurline := ADs.curline;
  LTexnum := TRendererData.texturetranslation[LMidside.midtexture];

  TRendererData.R_GetDCs(LTexnum, 0); // JVAL Also precache external texture if not loaded

  LLightnum[0] := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;
  LLightnum[1] := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[1]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
  begin
    inc(LLightnum[0], LCurline.fakecontrastlight);
    inc(LLightnum[1], LCurline.fakecontrastlight);
  end;

  if LLightnum[0] < 0 then
    LLightnum[0] := 0
  else if LLightnum[0] >= LIGHTLEVELS then
    LLightnum[0] := LIGHTLEVELS - 1;
  if LLightnum[1] < 0 then
    LLightnum[1] := 0
  else if LLightnum[1] >= LIGHTLEVELS then
    LLightnum[1] := LIGHTLEVELS - 1;

  if ADs.midsiderange.fog[0] then  // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[LLightnum[0]]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum[0]];

  if ADs.midsiderange.fog[1] then  // JVAL: Mars fog sectors
    TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum[1]]
  else
    TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum[1]];

  TRendererColumnDrawers.dc_llindex := LLightnum[0];
  TRenderer3dFloors.dc_llindex2 := LLightnum[1];

{$IFDEF CPUX86}
  LSpryscale_dbl := ADs.scale_dbl + (AX1 - ADs.x1) * ADs.scalestep_dbl;
{$ELSE}
  LSpryscale_dbl := TX87Double.MultiplyAdd(ADs.scale_dbl, AX1 - ADs.x1, ADs.scalestep_dbl);
{$ENDIF}
  TRendererThings.mfloorclip := ADs.sprbottomclip;
  TRendererThings.mceilingclip := ADs.sprtopclip;
  TRendererSegs.maskedtexturecol := ADs.thicksidecol;

  // find positioning
  LTexturemid[0] := ADs.midsiderange.ceilingheight[0] - TRendererMain.viewz;
  LTexturemid[1] := ADs.midsiderange.ceilingheight[1] - TRendererMain.viewz;

  if Assigned(TRendererMain.fixedcolormap) then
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
  LTexscale_dbl[0] := LTexturemid[0] / FRACUNIT * ADs.scale_dbl;
{$ELSE}
  LTexscale_dbl[0] := TX87Double.Multiply(LTexturemid[0] / FRACUNIT, ADs.scale_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LTexscale_dbl[1] := LTexturemid[1] / FRACUNIT * ADs.scale_dbl;
{$ELSE}
  LTexscale_dbl[1] := TX87Double.Multiply(LTexturemid[1] / FRACUNIT, ADs.scale_dbl);
{$ENDIF}

  // draw the columns
  LRoverscale_dbl[0] := (ADs.midsiderange.ceilingheight[0] - ADs.midsiderange.floorheight[0]) / FRACUNIT;
  LRoverscale_dbl[1] := (ADs.midsiderange.ceilingheight[1] - ADs.midsiderange.floorheight[1]) / FRACUNIT;
{$IFDEF CPUX86}
  LRoverstep_dbl[0] := LRoverscale_dbl[0] * ADs.scalestep_dbl;
{$ELSE}
  LRoverstep_dbl[0] := TX87Double.Multiply(LRoverscale_dbl[0], ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LRoverstep_dbl[1] := LRoverscale_dbl[1] * ADs.scalestep_dbl;
{$ELSE}
  LRoverstep_dbl[1] := TX87Double.Multiply(LRoverscale_dbl[1], ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LRoverscale_dbl[0] := LRoverscale_dbl[0] * ADs.scale_dbl + (AX1 - ADs.x1) * LRoverstep_dbl[0];
{$ELSE}
  LRoverscale_dbl[0] := TX87Double.ProductPlusCount(LRoverscale_dbl[0], ADs.scale_dbl, AX1 - ADs.x1,
      LRoverstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
  LRoverscale_dbl[1] := LRoverscale_dbl[1] * ADs.scale_dbl + (AX1 - ADs.x1) * LRoverstep_dbl[1];
{$ELSE}
  LRoverscale_dbl[1] := TX87Double.ProductPlusCount(LRoverscale_dbl[1], ADs.scale_dbl, AX1 - ADs.x1,
      LRoverstep_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
  LTexstep_dbl[0] := LTexturemid[0] / FRACUNIT * ADs.scalestep_dbl;
{$ELSE}
  LTexstep_dbl[0] := TX87Double.Multiply(LTexturemid[0] / FRACUNIT, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LTexstep_dbl[1] := LTexturemid[1] / FRACUNIT * ADs.scalestep_dbl;
{$ELSE}
  LTexstep_dbl[1] := TX87Double.Multiply(LTexturemid[1] / FRACUNIT, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
  LTexscale_dbl[0] := LTexscale_dbl[0] + (AX1 - ADs.x1) * LTexstep_dbl[0];
{$ELSE}
  LTexscale_dbl[0] := TX87Double.MultiplyAdd(LTexscale_dbl[0], AX1 - ADs.x1, LTexstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
  LTexscale_dbl[1] := LTexscale_dbl[1] + (AX1 - ADs.x1) * LTexstep_dbl[1];
{$ELSE}
  LTexscale_dbl[1] := TX87Double.MultiplyAdd(LTexscale_dbl[1], AX1 - ADs.x1, LTexstep_dbl[1]);
{$ENDIF}
  // Thick side gets row offset from control line
  LTexturemid[0] := LTexturemid[0] + LMidside.rowoffset + LMidside.midrowoffset;
  LTexturemid[1] := LTexturemid[1] + LMidside.rowoffset + LMidside.midrowoffset;
  for LI := AX1 to AX2 do
  begin
    TRendererColumnDrawers.dc_x := LI;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if LSpryscale_dbl > 256 * FRACUNIT then
            LIndex := (TDelphiRoutines._SHR(trunc(LSpryscale_dbl), HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            LIndex := (TDelphiRoutines._SHR(trunc(LSpryscale_dbl), HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if LIndex >= HLL_MAXLIGHTSCALE then
            LIndex := HLL_MAXLIGHTSCALE - 1
          else if LIndex < 0 then
            LIndex := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, LIndex];
          TRenderer3dFloors.dc_lightlevel2 := TRendererMain.scalelightlevels[TRenderer3dFloors.dc_llindex2, LIndex];
        end;
        LIndex := TDelphiRoutines._SHR(trunc(LSpryscale_dbl), LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if LIndex >=  MAXLIGHTSCALE then
          LIndex := MAXLIGHTSCALE - 1
        else if LIndex < 0 then
          LIndex := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[LIndex];
        TRenderer3dFloors.dc_colormap2 := TRenderer3dFloors.walllights2[LIndex];
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
          TRenderer3dFloors.dc_colormap322 := TRendererMain.R_GetColormap32(TRenderer3dFloors.dc_colormap2);
        end;
      end;

{$IFDEF CPUX86}
      LSprtopscreen_dbl := TRendererMain.centeryfrac - LTexscale_dbl[0];
{$ELSE}
      LSprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -LTexscale_dbl[0]);
{$ENDIF}

      if (LSpryscale_dbl < 4) and (LSpryscale_dbl > -4) then
      begin
        if LSpryscale_dbl > 0 then
          TRendererColumnDrawers.dc_iscale := MAXINT div 2
        else
          TRendererColumnDrawers.dc_iscale := - MAXINT div 2
      end
      else
      begin
{$IFDEF CPUX86}
        TRendererColumnDrawers.dc_iscale := trunc($100000000 / LSpryscale_dbl);
{$ELSE}
        TRendererColumnDrawers.dc_iscale := TX87Double.TruncQuotient($100000000, LSpryscale_dbl);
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

      LTexturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((LSprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(LSprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((LSprtopscreen_dbl + LRoverscale_dbl[0]) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(LSprtopscreen_dbl, LRoverscale_dbl[0], FRACUNIT);
{$ENDIF}
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererHires.videomode = vm32bit then
      begin
        TRendererColumnDrawers.dc_mod := 0;
        TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
        TRendererData.R_GetDCs(LTexnum, LTexturecolumn);
      end
      else
      begin
        TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(LTexnum, LTexturecolumn);
      end;
      TRendererColumnDrawers.dc_texturemid := LTexturemid[0];

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[0]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        TRendererColumnDrawers.dc_lightlevel := TRenderer3dFloors.dc_lightlevel2;
        TRendererColumnDrawers.dc_colormap := TRenderer3dFloors.dc_colormap2;
        TRendererColumnDrawers.dc_colormap32 := TRenderer3dFloors.dc_colormap322;
      end;
{$IFDEF CPUX86}
      LSprtopscreen_dbl := TRendererMain.centeryfrac - LTexscale_dbl[1];
{$ELSE}
      LSprtopscreen_dbl := TX87Double.Add(TRendererMain.centeryfrac, -LTexscale_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yl := trunc((LSprtopscreen_dbl + FRACUNIT) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yl := TX87Double.TruncOffsetDivide(LSprtopscreen_dbl, FRACUNIT, 0, FRACUNIT);
{$ENDIF}
{$IFDEF CPUX86}
      TRendererColumnDrawers.dc_yh := trunc((LSprtopscreen_dbl + LRoverscale_dbl[1]) / FRACUNIT);
{$ELSE}
      TRendererColumnDrawers.dc_yh := TX87Double.TruncSumDivide(LSprtopscreen_dbl, LRoverscale_dbl[1], FRACUNIT);
{$ENDIF}
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_texturemid := LTexturemid[1];
        TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[1]; // JVAL: Mars fog sectors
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
    LSpryscale_dbl := LSpryscale_dbl + ADs.scalestep_dbl;
{$ELSE}
    LSpryscale_dbl := TX87Double.Add(LSpryscale_dbl, ADs.scalestep_dbl);
{$ENDIF}
{$IFDEF CPUX86}
    LRoverscale_dbl[0] := LRoverscale_dbl[0] + LRoverstep_dbl[0];
{$ELSE}
    LRoverscale_dbl[0] := TX87Double.Add(LRoverscale_dbl[0], LRoverstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
    LRoverscale_dbl[1] := LRoverscale_dbl[1] + LRoverstep_dbl[1];
{$ELSE}
    LRoverscale_dbl[1] := TX87Double.Add(LRoverscale_dbl[1], LRoverstep_dbl[1]);
{$ENDIF}
{$IFDEF CPUX86}
    LTexscale_dbl[0] := LTexscale_dbl[0] + LTexstep_dbl[0];
{$ELSE}
    LTexscale_dbl[0] := TX87Double.Add(LTexscale_dbl[0], LTexstep_dbl[0]);
{$ENDIF}
{$IFDEF CPUX86}
    LTexscale_dbl[1] := LTexscale_dbl[1] + LTexstep_dbl[1];
{$ELSE}
    LTexscale_dbl[1] := TX87Double.Add(LTexscale_dbl[1], LTexstep_dbl[1]);
{$ENDIF}
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange1
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange1(const ADs: Pdrawseg_t; const AX1, AX2: integer);
var
  LIndex: integer;
  LLightnum: integer;
  LTexnum: integer;
  LI: integer;
  LTexturecolumn: integer;
  LCurline: Pseg_t;
  LMid: Psector_t;
  LMidside: Pside_t;
  LRoverscale, LRoverstep: fixed_t;
  LTexscale, LTexstep: fixed_t;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  LMid := ADs.midsec;
  LMidside := ADs.midside; //@sides[mid.midline.sidenum[0]];
  LCurline := ADs.curline;
  LTexnum := TRendererData.texturetranslation[LMidside.midtexture];

  TRendererData.R_GetDCs(LTexnum, 0); // JVAL Also precache external texture if not loaded

  LLightnum := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
    inc(LLightnum, LCurline.fakecontrastlight);

  if LLightnum < 0 then
    LLightnum := 0
  else if LLightnum >= LIGHTLEVELS then
    LLightnum := LIGHTLEVELS - 1;

  TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[0]; // JVAL: Mars fog sectors
  if TRendererColumnDrawers.dc_fog then // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[LLightnum]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum];

  TRendererColumnDrawers.dc_llindex := LLightnum;

  TRendererSegs.rw_scalestep := ADs.scalestep;
  TRendererThings.spryscale := ADs.scale1 + (AX1 - ADs.x1) * TRendererSegs.rw_scalestep;
  TRendererThings.mfloorclip := ADs.sprbottomclip;
  TRendererThings.mceilingclip := ADs.sprtopclip;
  TRendererSegs.maskedtexturecol := ADs.thicksidecol;

  // find positioning
  TRendererColumnDrawers.dc_texturemid := LMid.ceilingheight - TRendererMain.viewz;

  if Assigned(TRendererMain.fixedcolormap) then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  LTexscale := TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, ADs.scale1);

  // draw the columns
  LRoverscale := (LMid.ceilingheight - LMid.floorheight) div FRACUNIT;
  LRoverstep := LRoverscale * ADs.scalestep;
  LRoverscale := LRoverscale * ADs.scale1 + (AX1 - ADs.x1) * LRoverstep;
  LTexstep := TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, ADs.scalestep);
  LTexscale := LTexscale + (AX1 - ADs.x1) * LTexstep;
  // Thick side gets row offset from control line
  TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + LMidside.rowoffset + LMidside.midrowoffset;
  for LI := AX1 to AX2 do
  begin
    TRendererColumnDrawers.dc_x := LI;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if TRendererThings.spryscale > 256 * FRACUNIT then
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if LIndex >= HLL_MAXLIGHTSCALE then
            LIndex := HLL_MAXLIGHTSCALE - 1
          else if LIndex < 0 then
            LIndex := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, LIndex];
        end;
        LIndex := TDelphiRoutines._SHR(TRendererThings.spryscale, LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if LIndex >=  MAXLIGHTSCALE then
          LIndex := MAXLIGHTSCALE - 1
        else if LIndex < 0 then
          LIndex := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[LIndex];
        if TRendererHires.videomode = vm32bit then
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - LTexscale;
      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererThings.spryscale);

      LTexturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + LRoverscale) div FRACUNIT; // JVAL: use  +FRACUNIT to prevent some glitches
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
          TRendererData.R_GetDCs(LTexnum, LTexturecolumn);
        end
        else
        begin
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(LTexnum, LTexturecolumn);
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
    LRoverscale := LRoverscale + LRoverstep;
    LTexscale := LTexscale + LTexstep;
  end;
end;

//==============================================================================
//
// R_DoRenderThickSideRange2
//
//==============================================================================
class procedure TRenderer3dFloorsLocal.R_DoRenderThickSideRange2(const ADs: Pdrawseg_t; const AX1, AX2: integer);
var
  LIndex: integer;
  LLightnum: array[0..1] of integer;
  LTexnum: integer;
  LI: integer;
  LTexturecolumn: integer;
  LCurline: Pseg_t;
  LMid: Psector_t;
  LMidside: Pside_t;
  LRoverscale, LRoverstep: array[0..1] of fixed_t;
  LTexscale, LTexstep: array[0..1] of fixed_t;
  LTexturemid: array[0..1] of fixed_t;
begin
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally

  LMid := ADs.midsec;
  LMidside := ADs.midside; //@sides[mid.midline.sidenum[0]];
  LCurline := ADs.curline;
  LTexnum := TRendererData.texturetranslation[LMidside.midtexture];

  TRendererData.R_GetDCs(LTexnum, 0); // JVAL Also precache external texture if not loaded

  LLightnum[0] := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[0]), LIGHTSEGSHIFT) + TRendererMain.extralight;
  LLightnum[1] := TDelphiRoutines._SHR(Integer(ADs.midsiderange.lightlevel[1]), LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
  begin
    inc(LLightnum[0], LCurline.fakecontrastlight);
    inc(LLightnum[1], LCurline.fakecontrastlight);
  end;

  if LLightnum[0] < 0 then
    LLightnum[0] := 0
  else if LLightnum[0] >= LIGHTLEVELS then
    LLightnum[0] := LIGHTLEVELS - 1;
  if LLightnum[1] < 0 then
    LLightnum[1] := 0
  else if LLightnum[1] >= LIGHTLEVELS then
    LLightnum[1] := LIGHTLEVELS - 1;

  if ADs.midsiderange.fog[0] then  // JVAL: Mars fog sectors
    TRendererSegs.walllights := @TRendererMain.fog_scalelight[LLightnum[0]]
  else
    TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum[0]];

  if ADs.midsiderange.fog[1] then  // JVAL: Mars fog sectors
    TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum[1]]
  else
    TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum[1]];

  TRendererColumnDrawers.dc_llindex := LLightnum[0];
  TRenderer3dFloors.dc_llindex2 := LLightnum[1];

  TRendererSegs.rw_scalestep := ADs.scalestep;
  TRendererThings.spryscale := ADs.scale1 + (AX1 - ADs.x1) * TRendererSegs.rw_scalestep;
  TRendererThings.mfloorclip := ADs.sprbottomclip;
  TRendererThings.mceilingclip := ADs.sprtopclip;
  TRendererSegs.maskedtexturecol := ADs.thicksidecol;

  // find positioning
  LTexturemid[0] := ADs.midsiderange.ceilingheight[0] - TRendererMain.viewz;
  LTexturemid[1] := ADs.midsiderange.ceilingheight[1] - TRendererMain.viewz;

  if Assigned(TRendererMain.fixedcolormap) then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  LTexscale[0] := TEngineFixedRoutines.FixedMul(LTexturemid[0], ADs.scale1);
  LTexscale[1] := TEngineFixedRoutines.FixedMul(LTexturemid[1], ADs.scale1);

  // draw the columns
  LRoverscale[0] := (ADs.midsiderange.ceilingheight[0] - ADs.midsiderange.floorheight[0]) div FRACUNIT;
  LRoverscale[1] := (ADs.midsiderange.ceilingheight[1] - ADs.midsiderange.floorheight[1]) div FRACUNIT;
  LRoverstep[0] := LRoverscale[0] * ADs.scalestep;
  LRoverstep[1] := LRoverscale[1] * ADs.scalestep;
  LRoverscale[0] := LRoverscale[0] * ADs.scale1 + (AX1 - ADs.x1) * LRoverstep[0];
  LRoverscale[1] := LRoverscale[1] * ADs.scale1 + (AX1 - ADs.x1) * LRoverstep[1];
  LTexstep[0] := TEngineFixedRoutines.FixedMul(LTexturemid[0], ADs.scalestep);
  LTexstep[1] := TEngineFixedRoutines.FixedMul(LTexturemid[1], ADs.scalestep);
  LTexscale[0] := LTexscale[0] + (AX1 - ADs.x1) * LTexstep[0];
  LTexscale[1] := LTexscale[1] + (AX1 - ADs.x1) * LTexstep[1];
  // Thick side gets row offset from control line
  LTexturemid[0] := LTexturemid[0] + LMidside.rowoffset + LMidside.midrowoffset;
  LTexturemid[1] := LTexturemid[1] + LMidside.rowoffset + LMidside.midrowoffset;
  for LI := AX1 to AX2 do
  begin
    TRendererColumnDrawers.dc_x := LI;
    // calculate lighting
    if TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          if TRendererThings.spryscale > 256 * FRACUNIT then
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if LIndex >= HLL_MAXLIGHTSCALE then
            LIndex := HLL_MAXLIGHTSCALE - 1
          else if LIndex < 0 then
            LIndex := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, LIndex];
          TRenderer3dFloors.dc_lightlevel2 := TRendererMain.scalelightlevels[TRenderer3dFloors.dc_llindex2, LIndex];
        end;
        LIndex := TDelphiRoutines._SHR(TRendererThings.spryscale, LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if LIndex >=  MAXLIGHTSCALE then
          LIndex := MAXLIGHTSCALE - 1
        else if LIndex < 0 then
          LIndex := 0;

        TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[LIndex];
        TRenderer3dFloors.dc_colormap2 := TRenderer3dFloors.walllights2[LIndex];
        if TRendererHires.videomode = vm32bit then
        begin
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
          TRenderer3dFloors.dc_colormap322 := TRendererMain.R_GetColormap32(TRenderer3dFloors.dc_colormap2);
        end;
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - LTexscale[0];
      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererThings.spryscale);

      LTexturecolumn := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + LRoverscale[0]) div FRACUNIT;  // JVAL: use  +FRACUNIT to prevent some glitches
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererHires.videomode = vm32bit then
      begin
        TRendererColumnDrawers.dc_mod := 0;
        TRendererColumnDrawers.dc_texturemod := TRendererSegs.maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
        TRendererData.R_GetDCs(LTexnum, LTexturecolumn);
      end
      else
      begin
        TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(LTexnum, LTexturecolumn);
      end;
      TRendererColumnDrawers.dc_texturemid := LTexturemid[0];

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[0]; // JVAL: Mars fog sectors
        if TRendererDepthBuffer.depthbufferactive then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.wallcolfunc)
        else
          TRendererMain.wallcolfunc();

        if TRendererThings.domaskedzbuffer then
          TRendererZBuffer.R_DrawColumnToZBuffer;
      end;

      TRendererThings.sprtopscreen := TRendererMain.centeryfrac - LTexscale[1];

      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        TRendererColumnDrawers.dc_lightlevel := TRenderer3dFloors.dc_lightlevel2;
        TRendererColumnDrawers.dc_colormap := TRenderer3dFloors.dc_colormap2;
        TRendererColumnDrawers.dc_colormap32 := TRenderer3dFloors.dc_colormap322;
      end;
      TRendererColumnDrawers.dc_yl := (TRendererThings.sprtopscreen + FRACUNIT) div FRACUNIT;  // JVAL: use  -FRACUNIT to prevent some glitches
      TRendererColumnDrawers.dc_yh := (TRendererThings.sprtopscreen + LRoverscale[1]) div FRACUNIT;  // JVAL: use  +FRACUNIT to prevent some glitches
      if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;
      if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
        TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
        TRendererColumnDrawers.dc_texturemid := LTexturemid[1];
        TRendererColumnDrawers.dc_fog := ADs.midsiderange.fog[1]; // JVAL: Mars fog sectors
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
    LRoverscale[0] := LRoverscale[0] + LRoverstep[0];
    LRoverscale[1] := LRoverscale[1] + LRoverstep[1];
    LTexscale[0] := LTexscale[0] + LTexstep[0];
    LTexscale[1] := LTexscale[1] + LTexstep[1];
  end;
end;

//==============================================================================
//
// R_RenderThickSideRange
//
//==============================================================================
class procedure TRenderer3dFloors.R_RenderThickSideRange(const ADs: Pdrawseg_t; const AX1, AX2: integer);
begin
  if not Assigned(ADs.midsec) then
    exit;

  if ADs.midsiderange.count = 1 then
  begin
    if ADs.use_double then
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange1_DBL(ADs, AX1, AX2)
    else
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange1(ADs, AX1, AX2)
  end
  else if ADs.midsiderange.count = 2 then
  begin
    if ADs.use_double then
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange2_DBL(ADs, AX1, AX2)
    else
      TRenderer3dFloorsLocal.R_DoRenderThickSideRange2(ADs, AX1, AX2);
  end;
end;

//==============================================================================
//
// R_ClearVisPlanes3d
//
//==============================================================================
class procedure TRenderer3dFloors.R_ClearVisPlanes3d;
var
  LI: integer;
begin
  for LI := 0 to maxvisplane3d do
  begin
    TZoneRoutines.Z_Free(visplanes3d[LI].vis.top);
    TZoneRoutines.Z_Free(visplanes3d[LI].vis.bottom);
    TZoneRoutines.Z_Free(visplanes3d[LI].vis);
    TZoneRoutines.Z_Free(visplanes3d[LI].realtop);
    TZoneRoutines.Z_Free(visplanes3d[LI].realbottom);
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
class procedure TRenderer3dFloors.R_3dVisplaneFromSubsector(const ASsector: Psubsector_t; const AFloorlightlevel: Psmallint);
var
  LI, LJ: integer;
  LSeg: Pseg_t;
  LH: fixed_t;
  LP, LP1, LP2: Pffpoint_t;
  LNumffpoints: integer;
  LPlane: Pvisplane3d_t;
  LVis: Pvisplane_t;
  LMid: Psector_t;
  LX1, LX2, LY: integer;
  LYpos: int64;
  LYfrac: int64;
  LVirtualfloor: boolean; // floor or ceiling ?
  LDodraw: Boolean;
  LTop, LBottom: integer;
  LPic: integer;
  LSubjI: TPaths;
  LClipI: TPaths;
  LSolutionI: TPaths;
  LCnt: integer;
  LRet: boolean;
  LFovhangle: angle_t;
  LX2stop: integer;
begin
  curmidvis := nil;
  if ASsector.sector.midsec < 0 then
    exit;

  LMid := @TSetupBaseRoutines.sectors[ASsector.sector.midsec];

  // JVAL: Control sector transfer light to lower floor
  AFloorlightlevel^ := LMid.lightlevel;

  LDodraw := true;
  LVirtualfloor := true;
  if LMid.floorheight > TRendererMain.viewz then
  begin
    LH := LMid.floorheight;
    LPic := LMid.floorpic;
    LVirtualfloor := false;
  end
  else if LMid.ceilingheight < TRendererMain.viewz then
  begin
    LH := LMid.ceilingheight;
    LPic := LMid.ceilingpic;
  end
  else
  begin
    LH := LMid.ceilingheight;
    LPic := 0;
    LDodraw := false;
  end;

  // JVAL: Get Points from segs
  // SPEEDUP -> TO BE MOVED IN P_SETUP, ALONG WITH TClipper contruction ?
  SetLength(LSubjI, 1);
  SetLength(LSubjI[0], ASsector.numlines);
  LSeg := @TSetupBaseRoutines.segs[ASsector.firstline];
  for LJ := 0 to ASsector.numlines - 1 do
  begin
    LSubjI[0][LJ] := TClipperUtils.R_MakeClipperPoint(LSeg.v1);
    Inc(LSeg);
  end;

  LFovhangle := TRendererMain.fov * ANGLETOFINEUNIT div 2;
  // MOVE THIS TO R_RenderPlayerView ?
  SetLength(LClipI, 1);
  SetLength(LClipI[0], 4);
{$IFDEF CPUX86}
  LClipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle + LFovhangle + ANG1) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle + LFovhangle + ANG1) * ANGLE_T_TO_RAD) * MINZ));
  LClipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle - LFovhangle - ANG1) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle - LFovhangle - ANG1) * ANGLE_T_TO_RAD) * MINZ));
  LClipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MAXZ));
  LClipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + trunc(cos((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + trunc(sin((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MAXZ));

{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  LClipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle + ANG1), MINZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle + ANG1), MINZ, false));
  LClipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle - ANG1), MINZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle - ANG1), MINZ, false));
  LClipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MAXZ, false));
  LClipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.TruncAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MAXZ, false));
{$ENDIF}

  with TClipper.Create do
  try
    AddPaths(LSubjI, ptSubject, true);
    AddPaths(LClipI, ptClip, true);
    LRet := Execute(ctIntersection, LSolutionI, pftNonZero, pftNonZero);
  finally
    Free;
  end;

  SetLength(LSubjI[0], 0);
  SetLength(LSubjI, 0);
  SetLength(LClipI[0], 0);
  SetLength(LClipI, 0);

  if length(LSolutionI) = 0 then
    exit;

  // JVAL: Rebuild point list
  LNumffpoints := 0;
  if LRet then
  begin
    LCnt := Length(LSolutionI[0]);
    if LCnt >= MAXSUBSECTORPOINTS then
      LCnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
    for LJ := 0 to LCnt - 1 do
    begin
      TRendererProjections.R_PointToScreenBufferEx(
        LSolutionI[0][LJ].x * POINTUNIT + TRendererMain.viewx,
        LSolutionI[0][LJ].y * POINTUNIT + TRendererMain.viewy,
        LH,
        TRenderer3dFloorsLocal.ffpoints[LNumffpoints].x,
        TRenderer3dFloorsLocal.ffpoints[LNumffpoints].y
      );
      Inc(LNumffpoints);
    end;
    TRenderer3dFloorsLocal.ffpoints[LNumffpoints] := TRenderer3dFloorsLocal.ffpoints[0];
    Inc(LNumffpoints);
  end;

  if not LRet then
  begin
    SetLength(LSolutionI[0], 0);
    SetLength(LSolutionI, 0);
    exit;
  end;

  LPlane := TRenderer3dFloorsLocal.R_NewVisPlane3d;
  if not Assigned(LPlane) then
  begin
    SetLength(LSolutionI[0], 0);
    SetLength(LSolutionI, 0);
    exit; // Ouch!
  end;

  LVis := LPlane.vis;
  TDelphiRoutines.memset(@LVis.top[-1], iVISEND, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
  TDelphiRoutines.memset(@LVis.bottom[-1], 0, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
  TDelphiRoutines.memsetsi(LPlane.realtop, 32767, TGameDefState.SCREENWIDTH);
  TDelphiRoutines.memsetsi(LPlane.realbottom, -32768, TGameDefState.SCREENWIDTH);

  LVis.height := LH;
  LVis.picnum := LPic;
  // JVAL: Lower floor gets light from control sector
  if LVirtualfloor then
  // We are in upper floor, get light level from current sector
    LVis.lightlevel := ASsector.sector.lightlevel
  else
  // We are in lower floor, get light level from control sector
    LVis.lightlevel := LMid.lightlevel;
  LVis.minx := TGameDefState.SCREENWIDTH;
  LVis.maxx := -1;
{$IFDEF DOOM_OR_STRIFE}
  if LVirtualfloor then
  begin
    LVis.xoffs := LMid.ceiling_xoffs;
    LVis.yoffs := LMid.ceiling_yoffs;
  end
  else
  begin
    LVis.xoffs := LMid.floor_xoffs;
    LVis.yoffs := LMid.floor_yoffs;
  end;
{$ENDIF}

  // JVAL: 20201229 - Texture angle
  // If virtualfloor we take the angle from the mid ceiling
  // If not virtualfloor we take the angle from the mid floor
  if LVirtualfloor then
  begin
    LVis.angle := LMid.ceilingangle;
    LVis.anglex := LMid.ceilinganglex;
    LVis.angley := LMid.ceilingangley;
  end
  else
  begin
    LVis.angle := LMid.floorangle;
    LVis.anglex := LMid.flooranglex;
    LVis.angley := LMid.floorangley;
  end;

  LVis.renderflags := LMid.renderflags or SRF_FFLOOR;
  if LVirtualfloor then
  begin
    LVis.renderflags := LVis.renderflags and not (SRF_RIPPLE_FLOOR or SRF_FOG);
    if ASsector.sector.renderflags and SRF_FOG <> 0 then
      LVis.renderflags := LVis.renderflags or SRF_FOG;  // JVAL: Mars fog sectors
  end
  else
    LVis.renderflags := LVis.renderflags and not SRF_RIPPLE_CEILING;

  if not LDodraw then
    LVis.renderflags := LVis.renderflags or SRF_DONOTDRAW;

  for LI := 0 to LNumffpoints - 2 do
  begin
    LP1 := @TRenderer3dFloorsLocal.ffpoints[LI];
    LP2 := @TRenderer3dFloorsLocal.ffpoints[LI + 1];
    if LP1.x > LP2.x then
    begin
      LP := LP1;
      LP1 := LP2;
      LP2 := LP;
    end;

    LX1 := LP1.x;
    if LX1 < 0 then
      LX1 := 0
    else if LX1 >= TRendererDraw.viewwidth then
      LX1 := TRendererDraw.viewwidth - 1;

    LX2 := LP2.x;
    if LX2 < 0 then
    begin
      LX2 := 0;
      LX2stop := 0;
    end
    else if LX2 >= TRendererDraw.viewwidth then
    begin
      LX2 := TRendererDraw.viewwidth - 1;
      LX2stop := LX2
    end
    else
      LX2stop := LX2 + 1;

    if LX1 < LVis.minx then
      LVis.minx := LX1;
    if LX1 > LVis.maxx then
      LVis.maxx := LX1;
    if LX2 < LVis.minx then
      LVis.minx := LX2;
    if LX2 > LVis.maxx then
      LVis.maxx := LX2;

    if LP1.x = LP2.x then
      LYfrac := 0
    else
      LYfrac := TEngineFixedRoutines.FixedDivEx(LP1.y - LP2.y, LP1.x - LP2.x);

    LYpos := int64(LP1.y) * FRACUNIT + LYfrac * (LX1 - LP1.x);
    repeat
      LY := TDelphiRoutines.GetInt64InRange(LYpos div FRACUNIT, -32000, 32000);
      if LY < LPlane.realtop[LX1] then
        LPlane.realtop[LX1] := LY;
      if LY > LPlane.realbottom[LX1] then
        LPlane.realbottom[LX1] := LY;

      if LY < 0 then
        LY := 0
      else if LY >= TRendererDraw.viewheight then
        LY := TRendererDraw.viewheight - 1;

      if LY < LVis.top[LX1] then
        LVis.top[LX1] := LY;
      if LY > LVis.bottom[LX1] then
        LVis.bottom[LX1] := LY;

      LYpos := LYpos + LYfrac;
      Inc(LX1);
    until LX1 >= LX2stop;
  end;

  // JVAL: Get clipping info of the other surface (floor/ceiling)
  if LVirtualfloor then
    LH := LMid.floorheight
  else
    LH := LMid.ceilingheight;

  LNumffpoints := 0;
  if LRet then
  begin
    LCnt := Length(LSolutionI[0]);
    if LCnt >= MAXSUBSECTORPOINTS then
      LCnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
    for LJ := 0 to LCnt - 1 do
    begin
      TRendererProjections.R_PointToScreenBufferEx(
        LSolutionI[0][LJ].x * POINTUNIT + TRendererMain.viewx,
        LSolutionI[0][LJ].y * POINTUNIT + TRendererMain.viewy,
        LH,
        TRenderer3dFloorsLocal.ffpoints[LNumffpoints].x,
        TRenderer3dFloorsLocal.ffpoints[LNumffpoints].y
      );
      Inc(LNumffpoints);
    end;
    TRenderer3dFloorsLocal.ffpoints[LNumffpoints] := TRenderer3dFloorsLocal.ffpoints[0];
    Inc(LNumffpoints);
  end;

  for LI := 0 to LNumffpoints - 2 do
  begin
    LP1 := @TRenderer3dFloorsLocal.ffpoints[LI];
    LP2 := @TRenderer3dFloorsLocal.ffpoints[LI + 1];
    if LP1.x > LP2.x then
    begin
      LP := LP1;
      LP1 := LP2;
      LP2 := LP;
    end;

    LX1 := LP1.x;
    if LX1 < 0 then
      LX1 := 0
    else if LX1 >= TRendererDraw.viewwidth then
      LX1 := TRendererDraw.viewwidth - 1;

    LX2 := LP2.x;
    if LX2 < 0 then
    begin
      LX2stop := 0;
    end
    else if LX2 >= TRendererDraw.viewwidth then
    begin
      LX2 := TRendererDraw.viewwidth - 1;
      LX2stop := LX2
    end
    else
      LX2stop := LX2 + 1;

    if LP1.x = LP2.x then
      LYfrac := 0
    else
      LYfrac := TEngineFixedRoutines.FixedDivEx(LP1.y - LP2.y, LP1.x - LP2.x);

    LYpos := int64(LP1.y) * FRACUNIT + LYfrac * (LX1 - LP1.x);
    repeat
      LY := TDelphiRoutines.GetInt64InRange(LYpos div FRACUNIT, -32000, 32000);
      if LY < LPlane.realtop[LX1] then
        LPlane.realtop[LX1] := LY;
      if LY > LPlane.realbottom[LX1] then
        LPlane.realbottom[LX1] := LY;

      LYpos := LYpos + LYfrac;
      Inc(LX1);
    until LX1 >= LX2stop;
  end;

  SetLength(LSolutionI[0], 0);
  SetLength(LSolutionI, 0);

  // Adjust plane to floorclip & ceilingclip
  for LX1 := LVis.minx to LVis.maxx do
  begin
    if LVis.top[LX1] < LVis.bottom[LX1] then
    begin
      if LVis.top[LX1] > 0 then
        Dec(LVis.top[LX1]);
      if LVis.bottom[LX1] < TRendererDraw.viewheight - 1 then
        Inc(LVis.bottom[LX1]);
    end;

    LTop := TRendererPlane.ceilingclip[LX1] + 1;
    LBottom := TRendererPlane.floorclip[LX1] - 1;

    if LVis.top[LX1] >= LBottom then
    begin
      LVis.top[LX1] := 1;
      LVis.bottom[LX1] := 0;
    end
    else if LVis.bottom[LX1] <= LTop then
    begin
      LVis.top[LX1] := 1;
      LVis.bottom[LX1] := 0;
    end
    else
    begin
      if LVis.bottom[LX1] > LBottom then
      begin
        LVis.bottom[LX1] := LBottom;
      end;
      if LVis.top[LX1] < LTop then
      begin
        LVis.top[LX1] := LTop;
      end;
    end;
    if LVis.top[LX1] <= TRendererPlane.ceilingclip[LX1] + 1 then
      if LVis.bottom[LX1] > TRendererPlane.ceilingclip[LX1] then
        TRendererPlane.ceilingclip[LX1] := LVis.bottom[LX1];
    if LVis.bottom[LX1] >= TRendererPlane.floorclip[LX1] - 1 then
      if LVis.top[LX1] < TRendererPlane.floorclip[LX1] then
        TRendererPlane.floorclip[LX1] := LVis.top[LX1];
  end;

  LPlane.ssector := ASsector; // JVAL: Mars fog sectors
  curmidvis := LPlane;
end;

//==============================================================================
//
// R_DrawFFloors
//
//==============================================================================
class procedure TRenderer3dFloors.R_DrawFFloors;  // JVAL: 3d Floors
var
  LI: integer;
  LPl: Pvisplane_t;
begin
  if lastvisplane3d = 0 then
    exit;

  TRendererDepthBuffer.R_StartDepthBuffer;
  for LI := lastvisplane3d - 1 downto 0 do
  begin
    LPl := visplanes3d[LI].vis;
    if LPl.renderflags and SRF_DONOTDRAW = 0 then
      TRendererPlane.R_DoDrawPlane(LPl);
  end;
end;

//==============================================================================
//
// R_DrawFFloorsMultiThread
//
//==============================================================================
class procedure TRenderer3dFloors.R_DrawFFloorsMultiThread;  // JVAL: 3d Floors
var
  LI: integer;
  LPl: Pvisplane_t;
begin
  if lastvisplane3d = 0 then
    exit;

  TRendererDepthBuffer.R_StartDepthBuffer;
  for LI := lastvisplane3d - 1 downto 0 do
  begin
    LPl := visplanes3d[LI].vis;
    if LPl.renderflags and SRF_DONOTDRAW = 0 then
      TRendererPlane.R_DoDrawPlane(LPl);
  end;
  TRendererDepthBuffer.R_FlashSpansToDepthBufferMT;
end;

end.
