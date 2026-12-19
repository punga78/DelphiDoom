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
// DESCRIPTION:
//  Slopes software rendering.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_slopes;

interface

uses
  r_defs,
  r_visplanes;

const
  MAXVISSLOPES = $10000;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSlopes = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variable first
      preciseslopedrawing: Boolean = false;
      maxvisslope: integer = -1;
    class var
      visslopes: array[0..MAXVISSLOPES - 1] of visslope_t;
      lastvisslope: integer;
      floorslope: Pvisslope_t;
      ceilingslope: Pvisslope_t;
  public
    //==============================================================================
    //
    // R_StoreSlopeRange
    //
    //==============================================================================
    /// <summary>
    ///   Handles a wall segment of a sloped sector between screen columns start and stop (inclusive) during the BSP
    ///   walk. It creates a drawseg for the current line, sets the wall scale, texture and height values for the
    ///   range and marks the line as mapped for the automap; it does nothing if no drawseg is available.
    /// </summary>
    class procedure R_StoreSlopeRange(const start: integer; const stop: integer); static;
    //==============================================================================
    //
    // R_VisSlopesFromSubsector
    //
    //==============================================================================
    /// <summary>
    ///   Sets floorslope and ceilingslope for the subsector ssector: the vis slope of its sector if the sector has a
    ///   sloped floor or ceiling (render flags), otherwise nil. Called by the BSP code when a subsector is drawn.
    /// </summary>
    class procedure R_VisSlopesFromSubsector(const ssector: Psubsector_t); static;
    //==============================================================================
    //
    // R_DoDrawSlope
    //
    //==============================================================================
    /// <summary>
    ///   Draws the sloped visplane pl, in the plane drawing phase. It finds the vis slope (or falls back to the flat
    ///   plane drawer if none), picks the flat, light level and fog table, sets the span registers and draws each
    ///   column range as sloped spans.
    /// </summary>
    class procedure R_DoDrawSlope(const pl: Pvisplane_t); static;
    //==============================================================================
    //
    // R_DrawSlopeMedium
    //
    //==============================================================================
    /// <summary>
    ///   Draws one span of a sloped floor or ceiling in the 8 bit screen, from ds_x1 to ds_x2 on row ds_y, with the
    ///   texture coordinates and steps of the slope. No ripple distortion.
    /// </summary>
    class procedure R_DrawSlopeMedium; static;
    //==============================================================================
    //
    // R_DrawSlopeMedium_Ripple
    //
    //==============================================================================
    /// <summary>
    ///   Same as R_DrawSlopeMedium but distorts the texture lookup with the ripple table ds_ripple, for sloped
    ///   surfaces that ripple (water).
    /// </summary>
    class procedure R_DrawSlopeMedium_Ripple; static;
    //==============================================================================
    //
    // R_ClearVisSlopes
    //
    //==============================================================================
    /// <summary>
    ///   Frees the screen left, screen right and depth arrays of every allocated vis slope and resets maxvisslope.
    ///   Called when the display mode changes because those arrays depend on the screen height.
    /// </summary>
    class procedure R_ClearVisSlopes; static;
  end;

implementation

uses
  d_delphi,
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.LightIndex,
  DelphiDoom.Renderer.SlopesX87,
  DelphiDoom.Renderer.X87,
  doomdata,
  doomdef,
  doomtype,
  m_fixed,
  p_setup,
  p_slopes,
  r_3dfloors,
  r_bsp,
  r_clipper,
  r_cliputils,
  r_column,
  r_data,
  r_draw,
  r_hires,
  r_fake3d,
  r_main,
  r_plane,
  r_ripple,
  r_scale,
  r_segs,
  r_segs2,
  r_sky,
  r_subsectors,
  r_span,
  r_span32,
  r_things,
  r_zbuffer,
  r_flatinfo,
  tables,
  z_zone;

const
  SLOPESRECALCSTEP = 16;

const
  ANGLESLOPESRECALCSTEP = 8;

type
  sspoint_t = record
    screenX, screenY, screenZ: Double; // SCREEN UNITS
    worldX, worldY, worldZ: Double;    // WORLD UNITS
  end;
  Psspoint_t = ^sspoint_t;
  sspoint_tArray = array[0..MAXSUBSECTORPOINTS - 1] of sspoint_t;

const
  SLOPESPLITFACTOR = 2;
  SLOPECOEFF = 256 * FRACUNIT;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSlopesLocal = class sealed
  public
    class var
      visslope: Pvisslope_t;
      sspoints: sspoint_tArray;
  public
    class function R_NewVisSlope: Pvisslope_t; static;
    class function R_FindExistingVisSlope(const sectorID: Integer; const virtualfloor: Boolean): Pvisslope_t; static;
    class function R_FindVisSlope(const sectorID: Integer; const virtualfloor: Boolean): Pvisslope_t; static;
    class procedure R_MapSlopePerPixelLight(const y: integer; const x1, x2: integer); static;
    class procedure R_MapSlope(const y: integer; const x1, x2: integer); static;
    class procedure R_MapSlopeAngle(const y: integer; const x1, x2: integer); static;
    class procedure R_SlopesCalcSSPoint(const wx, wy, wz: fixed_t; var x, y, z: Double); static;
    class function R_VisSlopeFromSubsector(const ssector: Psubsector_t;
      const virtualfloor: boolean): Pvisslope_t; static;
  end;

//==============================================================================
// R_DrawSlopeMedium
//
// Draws the actual span (Medium resolution).
//
//==============================================================================
class procedure TRendererSlopes.R_DrawSlopeMedium;
var
  xfrac: fixed_t;
  yfrac: fixed_t;
  xstep: fixed_t;
  ystep: fixed_t;
  dest: PByte;
  count: integer;
  i: integer;
  spot: integer;
begin
  dest := @((TRendererDraw.ylookup[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  count := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;

  {$UNDEF RIPPLE}
  {$I R_DrawSlopeMedium.inc}
end;

//==============================================================================
//
// R_DrawSlopeMedium_Ripple
//
//==============================================================================
class procedure TRendererSlopes.R_DrawSlopeMedium_Ripple;
var
  xfrac: fixed_t;
  yfrac: fixed_t;
  xstep: fixed_t;
  ystep: fixed_t;
  dest: PByte;
  count: integer;
  i: integer;
  spot: integer;
  rpl: PIntegerArray;
begin
  dest := @((TRendererDraw.ylookup[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  count := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;

  rpl := TRendererRipple.ds_ripple;

  {$DEFINE RIPPLE}
  {$I R_DrawSlopeMedium.inc}
end;

//==============================================================================
//
// R_NewVisSlope
//
//==============================================================================
class function TRendererSlopesLocal.R_NewVisSlope: Pvisslope_t;
begin
  // JVAL: Do not overflow and crash - Unneeded (?) we'll have a visplane overflow before
  if TRendererSlopes.lastvisslope = MAXVISSLOPES then
  begin
    result := nil;
    exit;
  end;

  if TRendererSlopes.lastvisslope > TRendererSlopes.maxvisslope then
  begin
    TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].screenleft :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENHEIGHT) * SizeOf(smallint), PU_LEVEL, nil);
    TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].screenright :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENHEIGHT) * SizeOf(smallint), PU_LEVEL, nil);

    TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].ds_zleft :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENHEIGHT) * SizeOf(integer), PU_LEVEL, nil);
    TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].ds_zright :=
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENHEIGHT) * SizeOf(integer), PU_LEVEL, nil);

{$IFDEF DEBUG}
    TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].id := TRendererSlopes.lastvisslope;
{$ENDIF}

    TRendererSlopes.maxvisslope := TRendererSlopes.lastvisslope;
  end;

  TDelphiRoutines.memsetsi(TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].screenleft, 32767, TGameDefState.SCREENHEIGHT);
  TDelphiRoutines.memsetsi(TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].screenright, -32768, TGameDefState.SCREENHEIGHT);
  TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].miny := TGameDefState.SCREENHEIGHT;
  TRendererSlopes.visslopes[TRendererSlopes.lastvisslope].maxy := -1;

  result := @TRendererSlopes.visslopes[TRendererSlopes.lastvisslope];
  inc(TRendererSlopes.lastvisslope);
end;

//==============================================================================
//
// R_ClearVisSlopes
//
//==============================================================================
class procedure TRendererSlopes.R_ClearVisSlopes;
var
  i: integer;
begin
  for i := 0 to maxvisslope do
  begin
    TZoneRoutines.Z_Free(visslopes[i].screenleft);
    TZoneRoutines.Z_Free(visslopes[i].screenright);
    TZoneRoutines.Z_Free(visslopes[i].ds_zleft);
    TZoneRoutines.Z_Free(visslopes[i].ds_zright);
  end;
  maxvisslope := -1;
end;

//==============================================================================
//
// R_FindExistingVisSlope
//
//==============================================================================
class function TRendererSlopesLocal.R_FindExistingVisSlope(const sectorID: Integer; const virtualfloor: Boolean): Pvisslope_t;
var
  sec: Psector_t;
