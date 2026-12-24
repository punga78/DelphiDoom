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

unit r_slopes;

{$I Doom32.inc}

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
    class procedure R_StoreSlopeRange(const AStart: integer; const AStop: integer); static;
    //==============================================================================
    //
    // R_VisSlopesFromSubsector
    //
    //==============================================================================
    /// <summary>
    ///   Sets floorslope and ceilingslope for the subsector ssector: the vis slope of its sector if the sector has a
    ///   sloped floor or ceiling (render flags), otherwise nil. Called by the BSP code when a subsector is drawn.
    /// </summary>
    class procedure R_VisSlopesFromSubsector(const ASsector: Psubsector_t); static;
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
    class procedure R_DoDrawSlope(const APl: Pvisplane_t); static;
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
    class function R_FindExistingVisSlope(const ASectorID: Integer; const AVirtualfloor: Boolean): Pvisslope_t; static;
    class function R_FindVisSlope(const ASectorID: Integer; const AVirtualfloor: Boolean): Pvisslope_t; static;
    class procedure R_MapSlopePerPixelLight(const AY: integer; const AX1, AX2: integer); static;
    class procedure R_MapSlope(const AY: integer; const AX1, AX2: integer); static;
    class procedure R_MapSlopeAngle(const AY: integer; const AX1, AX2: integer); static;
    class procedure R_SlopesCalcSSPoint(const AWx, AWy, AWz: fixed_t; var AX, AY, AZ: Double); static;
    class function R_VisSlopeFromSubsector(const ASsector: Psubsector_t;
      const AVirtualfloor: boolean): Pvisslope_t; static;
  end;

//==============================================================================
// R_DrawSlopeMedium
//
// Draws the actual span (Medium resolution).
//
//==============================================================================
class procedure TRendererSlopes.R_DrawSlopeMedium;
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
  LDest := @((TRendererDraw.ylookup[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  LCount := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;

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
  LDest := @((TRendererDraw.ylookup[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  LCount := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;

  LRpl := TRendererRipple.ds_ripple;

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
  LI: integer;
begin
  for LI := 0 to maxvisslope do
  begin
    TZoneRoutines.Z_Free(visslopes[LI].screenleft);
    TZoneRoutines.Z_Free(visslopes[LI].screenright);
    TZoneRoutines.Z_Free(visslopes[LI].ds_zleft);
    TZoneRoutines.Z_Free(visslopes[LI].ds_zright);
  end;
  maxvisslope := -1;
end;

//==============================================================================
//
// R_FindExistingVisSlope
//
//==============================================================================
class function TRendererSlopesLocal.R_FindExistingVisSlope(const ASectorID: Integer; const AVirtualfloor: Boolean): Pvisslope_t;
var
  LSec: Psector_t;
begin
  LSec := @TSetupBaseRoutines.sectors[ASectorID];
  if AVirtualfloor then
  begin
    if (LSec.floorvisslope >= 0) and (LSec.floorvisslope < TRendererSlopes.lastvisslope) then
      if (TRendererSlopes.visslopes[LSec.floorvisslope].sectorID = ASectorID) and TRendererSlopes.visslopes[LSec.floorvisslope].virtualfloor then
      begin
        Result := @TRendererSlopes.visslopes[LSec.floorvisslope];
        Exit;
      end;
  end
  else
  begin
    if (LSec.ceilingvisslope >= 0) and (LSec.ceilingvisslope < TRendererSlopes.lastvisslope) then
      if (TRendererSlopes.visslopes[LSec.ceilingvisslope].sectorID = ASectorID) and not TRendererSlopes.visslopes[LSec.ceilingvisslope].virtualfloor then
      begin
        Result := @TRendererSlopes.visslopes[LSec.ceilingvisslope];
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
class function TRendererSlopesLocal.R_FindVisSlope(const ASectorID: Integer; const AVirtualfloor: Boolean): Pvisslope_t;
begin
  Result := R_FindExistingVisSlope(ASectorID, AVirtualfloor);

  if not Assigned(Result) then
  begin
    Result := R_NewVisSlope;
    Result.sectorID := ASectorID;
    Result.virtualfloor := AVirtualfloor;

    // JVAL: 20201225 - Save vislope information in sector structure
    if AVirtualfloor then
      TSetupBaseRoutines.sectors[ASectorID].floorvisslope := TRendererSlopes.lastvisslope - 1
    else
      TSetupBaseRoutines.sectors[ASectorID].ceilingvisslope := TRendererSlopes.lastvisslope - 1;
  end;
end;

//==============================================================================
//
//  R_MapSlopePerPixelLight
//  Slow, but accurate light
//  Light calculated in every pixel
//
//==============================================================================
class procedure TRendererSlopesLocal.R_MapSlopePerPixelLight(const AY: integer; const AX1, AX2: integer);
var
  LAngle: angle_t;
  LDistance: fixed_t;
  LYslopey: fixed_t;
  LLen: fixed_t;
  LIndex: Cardinal;
  LNcolornum: integer;
  LX: integer;
  LTheta, LRTheta: integer;
  LYidx: integer;
  LScreenDX: integer;
  LZleft, LZright: float;
  LInv_zleft, LInv_zright: float;
  LXleft, LXright: fixed_t;
begin
  if AY >= TRendererDraw.viewheight then
    exit;

  if AX2 - AX1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[AY] then
      Exit;

  if AY < visslope.miny then
    LYidx := visslope.miny
  else if AY > visslope.maxy then
    LYidx := visslope.maxy
  else
    LYidx := AY;

  LZleft := visslope.ds_zleft[LYidx];
  LZright := visslope.ds_zright[LYidx];

  LXleft := visslope.screenleft[LYidx];
  LXright := visslope.screenright[LYidx];

  LScreenDX := LXright - LXleft + 1;

  LZleft := LZleft * LScreenDX;
{$IFDEF CPUX86}
  LInv_zleft := 1.0 / LZleft;
{$ELSE}
  LInv_zleft := TRendererSlopesX87.SingleReciprocal(LZleft);
{$ENDIF}
  LZright := LZright * LScreenDX;
{$IFDEF CPUX86}
  LInv_zright := 1.0 / LZright;
{$ELSE}
  LInv_zright := TRendererSlopesX87.SingleReciprocal(LZright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := AY;

  if Assigned(TRendererMain.fixedcolormap) then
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
  LYslopey := TRendererPlane.slyslope[AY];

  for LX := AX1 to AX2 do
  begin
    if LX = LXleft then
{$IFDEF CPUX86}
      LDistance := Abs(Round(LZleft / LScreenDX))
{$ELSE}
      LDistance := Abs(TX87Double.RoundQuotient(LZleft, LScreenDX))
{$ENDIF}
    else if LX = LXright then
{$IFDEF CPUX86}
      LDistance := Abs(Round(LZright / LScreenDX))
{$ELSE}
      LDistance := Abs(TX87Double.RoundQuotient(LZright, LScreenDX))
{$ENDIF}
    else
    begin
      LTheta := LX - LXleft;
      LRTheta := LScreenDX - LTheta;

{$IFDEF CPUX86}
      LDistance := Abs(Round(1.0 / (LRTheta * LInv_zleft + LTheta * LInv_zright)));
{$ELSE}
      LDistance := Abs(TRendererX87.SlopeInverseDistance(LRTheta, LTheta, LInv_zleft, LInv_zright));
{$ENDIF}
    end;

    LLen := TEngineFixedRoutines.FixedMul(LDistance, TRendererPlane.distscale[LX]);

    LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) shr FRACBITS;

    TRendererSpanRegisters.ds_xfrac := TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
    TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

    if not Assigned(TRendererMain.fixedcolormap) then
    begin
      LIndex := TDelphiRoutines._SHR(LDistance, LIGHTZSHIFT);

      if LIndex >= MAXLIGHTZ then
        LIndex := MAXLIGHTZ - 1;

      TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[LIndex];
      if TRendererHires.videomode = vm32bit then
      begin
        if not TRendererMain.forcecolormaps then
        begin
          LNcolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(LDistance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
          TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, LNcolornum];
        end
        else
        begin
          TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
        end;
      end;
    end;

    TRendererSpanDrawers.ds_x1 := LX;
    TRendererSpanDrawers.ds_x2 := LX;

    // high or low detail
    TRendererMain.slopefunc();

    // JVAL: 20200430 - Cast lightmap to slopes
    if TRendererZBuffer.zbufferactive then
    begin
      TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(LDistance, LYslopey);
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
class procedure TRendererSlopesLocal.R_MapSlope(const AY: integer; const AX1, AX2: integer);
var
  LAngle: angle_t;
  LDistance: fixed_t;
  LYslopey: fixed_t;
  LLen: fixed_t;
  LIndex: Cardinal;
  LNcolornum: integer;
  LX: integer;
  LTheta, LRTheta: integer;
  LYidx: integer;
  LScreenDX: integer;
  LZleft, LZright: float;
  LInv_zleft, LInv_zright: float;
  LXleft, LXright: fixed_t;
  LXfrac1: fixed_t;
  LXfrac2: fixed_t;
  LYfrac1: fixed_t;
  LYfrac2: fixed_t;
  LCnt: integer;
begin
  if AY >= TRendererDraw.viewheight then
    exit;

  if AX2 - AX1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[AY] then
      Exit;

  if AY < visslope.miny then
    LYidx := visslope.miny
  else if AY > visslope.maxy then
    LYidx := visslope.maxy
  else
    LYidx := AY;

  LZleft := visslope.ds_zleft[LYidx];
  LZright := visslope.ds_zright[LYidx];

  LXleft := visslope.screenleft[LYidx];
  LXright := visslope.screenright[LYidx];

  LScreenDX := LXright - LXleft + 1;

  LZleft := LZleft * LScreenDX;
{$IFDEF CPUX86}
  LInv_zleft := 1.0 / LZleft;
{$ELSE}
  LInv_zleft := TRendererSlopesX87.SingleReciprocal(LZleft);
{$ENDIF}
  LZright := LZright * LScreenDX;
{$IFDEF CPUX86}
  LInv_zright := 1.0 / LZright;
{$ELSE}
  LInv_zright := TRendererSlopesX87.SingleReciprocal(LZright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := AY;

  if Assigned(TRendererMain.fixedcolormap) then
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

  LXfrac2 := 0;
  LYfrac2 := 0;

  TRendererSpanDrawers.ds_x1 := AX1;
  LCnt := 0;

  // JVAL: 20200430 - For slope lightmap
  LYslopey := TRendererPlane.slyslope[AY];

  for LX := AX1 to AX2 do
  begin
    Inc(LCnt);
    if (LX = AX1) or (LX = AX2) or (LX mod SLOPESRECALCSTEP = 0) then
    begin
      if LX = LXleft then
{$IFDEF CPUX86}
        LDistance := Abs(Round(LZleft / LScreenDX))
{$ELSE}
        LDistance := Abs(TX87Double.RoundQuotient(LZleft, LScreenDX))
{$ENDIF}
      else if LX = LXright then
{$IFDEF CPUX86}
        LDistance := Abs(Round(LZright / LScreenDX))
{$ELSE}
        LDistance := Abs(TX87Double.RoundQuotient(LZright, LScreenDX))
{$ENDIF}
      else
      begin
        LTheta := LX - LXleft;
        LRTheta := LScreenDX - LTheta;

{$IFDEF CPUX86}
        LDistance := Abs(Round(1.0 / (LRTheta * LInv_zleft + LTheta * LInv_zright)));
{$ELSE}
        LDistance := Abs(TRendererX87.SlopeInverseDistance(LRTheta, LTheta, LInv_zleft, LInv_zright));
{$ENDIF}
      end;

      LLen := TEngineFixedRoutines.FixedMul(LDistance, TRendererPlane.distscale[LX]);

      LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) shr FRACBITS;

      LXfrac1 := TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
      LYfrac1 := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

      if LX = AX1 then
      begin
        LXfrac2 := LXfrac1;
        LYfrac2 := LYfrac1;
        TRendererSpanRegisters.ds_xstep := 0;
        TRendererSpanRegisters.ds_ystep := 0;
      end
      else if LCnt = SLOPESRECALCSTEP then
      begin
        TRendererSpanRegisters.ds_xstep := (LXfrac1 - LXfrac2) div SLOPESRECALCSTEP;
        TRendererSpanRegisters.ds_ystep := (LYfrac1 - LYfrac2) div SLOPESRECALCSTEP;
      end
      else
      begin
        TRendererSpanRegisters.ds_xstep := (LXfrac1 - LXfrac2) div LCnt;
        TRendererSpanRegisters.ds_ystep := (LYfrac1 - LYfrac2) div LCnt;
      end;

      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        LIndex := TDelphiRoutines._SHR(LDistance, LIGHTZSHIFT);

        if LIndex >= MAXLIGHTZ then
          LIndex := MAXLIGHTZ - 1;

        TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[LIndex];
        if TRendererHires.videomode = vm32bit then
        begin
          if not TRendererMain.forcecolormaps then
          begin
            LNcolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(LDistance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, LNcolornum];
          end
          else
          begin
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
          end;
        end;
      end;

      TRendererSpanDrawers.ds_x2 := LX;
      TRendererSpanRegisters.ds_xfrac := LXfrac2;
      TRendererSpanRegisters.ds_yfrac := LYfrac2;

      // high or low detail
      TRendererMain.slopefunc();

      // JVAL: 20200430 - Cast lightmap to slopes
      if TRendererZBuffer.zbufferactive then
      begin
        TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(LDistance, LYslopey);
        TRendererZBuffer.R_DrawSlopeToZBuffer;
      end;

      LCnt := 0;

      TRendererSpanDrawers.ds_x1 := LX + 1;

      LXfrac2 := LXfrac1;
      LYfrac2 := LYfrac1;
    end;
  end;

end;

//==============================================================================
//
// R_MapSlopeAngle
//
//==============================================================================
class procedure TRendererSlopesLocal.R_MapSlopeAngle(const AY: integer; const AX1, AX2: integer);
var
  LAngle: fixed_t;
  LDistance: fixed_t;
  LYslopey: fixed_t;
  LLen: fixed_t;
  LIndex: Cardinal;
  LNcolornum: integer;
  LX: integer;
  LTheta, LRTheta: integer;
  LYidx: integer;
  LScreenDX: integer;
  LZleft, LZright: float;
  LInv_zleft, LInv_zright: float;
  LXleft, LXright: fixed_t;
  LXfrac1: fixed_t;
  LXfrac2: fixed_t;
  LYfrac1: fixed_t;
  LYfrac2: fixed_t;
  LCnt: integer;
  LPviewsin, LPviewcos: float;
begin
  if AY >= TRendererDraw.viewheight then
    exit;

  if AX2 - AX1 < 0 then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[AY] then
      Exit;

  if AY < visslope.miny then
    LYidx := visslope.miny
  else if AY > visslope.maxy then
    LYidx := visslope.maxy
  else
    LYidx := AY;

  LZleft := visslope.ds_zleft[LYidx];
  LZright := visslope.ds_zright[LYidx];

  LXleft := visslope.screenleft[LYidx];
  LXright := visslope.screenright[LYidx];

  LScreenDX := LXright - LXleft + 1;

  LZleft := LZleft * LScreenDX;
{$IFDEF CPUX86}
  LInv_zleft := 1.0 / LZleft;
{$ELSE}
  LInv_zleft := TRendererSlopesX87.SingleReciprocal(LZleft);
{$ENDIF}
  LZright := LZright * LScreenDX;
{$IFDEF CPUX86}
  LInv_zright := 1.0 / LZright;
{$ELSE}
  LInv_zright := TRendererSlopesX87.SingleReciprocal(LZright);
{$ENDIF}

  TRendererSpanDrawers.ds_y := AY;

  if Assigned(TRendererMain.fixedcolormap) then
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

  LXfrac2 := 0;
  LYfrac2 := 0;

  TRendererSpanDrawers.ds_x1 := AX1;
  LCnt := 0;

  // JVAL: 20200430 - For slope lightmap
  LYslopey := TRendererPlane.slyslope[AY];

  for LX := AX1 to AX2 do
  begin
    Inc(LCnt);
    if (LX = AX1) or (LX = AX2) or (LX mod ANGLESLOPESRECALCSTEP = 0) then
    begin
      if LX = LXleft then
{$IFDEF CPUX86}
        LDistance := Abs(Round(LZleft / LScreenDX))
{$ELSE}
        LDistance := Abs(TX87Double.RoundQuotient(LZleft, LScreenDX))
{$ENDIF}
      else if LX = LXright then
{$IFDEF CPUX86}
        LDistance := Abs(Round(LZright / LScreenDX))
{$ELSE}
        LDistance := Abs(TX87Double.RoundQuotient(LZright, LScreenDX))
{$ENDIF}
      else
      begin
        LTheta := LX - LXleft;
        LRTheta := LScreenDX - LTheta;

{$IFDEF CPUX86}
        LDistance := Abs(Round(1.0 / (LRTheta * LInv_zleft + LTheta * LInv_zright)));
{$ELSE}
        LDistance := Abs(TRendererX87.SlopeInverseDistance(LRTheta, LTheta, LInv_zleft, LInv_zright));
{$ENDIF}
      end;

      LLen := TEngineFixedRoutines.FixedMul(LDistance, TRendererPlane.distscale[LX]);
      LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX] - TRendererSpanDrawers.ds_angle) shr FRACBITS;

      LXfrac1 := TRendererSpanDrawers.ds_tviewx + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedcosine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.xoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_xoffset
{$ENDIF};
      LYfrac1 := -TRendererSpanDrawers.ds_tviewy - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.fixedsine[LAngle], LLen)
{$IFDEF DOOM_OR_STRIFE} + TRendererPlane.yoffs
{$ENDIF}
{$IFDEF HEXEN} + TRendererPlane.ds_yoffset
{$ENDIF};

      if LX = AX1 then
      begin
        LXfrac2 := LXfrac1;
        LYfrac2 := LYfrac1;
        TRendererSpanRegisters.ds_xstep := 0;
        TRendererSpanRegisters.ds_ystep := 0;
      end
      else if LCnt = SLOPESRECALCSTEP then
      begin
        TRendererSpanRegisters.ds_xstep := (LXfrac1 - LXfrac2) div SLOPESRECALCSTEP;
        TRendererSpanRegisters.ds_ystep := (LYfrac1 - LYfrac2) div SLOPESRECALCSTEP;
      end
      else
      begin
        TRendererSpanRegisters.ds_xstep := (LXfrac1 - LXfrac2) div LCnt;
        TRendererSpanRegisters.ds_ystep := (LYfrac1 - LYfrac2) div LCnt;
      end;

      if not Assigned(TRendererMain.fixedcolormap) then
      begin
        LIndex := TDelphiRoutines._SHR(LDistance, LIGHTZSHIFT);

        if LIndex >= MAXLIGHTZ then
          LIndex := MAXLIGHTZ - 1;

        TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[LIndex];
        if TRendererHires.videomode = vm32bit then
        begin
          if not TRendererMain.forcecolormaps then
          begin
            LNcolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(LDistance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, LNcolornum];
          end
          else
          begin
            TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
          end;
        end;
      end;

      TRendererSpanDrawers.ds_x2 := LX;
      TRendererSpanRegisters.ds_xfrac := LXfrac2;
      TRendererSpanRegisters.ds_yfrac := LYfrac2;

      // high or low detail
      TRendererMain.slopefunc();

      // JVAL: 20200430 - Cast lightmap to slopes
      if TRendererZBuffer.zbufferactive then
      begin
        TRendererPlane.planeheight := TEngineFixedRoutines.FixedDivEx(LDistance, LYslopey);
        TRendererZBuffer.R_DrawSlopeToZBuffer;
      end;

      LCnt := 0;

      TRendererSpanDrawers.ds_x1 := LX + 1;

      LXfrac2 := LXfrac1;
      LYfrac2 := LYfrac1;
    end;
  end;

end;

//==============================================================================
//
// R_DoDrawSlope
//
//==============================================================================
class procedure TRendererSlopes.R_DoDrawSlope(const APl: Pvisplane_t);
var
  LLight: integer;
  LX: integer;
  LStop: integer;
begin
  TRendererSlopesLocal.visslope := APl.slope;
  if not Assigned(TRendererSlopesLocal.visslope) then
  begin
    TRendererSlopesLocal.visslope := TRendererSlopesLocal.R_FindExistingVisSlope(APl.slopeSID, APl.renderflags and SRF_SLOPEFLOOR <> 0);
    if not Assigned(TRendererSlopesLocal.visslope) then
    begin
      // JVAL: Render a small fraction, possible 1-2 pixels
      // This could happen because the clipper does not
      // return a solution (due to round errors)
      TRendererPlane.R_DoDrawPlane(APl);
      Exit;
    end;
  end;

  TRendererData.R_GetDSs(APl.picnum);

  LLight := TDelphiRoutines._SHR(APl.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if LLight >= LIGHTLEVELS then
    LLight := LIGHTLEVELS - 1;

  if LLight < 0 then
    LLight := 0;

  if APl.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
    TRendererPlane.planezlight := @TRendererMain.fog_zlight[LLight];
    TRendererSpan32Drawers.ds_fog := true;
  end
  else
  begin
    TRendererPlane.planezlight := @TRendererMain.zlight[LLight];
    TRendererSpan32Drawers.ds_fog := false;
  end;
  TRendererSpan32Drawers.ds_llzindex := LLight;
{$IFDEF DOOM_OR_STRIFE}
  TRendererPlane.xoffs := APl.xoffs;
  TRendererPlane.yoffs := APl.yoffs;
{$ENDIF}
{$IFDEF HEXEN}
  TRendererPlane.R_CalcPlaneOffsets(APl);
{$ENDIF}

  if APl.renderflags and SRF_RIPPLE <> 0 then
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

  LStop := APl.maxx + 1;

  APl.top[APl.maxx + 1] := VISEND;
  APl.top[APl.minx - 1] := VISEND;

  TRendererSpanDrawers.ds_angle := APl.angle;
  if TRendererSpanDrawers.ds_angle <> 0 then
  begin
    TRendererSpanDrawers.ds_anglex := APl.anglex;
    TRendererSpanDrawers.ds_angley := APl.angley;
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
    for LX := APl.minx to LStop do
    begin
      TRendererPlane.R_MakeSpans(LX, APl.top[LX - 1], APl.bottom[LX - 1], APl.top[LX], APl.bottom[LX], @TRendererSlopesLocal.R_MapSlopeAngle);
    end;
  end
  else if TRendererSlopes.preciseslopedrawing then
  begin
    // Slow but accurate lighting
    for LX := APl.minx to LStop do
    begin
      TRendererPlane.R_MakeSpans(LX, APl.top[LX - 1], APl.bottom[LX - 1], APl.top[LX], APl.bottom[LX], @TRendererSlopesLocal.R_MapSlopePerPixelLight);
    end;
  end
  else
  begin
    // Fast but the lighting is not that accurate
    for LX := APl.minx to LStop do
    begin
      TRendererPlane.R_MakeSpans(LX, APl.top[LX - 1], APl.bottom[LX - 1], APl.top[LX], APl.bottom[LX], @TRendererSlopesLocal.R_MapSlope);
    end;
  end;

  if Assigned(TRendererSpanDrawers.ds_source) then
    TZoneRoutines.Z_ChangeTag(TRendererSpanDrawers.ds_source, PU_CACHE);
end;

//==============================================================================
//
// R_StoreSlopeRange
// A wall segment will be drawn
//  between start and stop pixels (inclusive).
//
//==============================================================================
class procedure TRendererSlopes.R_StoreSlopeRange(const AStart: integer; const AStop: integer);
var
  LLightnum: integer;
  LLightnum2: integer; // JVAL: 3d Floors
  LPds: Pdrawseg_t;
  LOverflow: boolean;
  LSc1, LSc2, LSf1, LSf2: integer;
  LSc11, LSc22, LSf11, LSf22: integer;
  LS11, LS22: integer;
  LSide: integer;
  LTexturecolumn: integer;
  LTexturecolumn2: Integer;
  LRw_scale_dbl2: Double;
  LSec2: Psector_t;
begin
  LPds := TRendererSegs.R_NewDrawSeg;
  if not Assigned(LPds) then
    exit;
  LPds.curline := TRendererBsp.curline;
  LPds.midvis := TRenderer3dFloors.curmidvis;  // JVAL: 3d Floors
  LPds.maskedtexturecol := nil;
  LPds.thicksidecol := nil;  // JVAL: 3d Floors
  LPds.midsec := nil;        // JVAL: 3d Floors

  TRendererSegs.markfloor := true;
  TRendererSegs.markceiling := true;

  TRendererBsp.sidedef := TRendererBsp.curline.sidedef;
  TRendererBsp.linedef := TRendererBsp.curline.linedef;

  // mark the segment as visible for auto map
  TRendererBsp.linedef.flags := TRendererBsp.linedef.flags or ML_MAPPED;

  // calculate rw_distance for scale calculation
  TRendererSegs.rw_normalangle := TRendererBsp.curline.angle + ANG90;

  TRendererSegs.rw_distance := TRendererSegs2.R_DistToSeg(TRendererBsp.curline);

  TRendererSegs.rw_x := AStart;
  LPds.x1 := TRendererSegs.rw_x;
  LPds.x2 := AStop;
  TRendererSegs.rw_stopx := AStop + 1;

  TRendererSegs2.rw_scale_dbl := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStart]);
  TRendererSegs.rw_scale := Round(TRendererSegs2.rw_scale_dbl);

  LPds.scale1 := TRendererSegs.rw_scale;
  LPds.scale_dbl := TRendererSegs2.rw_scale_dbl;

  if AStop > AStart then
  begin
    LRw_scale_dbl2 := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStop]);
{$IFDEF CPUX86}
    TRendererSegs2.rw_scalestep_dbl := (LRw_scale_dbl2 - TRendererSegs2.rw_scale_dbl) / (AStop - AStart);
{$ELSE}
    TRendererSegs2.rw_scalestep_dbl := TX87Double.DifferenceQuotient(LRw_scale_dbl2, TRendererSegs2.rw_scale_dbl, AStop - AStart);
{$ENDIF}
    LPds.scale2 := Round(LRw_scale_dbl2);
    TRendererSegs.rw_scalestep := Round(TRendererSegs2.rw_scalestep_dbl);
    LPds.scalestep := TRendererSegs.rw_scalestep;
    LPds.scalestep_dbl := TRendererSegs2.rw_scalestep_dbl;
  end
  else
  begin
    LPds.scale2 := LPds.scale1;
    LPds.scalestep_dbl := 0.0;
  end;

  TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStart], LOverflow);
  if not LOverflow then
    TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStop], LOverflow);
  LPds.use_double := LOverflow;

  TRendererSegs.R_WiggleFix(TRendererBsp.frontsector);

  TRendererSegs.rw_offset := TRendererSegs2.R_CalcSegOffset(TRendererBsp.curline);

  if Cardinal(TRendererSegs.rw_normalangle - TRendererSegs.rw_angle1) < ANG180 then
    TRendererSegs.rw_offset := -TRendererSegs.rw_offset;

  TRendererSegs.rw_centerangle := ANG90 + TRendererMain.viewangle - TRendererSegs.rw_normalangle;

  // calculate light table
  //  use different light tables
  //  for horizontal / vertical / diagonal
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally
  if not Assigned(TRendererMain.fixedcolormap) then
  begin
    LLightnum := TDelphiRoutines._SHR(TRendererBsp.frontsector.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

    if TRendererSegs.r_fakecontrast then
      inc(LLightnum, TRendererBsp.curline.fakecontrastlight);

    if LLightnum < 0 then
      LLightnum := 0
    else if LLightnum >= LIGHTLEVELS then
      LLightnum := LIGHTLEVELS - 1;
    TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum];

    TRendererColumnDrawers.dc_llindex := LLightnum;

    if TRendererBsp.frontsector.midsec >= 0 then
    begin
      LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec];
      LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

      if LLightnum2 < 0 then
        LLightnum2 := 0
      else if LLightnum2 >= LIGHTLEVELS then
        LLightnum2 := LIGHTLEVELS - 1;

      if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := LLightnum2;
    end
    else

    // JVAL: 3d Floors
    if Assigned(LPds.midsec) then
    begin
      LSec2 := LPds.midsec;
      LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

      if LLightnum2 < 0 then
        LLightnum2 := 0
      else if LLightnum2 >= LIGHTLEVELS then
        LLightnum2 := LIGHTLEVELS - 1;

      if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := LLightnum2;
    end
    else if Assigned(LPds.midvis) then // SOS DEBUG!
    begin
      if Assigned(TRendererBsp.backsector) then
      begin
        if TRendererBsp.backsector.midsec >= 0 then
        begin
          LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.backsector.midsec];
          LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight
        end
        else
        begin
          LSec2 := TRendererBsp.backsector;
          LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        end;
      end
      else
      begin
        LSec2 := PSubsector_t(LPds.midvis.ssector).sector; // JVAL: 20211112 - Fix lightlevel
        LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
      end;

      if TRendererSegs.r_fakecontrast then
        inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

      if LLightnum2 < 0 then
        LLightnum2 := 0
      else if LLightnum2 >= LIGHTLEVELS then
        LLightnum2 := LIGHTLEVELS - 1;

      if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := true;
      end
      else
      begin
        TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
        TRendererColumnDrawers.dc_fog2 := false;
      end;

      TRenderer3dFloors.dc_llindex2 := LLightnum2;
    end;

  end;

  LTexturecolumn := TRendererSegs.rw_offset -
    TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[(TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[TRendererSegs.rw_x]) div ANGLETOFINEUNIT],
      TRendererSegs.rw_distance);
  LTexturecolumn2 := TRendererSegs.rw_offset -
    TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[(TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[AStop]) div ANGLETOFINEUNIT],
      TRendererSegs.rw_distance);

  LSc11 := TSlopeRoutines.P_CeilingHeight(TRendererBsp.frontsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
  LSc22 := LSc11;
  LSf11 := TSlopeRoutines.P_FloorHeight(TRendererBsp.frontsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
  LSf22 := LSf11;

  // JVAL: Shut up compiler warning
  LSc1 := 0;
  LSc2 := 0;
  LSf1 := 0;
  LSf2 := 0;

  if Assigned(TRendererBsp.backsector) then
  begin
    LSc1 := TSlopeRoutines.P_CeilingHeight(TRendererBsp.backsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
    LSc2 := LSc1;
    LSf1 := TSlopeRoutines.P_FloorHeight(TRendererBsp.backsector, TRendererBsp.curline.v1.x, TRendererBsp.curline.v1.y) - TRendererMain.viewz;
    LSf2 := LSf1;
    if (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) and (TRendererBsp.backsector.ceilingpic = TRendererSky.skyflatnum) then  // JVAL: SOS check floorpic = skyflatnum
    begin
      LSc11 := LSc1;
      LSc22 := LSc2;
    end;
    LSide := TDelphiRoutines.intval(@TSetupBaseRoutines.sides[TRendererBsp.linedef.sidenum[0]] = TRendererBsp.sidedef);
    if TRendererBsp.linedef.clslopestep[LSide] <> 0.0 then
    begin
{$IFDEF CPUX86}
      LS11 := Round(LTexturecolumn * TRendererBsp.linedef.clslopestep[LSide]);
{$ELSE}
      LS11 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn, TRendererBsp.linedef.clslopestep[LSide]);
{$ENDIF}
{$IFDEF CPUX86}
      LS22 := Round(LTexturecolumn2 * TRendererBsp.linedef.clslopestep[LSide]);
{$ELSE}
      LS22 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn2, TRendererBsp.linedef.clslopestep[LSide]);
{$ENDIF}
      if LSide <> 0 then
      begin
        LS11 := -LS11;
        LS22 := -LS22;
      end;
      LSc2 := LSc2 + LS22;
      LSc1 := LSc1 + LS11;
    end;

{$IFDEF CPUX86}
    TRendererSegs2.pixhigh_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (LSc1 / TRendererSegs.WORLDUNIT);
{$ELSE}
    TRendererSegs2.pixhigh_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, LSc1 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
    TRendererSegs2.pixhighstep_dbl := - (TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (LSc2 / TRendererSegs.WORLDUNIT) +
        (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((LSc1 - LSc2) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
    TRendererSegs2.pixhighstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LSc2 / TRendererSegs.WORLDUNIT,
      TRendererSegs2.rw_scale_dbl / FRACUNIT, (LSc1 - LSc2) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    TRendererSegs.pixhigh := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(LSc1 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
    TRendererSegs.pixhighstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSc2 div TRendererSegs.WORLDUNIT) +
        Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSc1 - LSc2) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
    TRendererSegs.pixhighstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSc2 div TRendererSegs.WORLDUNIT) +
        TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSc1 - LSc2) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    if TRendererBsp.linedef.flslopestep[LSide] <> 0.0 then
    begin
{$IFDEF CPUX86}
      LS11 := Round(LTexturecolumn * TRendererBsp.linedef.flslopestep[LSide]);
{$ELSE}
      LS11 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn, TRendererBsp.linedef.flslopestep[LSide]);
{$ENDIF}
{$IFDEF CPUX86}
      LS22 := Round(LTexturecolumn2 * TRendererBsp.linedef.flslopestep[LSide]);
{$ELSE}
      LS22 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn2, TRendererBsp.linedef.flslopestep[LSide]);
{$ENDIF}
      if LSide <> 0 then
      begin
        LS11 := -LS11;
        LS22 := -LS22;
      end;
      LSf2 := LSf2 + LS22;
      LSf1 := LSf1 + LS11;
    end;