begin
  sec := @TSetupBaseRoutines.sectors[sectorID];
  if virtualfloor then
  begin
    if (sec.floorvisslope >= 0) and (sec.floorvisslope < TRendererSlopes.lastvisslope) then
      if (TRendererSlopes.visslopes[sec.floorvisslope].sectorID = sectorID) and TRendererSlopes.visslopes[sec.floorvisslope].virtualfloor then
      begin
        Result := @TRendererSlopes.visslopes[sec.floorvisslope];
        Exit;
      end;
  end
  else
  begin
    if (sec.ceilingvisslope >= 0) and (sec.ceilingvisslope < TRendererSlopes.lastvisslope) then
      if (TRendererSlopes.visslopes[sec.ceilingvisslope].sectorID = sectorID) and not TRendererSlopes.visslopes[sec.ceilingvisslope].virtualfloor then
      begin
        Result := @TRendererSlopes.visslopes[sec.ceilingvisslope];
        Exit;
      end;
  end;

  Result := nil;
end;

//==============================================================================
//
// R_FindVisSlope
//
//==============================================================================
class function TRendererSlopesLocal.R_FindVisSlope(const sectorID: Integer; const virtualfloor: Boolean): Pvisslope_t;
begin
  Result := R_FindExistingVisSlope(sectorID, virtualfloor);

  if Result = nil then
  begin
    Result := R_NewVisSlope;
    Result.sectorID := sectorID;
    Result.virtualfloor := virtualfloor;

    // JVAL: 20201225 - Save vislope information in sector structure
    if virtualfloor then
      TSetupBaseRoutines.sectors[sectorID].floorvisslope := TRendererSlopes.lastvisslope - 1
    else
      TSetupBaseRoutines.sectors[sectorID].ceilingvisslope := TRendererSlopes.lastvisslope - 1;
  end;
end;

//==============================================================================
//
//  R_MapSlopePerPixelLight
//  Slow, but accurate light
//  Light calculated in every pixel
//
//==============================================================================
class procedure TRendererSlopesLocal.R_MapSlopePerPixelLight(const y: integer; const x1, x2: integer);
var
  angle: angle_t;
  distance: fixed_t;
  yslopey: fixed_t;
  len: fixed_t;
  index: Cardinal;
  ncolornum: integer;
  x: integer;
  Theta, rTheta: integer;
  yidx: integer;
  screenDX: integer;
  zleft, zright: float;
  inv_zleft, inv_zright: float;
  xleft, xright: fixed_t;
begin
  if y >= TRendererDraw.viewheight then
    exit;

  if x2 - x1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[y] then
      Exit;

  if y < visslope.miny then
    yidx := visslope.miny
  else if y > visslope.maxy then
    yidx := visslope.maxy
  else
    yidx := y;

  zleft := visslope.ds_zleft[yidx];
  zright := visslope.ds_zright[yidx];

  xleft := visslope.screenleft[yidx];
  xright := visslope.screenright[yidx];

  screenDX := xright - xleft + 1;

  zleft := zleft * screenDX;
{$IFDEF CPUX86}
  inv_zleft := 1.0 / zleft;
{$ELSE}
  inv_zleft := TRendererSlopesX87.SingleReciprocal(zleft);
{$ENDIF}
  zright := zright * screenDX;
{$IFDEF CPUX86}
  inv_zright := 1.0 / zright;
{$ELSE}
  inv_zright := TRendererSlopesX87.SingleReciprocal(zright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := y;

  if TRendererMain.fixedcolormap <> nil then
  begin
    TRendererSpanDrawers.ds_colormap := TRendererMain.fixedcolormap;
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
        TRendererSpan32Drawers.ds_lightlevel := -1  // Negative value -> Use colormaps
      else
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
    end;
  end;

  TRendererSpanRegisters.ds_xstep := 0;
  TRendererSpanRegisters.ds_ystep := 0;

  // JVAL: 20200430 - For slope lightmap
  yslopey := TRendererPlane.slyslope[y];

  for x := x1 to x2 do
  begin
    if x = xleft then
{$IFDEF CPUX86}
      distance := Abs(Round(zleft / screenDX))
{$ELSE}
      distance := Abs(TX87Double.RoundQuotient(zleft, screenDX))
{$ENDIF}
    else if x = xright then
{$IFDEF CPUX86}
      distance := Abs(Round(zright / screenDX))
{$ELSE}
      distance := Abs(TX87Double.RoundQuotient(zright, screenDX))
{$ENDIF}
    else
    begin
      Theta := x - xleft;
      rTheta := screenDX - Theta;

{$IFDEF CPUX86}
      distance := Abs(Round(1.0 / (rTheta * inv_zleft + Theta * inv_zright)));
{$ELSE}
      distance := Abs(TRendererX87.SlopeInverseDistance(rTheta, Theta, inv_zleft, inv_zright));
{$ENDIF}
    end;

    len := TEngineFixedRoutines.FixedMul(distance, TRendererPlane.distscale[x]);

    angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) shr FRACBITS;

    TRendererSpanRegisters.ds_xfrac := TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
    TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

    if TRendererMain.fixedcolormap = nil then
    begin
      index := TDelphiRoutines._SHR(distance, LIGHTZSHIFT);

      if index >= MAXLIGHTZ then
        index := MAXLIGHTZ - 1;

      TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[index];
      if TRendererHires.videomode = vm32bit then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          ncolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(distance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
          TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, ncolornum];
        end
        else
        begin
          TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
        end;
      end;
    end;

    TRendererSpanDrawers.ds_x1 := x;
    TRendererSpanDrawers.ds_x2 := x;

    // high or low detail
    TRendererMain.slopefunc();

    // JVAL: 20200430 - Cast lightmap to slopes
    if TRendererZBuffer.zbufferactive then
    begin
      TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(distance, yslopey);
      TRendererZBuffer.R_DrawSlopeToZBuffer;
    end;

  end;

end;

//==============================================================================
//
//  R_MapSlope
//  Fast, but not accurate light
//  Light calculated after SLOPESRECALCSTEP pixels and in start and stop pixels
//
//==============================================================================
class procedure TRendererSlopesLocal.R_MapSlope(const y: integer; const x1, x2: integer);
var
  angle: angle_t;
  distance: fixed_t;
  yslopey: fixed_t;
  len: fixed_t;
  index: Cardinal;
  ncolornum: integer;
  x: integer;
  Theta, rTheta: integer;
  yidx: integer;
  screenDX: integer;
  zleft, zright: float;
  inv_zleft, inv_zright: float;
  xleft, xright: fixed_t;
  xfrac1: fixed_t;
  xfrac2: fixed_t;
  yfrac1: fixed_t;
  yfrac2: fixed_t;
  cnt: integer;