{$IFDEF CPUX86}
    TRendererSegs2.pixlow_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs.rw_scale / FRACUNIT) * (LSf1 / TRendererSegs.WORLDUNIT);
{$ELSE}
    TRendererSegs2.pixlow_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs.rw_scale / FRACUNIT, LSf1 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
    TRendererSegs2.pixlowstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (LSf2 / TRendererSegs.WORLDUNIT) +
        (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((LSf1 - LSf2) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
    TRendererSegs2.pixlowstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LSf2 / TRendererSegs.WORLDUNIT,
      TRendererSegs2.rw_scale_dbl / FRACUNIT, (LSf1 - LSf2) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

    TRendererSegs.pixlow := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(LSf1 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
    TRendererSegs.pixlowstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSf2 div TRendererSegs.WORLDUNIT) +
        Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSf1 - LSf2) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
    TRendererSegs.pixlowstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSf2 div TRendererSegs.WORLDUNIT) +
        TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSf1 - LSf2) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}
  end;

  LSide := TDelphiRoutines.intval(@TSetupBaseRoutines.sides[TRendererBsp.linedef.sidenum[0]] <> TRendererBsp.sidedef);

  if TRendererBsp.linedef.clslopestep[LSide] <> 0.0 then
  begin
{$IFDEF CPUX86}
    LS11 := Round(LTexturecolumn * TRendererBsp.linedef.clslopestep[LSide]);
{$ELSE}
    LS11 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn, TRendererBsp.linedef.clslopestep[LSide]);
{$ENDIF}
{$IFDEF CPUX86}
    LS22 := Round(LTexturecolumn2 * TRendererBsp.linedef.clslopestep[LSide]);
{$ELSE}
    LS22 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn2, TRendererBsp.linedef.clslopestep[LSide]);
{$ENDIF}
    if LSide <> 0 then
    begin
      LS11 := -LS11;
      LS22 := -LS22;
    end;
    LSc22 := LSc22 - LS22;
    LSc11 := LSc11 - LS11;
  end;
{$IFDEF CPUX86}
  TRendererSegs2.topfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (LSc11 / TRendererSegs.WORLDUNIT);
{$ELSE}
  TRendererSegs2.topfrac_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, LSc11 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
  TRendererSegs2.topstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (LSc22 / TRendererSegs.WORLDUNIT) +
      (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((LSc11 - LSc22) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
  TRendererSegs2.topstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LSc22 / TRendererSegs.WORLDUNIT,
    TRendererSegs2.rw_scale_dbl / FRACUNIT, (LSc11 - LSc22) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.topfrac := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(LSc11 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
  TRendererSegs.topstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSc22 div TRendererSegs.WORLDUNIT) +
      Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSc11 - LSc22) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
  TRendererSegs.topstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSc22 div TRendererSegs.WORLDUNIT) +
      TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSc11 - LSc22) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  if TRendererBsp.linedef.flslopestep[LSide] <> 0.0 then
  begin
{$IFDEF CPUX86}
    LS11 := Round(LTexturecolumn * TRendererBsp.linedef.flslopestep[LSide]);
{$ELSE}
    LS11 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn, TRendererBsp.linedef.flslopestep[LSide]);
{$ENDIF}
{$IFDEF CPUX86}
    LS22 := Round(LTexturecolumn2 * TRendererBsp.linedef.flslopestep[LSide]);
{$ELSE}
    LS22 := TRendererSlopesX87.RoundColumnStep(LTexturecolumn2, TRendererBsp.linedef.flslopestep[LSide]);
{$ENDIF}
    if LSide <> 0 then
    begin
      LS11 := -LS11;
      LS22 := -LS22;
    end;
    LSf22 := LSf22 - LS22;
    LSf11 := LSf11 - LS11;
  end;
{$IFDEF CPUX86}
  TRendererSegs2.bottomfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - (TRendererSegs2.rw_scale_dbl / FRACUNIT) * (LSf11 / TRendererSegs.WORLDUNIT);
{$ELSE}
  TRendererSegs2.bottomfrac_dbl := TRendererSlopesX87.WallEdge(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.rw_scale_dbl / FRACUNIT, LSf11 / TRendererSegs.WORLDUNIT);
{$ENDIF}
{$IFDEF CPUX86}
  TRendererSegs2.bottomstep_dbl := -(TRendererSegs2.rw_scalestep_dbl / FRACUNIT) * (LSf22 / TRendererSegs.WORLDUNIT) +
      (TRendererSegs2.rw_scale_dbl / FRACUNIT) * ((LSf11 - LSf22) / TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ELSE}
  TRendererSegs2.bottomstep_dbl := TRendererSlopesX87.WallEdgeStep(TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LSf22 / TRendererSegs.WORLDUNIT,
    TRendererSegs2.rw_scale_dbl / FRACUNIT, (LSf11 - LSf22) / TRendererSegs.WORLDUNIT, TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.bottomfrac := (int64(TRendererMain.centeryfrac) div TRendererSegs.WORLDUNIT) - int64(LSf11 div TRendererSegs.WORLDUNIT) * int64(TRendererSegs.rw_scale) div FRACUNIT;
{$IFDEF CPUX86}
  TRendererSegs.bottomstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSf22 div TRendererSegs.WORLDUNIT) +
      Round(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSf11 - LSf22) div TRendererSegs.WORLDUNIT) / (TRendererSegs.rw_stopx - TRendererSegs.rw_x));
{$ELSE}
  TRendererSegs.bottomstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, LSf22 div TRendererSegs.WORLDUNIT) +
      TX87Double.RoundQuotient(TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scale, (LSf11 - LSf22) div TRendererSegs.WORLDUNIT), TRendererSegs.rw_stopx - TRendererSegs.rw_x);
{$ENDIF}

  TRendererSegs.midtexture := 0;
  TRendererSegs.toptexture := 0;
  TRendererSegs.bottomtexture := 0;
  TRendererSegs.maskedtexture := false;

  LPds.silhouette := SIL_BOTH;
  LPds.bsilheight := MAXINT;
  LPds.tsilheight := MININT;

  if not Assigned(TRendererBsp.backsector) then
  begin
    // single sided line
    TRendererSegs.midtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.midtexture];

    TRendererSegs.rw_midtexturemid := TRendererBsp.frontsector.ceilingheight - TRendererData.textureheight[TRendererBsp.sidedef.midtexture] - TRendererMain.viewz;

    TRendererSegs.rw_midtexturemid := TRendererSegs.rw_midtexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.midrowoffset;

    LPds.sprtopclip := @TRendererThings.screenheightarray;
    LPds.sprbottomclip := @TRendererThings.negonearray;
  end
  else
  begin
    // two sided line
    LPds.sprtopclip := nil;
    LPds.sprbottomclip := nil;

    if (LSc11 > LSc1) or (LSc22 > LSc2) then
    begin
      TRendererSegs.toptexture := TRendererData.texturetranslation[TRendererBsp.sidedef.toptexture];
      TRendererSegs.rw_toptexturemid := TRendererBsp.frontsector.ceilingheight - TRendererMain.viewz;
    end;

    if (LSf11 < LSf1) or (LSf22 < LSf2) then
    begin
      TRendererSegs.bottomtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.bottomtexture];
      TRendererSegs.rw_bottomtexturemid := TRendererBsp.frontsector.floorheight - TRendererMain.viewz;
    end;

    TRendererSegs.rw_toptexturemid := TRendererSegs.rw_toptexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.toprowoffset;
    TRendererSegs.rw_bottomtexturemid := TRendererSegs.rw_bottomtexturemid + TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.bottomrowoffset;

    // JVAL: 3d Floors
    TRenderer3dFloors.R_StoreThickSideRange(LPds, TRendererBsp.frontsector, TRendererBsp.backsector);

    if LSf1 < LSf2 then
      LSf1 := LSf2;
    if LSc1 > LSc2 then
      LSc1 := LSc2;
    // allocate space for masked texture tables
    if TRendererBsp.sidedef.midtexture <> 0 then
    begin
      // masked midtexture
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      LPds.maskedtexturecol := TRendererSegs.maskedtexturecol;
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

  if LSc11 > LSc22 then
    LSc11 := LSc22;
  if LSf11 < LSf22 then
    LSf11 := LSf22;

  // render it
  if TRendererSegs.markceiling then
  begin
    if Assigned(TRendererPlane.ceilingplane) then
      TRendererPlane.ceilingplane := TRendererPlane.R_CheckPlane(TRendererPlane.ceilingplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1)
    else
      TRendererSegs.markceiling := false;
  end;

  if TRendererSegs.markfloor then
  begin
    if Assigned(TRendererPlane.floorplane) then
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
    if LPds.use_double then
    begin
      if Assigned(LPds.midvis) then
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis_SO(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_Vis_SO(LPds);
        end;
      end
      else
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_SO(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_SO();
        end;
      end;
    end
    else
    begin
      if Assigned(LPds.midvis) then
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_Vis_SO(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_Vis_SO(LPds);
        end;
      end
      else
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_SO(LPds);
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
    if LPds.use_double then
    begin
      if Assigned(LPds.midvis) then
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_Vis(LPds);
        end;
      end
      else
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_dbl_3dFloors(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_dbl();
        end;
      end;
    end
    else
    begin
      if Assigned(LPds.midvis) then
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors_Vis(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop_Vis(LPds);
        end;
      end
      else
      begin
        if (Assigned(LPds.midsec)) then
        begin
          TRendererSegs2.f_RenderSegLoop_3dFloors(LPds);
        end
        else
        begin
          TRendererSegs2.f_RenderSegLoop();
        end;
      end;
    end;
  end;

  if (LSf11 > LSf1) and (LSf1 < 0) and (LPds.bsilheight < LSf11) then
    LPds.bsilheight := LSf11;
  if (LSc11 < LSc1) and (LSc1 > 0) and (LPds.tsilheight > LSc11) then
    LPds.tsilheight := LSc11;

  // save sprite clipping info
  if not Assigned(LPds.sprtopclip) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.ceilingclip[AStart], SizeOf(TRendererPlane.ceilingclip[0]) * (TRendererSegs.rw_stopx - AStart));
    LPds.sprtopclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - AStart;
  end;

  if not Assigned(LPds.sprbottomclip) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.floorclip[AStart], SizeOf(TRendererPlane.floorclip[0]) * (TRendererSegs.rw_stopx - AStart));
    LPds.sprbottomclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - AStart;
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
class procedure TRendererSlopesLocal.R_SlopesCalcSSPoint(const AWx, AWy, AWz: fixed_t; var AX, AY, AZ: Double);
{$IFDEF CPUX86}
var
  LX1, LY1: Double;
  LTr_x: Double;
  LTr_y: Double;
  LTr_z: Double;
  LTx: Double;
  LTz: Double;
  LXscale: Double;
  LYscale: Double;
  LDcos, LDsin: Double;
{$ENDIF}
begin
{$IFDEF CPUX86}
  LTr_x := (AWx - TRendererMain.viewx) / FRACUNIT;
  LTr_y := (AWy - TRendererMain.viewy) / FRACUNIT;
  LTr_z := (AWz - TRendererMain.viewz) / FRACUNIT;
  LDcos := TRendererMain.dviewcos;
  LDsin := TRendererMain.dviewsin;

  LTz := 1.0 / (LTr_x * LDcos + LTr_y * LDsin);

  AZ := TRendererMain.projection * LTz;
  LXscale := AZ / FRACUNIT;

  LTx := LTr_x * LDsin - LTr_y * LDcos;

  LX1 := TRendererMain.centerx + LTx * LXscale;

  LYscale := TRendererMain.projectiony / FRACUNIT * LTz;
  LY1 := TRendererMain.centery - LTr_z * LYscale;

  AX := LX1;
  AY := LY1;
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  TRendererSlopesX87.ProjectPoint(AWx, AWy, AWz, TRendererMain.viewx, TRendererMain.viewy, TRendererMain.viewz, TRendererMain.projection, TRendererMain.projectiony, TRendererMain.centerx, TRendererMain.centery,
    TRendererMain.dviewsin, TRendererMain.dviewcos, AX, AY, AZ);
{$ENDIF}
end;

//==============================================================================
//
// R_VisSlopeFromSubsector
//
//==============================================================================
class function TRendererSlopesLocal.R_VisSlopeFromSubsector(const ASsector: Psubsector_t;
  const AVirtualfloor: boolean): Pvisslope_t;
var
  LI, LJ, LK, LL: integer;
  LSeg: Pseg_t;
  LH: fixed_t;
  LP, LP1, LP2: Psspoint_t;
  LNumsspoints: integer;
  LPlane: Pvisslope_t;
  LY1, LY2, LX: integer;
  LXpos: Double;
  LXfrac: Double;
  LTpos: Double;
  LTfrac: Double;
  LTop, LBottom: integer;
  LPic: integer;
  LSubjI: TPaths;
  LClipI: TPaths;
  LSolutionI: TPaths;
  LCnt: integer;
  LRet: boolean;
  LFovhangle: angle_t;
  LY2stop: integer;
  LSX, LSY: integer;
  LSec: Psector_t;
  LTheta, LRTheta: Double;
  LXscale, LYscale: fixed_t;
{$IFDEF DEBUG}
  LSlopeheight: fixed_t;
{$ENDIF}
  LTX, LTY, LTZ: Double;
  LSplitfactor: integer;
begin
  if TRendererSubsectors.map_max_bound > 4096 then
    LSplitfactor := 1
  else
    LSplitfactor := SLOPESPLITFACTOR;
  // JVAL: Get Points from segs
  // SPEEDUP -> TO BE MOVED IN P_SETUP, ALONG WITH TClipper contruction ?
  SetLength(LSubjI, 1);
  SetLength(LSubjI[0], ASsector.numlines * LSplitfactor);
  LK := 0;
  LSeg := @TSetupBaseRoutines.segs[ASsector.firstline];
  for LJ := 0 to ASsector.numlines - 1 do
  begin
    LSubjI[0][LK] := TClipperUtils.R_MakeClipperPoint(LSeg.v1);
    Inc(LK);
    for LL := 1 to LSplitfactor - 1 do
    begin
      LSubjI[0][LK] := TClipperUtils.R_MakeClipperPoint(
        (LSeg.v1.x * (LSplitfactor - LL) + LSeg.v2.x * LL) div LSplitfactor,
        (LSeg.v1.y * (LSplitfactor - LL) + LSeg.v2.y * LL) div LSplitfactor
       );
      Inc(LK);
    end;
    Inc(LSeg);
  end;

  LFovhangle := TRendererMain.fov * ANGLETOFINEUNIT div 2;
  // MOVE THIS TO R_RenderPlayerView ?
  SetLength(LClipI, 1);
  SetLength(LClipI[0], 4);
{$IFDEF CPUX86}
  LClipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MINZ));
  LClipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MINZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MINZ));
  LClipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle - LFovhangle) * ANGLE_T_TO_RAD) * MAXZ));
  LClipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + Round(cos((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MAXZ),
    TRendererMain.viewy + Round(sin((TRendererMain.viewangle + LFovhangle) * ANGLE_T_TO_RAD) * MAXZ));

{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  LClipI[0][0] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MINZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MINZ, false));
  LClipI[0][1] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MINZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MINZ, false));
  LClipI[0][2] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle - LFovhangle), MAXZ, false));
  LClipI[0][3] := TClipperUtils.R_MakeClipperPoint(
    TRendererMain.viewx + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MAXZ, true),
    TRendererMain.viewy + TRendererX87.RoundAngleProduct(angle_t(TRendererMain.viewangle + LFovhangle), MAXZ, false));
{$ENDIF}

  with TClipper.Create([ioPreserveCollinear]) do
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

  LSec := ASsector.sector;

  if length(LSolutionI) = 0 then
  begin
    Result := R_FindExistingVisSlope(LSec.iSectorID, AVirtualfloor);
    exit;
  end;

  if not LRet then
  begin
    SetLength(LSolutionI[0], 0);
    SetLength(LSolutionI, 0);
    Result := R_FindExistingVisSlope(LSec.iSectorID, AVirtualfloor);
    exit;
  end;

  // JVAL: Rebuild point list
  LNumsspoints := 0;

  LCnt := Length(LSolutionI[0]);
  if LCnt >= MAXSUBSECTORPOINTS then
    LCnt := MAXSUBSECTORPOINTS - 1;  // JVAL: Do not overflow and crash
  if AVirtualfloor then
  begin
{$IFDEF DEBUG}
    LSlopeheight := TSlopeRoutines.P_FloorHeight(LSec, TRendererMain.viewx, TRendererMain.viewy);
{$ENDIF}
    for LJ := 0 to LCnt - 1 do
    begin
      LSX := LSolutionI[0][LJ].x * POINTUNIT + TRendererMain.viewx;
      LSY := LSolutionI[0][LJ].y * POINTUNIT + TRendererMain.viewy;
      LH := TSlopeRoutines.P_FloorHeight(LSec, LSX, LSY);
      R_SlopesCalcSSPoint(
        LSX,
        LSY,
        LH,
        sspoints[LNumsspoints].screenX,
        sspoints[LNumsspoints].screenY,
        sspoints[LNumsspoints].screenZ
      );

      sspoints[LNumsspoints].worldX := LSX;
      sspoints[LNumsspoints].worldY := LSY;

      R_SlopesCalcSSPoint(
        LSX,
        LSY,
        LH + SLOPECOEFF,
        LTX,
        LTY,
        LTZ
      );

      // Find best spot
{$IFDEF CPUX86}
      if Abs(TRendererMain.centery - LTY) > Abs(TRendererMain.centery - sspoints[LNumsspoints].screenY) then
        sspoints[LNumsspoints].worldZ := (LH - TRendererMain.viewz + SLOPECOEFF) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + LTY * FRACUNIT) *
                            TRendererMain.projectiony
      else
        sspoints[LNumsspoints].worldZ := (LH - TRendererMain.viewz) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + sspoints[LNumsspoints].screenY * FRACUNIT) *
                            TRendererMain.projectiony;
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      if Abs(TRendererMain.centery - LTY) > Abs(TRendererMain.centery - sspoints[LNumsspoints].screenY) then
        sspoints[LNumsspoints].worldZ := TRendererSlopesX87.WorldDepth(LH - TRendererMain.viewz + SLOPECOEFF,
          -TRendererMain.centeryfrac - FRACUNIT div 2, LTY, TRendererMain.projectiony)
      else
        sspoints[LNumsspoints].worldZ := TRendererSlopesX87.WorldDepth(LH - TRendererMain.viewz,
          -TRendererMain.centeryfrac - FRACUNIT div 2, sspoints[LNumsspoints].screenY, TRendererMain.projectiony);
{$ENDIF}

      Inc(LNumsspoints);
    end;
  end
  else
  begin
{$IFDEF DEBUG}
    LSlopeheight := TSlopeRoutines.P_CeilingHeight(LSec, TRendererMain.viewx, TRendererMain.viewy);
{$ENDIF}
    for LJ := 0 to LCnt - 1 do
    begin
      LSX := LSolutionI[0][LJ].x * POINTUNIT + TRendererMain.viewx;
      LSY := LSolutionI[0][LJ].y * POINTUNIT + TRendererMain.viewy;
      LH := TSlopeRoutines.P_CeilingHeight(LSec, LSX, LSY);
      R_SlopesCalcSSPoint(
        LSX,
        LSY,
        LH,
        sspoints[LNumsspoints].screenX,
        sspoints[LNumsspoints].screenY,
        sspoints[LNumsspoints].screenZ
      );

      sspoints[LNumsspoints].worldX := LSX;
      sspoints[LNumsspoints].worldY := LSY;

      R_SlopesCalcSSPoint(
        LSX,
        LSY,
        LH + SLOPECOEFF,
        LTX,
        LTY,
        LTZ
      );

      // Find best spot
{$IFDEF CPUX86}
      if Abs(TRendererMain.centery - LTY) > Abs(TRendererMain.centery - sspoints[LNumsspoints].screenY) then
        sspoints[LNumsspoints].worldZ := (LH - TRendererMain.viewz + SLOPECOEFF) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + LTY * FRACUNIT) *
                            TRendererMain.projectiony
      else
        sspoints[LNumsspoints].worldZ := (LH - TRendererMain.viewz) /
                           (-TRendererMain.centeryfrac - FRACUNIT div 2 + sspoints[LNumsspoints].screenY * FRACUNIT) *
                            TRendererMain.projectiony;
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      if Abs(TRendererMain.centery - LTY) > Abs(TRendererMain.centery - sspoints[LNumsspoints].screenY) then
        sspoints[LNumsspoints].worldZ := TRendererSlopesX87.WorldDepth(LH - TRendererMain.viewz + SLOPECOEFF,
          -TRendererMain.centeryfrac - FRACUNIT div 2, LTY, TRendererMain.projectiony)
      else
        sspoints[LNumsspoints].worldZ := TRendererSlopesX87.WorldDepth(LH - TRendererMain.viewz,
          -TRendererMain.centeryfrac - FRACUNIT div 2, sspoints[LNumsspoints].screenY, TRendererMain.projectiony);
{$ENDIF}

      Inc(LNumsspoints);

    end;
  end;
  sspoints[LNumsspoints] := sspoints[0];
  Inc(LNumsspoints);

  LPlane := R_FindVisSlope(LSec.iSectorID, AVirtualfloor);
  if not Assigned(LPlane) then
  begin
    SetLength(LSolutionI[0], 0);
    SetLength(LSolutionI, 0);
    exit; // Ouch!
  end;

{$IFDEF DEBUG}
  LPlane.slopeviewheight := TRendererMain.viewz - LSlopeheight;
  LPlane.slopeviewZ := LSlopeheight;
{$ENDIF}

  for LI := 0 to LNumsspoints - 2 do
  begin
    LP1 := @sspoints[LI];
    LP2 := @sspoints[LI + 1];
    if LP1.screenY > LP2.screenY then
    begin
      LP := LP1;
      LP1 := LP2;
      LP2 := LP;
    end;

    LY1 := Round(LP1.screenY);
    if LY1 < 0 then
      LY1 := 0
    else if LY1 >= TRendererDraw.viewheight then
      LY1 := TRendererDraw.viewheight - 1;

    LY2 := Round(LP2.screenY);
    if LY2 < 0 then
    begin
      LY2 := 0;
      LY2stop := 0;
    end
    else if LY2 >= TRendererDraw.viewheight then
    begin
      LY2 := TRendererDraw.viewheight;
      LY2stop := LY2;
    end
    else
      LY2stop := LY2 + 1;

    if LY1 < LPlane.miny then
      LPlane.miny := LY1;
    if LY2 > LPlane.maxy then
      LPlane.maxy := LY2;

    if LY1 = LY2 then
    begin
      LXfrac := 0.0;
      LTfrac := 0.0;
    end
    else
    begin
{$IFDEF CPUX86}
      LXfrac := (LP1.screenX - LP2.screenX) / (LP1.screenY - LP2.screenY);
      LTfrac := (LP1.screenZ - LP2.screenZ) / (LP1.screenY - LP2.screenY);
{$ELSE}
      // the same numbers as the 32 bit FPU (issue #40)
      LXfrac := TRendererSlopesX87.EdgeStep(LP1.screenX, LP2.screenX, LP1.screenY, LP2.screenY);
      LTfrac := TRendererSlopesX87.EdgeStep(LP1.screenZ, LP2.screenZ, LP1.screenY, LP2.screenY);
{$ENDIF}
    end;