begin
  if y >= TRendererDraw.viewheight then
    exit;

  if x2 - x1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[y] then
      Exit;

  if y < visslope.miny then
    yidx := visslope.miny
  else if y > visslope.maxy then
    yidx := visslope.maxy
  else
    yidx := y;

  zleft := visslope.ds_zleft[yidx];
  zright := visslope.ds_zright[yidx];

  xleft := visslope.screenleft[yidx];
  xright := visslope.screenright[yidx];

  screenDX := xright - xleft + 1;

  zleft := zleft * screenDX;
{$IFDEF CPUX86}
  inv_zleft := 1.0 / zleft;
{$ELSE}
  inv_zleft := TRendererSlopesX87.SingleReciprocal(zleft);
{$ENDIF}
  zright := zright * screenDX;
{$IFDEF CPUX86}
  inv_zright := 1.0 / zright;
{$ELSE}
  inv_zright := TRendererSlopesX87.SingleReciprocal(zright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := y;

  if TRendererMain.fixedcolormap <> nil then
  begin
    TRendererSpanDrawers.ds_colormap := TRendererMain.fixedcolormap;
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
        TRendererSpan32Drawers.ds_lightlevel := -1  // Negative value -> Use colormaps
      else
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
    end;
  end;

  xfrac2 := 0;
  yfrac2 := 0;

  TRendererSpanDrawers.ds_x1 := x1;
  cnt := 0;

  // JVAL: 20200430 - For slope lightmap
  yslopey := TRendererPlane.slyslope[y];

  for x := x1 to x2 do
  begin
    Inc(cnt);
    if (x = x1) or (x = x2) or (x mod SLOPESRECALCSTEP = 0) then
    begin
      if x = xleft then
{$IFDEF CPUX86}
        distance := Abs(Round(zleft / ScreenDX))
{$ELSE}
        distance := Abs(TX87Double.RoundQuotient(zleft, ScreenDX))
{$ENDIF}
      else if x = xright then
{$IFDEF CPUX86}
        distance := Abs(Round(zright / ScreenDX))
{$ELSE}
        distance := Abs(TX87Double.RoundQuotient(zright, ScreenDX))
{$ENDIF}
      else
      begin
        Theta := x - xleft;
        rTheta := screenDX - Theta;

{$IFDEF CPUX86}
        distance := Abs(Round(1.0 / (rTheta * inv_zleft + Theta * inv_zright)));
{$ELSE}
        distance := Abs(TRendererX87.SlopeInverseDistance(rTheta, Theta, inv_zleft, inv_zright));
{$ENDIF}
      end;

      len := TEngineFixedRoutines.FixedMul(distance, TRendererPlane.distscale[x]);

      angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) shr FRACBITS;

      xfrac1 := TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
      yfrac1 := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

      if x = x1 then
      begin
        xfrac2 := xfrac1;
        yfrac2 := yfrac1;
        TRendererSpanRegisters.ds_xstep := 0;
        TRendererSpanRegisters.ds_ystep := 0;
      end
      else if cnt = SLOPESRECALCSTEP then
      begin
        TRendererSpanRegisters.ds_xstep := (xfrac1 - xfrac2) div SLOPESRECALCSTEP;
        TRendererSpanRegisters.ds_ystep := (yfrac1 - yfrac2) div SLOPESRECALCSTEP;
      end
      else
      begin
        TRendererSpanRegisters.ds_xstep := (xfrac1 - xfrac2) div cnt;
        TRendererSpanRegisters.ds_ystep := (yfrac1 - yfrac2) div cnt;
      end;

      if TRendererMain.fixedcolormap = nil then
      begin
        index := TDelphiRoutines._SHR(distance, LIGHTZSHIFT);

        if index >= MAXLIGHTZ then
          index := MAXLIGHTZ - 1;

        TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[index];
        if TRendererHires.videomode = vm32bit then
        begin
          if not TRendererMain.forcecolormaps then
          begin
            ncolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(distance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, ncolornum];
          end
          else
          begin
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
          end;
        end;
      end;

      TRendererSpanDrawers.ds_x2 := x;
      TRendererSpanRegisters.ds_xfrac := xfrac2;
      TRendererSpanRegisters.ds_yfrac := yfrac2;

      // high or low detail
      TRendererMain.slopefunc();

      // JVAL: 20200430 - Cast lightmap to slopes
      if TRendererZBuffer.zbufferactive then
      begin
        TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(distance, yslopey);
        TRendererZBuffer.R_DrawSlopeToZBuffer;
      end;

      cnt := 0;

      TRendererSpanDrawers.ds_x1 := x + 1;

      xfrac2 := xfrac1;
      yfrac2 := yfrac1;
    end;
  end;

end;

//==============================================================================
//
// R_MapSlopeAngle
//
//==============================================================================
class procedure TRendererSlopesLocal.R_MapSlopeAngle(const y: integer; const x1, x2: integer);
var
  angle: fixed_t;
  distance: fixed_t;
  yslopey: fixed_t;
  len: fixed_t;
  index: Cardinal;
  ncolornum: integer;
  x: integer;
  Theta, rTheta: integer;
  yidx: integer;
  screenDX: integer;
  zleft, zright: float;
  inv_zleft, inv_zright: float;
  xleft, xright: fixed_t;
  xfrac1: fixed_t;
  xfrac2: fixed_t;
  yfrac1: fixed_t;
  yfrac2: fixed_t;
  cnt: integer;
  pviewsin, pviewcos: float;
begin
  if y >= TRendererDraw.viewheight then
    exit;

  if x2 - x1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[y] then
      Exit;

  if y < visslope.miny then
    yidx := visslope.miny
  else if y > visslope.maxy then
    yidx := visslope.maxy
  else
    yidx := y;

  zleft := visslope.ds_zleft[yidx];
  zright := visslope.ds_zright[yidx];

  xleft := visslope.screenleft[yidx];
  xright := visslope.screenright[yidx];

  screenDX := xright - xleft + 1;

  zleft := zleft * screenDX;
{$IFDEF CPUX86}
  inv_zleft := 1.0 / zleft;
{$ELSE}
  inv_zleft := TRendererSlopesX87.SingleReciprocal(zleft);
{$ENDIF}
  zright := zright * screenDX;
{$IFDEF CPUX86}
  inv_zright := 1.0 / zright;
{$ELSE}
  inv_zright := TRendererSlopesX87.SingleReciprocal(zright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := y;

  if TRendererMain.fixedcolormap <> nil then
  begin
    TRendererSpanDrawers.ds_colormap := TRendererMain.fixedcolormap;
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
        TRendererSpan32Drawers.ds_lightlevel := -1  // Negative value -> Use colormaps
      else
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
    end;
  end;

  xfrac2 := 0;
  yfrac2 := 0;

  TRendererSpanDrawers.ds_x1 := x1;
  cnt := 0;

  // JVAL: 20200430 - For slope lightmap
  yslopey := TRendererPlane.slyslope[y];

  for x := x1 to x2 do
  begin
    Inc(cnt);
    if (x = x1) or (x = x2) or (x mod ANGLESLOPESRECALCSTEP = 0) then
    begin
      if x = xleft then
{$IFDEF CPUX86}
        distance := Abs(Round(zleft / screenDX))
{$ELSE}
        distance := Abs(TX87Double.RoundQuotient(zleft, screenDX))
{$ENDIF}
      else if x = xright then
{$IFDEF CPUX86}
        distance := Abs(Round(zright / screenDX))
{$ELSE}
        distance := Abs(TX87Double.RoundQuotient(zright, screenDX))
{$ENDIF}
      else
      begin
        Theta := x - xleft;
        rTheta := screenDX - Theta;

{$IFDEF CPUX86}
        distance := Abs(Round(1.0 / (rTheta * inv_zleft + Theta * inv_zright)));
{$ELSE}
        distance := Abs(TRendererX87.SlopeInverseDistance(rTheta, Theta, inv_zleft, inv_zright));
{$ENDIF}
      end;

      len := TEngineFixedRoutines.FixedMul(distance, TRendererPlane.distscale[x]);
      angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x] - TRendererSpanDrawers.ds_angle) shr FRACBITS;

      xfrac1 := TRendererSpanDrawers.ds_tviewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
      yfrac1 := -TRendererSpanDrawers.ds_tviewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[angle], len)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

      if x = x1 then
      begin
        xfrac2 := xfrac1;
        yfrac2 := yfrac1;
        TRendererSpanRegisters.ds_xstep := 0;
        TRendererSpanRegisters.ds_ystep := 0;
      end
      else if cnt = SLOPESRECALCSTEP then
      begin
        TRendererSpanRegisters.ds_xstep := (xfrac1 - xfrac2) div SLOPESRECALCSTEP;
        TRendererSpanRegisters.ds_ystep := (yfrac1 - yfrac2) div SLOPESRECALCSTEP;
      end
      else
      begin
        TRendererSpanRegisters.ds_xstep := (xfrac1 - xfrac2) div cnt;
        TRendererSpanRegisters.ds_ystep := (yfrac1 - yfrac2) div cnt;
      end;

      if TRendererMain.fixedcolormap = nil then
      begin
        index := TDelphiRoutines._SHR(distance, LIGHTZSHIFT);

        if index >= MAXLIGHTZ then
          index := MAXLIGHTZ - 1;

        TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[index];
        if TRendererHires.videomode = vm32bit then
        begin
          if not TRendererMain.forcecolormaps then
          begin
            ncolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(distance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, ncolornum];
          end
          else
          begin
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
          end;
        end;
      end;

      TRendererSpanDrawers.ds_x2 := x;
      TRendererSpanRegisters.ds_xfrac := xfrac2;
      TRendererSpanRegisters.ds_yfrac := yfrac2;

      // high or low detail
      TRendererMain.slopefunc();

      // JVAL: 20200430 - Cast lightmap to slopes
      if TRendererZBuffer.zbufferactive then
      begin
        TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(distance, yslopey);
        TRendererZBuffer.R_DrawSlopeToZBuffer;
      end;

      cnt := 0;

      TRendererSpanDrawers.ds_x1 := x + 1;

      xfrac2 := xfrac1;
      yfrac2 := yfrac1;
    end;
  end;

end;

//==============================================================================
//
// R_DoDrawSlope
//
//==============================================================================
class procedure TRendererSlopes.R_DoDrawSlope(const pl: Pvisplane_t);
var
  light: integer;
  x: integer;
  stop: integer;
begin
  TRendererSlopesLocal.visslope := pl.slope;
  if TRendererSlopesLocal.visslope = nil then
  begin
    TRendererSlopesLocal.visslope := TRendererSlopesLocal.R_FindExistingVisSlope(pl.slopeSID, pl.renderflags and SRF_SLOPEFLOOR <> 0);
    if TRendererSlopesLocal.visslope = nil then
    begin
      // JVAL: Render a small fraction, possible 1-2 pixels
      // This could happen because the clipper does not
      // return a solution (due to round errors)
      TRendererPlane.R_DoDrawPlane(pl);
      Exit;
    end;
  end;

  TRendererData.R_GetDSs(pl.picnum);

  light := TDelphiRoutines._SHR(pl.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if light >= LIGHTLEVELS then
    light := LIGHTLEVELS - 1;

  if light < 0 then
    light := 0;

  if pl.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
    TRendererPlane.planezlight := @TRendererMain.fog_zlight[light];
    TRendererSpan32Drawers.ds_fog := true;
  end
  else
  begin
    TRendererPlane.planezlight := @TRendererMain.zlight[light];
    TRendererSpan32Drawers.ds_fog := false;
  end;
  TRendererSpan32Drawers.ds_llzindex := light;
{$IFDEF DOOM_OR_STRIFE}
  TRendererPlane.xoffs := pl.xoffs;
  TRendererPlane.yoffs := pl.yoffs;
{$ENDIF}
{$IFDEF HEXEN}
  TRendererPlane.R_CalcPlaneOffsets(pl);
{$ENDIF}

  if pl.renderflags and SRF_RIPPLE <> 0 then
  begin
    TRendererMain.slopefunc := TRendererMain.rippleslopefunc;
    TRendererRipple.ds_ripple := TRendererRipple.curripple;
    TRendererMain.spanfuncMT := TRendererMain.rippleslopefuncMT;
  end
  else
  begin
    TRendererMain.slopefunc := TRendererMain.baseslopefunc;
    TRendererRipple.ds_ripple := nil;
    TRendererMain.spanfuncMT := TRendererMain.baseslopefuncMT;
  end;

  stop := pl.maxx + 1;

  pl.top[pl.maxx + 1] := VISEND;
  pl.top[pl.minx - 1] := VISEND;

  TRendererSpanDrawers.ds_angle := pl.angle;
  if TRendererSpanDrawers.ds_angle <> 0 then
  begin
    TRendererSpanDrawers.ds_anglex := pl.anglex;
    TRendererSpanDrawers.ds_angley := pl.angley;
{$IFDEF CPUX86}
    TRendererSpanDrawers.ds_sine := sin(-TRendererSpanDrawers.ds_angle * ANGLE_T_TO_RAD);   // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_cosine := cos(TRendererSpanDrawers.ds_angle * ANGLE_T_TO_RAD);  // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_viewsine := sin((TRendererMain.viewangle - TRendererSpanDrawers.ds_angle) * ANGLE_T_TO_RAD);    // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_viewcosine := cos((TRendererMain.viewangle - TRendererSpanDrawers.ds_angle) * ANGLE_T_TO_RAD);  // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_tviewx := Round((TRendererMain.viewx - TRendererSpanDrawers.ds_anglex) * TRendererSpanDrawers.ds_cosine - (TRendererMain.viewy - TRendererSpanDrawers.ds_angley) * TRendererSpanDrawers.ds_sine) + TRendererSpanDrawers.ds_anglex;
    TRendererSpanDrawers.ds_tviewy := Round((TRendererMain.viewx - TRendererSpanDrawers.ds_anglex) * TRendererSpanDrawers.ds_sine + (TRendererMain.viewy - TRendererSpanDrawers.ds_angley) * TRendererSpanDrawers.ds_cosine) + TRendererSpanDrawers.ds_angley;
{$ELSE}
    // the same numbers as the 32 bit FPU (issue #40)
    TRendererSpanDrawers.ds_sine := TRendererX87.AngleSineSingle(-Int64(TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_cosine := TRendererX87.AngleCosineSingle(TRendererSpanDrawers.ds_angle);
    TRendererSpanDrawers.ds_viewsine := TRendererX87.AngleSineSingle(angle_t(TRendererMain.viewangle - TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_viewcosine := TRendererX87.AngleCosineSingle(angle_t(TRendererMain.viewangle - TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_tviewx := TX87Double.RoundCrossProducts(TRendererMain.viewx - TRendererSpanDrawers.ds_anglex, TRendererSpanDrawers.ds_cosine, TRendererMain.viewy - TRendererSpanDrawers.ds_angley, -TRendererSpanDrawers.ds_sine) + TRendererSpanDrawers.ds_anglex;
    TRendererSpanDrawers.ds_tviewy := TX87Double.RoundCrossProducts(TRendererMain.viewx - TRendererSpanDrawers.ds_anglex, TRendererSpanDrawers.ds_sine, TRendererMain.viewy - TRendererSpanDrawers.ds_angley, TRendererSpanDrawers.ds_cosine) + TRendererSpanDrawers.ds_angley;
{$ENDIF}
    // Slope with angle
    for x := pl.minx to stop do
    begin
      TRendererPlane.R_MakeSpans(x, pl.top[x - 1], pl.bottom[x - 1], pl.top[x], pl.bottom[x], @TRendererSlopesLocal.R_MapSlopeAngle);
    end;
  end
  else if TRendererSlopes.preciseslopedrawing then
  begin
    // Slow but accurate lighting
    for x := pl.minx to stop do
    begin
      TRendererPlane.R_MakeSpans(x, pl.top[x - 1], pl.bottom[x - 1], pl.top[x], pl.bottom[x], @TRendererSlopesLocal.R_MapSlopePerPixelLight);
    end;
  end
  else
  begin
    // Fast but the lighting is not that accurate
    for x := pl.minx to stop do
    begin
      TRendererPlane.R_MakeSpans(x, pl.top[x - 1], pl.bottom[x - 1], pl.top[x], pl.bottom[x], @TRendererSlopesLocal.R_MapSlope);
    end;
  end;

  if TRendererSpanDrawers.ds_source <> nil then
    TZoneRoutines.Z_ChangeTag(TRendererSpanDrawers.ds_source, PU_CACHE);
end;

//==============================================================================
//
// R_StoreSlopeRange
// A wall segment will be drawn
//  between start and stop pixels (inclusive).
//
//==============================================================================
class procedure TRendererSlopes.R_StoreSlopeRange(const start: integer; const stop: integer);
var
  lightnum: integer;
  lightnum2: integer; // JVAL: 3d Floors
  pds: Pdrawseg_t;
  overflow: boolean;
  sc1, sc2, sf1, sf2: integer;
  sc11, sc22, sf11, sf22: integer;
  s11, s22: integer;
  side: integer;
  texturecolumn: integer;
  texturecolumn2: Integer;
  rw_scale_dbl2: Double;
  sec2: Psector_t;
begin
  pds := TRendererSegs.R_NewDrawSeg;
  if pds = nil then
    exit;
  pds.curline := TRendererBsp.curline;
  pds.midvis := TRenderer3dFloors.curmidvis;  // JVAL: 3d Floors
  pds.maskedtexturecol := nil;
  pds.thicksidecol := nil;  // JVAL: 3d Floors
  pds.midsec := nil;        // JVAL: 3d Floors

  TRendererSegs.markfloor := true;
  TRendererSegs.markceiling := true;

  TRendererBsp.sidedef := TRendererBsp.curline.sidedef;
  TRendererBsp.linedef := TRendererBsp.curline.linedef;

  // mark the segment as visible for auto map
  TRendererBsp.linedef.flags := TRendererBsp.linedef.flags or ML_MAPPED;

  // calculate rw_distance for scale calculation
  TRendererSegs.rw_normalangle := TRendererBsp.curline.angle + ANG90;

  TRendererSegs.rw_distance := TRendererSegs2.R_DistToSeg(TRendererBsp.curline);

  TRendererSegs.rw_x := start;
  pds.x1 := TRendererSegs.rw_x;
  pds.x2 := stop;
  TRendererSegs.rw_stopx := stop + 1;

  TRendererSegs2.rw_scale_dbl := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[start]);
  TRendererSegs.rw_scale := Round(TRendererSegs2.rw_scale_dbl);

  pds.scale1 := TRendererSegs.rw_scale;
  pds.scale_dbl := TRendererSegs2.rw_scale_dbl;

  if stop > start then
  begin
    rw_scale_dbl2 := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[stop]);
{$IFDEF CPUX86}
    TRendererSegs2.rw_scalestep_dbl := (rw_scale_dbl2 - TRendererSegs2.rw_scale_dbl) / (stop - start);
{$ELSE}
    TRendererSegs2.rw_scalestep_dbl := TX87Double.DifferenceQuotient(rw_scale_dbl2, TRendererSegs2.rw_scale_dbl, stop - start);
{$ENDIF}
    pds.scale2 := Round(rw_scale_dbl2);
    TRendererSegs.rw_scalestep := Round(TRendererSegs2.rw_scalestep_dbl);
    pds.scalestep := TRendererSegs.rw_scalestep;
    pds.scalestep_dbl := TRendererSegs2.rw_scalestep_dbl;
  end
  else
  begin
    pds.scale2 := pds.scale1;
    pds.scalestep_dbl := 0.0;
  end;

  TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[start], overflow);
  if not overflow then
    TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[stop], overflow);
  pds.use_double := overflow;

  TRendererSegs.R_WiggleFix(TRendererBsp.frontsector);

  TRendererSegs.rw_offset := TRendererSegs2.R_CalcSegOffset(TRendererBsp.curline);

  if Cardinal(TRendererSegs.rw_normalangle - TRendererSegs.rw_angle1) < ANG180 then
    TRendererSegs.rw_offset := -TRendererSegs.rw_offset;

  TRendererSegs.rw_centerangle := ANG90 + TRendererMain.viewangle - TRendererSegs.rw_normalangle;

  // calculate light table
  //  use different light tables
  //  for horizontal / vertical / diagonal
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally
  if TRendererMain.fixedcolormap = nil then
  begin
    lightnum := TDelphiRoutines._SHR(TRendererBsp.frontsector.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

    if TRendererSegs.r_fakecontrast then
      inc(lightnum, TRendererBsp.curline.fakecontrastlight);

    if lightnum < 0 then
      lightnum := 0
    else if lightnum >= LIGHTLEVELS then
      lightnum := LIGHTLEVELS - 1;
    TRendererSegs.walllights := @TRendererMain.scalelight[lightnum];

    TRendererColumnDrawers.dc_llindex := lightnum;

    if TRendererBsp.frontsector.midsec >= 0 then
    begin
      sec2 := @TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec];
      lightnum2 := TDelphiRoutines._SHR(sec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(lightnum2, TRendererBsp.curline.fakecontrastlight);

      if lightnum2 < 0 then
        lightnum2 := 0
      else if lightnum2 >= LIGHTLEVELS then
        lightnum2 := LIGHTLEVELS - 1;

      if sec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := lightnum2;
    end
    else

    // JVAL: 3d Floors
    if pds.midsec <> nil then
    begin
      sec2 := pds.midsec;
      lightnum2 := TDelphiRoutines._SHR(sec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(lightnum2, TRendererBsp.curline.fakecontrastlight);

      if lightnum2 < 0 then
        lightnum2 := 0
      else if lightnum2 >= LIGHTLEVELS then
        lightnum2 := LIGHTLEVELS - 1;

      if sec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := lightnum2;
    end
    else if pds.midvis <> nil then // SOS DEBUG!
    begin
      if TRendererBsp.backsector <> nil then
      begin
        if TRendererBsp.backsector.midsec >= 0 then
        begin
          sec2 := @TSetupBaseRoutines.sectors[TRendererBsp.backsector.midsec];
          lightnum2 := TDelphiRoutines._SHR(sec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight
        end
        else
        begin
          sec2 := TRendererBsp.backsector;
          lightnum2 := TDelphiRoutines._SHR(sec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        end;
      end
      else
      begin
        sec2 := PSubsector_t(pds.midvis.ssector).sector; // JVAL: 20211112 - Fix lightlevel
        lightnum2 := TDelphiRoutines._SHR(sec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
      end;

      if TRendererSegs.r_fakecontrast then
        inc(lightnum2, TRendererBsp.curline.fakecontrastlight);

      if lightnum2 < 0 then
        lightnum2 := 0
      else if lightnum2 >= LIGHTLEVELS then
        lightnum2 := LIGHTLEVELS - 1;

      if sec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[lightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := lightnum2;
    end;

  end;

  texturecolumn := TRendererSegs.rw_offset -
    TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[(TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[TRendererSegs.rw_x]) div ANGLETOFINEUNIT],
      TRendererSegs.rw_distance);
  texturecolumn2 := TRendererSegs.rw_offset -
    TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[(TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[stop]) div ANGLETOFINEUNIT],
      TRendererSegs.rw_distance);

  sc11 := TSlopeRoutines.P_CeilingHeight(TRendererBsp.frontsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
  sc22 := sc11;
  sf11 := TSlopeRoutines.P_FloorHeight(TRendererBsp.frontsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
  sf22 := sf11;

  // JVAL: Shut up compiler warning
  sc1 := 0;
  sc2 := 0;
  sf1 := 0;
  sf2 := 0;

  if TRendererBsp.backsector <> nil then
  begin
    sc1 := TSlopeRoutines.P_CeilingHeight(TRendererBsp.backsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
    sc2 := sc1;
    sf1 := TSlopeRoutines.P_FloorHeight(TRendererBsp.backsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
    sf2 := sf1;
    if (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) and (TRendererBsp.backsector.ceilingpic = TRendererSky.skyflatnum) then  // JVAL: SOS check floorpic = skyflatnum
    begin
      sc11 := sc1;
      sc22 := sc2;
    end;
    side := TDelphiRoutines.intval(@TSetupBaseRoutines.sides[TRendererBsp.linedef.sidenum[0]] = TRendererBsp.sidedef);
    if TRendererBsp.linedef.clslopestep[side] <> 0.0 then
    begin
{$IFDEF CPUX86}
      s11 := Round(texturecolumn * TRendererBsp.linedef.clslopestep[side]);
{$ELSE}
      s11 := TRendererSlopesX87.RoundColumnStep(texturecolumn, TRendererBsp.linedef.clslopestep[side]);
{$ENDIF}
{$IFDEF CPUX86}
      s22 := Round(texturecolumn2 * TRendererBsp.linedef.clslopestep[side]);
{$ELSE}
      s22 := TRendererSlopesX87.RoundColumnStep(texturecolumn2, TRendererBsp.linedef.clslopestep[side]);
{$ENDIF}
      if side <> 0 then
      begin
        s11 := -s11;
        s22 := -s22;
      end;
      sc2 := sc2 + s22;
      sc1 := sc1 + s11;
    end;

{$IFDEF CPUX86}
    TRendererSegs2.pixhigh_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (sc1 / TRendererSegs.WORLDUNIT);
{$ELSE}
    TRendererSegs2.pixhigh_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, sc1 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
    TRendererSegs2.pixhighstep_dbl := - (TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (sc2 / TRendererSegs.WORLDUNIT) +
        (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((sc1 - sc2) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
    TRendererSegs2.pixhighstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, sc2 / TRendererSegs.WORLDUNIT,
      TRendererSegs2.rw_scale_dbl / FRACUNIT, (sc1 - sc2) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    TRendererSegs.pixhigh := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(sc1 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
    TRendererSegs.pixhighstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sc2 div TRendererSegs.WORLDUNIT) +
        Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sc1 - sc2) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
    TRendererSegs.pixhighstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sc2 div TRendererSegs.WORLDUNIT) +
        TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sc1 - sc2) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    if TRendererBsp.linedef.flslopestep[side] <> 0.0 then
    begin
{$IFDEF CPUX86}
      s11 := Round(texturecolumn * TRendererBsp.linedef.flslopestep[side]);
{$ELSE}
      s11 := TRendererSlopesX87.RoundColumnStep(texturecolumn, TRendererBsp.linedef.flslopestep[side]);
{$ENDIF}
{$IFDEF CPUX86}
      s22 := Round(texturecolumn2 * TRendererBsp.linedef.flslopestep[side]);
{$ELSE}
      s22 := TRendererSlopesX87.RoundColumnStep(texturecolumn2, TRendererBsp.linedef.flslopestep[side]);
{$ENDIF}
      if side <> 0 then
      begin
        s11 := -s11;
        s22 := -s22;
      end;
      sf2 := sf2 + s22;
      sf1 := sf1 + s11;
    end;

{$IFDEF CPUX86}
    TRendererSegs2.pixlow_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs.rw_scale / FRACUNIT) * (sf1 / TRendererSegs.WORLDUNIT);
{$ELSE}
    TRendererSegs2.pixlow_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs.rw_scale / FRACUNIT, sf1 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
    TRendererSegs2.pixlowstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (sf2 / TRendererSegs.WORLDUNIT) +
        (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((sf1 - sf2) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
    TRendererSegs2.pixlowstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, sf2 / TRendererSegs.WORLDUNIT,
      TRendererSegs2.rw_scale_dbl / FRACUNIT, (sf1 - sf2) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    TRendererSegs.pixlow := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(sf1 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
    TRendererSegs.pixlowstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sf2 div TRendererSegs.WORLDUNIT) +
        Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sf1 - sf2) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
    TRendererSegs.pixlowstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sf2 div TRendererSegs.WORLDUNIT) +
        TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sf1 - sf2) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}
  end;

  side := TDelphiRoutines.intval(@TSetupBaseRoutines.sides[TRendererBsp.linedef.sidenum[0]] <> TRendererBsp.sidedef);

  if TRendererBsp.linedef.clslopestep[side] <> 0.0 then
  begin
{$IFDEF CPUX86}
    s11 := Round(texturecolumn * TRendererBsp.linedef.clslopestep[side]);
{$ELSE}
    s11 := TRendererSlopesX87.RoundColumnStep(texturecolumn, TRendererBsp.linedef.clslopestep[side]);
{$ENDIF}
{$IFDEF CPUX86}
    s22 := Round(texturecolumn2 * TRendererBsp.linedef.clslopestep[side]);
{$ELSE}
    s22 := TRendererSlopesX87.RoundColumnStep(texturecolumn2, TRendererBsp.linedef.clslopestep[side]);
{$ENDIF}
    if side <> 0 then
    begin
      s11 := -s11;
      s22 := -s22;
    end;
    sc22 := sc22 - s22;
    sc11 := sc11 - s11;
  end;
{$IFDEF CPUX86}
  TRendererSegs2.topfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (sc11 / TRendererSegs.WORLDUNIT);
{$ELSE}
  TRendererSegs2.topfrac_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, sc11 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
  TRendererSegs2.topstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (sc22 / TRendererSegs.WORLDUNIT) +
      (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((sc11 - sc22) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
  TRendererSegs2.topstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, sc22 / TRendererSegs.WORLDUNIT,
    TRendererSegs2.rw_scale_dbl / FRACUNIT, (sc11 - sc22) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.topfrac := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(sc11 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
  TRendererSegs.topstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sc22 div TRendererSegs.WORLDUNIT) +
      Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sc11 - sc22) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
  TRendererSegs.topstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sc22 div TRendererSegs.WORLDUNIT) +
      TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sc11 - sc22) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  if TRendererBsp.linedef.flslopestep[side] <> 0.0 then
  begin
{$IFDEF CPUX86}
    s11 := Round(texturecolumn * TRendererBsp.linedef.flslopestep[side]);
{$ELSE}
    s11 := TRendererSlopesX87.RoundColumnStep(texturecolumn, TRendererBsp.linedef.flslopestep[side]);
{$ENDIF}
{$IFDEF CPUX86}
    s22 := Round(texturecolumn2 * TRendererBsp.linedef.flslopestep[side]);
{$ELSE}
    s22 := TRendererSlopesX87.RoundColumnStep(texturecolumn2, TRendererBsp.linedef.flslopestep[side]);
{$ENDIF}
    if side <> 0 then
    begin
      s11 := -s11;
      s22 := -s22;
    end;
    sf22 := sf22 - s22;
    sf11 := sf11 - s11;
  end;
{$IFDEF CPUX86}
  TRendererSegs2.bottomfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (sf11 / TRendererSegs.WORLDUNIT);
{$ELSE}
  TRendererSegs2.bottomfrac_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, sf11 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
  TRendererSegs2.bottomstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (sf22 / TRendererSegs.WORLDUNIT) +
      (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((sf11 - sf22) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
  TRendererSegs2.bottomstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, sf22 / TRendererSegs.WORLDUNIT,
    TRendererSegs2.rw_scale_dbl / FRACUNIT, (sf11 - sf22) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.bottomfrac := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(sf11 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
  TRendererSegs.bottomstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sf22 div TRendererSegs.WORLDUNIT) +
      Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sf11 - sf22) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
  TRendererSegs.bottomstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, sf22 div TRendererSegs.WORLDUNIT) +
      TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (sf11 - sf22) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.midtexture := 0;
  TRendererSegs.toptexture := 0;
  TRendererSegs.bottomtexture := 0;
  TRendererSegs.maskedtexture := false;

  pds.silhouette := SIL_BOTH;
  pds.bsilheight := MAXINT;
  pds.tsilheight := MININT;

  if TRendererBsp.backsector = nil then
  begin
    // single sided line
    TRendererSegs.midtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.midtexture];

    TRendererSegs.rw_midtexturemid := TRendererBsp.frontsector.ceilingheight - TRendererData.textureheight[TRendererBsp.sidedef.midtexture] - TRendererMain.viewz;

    TRendererSegs.rw_midtexturemid := TRendererSegs.rw_midtexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.midrowoffset;

    pds.sprtopclip := @TRendererThings.screenheightarray;
    pds.sprbottomclip := @TRendererThings.negonearray;
  end
  else
  begin
    // two sided line
    pds.sprtopclip := nil;
    pds.sprbottomclip := nil;

    if (sc11 > sc1) or (sc22 > sc2) then
    begin
      TRendererSegs.toptexture := TRendererData.texturetranslation[TRendererBsp.sidedef.toptexture];
      TRendererSegs.rw_toptexturemid := TRendererBsp.frontsector.ceilingheight - TRendererMain.viewz;
    end;

    if (sf11 < sf1) or (sf22 < sf2) then
    begin
      TRendererSegs.bottomtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.bottomtexture];
      TRendererSegs.rw_bottomtexturemid := TRendererBsp.frontsector.floorheight - TRendererMain.viewz;
    end;

    TRendererSegs.rw_toptexturemid := TRendererSegs.rw_toptexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.toprowoffset;
    TRendererSegs.rw_bottomtexturemid := TRendererSegs.rw_bottomtexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.bottomrowoffset;

    // JVAL: 3d Floors
    TRenderer3dFloors.R_StoreThickSideRange(pds, TRendererBsp.frontsector, TRendererBsp.backsector);

    if sf1 < sf2 then
      sf1 := sf2;
    if sc1 > sc2 then
      sc1 := sc2;
    // allocate space for masked texture tables
    if TRendererBsp.sidedef.midtexture <> 0 then
    begin
      // masked midtexture
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      pds.maskedtexturecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
    end;
  end;

  // calculate rw_offset (only needed for textured lines)
  TRendererSegs.segtextured := ((TRendererSegs.midtexture or TRendererSegs.toptexture or TRendererSegs.bottomtexture) <> 0) or TRendererSegs.maskedtexture;
  if TRendererSegs.segtextured then
  begin
    TRendererSegs.rw_offset := TRendererSegs.rw_offset + TRendererBsp.sidedef.textureoffset + TRendererBsp.curline.offset;
    if TRendererBsp.curline.specialoffsets then
    begin
      TRendererSegs.rw_offset_mid := TRendererSegs.rw_offset + TRendererBsp.sidedef.midtextureoffset;
      TRendererSegs.rw_offset_bot := TRendererSegs.rw_offset + TRendererBsp.sidedef.bottomtextureoffset;
      TRendererSegs.rw_offset_top := TRendererSegs.rw_offset + TRendererBsp.sidedef.toptextureoffset;
    end;
  end;

  // killough 3/7/98: add deep water check
{$IFDEF DOOM_OR_STRIFE}
  if TRendererBsp.frontsector.heightsec = -1 then
{$ENDIF}
  begin
    if TSlopeRoutines.P_FloorHeight(TRendererBsp.frontsector, TRendererMain.viewx, TRendererMain.viewy) >= TRendererMain.viewz then
    begin
      // above view plane
      TRendererSegs.markfloor := false;
    end;

    if (TSlopeRoutines.P_CeilingHeight(TRendererBsp.frontsector, TRendererMain.viewx, TRendererMain.viewy) <= TRendererMain.viewz) and
       (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum) then
    begin
      // below view plane
      TRendererSegs.markceiling := false;
    end;
  end;

  if sc11 > sc22 then
    sc11 := sc22;
  if sf11 < sf22 then
    sf11 := sf22;

  // render it
  if TRendererSegs.markceiling then
  begin
    if TRendererPlane.ceilingplane <> nil then
      TRendererPlane.ceilingplane := TRendererPlane.R_CheckPlane(TRendererPlane.ceilingplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1)
    else
      TRendererSegs.markceiling := false;
  end;

  if TRendererSegs.markfloor then
  begin
    if TRendererPlane.floorplane <> nil then
    begin
      // cph 2003/04/18  - ceilingplane and floorplane might be the same
      // visplane (e.g. if both skies); R_CheckPlane doesn't know about
      // modifications to the plane that might happen in parallel with the check
      // being made, so we have to override it and split them anyway if that is
      // a possibility, otherwise the floor marking would overwrite the ceiling
      // marking, resulting in HOM.
      if TRendererSegs.markceiling and (TRendererPlane.ceilingplane = TRendererPlane.floorplane) then
        TRendererPlane.floorplane := TRendererPlane.R_DupPlane(TRendererPlane.floorplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1)
      else
        TRendererPlane.floorplane := TRendererPlane.R_CheckPlane(TRendererPlane.floorplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1);
    end
    else
      TRendererSegs.markfloor := false;
  end;

  if TRendererBsp.curline.specialoffsets then
  begin
    if pds.use_double then
    begin
      if pds.midvis <> nil then
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis_SO(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_Vis_SO(pds);
        end;
      end
      else
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_SO(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_SO();
        end;
      end;
    end
    else
    begin
      if pds.midvis <> nil then
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_Vis_SO(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_Vis_SO(pds);
        end;
      end
      else
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_SO(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_SO();
        end;
      end;
    end;
  end
  else
  begin
    if pds.use_double then
    begin
      if pds.midvis <> nil then
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_Vis(pds);
        end;
      end
      else
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl();
        end;
      end;
    end
    else
    begin
      if pds.midvis <> nil then
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_Vis(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_Vis(pds);
        end;
      end
      else
      begin
        if (pds.midsec <> nil) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors(pds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop();
        end;
      end;
    end;
  end;

  if (sf11 > sf1) and (sf1 < 0) and (pds.bsilheight < sf11) then
    pds.bsilheight := sf11;
  if (sc11 < sc1) and (sc1 > 0) and (pds.tsilheight > sc11) then
    pds.tsilheight := sc11;

  // save sprite clipping info
  if pds.sprtopclip = nil then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.ceilingclip[start], SizeOf(TRendererPlane.ceilingclip[0]) * (TRendererSegs.rw_stopx - start));
    pds.sprtopclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - start]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - start;
  end;

  if pds.sprbottomclip = nil then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.floorclip[start], SizeOf(TRendererPlane.floorclip[0]) * (TRendererSegs.rw_stopx - start));
    pds.sprbottomclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - start]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - start;
  end;

  inc(TRendererBsp.ds_p);
end;

//==============================================================================
// R_SlopesCalcSSPoint
//
// input: wx, wy, wz -> World coordinates
// output: x, y, z -> Screen coordinates
//
//==============================================================================
class procedure TRendererSlopesLocal.R_SlopesCalcSSPoint(const wx, wy, wz: fixed_t; var x, y, z: Double);
{$IFDEF CPUX86}
var
  x1, y1: Double;
  tr_x: Double;
  tr_y: Double;
  tr_z: Double;
  tx: Double;
  tz: Double;
  xscale: Double;
  yscale: Double;
  dcos, dsin: Double;
{$ENDIF}
begin
{$IFDEF CPUX86}
  tr_x := (wx - TRendererMain.viewx) / FRACUNIT;
  tr_y := (wy - TRendererMain.viewy) / FRACUNIT;
  tr_z := (wz - TRendererMain.viewz) / FRACUNIT;
  dcos := TRendererMain.dviewcos;
  dsin := TRendererMain.dviewsin;

  tz := 1.0 / (tr_x * dcos + tr_y * dsin);

  z := TRendererMain.projection * tz;
  xscale := z / FRACUNIT;

  tx := tr_x * dsin - tr_y * dcos;

  x1 := TRendererMain.centerx + tx * xscale;

  yscale := TRendererMain.projectiony / FRACUNIT * tz;
  y1 := TRendererMain.centery - tr_z * yscale;

  x := x1;
  y := y1;
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  TRendererSlopesX87.ProjectPoint(wx, wy, wz, TRendererMain.viewx, TRendererMain.viewy, TRendererMain.viewz, TRendererMain.projection, TRendererMain.projectiony, TRendererMain.centerx, TRendererMain.centery,
    TRendererMain.dviewsin, TRendererMain.dviewcos, x, y, z);
{$ENDIF}
end;

//==============================================================================
//
// R_VisSlopeFromSubsector
//
//==============================================================================
class function TRendererSlopesLocal.R_VisSlopeFromSubsector(const ssector: Psubsector_t;
  const virtualfloor: boolean): Pvisslope_t;
var
  i, j, k, l: integer;
  seg: Pseg_t;
  h: fixed_t;
  p, p1, p2: Psspoint_t;
  numsspoints: integer;
  plane: Pvisslope_t;
  y1, y2, x: integer;
  xpos: Double;
  xfrac: Double;
  tpos: Double;
  tfrac: Double;
  top, bottom: integer;
  pic: integer;
  subjI: TPaths;
  clipI: TPaths;
  solutionI: TPaths;
  cnt: integer;
  ret: boolean;
  fovhangle: angle_t;
  y2stop: integer;
  sX, sY: integer;
  sec: Psector_t;
  Theta, rTheta: Double;
  xscale, yscale: fixed_t;
{$IFDEF DEBUG}
  slopeheight: fixed_t;
{$ENDIF}
  tX, tY, tZ: Double;
  splitfactor: integer;
begin
  if TRendererSubsectors.map_max_bound > 4096 then
    splitfactor := 1
  else
    splitfactor := SLOPESPLITFACTOR;
  // JVAL: Get Points from segs
  // SPEEDUP -> TO BE MOVED IN P_SETUP, ALONG WITH TClipper contruction ?
  SetLength(subjI, 1);
  SetLength(subjI[0], ssector.numlines * splitfactor);
  k := 0;
  seg := @TSetupBaseRoutines.segs[ssector.firstline];
  for j := 0 to ssector.numlines - 1 do
  begin
    subjI[0][k] := TClipperUtils.R_MakeClipperPoint(seg.v1);
    Inc(k);
    for l := 1 to splitfactor - 1 do
    begin
      subjI[0][k] := TClipperUtils.R_MakeClipperPoint(
        (seg.v1.x * (splitfactor - l) + seg.v2.x * l) div splitfactor,
        (seg.v1.y * (splitfactor - l) + seg.v2.y * l) div splitfactor
       );
      Inc(k);
    end;
    Inc(seg);
  end;

  fovhangle := TRendererMain.fov * ANGLETOFINEUNIT div 2;
  // MOVE THIS TO R_RenderPlayerView ?
  SetLength(clipI, 1);
  SetLength(clipI[0], 4);
{$IFDEF CPUX86}
  clipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MINZ));
  clipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MINZ));
  clipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle - fovhangle) * ANGLE_T_TO_RAD) * MAXZ));
  clipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle + fovhangle) * ANGLE_T_TO_RAD) * MAXZ));