{$IFDEF CPUX86}
    LXpos := LP1.screenX + LXfrac * (LY1 - LP1.screenY);
    LTpos := LP1.screenZ + LTfrac * (LY1 - LP1.screenY);
{$ELSE}
    LXpos := TRendererSlopesX87.EdgeStart(LP1.screenX, LXfrac, LY1, LP1.screenY);
    LTpos := TRendererSlopesX87.EdgeStart(LP1.screenZ, LTfrac, LY1, LP1.screenY);
{$ENDIF}

    // For all columns in span
    repeat
      LX := Round(LXpos);
      if LX < LPlane.screenleft[LY1] then
      begin
        LPlane.screenleft[LY1] := LX;
        if (LY1 = LP1.screenY) then
        begin
          LPlane.ds_zleft[LY1] := Round(LP1.worldZ);
        end
        else if (LY1 = LP2.screenY) then
        begin
          LPlane.ds_zleft[LY1] := Round(LP2.worldZ);
        end
        else if (LP1.worldZ = LP2.worldZ) then
        begin
          LPlane.ds_zleft[LY1] := Round(LP2.worldZ);
        end
        else if (LP1.screenZ = LP2.screenZ) then
        begin
          LPlane.ds_zleft[LY1] := Round(LP2.worldZ);
        end
        else
        begin
{$IFDEF CPUX86}
          LTheta := (1.0 / LTpos - 1.0 / LP1.screenZ) / (1.0 / LP2.screenZ - 1.0 / LP1.screenZ);
          LRTheta := 1.0 - LTheta;

          LPlane.ds_zleft[LY1] :=
            Round(LRTheta * LP1.worldZ + LTheta * LP2.worldZ);
{$ELSE}
          // the same numbers as the 32 bit FPU (issue #40)
          LTheta := TRendererSlopesX87.Theta(LTpos, LP1.screenZ, LP2.screenZ);
          LRTheta := TRendererSlopesX87.ThetaComplement(LTheta);

          LPlane.ds_zleft[LY1] :=
            TRendererSlopesX87.RoundInterpolated(LRTheta, LTheta, LP1.worldZ, LP2.worldZ);
{$ENDIF}
        end;
      end;
      if LX > LPlane.screenright[LY1] then
      begin
        LPlane.screenright[LY1] := LX;
        if (LY1 = LP1.screenY) then
        begin
          LPlane.ds_zright[LY1] := Round(LP1.worldZ);
        end
        else if (LY1 = LP2.screenY) then
        begin
          LPlane.ds_zright[LY1] := Round(LP2.worldZ);
        end
        else if (LP1.worldZ = LP2.worldZ) then
        begin
          LPlane.ds_zright[LY1] := Round(LP2.worldZ);
        end
        else if (LP1.screenZ = LP2.screenZ) then
        begin
          LPlane.ds_zright[LY1] := Round(LP2.worldZ);
        end
        else
        begin
{$IFDEF CPUX86}
          LTheta := (1.0 / LTpos - 1.0 / LP1.screenZ) / (1.0 / LP2.screenZ - 1.0 / LP1.screenZ);
          LRTheta := 1.0 - LTheta;

          LPlane.ds_zright[LY1] :=
            Round(LRTheta * LP1.worldZ + LTheta * LP2.worldZ);
{$ELSE}
          // the same numbers as the 32 bit FPU (issue #40)
          LTheta := TRendererSlopesX87.Theta(LTpos, LP1.screenZ, LP2.screenZ);
          LRTheta := TRendererSlopesX87.ThetaComplement(LTheta);

          LPlane.ds_zright[LY1] :=
            TRendererSlopesX87.RoundInterpolated(LRTheta, LTheta, LP1.worldZ, LP2.worldZ);
{$ENDIF}
        end;
      end;