{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  clipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MINZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MINZ, false));
  clipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MINZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MINZ, false));
  clipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - fovhangle), MAXZ, false));
  clipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + fovhangle), MAXZ, false));
{$ENDIF}

  with TClipper.Create([ioPreserveCollinear]) do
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

  sec := ssector.sector;

  if length(solutionI) = 0 then
  begin
    Result := R_FindExistingVisSlope(sec.iSectorID, virtualfloor);
    exit;
  end;

  if not ret then
  begin
    SetLength(solutionI[0], 0);
    SetLength(solutionI, 0);
    Result := R_FindExistingVisSlope(sec.iSectorID, virtualfloor);
    exit;
  end;

  // JVAL: Rebuild point list
  numsspoints := 0;

  cnt := Length(solutionI[0]);
  if cnt >= MAXSUBSECTORPOINTS then
    cnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
  if virtualfloor then
  begin
{$IFDEF DEBUG}
    slopeheight := TSlopeRoutines.P_FloorHeight(sec, TRendererMain.viewx, TRendererMain.viewy);
{$ENDIF}
    for j := 0 to cnt - 1 do
    begin
      sX := solutionI[0][j].x * POINTUNIT + TRendererMain.viewx;
      sY := solutionI[0][j].y * POINTUNIT + TRendererMain.viewy;
      h := TSlopeRoutines.P_FloorHeight(sec, sX, sY);
      R_SlopesCalcSSPoint(
        sX,
        sY,
        h,
        sspoints[numsspoints].screenX,
        sspoints[numsspoints].screenY,
        sspoints[numsspoints].screenZ
      );

      sspoints[numsspoints].worldX := sX;
      sspoints[numsspoints].worldY := sY;

      R_SlopesCalcSSPoint(
        sX,
        sY,
        h + SLOPECOEFF,
        tX,
        tY,
        tZ
      );

      // Find best spot
{$IFDEF CPUX86}
      if Abs(TRendererMain.centery - tY) > Abs(TRendererMain.centery - sspoints[numsspoints].screenY) then
        sspoints[numsspoints].worldZ := (h - TRendererMain.viewz + SLOPECOEFF) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + tY * FRACUNIT) *
                            TRendererMain.projectiony
      else
        sspoints[numsspoints].worldZ := (h - TRendererMain.viewz) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + sspoints[numsspoints].screenY * FRACUNIT) *
                            TRendererMain.projectiony;
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      if Abs(TRendererMain.centery - tY) > Abs(TRendererMain.centery - sspoints[numsspoints].screenY) then
        sspoints[numsspoints].worldZ := TRendererSlopesX87.WorldDepth(h - TRendererMain.viewz + SLOPECOEFF,
          -TRendererMain.centeryfrac - FRACUNIT div 2, tY, TRendererMain.projectiony)
      else
        sspoints[numsspoints].worldZ := TRendererSlopesX87.WorldDepth(h - TRendererMain.viewz,
          -TRendererMain.centeryfrac - FRACUNIT div 2, sspoints[numsspoints].screenY, TRendererMain.projectiony);
{$ENDIF}

      Inc(numsspoints);
    end;
  end
  else
  begin
{$IFDEF DEBUG}
    slopeheight := TSlopeRoutines.P_CeilingHeight(sec, TRendererMain.viewx, TRendererMain.viewy);
{$ENDIF}
    for j := 0 to cnt - 1 do
    begin
      sX := solutionI[0][j].x * POINTUNIT + TRendererMain.viewx;
      sY := solutionI[0][j].y * POINTUNIT + TRendererMain.viewy;
      h := TSlopeRoutines.P_CeilingHeight(sec, sX, sY);
      R_SlopesCalcSSPoint(
        sX,
        sY,
        h,
        sspoints[numsspoints].screenX,
        sspoints[numsspoints].screenY,
        sspoints[numsspoints].screenZ
      );

      sspoints[numsspoints].worldX := sX;
      sspoints[numsspoints].worldY := sY;

      R_SlopesCalcSSPoint(
        sX,
        sY,
        h + SLOPECOEFF,
        tX,
        tY,
        tZ
      );

      // Find best spot
{$IFDEF CPUX86}
      if Abs(TRendererMain.centery - tY) > Abs(TRendererMain.centery - sspoints[numsspoints].screenY) then
        sspoints[numsspoints].worldZ := (h - TRendererMain.viewz + SLOPECOEFF) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + tY * FRACUNIT) *
                            TRendererMain.projectiony
      else
        sspoints[numsspoints].worldZ := (h - TRendererMain.viewz) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + sspoints[numsspoints].screenY * FRACUNIT) *
                            TRendererMain.projectiony;
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      if Abs(TRendererMain.centery - tY) > Abs(TRendererMain.centery - sspoints[numsspoints].screenY) then
        sspoints[numsspoints].worldZ := TRendererSlopesX87.WorldDepth(h - TRendererMain.viewz + SLOPECOEFF,
          -TRendererMain.centeryfrac - FRACUNIT div 2, tY, TRendererMain.projectiony)
      else
        sspoints[numsspoints].worldZ := TRendererSlopesX87.WorldDepth(h - TRendererMain.viewz,
          -TRendererMain.centeryfrac - FRACUNIT div 2, sspoints[numsspoints].screenY, TRendererMain.projectiony);
{$ENDIF}

      Inc(numsspoints);

    end;
  end;
  sspoints[numsspoints] := sspoints[0];
  Inc(numsspoints);

  plane := R_FindVisSlope(sec.iSectorID, virtualfloor);
  if plane = nil then
  begin
    SetLength(solutionI[0], 0);
    SetLength(solutionI, 0);
    exit; // Ouch!
  end;

{$IFDEF DEBUG}
  plane.slopeviewheight := TRendererMain.viewz - slopeheight;
  plane.slopeviewZ := slopeheight;
{$ENDIF}

  for i := 0 to numsspoints - 2 do
  begin
    p1 := @sspoints[i];
    p2 := @sspoints[i + 1];
    if p1.screenY > p2.screenY then
    begin
      p := p1;
      p1 := p2;
      p2 := p;
    end;

    y1 := Round(p1.screenY);
    if y1 < 0 then
      y1 := 0
    else if y1 >= TRendererDraw.viewheight then
      y1 := TRendererDraw.viewheight - 1;

    y2 := Round(p2.screenY);
    if y2 < 0 then
    begin
      y2 := 0;
      y2stop := 0;
    end
    else if y2 >= TRendererDraw.viewheight then
    begin
      y2 := TRendererDraw.viewheight;
      y2stop := y2;
    end
    else
      y2stop := y2 + 1;

    if y1 < plane.miny then
      plane.miny := y1;
    if y2 > plane.maxy then
      plane.maxy := y2;

    if y1 = y2 then
    begin
      xfrac := 0.0;
      tfrac := 0.0;
    end
    else
    begin
{$IFDEF CPUX86}
      xfrac := (p1.screenX - p2.screenX) / (p1.screenY - p2.screenY);
      tfrac := (p1.screenZ - p2.screenZ) / (p1.screenY - p2.screenY);
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      xfrac := TRendererSlopesX87.EdgeStep(p1.screenX, p2.screenX, p1.screenY, p2.screenY);
      tfrac := TRendererSlopesX87.EdgeStep(p1.screenZ, p2.screenZ, p1.screenY, p2.screenY);
{$ENDIF}
    end;