{$IFDEF CPUX86}
      LXpos := LXpos + LXfrac;
      LTpos := LTpos + LTfrac;
{$ELSE}
      LXpos := TX87Double.Add(LXpos, LXfrac);
      LTpos := TX87Double.Add(LTpos, LTfrac);
{$ENDIF}

      Inc(LY1);
    until LY1 >= LY2stop;
  end;

  // JVAL: MINZ correction
  if LPlane.maxy = TRendererDraw.viewheight then
    if LPlane.miny < TRendererDraw.viewheight - 2 then
    begin
      LPlane.screenleft[TRendererDraw.viewheight - 1] := 2 * LPlane.screenleft[TRendererDraw.viewheight - 2] - LPlane.screenleft[TRendererDraw.viewheight - 3];
      LPlane.screenright[TRendererDraw.viewheight - 1] := 2 * LPlane.screenright[TRendererDraw.viewheight - 2] - LPlane.screenright[TRendererDraw.viewheight - 3];
      LPlane.ds_zleft[TRendererDraw.viewheight - 1] := 2 * LPlane.ds_zleft[TRendererDraw.viewheight - 2] - LPlane.ds_zleft[TRendererDraw.viewheight - 3];
      LPlane.ds_zright[TRendererDraw.viewheight - 1] := 2 * LPlane.ds_zright[TRendererDraw.viewheight - 2] - LPlane.ds_zright[TRendererDraw.viewheight - 3];
    end;

  if LPlane.miny = 0 then
    if LPlane.maxy > 1 then
    begin
      LPlane.screenleft[0] := 2 * LPlane.screenleft[1] - LPlane.screenleft[2];
      LPlane.screenright[0] := 2 * LPlane.screenright[1] - LPlane.screenright[2];
      LPlane.ds_zleft[0] := 2 * LPlane.ds_zleft[1] - LPlane.ds_zleft[2];
      LPlane.ds_zright[0] := 2 * LPlane.ds_zright[1] - LPlane.ds_zright[2];
    end;

  SetLength(LSolutionI[0], 0);
  SetLength(LSolutionI, 0);

  result := LPlane;
end;

//==============================================================================
//
// R_VisSlopesFromSubsector
//
//==============================================================================
class procedure TRendererSlopes.R_VisSlopesFromSubsector(const ASsector: Psubsector_t);
var
  LSec: Psector_t;
begin
  LSec := ASsector.sector;
  if LSec.renderflags and SRF_SLOPEFLOOR <> 0 then
    floorslope := TRendererSlopesLocal.R_VisSlopeFromSubsector(ASsector, True)
  else
    floorslope := nil;
  if LSec.renderflags and SRF_SLOPECEILING <> 0 then
    ceilingslope := TRendererSlopesLocal.R_VisSlopeFromSubsector(ASsector, False)
  else
    ceilingslope := nil;
end;

end.