{$IFDEF CPUX86}
    xpos := p1.screenX + xfrac * (y1 - p1.screenY);
    tpos := p1.screenZ + tfrac * (y1 - p1.screenY);
{$ELSE}
    xpos := TRendererSlopesX87.EdgeStart(p1.screenX, xfrac, y1, p1.screenY);
    tpos := TRendererSlopesX87.EdgeStart(p1.screenZ, tfrac, y1, p1.screenY);
{$ENDIF}

    // For all columns in span
    repeat
      x := Round(xpos);
      if x < plane.screenleft[y1] then
      begin
        plane.screenleft[y1] := x;
        if (y1 = p1.screenY) then
        begin
          plane.ds_zleft[y1] := Round(p1.worldZ);
        end
        else if (y1 = p2.screenY) then
        begin
          plane.ds_zleft[y1] := Round(p2.worldZ);
        end
        else if (p1.worldZ = p2.worldZ) then
        begin
          plane.ds_zleft[y1] := Round(p2.worldZ);
        end
        else if (p1.screenZ = p2.screenZ) then
        begin
          plane.ds_zleft[y1] := Round(p2.worldZ);
        end
        else
        begin
{$IFDEF CPUX86}
          Theta := (1.0 / tpos - 1.0 / p1.screenZ) / (1.0 / p2.screenZ - 1.0 / p1.screenZ);
          rTheta := 1.0 - Theta;

          plane.ds_zleft[y1] :=
            Round(rTheta * p1.worldZ + Theta * p2.worldZ);
{$ELSE}
          // the same numbers as the 32 bit FPU (issue #40)
          Theta := TRendererSlopesX87.Theta(tpos, p1.screenZ, p2.screenZ);
          rTheta := TRendererSlopesX87.ThetaComplement(Theta);

          plane.ds_zleft[y1] :=
            TRendererSlopesX87.RoundInterpolated(rTheta, Theta, p1.worldZ, p2.worldZ);
{$ENDIF}
        end;
      end;
      if x > plane.screenright[y1] then
      begin
        plane.screenright[y1] := x;
        if (y1 = p1.screenY) then
        begin
          plane.ds_zright[y1] := Round(p1.worldZ);
        end
        else if (y1 = p2.screenY) then
        begin
          plane.ds_zright[y1] := Round(p2.worldZ);
        end
        else if (p1.worldZ = p2.worldZ) then
        begin
          plane.ds_zright[y1] := Round(p2.worldZ);
        end
        else if (p1.screenZ = p2.screenZ) then
        begin
          plane.ds_zright[y1] := Round(p2.worldZ);
        end
        else
        begin
{$IFDEF CPUX86}
          Theta := (1.0 / tpos - 1.0 / p1.screenZ) / (1.0 / p2.screenZ - 1.0 / p1.screenZ);
          rTheta := 1.0 - Theta;

          plane.ds_zright[y1] :=
            Round(rTheta * p1.worldZ + Theta * p2.worldZ);
{$ELSE}
          // the same numbers as the 32 bit FPU (issue #40)
          Theta := TRendererSlopesX87.Theta(tpos, p1.screenZ, p2.screenZ);
          rTheta := TRendererSlopesX87.ThetaComplement(Theta);

          plane.ds_zright[y1] :=
            TRendererSlopesX87.RoundInterpolated(rTheta, Theta, p1.worldZ, p2.worldZ);
{$ENDIF}
        end;
      end;

{$IFDEF CPUX86}
      xpos := xpos + xfrac;
      tpos := tpos + tfrac;
{$ELSE}
      xpos := TX87Double.Add(xpos, xfrac);
      tpos := TX87Double.Add(tpos, tfrac);
{$ENDIF}

      Inc(y1);
    until y1 >= y2stop;
  end;

  // JVAL: MINZ correction
  if plane.maxy = TRendererDraw.viewheight then
    if plane.miny < TRendererDraw.viewheight - 2 then
    begin
      plane.screenleft[TRendererDraw.viewheight - 1] := 2 * plane.screenleft[TRendererDraw.viewheight - 2] - plane.screenleft[TRendererDraw.viewheight - 3];
      plane.screenright[TRendererDraw.viewheight - 1] := 2 * plane.screenright[TRendererDraw.viewheight - 2] - plane.screenright[TRendererDraw.viewheight - 3];
      plane.ds_zleft[TRendererDraw.viewheight - 1] := 2 * plane.ds_zleft[TRendererDraw.viewheight - 2] - plane.ds_zleft[TRendererDraw.viewheight - 3];
      plane.ds_zright[TRendererDraw.viewheight - 1] := 2 * plane.ds_zright[TRendererDraw.viewheight - 2] - plane.ds_zright[TRendererDraw.viewheight - 3];
    end;

  if plane.miny = 0 then
    if plane.maxy > 1 then
    begin
      plane.screenleft[0] := 2 * plane.screenleft[1] - plane.screenleft[2];
      plane.screenright[0] := 2 * plane.screenright[1] - plane.screenright[2];
      plane.ds_zleft[0] := 2 * plane.ds_zleft[1] - plane.ds_zleft[2];
      plane.ds_zright[0] := 2 * plane.ds_zright[1] - plane.ds_zright[2];
    end;

  SetLength(solutionI[0], 0);
  SetLength(solutionI, 0);

  result := plane;
end;

//==============================================================================
//
// R_VisSlopesFromSubsector
//
//==============================================================================
class procedure TRendererSlopes.R_VisSlopesFromSubsector(const ssector: Psubsector_t);
var
  sec: Psector_t;
begin
  sec := ssector.sector;
  if sec.renderflags and SRF_SLOPEFLOOR <> 0 then
    floorslope := TRendererSlopesLocal.R_VisSlopeFromSubsector(ssector, True)
  else
    floorslope := nil;
  if sec.renderflags and SRF_SLOPECEILING <> 0 then
    ceilingslope := TRendererSlopesLocal.R_VisSlopeFromSubsector(ssector, False)
  else
    ceilingslope := nil;
end;

end.
