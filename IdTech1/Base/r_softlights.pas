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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    Dynamic lights for OpenGL rendering (why not in software mode??)
//    LIGHTDEF lump parsing, light animation
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_softlights;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  DelphiDoom.DynLights.Intf;

type
  lightmappass_t = (lp_solid, lp_masked);

const
  MINLIGHTWIDTHFACTOR = 0;
  DEFLIGHTWIDTHFACTOR = 5;
  MAXLIGHTWIDTHFACTOR = 10;
  MINLMCOLORSENSITIVITY = 32;
  DEFLMCOLORSENSITIVITY = 128;
  MAXLMCOLORSENSITIVITY = 256;

const
  LIGHTMAPFADEOUT_LINEAR = 0;
  LIGHTMAPFADEOUT_CURVED = 1;
  LIGHTMAPFADEOUT_PERSIST = 2;
  LIGHTMAPFADEOUT_COSINE = 3;
  LIGHTMAPFADEOUT_SIGMOID = 4;
  NUMLIGHTMAPFADEOUTFUNCS = 5;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSoftLights = class sealed
  public
    // issue #277: the former unit variables, writable typed constants ({$J+} of Doom32.inc)
    const
      lightmapcolorintensity: integer = 128;
      lightwidthfactor: integer = 5;
      r_uselightmaps: boolean = true;
      r_lightmaponmasked: boolean = true;
      r_lightmapfadeoutfunc: integer = 0;
      r_lightmaponemitters: boolean = false;
  public
    //==============================================================================
    //
    // R_ConfigureSoftLights
    //
    // The records of the lights (IdTech1\DynLights) that R_MarkDLights reads.
    // The composition root calls it
    //
    //==============================================================================
    /// <summary>
    ///   Stores the render cache of the dynamic lights (the light records read by R_MarkDLights); called by the
    ///   composition root.
    /// </summary>
    class procedure R_ConfigureSoftLights(const ACache: IDynLightRenderCache); static;
    //==============================================================================
    //
    // R_MarkDLights
    //
    //==============================================================================
    /// <summary>
    ///   For mobj MO, once per rendered frame (renderValidCount), adds to the buffer of lights to draw each dynamic
    ///   light that its current state defines and that matches its type. A light is kept only if its squared distance
    ///   to the view is under MAXSQRLIGHTDISTANCE; world position, radius and distance are stored in the sort item.
    /// </summary>
    class procedure R_MarkDLights(const AMo: Pmobj_t); static;
    //==============================================================================
    //
    // R_AddAdditionalLights
    //
    //==============================================================================
    /// <summary>
    ///   Collects the dynamic lights of the frame: walks the blockmap blocks within MAXLIGHTRADIUS of the view and
    ///   calls R_MarkDLights for each mobj found there.
    /// </summary>
    class procedure R_AddAdditionalLights; static;
    //==============================================================================
    //
    // R_DrawLightsSingleThread
    //
    //==============================================================================
    /// <summary>
    ///   Draws the dynamic lights of the given PASS (normal or masked) in the calling thread: sets up the light
    ///   effects and the column drawer for the video mode, sorts the lights, computes their projections and draws
    ///   each one on the frame buffer.
    /// </summary>
    class procedure R_DrawLightsSingleThread(const APass: lightmappass_t); static;
    //==============================================================================
    //
    // R_DrawLightsMultiThread
    //
    //==============================================================================
    /// <summary>
    ///   Same as R_DrawLightsSingleThread for the given PASS but draws the lights with the worker threads
    ///   (MT_Iterate): every thread draws its own share of the columns of each light.
    /// </summary>
    class procedure R_DrawLightsMultiThread(const APass: lightmappass_t); static;
    //==============================================================================
    //
    // R_InitLightTexture
    //
    //==============================================================================
    /// <summary>
    ///   Builds the circular light texture (LIGHTTEXTURESIZE squared 32 bit values) and the per row lookup of its non
    ///   empty span. The brightness falls off with the distance from the center according to r_lightmapfadeoutfunc
    ///   (linear, curved, persist, sigmoid or cosine) and is scaled by lightmapcolorintensity.
    /// </summary>
    class procedure R_InitLightTexture; static;
    //==============================================================================
    //
    // R_ShutDownLightTexture
    //
    //==============================================================================
    /// <summary>
    ///   Frees the light texture built by R_InitLightTexture, if there is one.
    /// </summary>
    class procedure R_ShutDownLightTexture; static;
  end;


implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.X87,
{$ENDIF}
  d_delphi,
  Math,
  doomdef,
  m_fixed,
  mt_utils,
  p_local,
  p_setup,
  p_maputl,
  r_3dfloors,
  r_draw,
  r_dynlights,
  r_vislight,
  r_lights,
  r_main,
  r_defs,
  r_trans8,
  r_zbuffer,
  r_hires,
  tables,
  v_video,
  p_tick,
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.FixedMath,
{$ENDIF}
  z_zone;

const
  LIGHTTEXTURESIZE = 128;


const
  MAXLIGHTDISTANCE = 8192;
  MAXSQRLIGHTDISTANCE = MAXLIGHTDISTANCE * MAXLIGHTDISTANCE;


const
  MAXLIGHTRADIUS = 256 * FRACUNIT;


const
  DEPTHBUFFER_NEAR = $3FFF * FRACUNIT;
  DEPTHBUFFER_FAR = 256;


type
  lightparams_t = record
    lightsourcex: fixed_t;
    lightsourcey: fixed_t;
    lightsourcemo: Pmobj_t;
    lightplanez: fixed_t;
    r, g, b: byte;
    dl_iscale: fixed_t;
    dl_scale: fixed_t;
    dl_texturemid: fixed_t;
    dl_x: integer;
    dl_yl: integer;
    dl_yh: integer;
    centery: integer;
    db_min: Cardinal;
    db_max: Cardinal;
    db_dmin: Cardinal;
    db_dmax: Cardinal;
    dl_fracstep: fixed_t;
    dl_source32: PLongWordArray;
  end;
  Plightparams_t = ^lightparams_t;


const
  MAXLIGHTTHREADS = NUMEXECTHREADS;


type
  drawcolumnlightmap_t = procedure(const parms: Plightparams_t);


type
  precalc32op1_t = array[0..255] of integer;
  precalc32op1_p = ^precalc32op1_t;


type
  fastzbuf_t = record
    db: Pzbufferitem_t;
    next: integer;
  end;
  Pfastzbuf_t = ^fastzbuf_t;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSoftLightsLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (R_ConfigureSoftLights)
      soft_dynlights: IDynLightRenderCache = nil;
      old_lightmapcolorintensity: integer = -1;
      old_lightmapfadeoutfunc: integer = -1;
    class var
      lightexturelookup: array[0..LIGHTTEXTURESIZE - 1] of lpost_t;
      lighttexture: PLongWordArray;
      lcolumns: array[0..MAXLIGHTTHREADS - 1] of lightparams_t;
      drawcolumnlightmap: drawcolumnlightmap_t;
      precalc32op1A: array[0..255] of precalc32op1_p;
      precalc32op1_calced: boolean;
  public
    class function RIT_AddAdditionalLights(AMo: Pmobj_t): boolean; static;
    class function R_GetVisLightProjection(const AX, AY, AZ: fixed_t; const ARadius: fixed_t;
      const AColor: Cardinal; AMo: Pmobj_t): Pvislight_t; static;
    class procedure R_SortDlights; static;
    class procedure calc_precalc32op1; static;
    class function R_FastZBufferAt(const AX, AY: integer; const APfdb: Pfastzbuf_t): Pzbufferitem_t; static;
    class function ASM_CalcFactor(const ADividend, ADivisor: Cardinal): Cardinal; static;
{$IF DEFINED(CPUX86) AND DEFINED(DD_PASCAL_FIXED)}
      inline;
{$ENDIF}
    class procedure R_DrawColumnLightmap8(const AParms: Plightparams_t); static;
    class procedure R_DrawColumnLightmap8FF(const AParms: Plightparams_t); static;
    class procedure R_DrawColumnLightmap8Masked(const AParms: Plightparams_t); static;
    class procedure R_DrawColumnLightmap32(const AParms: Plightparams_t); static;
    class procedure R_DrawColumnLightmap32FF(const AParms: Plightparams_t); static;
    class procedure R_DrawColumnLightmap32Masked(const AParms: Plightparams_t); static;
    class procedure R_DrawVisLight(const APsl: Pdlsortitem_t; const AThreadid, ANumlthreads: integer); static;
    class procedure R_SetUpLightEffects(const APass: lightmappass_t); static;
    class function f2b(const AFf: float): byte; static;
    class procedure R_GetVisLightProjections; static;
    class procedure R_DrawLightSingleThread(const APsl: Pdlsortitem_t); static;
    class procedure R_DrawLightMultiThread(const APsl: Pdlsortitem_t; const AThreadid, ANumlthreads: integer); static;
    class function _DrawLightsMultiThread_thr(AP: iterator_p): integer; stdcall; static;
  end;

//==============================================================================
//
// R_ConfigureSoftLights
//
//==============================================================================
class procedure TRendererSoftLights.R_ConfigureSoftLights(const ACache: IDynLightRenderCache);
begin
  TRendererSoftLightsLocal.soft_dynlights := ACache;
end;

//==============================================================================
//
// R_InitLightTexture
//
//==============================================================================
class procedure TRendererSoftLights.R_InitLightTexture;
var
  LI, LJ: integer;
  LDist: double;
  LC: integer;

  function _sigmoid(const AX: integer): integer;
  var
    LF: single;
  begin
    if AX <= 75 then
      result := round(100 * AX / 75)
    else
    begin
      LF := (AX - 128) / 128 * 4.9065;
      result := TDelphiRoutines.ibetween(127 + trunc(164 * arctan(tanh(LF / 2)) + 0.778), -255, 255);
      result := TDelphiRoutines.ibetween(round(sqrt(255 * 255 - sqr(255 - result))), 0, 255);
    end;
  end;

begin
  if not Assigned(TRendererSoftLightsLocal.lighttexture) then
    TRendererSoftLightsLocal.lighttexture := PLongWordArray(TDelphiRoutines.malloc(LIGHTTEXTURESIZE * LIGHTTEXTURESIZE * SizeOf(Cardinal)));
  for LI := 0 to LIGHTTEXTURESIZE - 1 do
  begin
    TRendererSoftLightsLocal.lightexturelookup[LI].topdelta := MAXINT;
    TRendererSoftLightsLocal.lightexturelookup[LI].length := 0;
    for LJ := 0 to LIGHTTEXTURESIZE - 1 do
    begin
      LDist := sqrt(sqr(LI - (LIGHTTEXTURESIZE shr 1)) + sqr(LJ - (LIGHTTEXTURESIZE shr 1)));
      if LDist <= (LIGHTTEXTURESIZE shr 1) then
      begin
        inc(TRendererSoftLightsLocal.lightexturelookup[LI].length);
        LC := round(LDist * 512 / LIGHTTEXTURESIZE);
        if LC > 255 then
          LC := 0
        else if TRendererSoftLights.r_lightmapfadeoutfunc = LIGHTMAPFADEOUT_LINEAR then
          LC := 255 - LC
        else if TRendererSoftLights.r_lightmapfadeoutfunc = LIGHTMAPFADEOUT_CURVED then
          LC := TDelphiRoutines.ibetween(round(255 - LC * sqrt(LC) / 16), 0, 255)
        else if TRendererSoftLights.r_lightmapfadeoutfunc = LIGHTMAPFADEOUT_PERSIST then
          LC := TDelphiRoutines.ibetween(round(255 - LC * LC / 256), 0, 255)
        else if TRendererSoftLights.r_lightmapfadeoutfunc = LIGHTMAPFADEOUT_SIGMOID then
          LC := _sigmoid(255 - LC)
        else
          LC := TDelphiRoutines.ibetween(round(255 * cos(LC / 256 * pi / 2)), 0, 255);
        TRendererSoftLightsLocal.lighttexture[LI * LIGHTTEXTURESIZE + LJ] := LC * TRendererSoftLights.lightmapcolorintensity;
        if LJ < TRendererSoftLightsLocal.lightexturelookup[LI].topdelta then
          TRendererSoftLightsLocal.lightexturelookup[LI].topdelta := LJ;
      end
      else
        TRendererSoftLightsLocal.lighttexture[LI * LIGHTTEXTURESIZE + LJ] := 0;
    end;
  end;
end;

//==============================================================================
//
// R_ShutDownLightTexture
//
//==============================================================================
class procedure TRendererSoftLights.R_ShutDownLightTexture;
begin
  if Assigned(TRendererSoftLightsLocal.lighttexture) then
    TDelphiRoutines.memfree(pointer(TRendererSoftLightsLocal.lighttexture), LIGHTTEXTURESIZE * LIGHTTEXTURESIZE * SizeOf(Cardinal));
end;

//==============================================================================
//
// R_MarkDLights
//
//==============================================================================
class procedure TRendererSoftLights.R_MarkDLights(const AMo: Pmobj_t);
var
  LL: PGLDRenderLight;
  LI: integer;
  LDx, LDy, LDz: single;
  LXdist, LYdist, LZdist: single;
  LPsl: Pdlsortitem_t;
  LDlights: T2DNumberList;
begin
  if AMo.lightvalidcount = TRendererMain.rendervalidcount then
    exit;
  LDlights := AMo.state.dlights;
  if not Assigned(LDlights) then
    exit;
  AMo.lightvalidcount := TRendererMain.rendervalidcount;

  LXdist := (TRendererMain.viewx - AMo.x) / FRACUNIT;
  LYdist := (TRendererMain.viewy - AMo.y) / FRACUNIT;
  LZdist := (TRendererMain.viewz - AMo.z) / FRACUNIT;

  for LI := 0 to LDlights.Count - 1 do
    if (LDlights.Numbers[LI].num1 = AMo._type) or (LDlights.Numbers[LI].num1 = -1) then
    begin
      LL := TRendererSoftLightsLocal.soft_dynlights.GetLight(LDlights.Numbers[LI].num2, TTickState.LevelTime);
      if TRendererDynLights.numdlitems >= TRendererDynLights.realdlitems then
      begin
        TDelphiRoutines.realloc(pointer(TRendererDynLights.dlbuffer), TRendererDynLights.realdlitems * SizeOf(dlsortitem_t), (TRendererDynLights.realdlitems + 32) * SizeOf(dlsortitem_t));
        TRendererDynLights.realdlitems := TRendererDynLights.realdlitems + 32;
      end;

      LPsl := @TRendererDynLights.dlbuffer[TRendererDynLights.numdlitems];
      LPsl.l := LL;
      // Convert offset coordinates from LIGHTDEF lump
{$IFDEF CPUX86}
      LDx := LXdist - LL.x;
      LDy := LYdist - LL.z;
      LDz := LZdist - LL.y;
      LPsl.squaredist := LDx * LDx + LDy * LDy + LDz * LDz;
{$ELSE}
      // the same number as the 32 bit FPU (issue #40): it decides the order in which the lights are drawn
      LPsl.squaredist := TRendererX87.LightSquareDistance(LXdist, LYdist, LZdist, LL.x, LL.z, LL.y);
{$ENDIF}
      if LPsl.squaredist < MAXSQRLIGHTDISTANCE then
      begin
        LPsl.x := AMo.x + trunc(FRACUNIT * LL.x);
        LPsl.y := AMo.y + trunc(FRACUNIT * LL.z);
        LPsl.z := AMo.z + trunc(FRACUNIT * LL.y);
        LPsl.radius := trunc(LL.radius * FRACUNIT);
        LPsl.mo := AMo;
        inc(TRendererDynLights.numdlitems);
      end;
    end;
end;

//==============================================================================
//
// RIT_AddAdditionalLights
//
//==============================================================================
class function TRendererSoftLightsLocal.RIT_AddAdditionalLights(AMo: Pmobj_t): boolean;
begin
  TRendererSoftLights.R_MarkDLights(AMo);
  // keep checking
  result := true;
end;

//==============================================================================
//
// R_AddAdditionalLights
//
//==============================================================================
class procedure TRendererSoftLights.R_AddAdditionalLights;
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) + MAXLIGHTRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) - MAXLIGHTRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) + MAXLIGHTRADIUS - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) - MAXLIGHTRADIUS - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy + MAXLIGHTRADIUS - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy - MAXLIGHTRADIUS - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx + MAXLIGHTRADIUS - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx - MAXLIGHTRADIUS - TSetupBaseRoutines.bmaporgx);
  end;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TRendererSoftLightsLocal.RIT_AddAdditionalLights);
end;

//==============================================================================
//
// R_GetVisLightProjection
//
//==============================================================================
class function TRendererSoftLightsLocal.R_GetVisLightProjection(const AX, AY, AZ: fixed_t; const ARadius: fixed_t;
  const AColor: Cardinal; AMo: Pmobj_t): Pvislight_t;
var
  LTr_x: fixed_t;
  LTr_y: fixed_t;
  LGxt: fixed_t;
  LGyt: fixed_t;
  LTx: fixed_t;
  LTz: fixed_t;
  LXscale: fixed_t;
  LX1: integer;
  LX2: integer;
  LAn: angle_t;
  LDx, LDy: fixed_t;
begin
  result := nil;

  // transform the origin point
  LTr_x := AX - TRendererMain.viewx;
  LTr_y := AY - TRendererMain.viewy;

  LGxt := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos);
  LGyt := -TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);

  LTz := LGxt - LGyt;

  // thing is behind view plane?
  if LTz <= 4 * FRACUNIT then
    exit;

  LXscale := TEngineFixedRoutines.FixedDiv(TRendererMain.projection, LTz);
  if LXscale > DEPTHBUFFER_NEAR then
    LXscale := DEPTHBUFFER_NEAR;

  LGxt := -TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewsin);
  LGyt := TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewcos);
  LTx := -(LGyt + LGxt);

  // too far off the side?
  if abs(LTx) > 4 * LTz then
    exit;

  // calculate edges of the shape
  LTx := LTx - ARadius;
  LX1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx, LXscale));

  // off the right side?
  if LX1 > TRendererDraw.viewwidth then
    exit;

  LTx := LTx + 2 * ARadius;
  LX2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx, LXscale)) - 1;

  // off the left side
  if LX2 < 0 then
    exit;

  // OK, we have a valid vislight
  result := TRendererVisLight.R_NewVisLight;

  // store information in a vissprite
  result.scale := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LTz); // JVAL For correct aspect
  result.gx := AX;
  result.gy := AY;
  result.gz := AZ;
  result.mo := AMo;
  result.texturemid := AZ + ARadius - TRendererMain.viewz;
  result.xiscale := TEngineFixedRoutines.FixedDiv(FRACUNIT, LXscale);

  if LX1 <= 0 then
  begin
    result.x1 := 0;
    result.startfrac := result.xiscale * (result.x1 - LX1);
  end
  else
  begin
    result.x1 := LX1;
    result.startfrac := 0;
  end;
  if LX2 >= TRendererDraw.viewwidth then
    result.x2 := TRendererDraw.viewwidth - 1
  else
    result.x2 := LX2;

  // get depthbuffer range
  LAn := TRendererMain.R_PointToAngle(AX, AY);
  LAn := LAn shr ANGLETOFINESHIFT;
  LDx := TEngineFixedRoutines.FixedMul(ARadius, TEngineTableRoutines.finecosine[LAn]);
  LDy := TEngineFixedRoutines.FixedMul(ARadius, TEngineTableRoutines.finesine[LAn]);

  LTr_x := AX - TRendererMain.viewx + LDx;
  LTr_y := AY - TRendererMain.viewy + LDy;

  LGxt := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos);
  LGyt := -TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);

  LTz := LGxt - LGyt;

  if LTz <= 4 * FRACUNIT then
    result.dbmin := DEPTHBUFFER_NEAR
  else
  begin
    result.dbmin := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LTz);
    if result.dbmin > DEPTHBUFFER_NEAR then
      result.dbmin := DEPTHBUFFER_NEAR
    else if result.dbmin < 256 then
      result.dbmin := 256;
  end;

  LTr_x := AX - TRendererMain.viewx - LDx;
  LTr_y := AY - TRendererMain.viewy - LDy;

  LGxt := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos);
  LGyt := -TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);

  LTz := LGxt - LGyt;

  if LTz <= 4 * FRACUNIT then
    result.dbmax := DEPTHBUFFER_NEAR
  else
  begin
    result.dbmax := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LTz);
    if result.dbmax > DEPTHBUFFER_NEAR then
      result.dbmax := DEPTHBUFFER_NEAR
    else if result.dbmax < DEPTHBUFFER_FAR then
      result.dbmax := DEPTHBUFFER_FAR;
  end;
  if result.dbmax = result.dbmin then
  begin
    result.dbmax := result.scale + DEPTHBUFFER_FAR;
    if result.scale < 2 * DEPTHBUFFER_FAR then
      result.dbmin := DEPTHBUFFER_FAR
    else
      result.dbmin := result.scale - DEPTHBUFFER_FAR;
    result.dbdmin := DEPTHBUFFER_FAR;
    result.dbdmax := DEPTHBUFFER_FAR;
  end
  else
  begin
    result.dbdmin := result.scale - result.dbmin;
    result.dbdmax := result.dbmax - result.scale;
  end;

  result.color32 := AColor;
end;

//==============================================================================
//
//  R_SortDlights()
//  JVAL: Sort the dynamic lights according to square distance of view
//        (note: closer light is first!)
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_SortDlights;

  procedure qsort(AL, AR: Integer);
  var
    LI, LJ: Integer;
    LTmp: dlsortitem_t;
    LSquaredist: float;
  begin
    repeat
      LI := AL;
      LJ := AR;
      LSquaredist := TRendererDynLights.dlbuffer[(AL + AR) shr 1].squaredist;
      repeat
        while TRendererDynLights.dlbuffer[LI].squaredist < LSquaredist do
          inc(LI);
        while TRendererDynLights.dlbuffer[LJ].squaredist > LSquaredist do
          dec(LJ);
        if LI <= LJ then
        begin
          LTmp := TRendererDynLights.dlbuffer[LI];
          TRendererDynLights.dlbuffer[LI] := TRendererDynLights.dlbuffer[LJ];
          TRendererDynLights.dlbuffer[LJ] := LTmp;
          inc(LI);
          dec(LJ);
        end;
      until LI > LJ;
      if AL < LJ then
        qsort(AL, LJ);
      AL := LI;
    until LI >= AR;
  end;

begin
  if TRendererDynLights.numdlitems > 0 then
    qsort(0, TRendererDynLights.numdlitems - 1);
end;

//==============================================================================
//
// calc_precalc32op1
//
//==============================================================================
class procedure TRendererSoftLightsLocal.calc_precalc32op1;
var
  LI, LJ: integer;
begin
  if precalc32op1_calced then
    exit;

  precalc32op1A[0] := nil;
  for LJ := 1 to 255 do
  begin
    precalc32op1A[LJ] := TZoneRoutines.Z_Malloc(SizeOf(precalc32op1_t), PU_STATIC, nil);
    for LI := 0 to 255 do
      precalc32op1A[LJ][LI] := (255 - LI) * LJ;
  end;

  precalc32op1_calced := true;
end;

//==============================================================================
//
// R_FastZBufferAt
//
//==============================================================================
class function TRendererSoftLightsLocal.R_FastZBufferAt(const AX, AY: integer; const APfdb: Pfastzbuf_t): Pzbufferitem_t;
begin
  if APfdb.next >= AY then
  begin
    result := APfdb.db;
    exit;
  end;
  result := TRendererZBuffer.R_ZBufferAt(AX, AY);
  APfdb.db := result;
  if Assigned(result.seg) then
    APfdb.next := result.stop
  else
    APfdb.next := AY;
end;

//==============================================================================
//
// ASM_CalcFactor
//  Calculate  FRACUNIT - FixedDivLW(ADividend, ADivisor)
//  DD_PASCAL_FIXED (issue #276, see m_fixed): Pascal also at Win32
//
//==============================================================================
{$IF NOT DEFINED(CPUX86)}
class function TRendererSoftLightsLocal.ASM_CalcFactor(const ADividend, ADivisor: Cardinal): Cardinal;
begin
  result := TFixedMath.OneMinusDivideUnsigned(ADividend, ADivisor);
end;
{$ELSEIF DEFINED(DD_PASCAL_FIXED)}
class function TRendererSoftLightsLocal.ASM_CalcFactor(const ADividend, ADivisor: Cardinal): Cardinal;
begin
  // sub eax, FRACUNIT; neg eax: FRACUNIT - quotient, modulo 2^32
  result := Cardinal(FRACUNIT) - TEngineFixedRoutines.FixedDivLW(ADividend, ADivisor);
end;
{$ELSE}
class function TRendererSoftLightsLocal.ASM_CalcFactor(const ADividend, ADivisor: Cardinal): Cardinal; assembler;
asm
  push ebx
  mov ebx, eax
  shr ebx, $0e
  cmp edx, ebx
  jbe @@retmax
  mov ebx, edx
  cmp ebx, 0
  jne @@loop1
@@retmax:
  mov eax, MAXINT
  jmp @@exit
@@loop1:
  mov edx, eax
  sal eax, 16
  sar edx, 16
  idiv ebx
@@exit:
  sub eax, FRACUNIT
  neg eax
  pop ebx
end;
{$ENDIF}

//==============================================================================
//
// R_DrawColumnLightmap8
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap8(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFastzbuf: fastzbuf_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LDls: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDest: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LC: Cardinal;
  LRr, LGg, LBb: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawColumnLightmap8FF
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap8FF(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LDls: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDest: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LC: Cardinal;
  LRr, LGg, LBb: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
  LAbslightplanez: Integer;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;
  LAbslightplanez := abs(AParms.lightplanez);

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8FF_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawColumnLightmap8Masked
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap8Masked(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac, LFrac2: fixed_t;
  LFracstep: fixed_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDest: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LC: Cardinal;
  LRr, LGg, LBb: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
  LOkself: Boolean;
  LYl, LYh: integer;
  LCache: zbuffercolumncache_t;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;

  if TRendererSoftLights.r_lightmaponemitters then
    LOkself := True
  else if Assigned(AParms.lightsourcemo) then
    LOkself := AParms.lightsourcemo.flags4_ex and MF4_EX_SELFAPPLYINGLIGHT <> 0
  else
    LOkself := False;

  LFrac2 := LFrac + (LCount + 1) * LFracstep;
  LYl := AParms.dl_yh + 1;
  for LY := AParms.dl_yl to AParms.dl_yh do
  begin
    if LSource32[(Cardinal(LFrac) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)] = 0 then
      inc(LFrac, LFracstep)
    else
    begin
      LYl := LY;
      Break;
    end;
  end;
  LYh := LYl - 1;
  for LY := AParms.dl_yh downto LYl + 1 do
  begin
    if LSource32[(Cardinal(LFrac2) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)] = 0 then
      dec(LFrac2, LFracstep)
    else
    begin
      LYh := LY;
      Break;
    end;
  end;

  if LYh < LYl then
    exit;

  TRendererZBuffer.R_CreateZColumnCache(LDbmin, LX, LYl, LYh, @LCache);

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap8Masked_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawColumnLightmap32
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap32(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFastzbuf: fastzbuf_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LDls: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDestb: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawColumnLightmap32FF
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap32FF(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LDls: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDestb: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
  LAbslightplanez: Integer;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;
  LAbslightplanez := abs(AParms.lightplanez);

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32FF_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawColumnLightmap32Masked
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawColumnLightmap32Masked(const AParms: Plightparams_t);
var
  LCount, LX, LY: integer;
  LFrac, LFrac2: fixed_t;
  LFracstep: fixed_t;
  LDb: Pzbufferitem_t;
  LDepth: Cardinal;
  LDbmin, LDbmax, LDbrange: Cardinal;
  LDbdmin, LDbdmax: Cardinal;
  LFactor: fixed_t;
  LDfactor: fixed_t;
  LScale: fixed_t;
  LSeg: Pseg_t;
  LSkip: boolean;
  LSameseg: boolean;
  LDestb: PByte;
  LSource32: PLongWordArray;
  LPitch: integer;
  LTbl_r, LTbl_g, LTbl_b: precalc32op1_p;
  LTblflags: Byte;
  LOkself: Boolean;
  LYl, LYh: integer;
  LCache: zbuffercolumncache_t;
begin
  LCount := AParms.dl_yh - AParms.dl_yl;

  if LCount < 0 then
    exit;

  LFrac := AParms.dl_texturemid + (AParms.dl_yl - AParms.centery) * AParms.dl_iscale;
  LFracstep := AParms.dl_fracstep;

  LDbmin := AParms.db_min;
  LDbmax := AParms.db_max;
  LDbrange := LDbmax - LDbmin;
  LDbdmin := AParms.db_dmin;
  LDbdmax := AParms.db_dmax;
  LX := AParms.dl_x;
  LScale := AParms.dl_scale;
  LSeg := nil;
  LDfactor := 0;
  LSkip := false;
  LSameseg := false;
  LSource32 := AParms.dl_source32;

  if TRendererSoftLights.r_lightmaponemitters then
    LOkself := True
  else if Assigned(AParms.lightsourcemo) then
    LOkself := AParms.lightsourcemo.flags4_ex and MF4_EX_SELFAPPLYINGLIGHT <> 0
  else
    LOkself := False;

  LFrac2 := LFrac + (LCount + 1) * LFracstep;

  LYl := AParms.dl_yh + 1;
  for LY := AParms.dl_yl to AParms.dl_yh do
  begin
    if LSource32[(Cardinal(LFrac) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)] = 0 then
      inc(LFrac, LFracstep)
    else
    begin
      LYl := LY;
      Break;
    end;
  end;

  LYh := LYl - 1;
  for LY := AParms.dl_yh downto LYl + 1 do
  begin
    if LSource32[(Cardinal(LFrac2) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)] = 0 then
      dec(LFrac2, LFracstep)
    else
    begin
      LYh := LY;
      Break;
    end;
  end;

  if LYh < LYl then
    exit;

  TRendererZBuffer.R_CreateZColumnCache(LDbmin, LX, LYl, LYh, @LCache);

  LTbl_r := precalc32op1A[AParms.r];
  LTbl_g := precalc32op1A[AParms.g];
  LTbl_b := precalc32op1A[AParms.b];

  if Assigned(LTbl_r) then
    LTblflags := 1
  else
    LTblflags := 0;
  if Assigned(LTbl_g) then
    LTblflags := LTblflags or 2;
  if Assigned(LTbl_b) then
    LTblflags := LTblflags or 4;

  case LTblflags of
    1:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    2:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    3:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$UNDEF TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    4:
      begin
        {$UNDEF TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    5:
      begin
        {$DEFINE TBL_R}
        {$UNDEF TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    6:
      begin
        {$UNDEF TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
    7:
      begin
        {$DEFINE TBL_R}
        {$DEFINE TBL_G}
        {$DEFINE TBL_B}
        {$I R_DrawColumnLightmap32Masked_Main.inc}
      end;
  end;
end;

//==============================================================================
//
// R_DrawVisLight
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawVisLight(const APsl: Pdlsortitem_t; const AThreadid, ANumlthreads: integer);
var
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LVis: Pvislight_t;
  LW: float;
  LSpryscale: fixed_t;
  LLtopscreen: fixed_t;
  LTexturecolumn: integer;
  LLtopdelta: integer;
  LLlength: integer;
  LTopscreen: int64;
  LBottomscreen: int64;
  LLcolumn: Plightparams_t;
begin
  LVis := APsl.vis;
{$IFDEF CPUX86}
  LW := 2 * APsl.l.radius * TRendererSoftLights.lightwidthfactor / DEFLIGHTWIDTHFACTOR;
  LFracstep := trunc(LVis.xiscale * LIGHTTEXTURESIZE / LW);
  LFrac := trunc(LVis.startfrac * LIGHTTEXTURESIZE / LW) + LFracstep * AThreadid;
  LFracstep := LFracstep * ANumlthreads;
  LSpryscale := trunc(LVis.scale * LW / LIGHTTEXTURESIZE);
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  LW := TRendererX87.LightWidth(APsl.l.radius, TRendererSoftLights.lightwidthfactor, DEFLIGHTWIDTHFACTOR);
  LFracstep := TX87Double.TruncQuotient(LVis.xiscale * LIGHTTEXTURESIZE, LW);
  LFrac := TX87Double.TruncQuotient(LVis.startfrac * LIGHTTEXTURESIZE, LW) + LFracstep * AThreadid;
  LFracstep := LFracstep * ANumlthreads;
  LSpryscale := TX87Double.TruncMulDivide(LW, LVis.scale, LIGHTTEXTURESIZE);
{$ENDIF}
  LLcolumn := @lcolumns[AThreadid];
  LLcolumn.lightsourcex := APsl.x;
  LLcolumn.lightsourcey := APsl.y;
  LLcolumn.lightplanez := APsl.z - TRendererMain.viewz;
  LLcolumn.lightsourcemo := APsl.mo;
  LLcolumn.dl_iscale := TEngineFixedRoutines.FixedDivEx(FRACUNIT, LSpryscale);
  LLcolumn.dl_fracstep := TEngineFixedRoutines.FixedDivEx(FRACUNIT, LSpryscale);
  LLcolumn.dl_scale := LVis.scale;
  LLtopscreen := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(LVis.texturemid, LVis.scale);

  LLcolumn.db_min := LVis.dbmin;
  LLcolumn.db_max := LVis.dbmax;
  LLcolumn.db_dmin := LVis.dbdmin;
  LLcolumn.db_dmax := LVis.dbdmax;

  LLcolumn.r := (LVis.color32 shr 16) and $FF;
  LLcolumn.g := (LVis.color32 shr 8) and $FF;
  LLcolumn.b := LVis.color32 and $FF;

  LLcolumn.dl_x := LVis.x1 + AThreadid;

  while LLcolumn.dl_x <= LVis.x2 do
  begin
    LTexturecolumn := (Cardinal(LFrac) shr FRACBITS) and (LIGHTTEXTURESIZE - 1);
    LLtopdelta := lightexturelookup[LTexturecolumn].topdelta;
    LLlength := lightexturelookup[LTexturecolumn].length;
    LLcolumn.dl_source32 := @lighttexture[LTexturecolumn * LIGHTTEXTURESIZE + LLtopdelta];
    LTopscreen := LLtopscreen + int64(LSpryscale) * int64(LLtopdelta);
    LBottomscreen := LTopscreen + int64(LSpryscale) * int64(LLlength);

    LLcolumn.dl_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
    LLcolumn.dl_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
    LLcolumn.centery := LLcolumn.dl_yl div 2 + LLcolumn.dl_yh div 2;
    LLcolumn.dl_texturemid := (LLcolumn.centery - LLcolumn.dl_yl) * LLcolumn.dl_iscale;

    if LLcolumn.dl_yh >= TRendererDraw.viewheight then
      LLcolumn.dl_yh := TRendererDraw.viewheight - 1;
    if LLcolumn.dl_yl < 0 then
      LLcolumn.dl_yl := 0;

    drawcolumnlightmap(LLcolumn);
    LFrac := LFrac + LFracstep;
    inc(LLcolumn.dl_x, ANumlthreads);
  end;
end;

//==============================================================================
//
// R_SetUpLightEffects
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_SetUpLightEffects(const APass: lightmappass_t);
begin
  TRendererSoftLights.lightmapcolorintensity := TDelphiRoutines.ibetween(TRendererSoftLights.lightmapcolorintensity, MINLMCOLORSENSITIVITY, MAXLMCOLORSENSITIVITY);
  TRendererSoftLights.lightwidthfactor := TDelphiRoutines.ibetween(TRendererSoftLights.lightwidthfactor, MINLIGHTWIDTHFACTOR, MAXLIGHTWIDTHFACTOR);
  TRendererSoftLights.r_lightmapfadeoutfunc := TDelphiRoutines.ibetween(TRendererSoftLights.r_lightmapfadeoutfunc, 0, NUMLIGHTMAPFADEOUTFUNCS - 1);
  if (old_lightmapcolorintensity <> TRendererSoftLights.lightmapcolorintensity) or (old_lightmapfadeoutfunc <> TRendererSoftLights.r_lightmapfadeoutfunc) then
  begin
    old_lightmapcolorintensity := TRendererSoftLights.lightmapcolorintensity;
    old_lightmapfadeoutfunc := TRendererSoftLights.r_lightmapfadeoutfunc;
    TRendererSoftLights.R_InitLightTexture;
  end;
  calc_precalc32op1;
  if APass = lp_masked then
  begin
    if TRendererHires.videomode = vm32bit then
      drawcolumnlightmap := R_DrawColumnLightmap32Masked
    else
      drawcolumnlightmap := R_DrawColumnLightmap8Masked;
  end
  else
  begin
    if TRenderer3dFloors.lastvisplane3d = 0 then
    begin
      if TRendererHires.videomode = vm32bit then
        drawcolumnlightmap := R_DrawColumnLightmap32
      else
        drawcolumnlightmap := R_DrawColumnLightmap8;
    end
    else
    begin
      if TRendererHires.videomode = vm32bit then
        drawcolumnlightmap := R_DrawColumnLightmap32FF
      else
        drawcolumnlightmap := R_DrawColumnLightmap8FF;
    end
  end;
end;

//==============================================================================
//
// f2b
//
//==============================================================================
class function TRendererSoftLightsLocal.f2b(const AFf: float): byte;
var
  LIi: integer;
begin
  LIi := trunc(AFf * 256);
  if LIi <= 0 then
    result := 0
  else if LIi >= 255 then
    result := 255
  else
    result := LIi;
end;

//==============================================================================
//
// R_GetVisLightProjections
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_GetVisLightProjections;
var
  LI: integer;
  LPsl: Pdlsortitem_t;
  LC: Cardinal;
begin
  if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
  begin
    for LI := TRendererDynLights.numdlitems - 1 downto 0 do
    begin
      LPsl := @TRendererDynLights.dlbuffer[LI];
      LPsl.vis := R_GetVisLightProjection(LPsl.x, LPsl.y, LPsl.z, LPsl.radius * TRendererSoftLights.lightwidthfactor div DEFLIGHTWIDTHFACTOR, $FFFFFF, LPsl.mo);
    end;
  end
  else
  begin
    for LI := TRendererDynLights.numdlitems - 1 downto 0 do
    begin
      LPsl := @TRendererDynLights.dlbuffer[LI];
      LC := f2b(LPsl.l.b) + f2b(LPsl.l.g) shl 8 + f2b(LPsl.l.r) shl 16;
      LPsl.vis := R_GetVisLightProjection(LPsl.x, LPsl.y, LPsl.z, LPsl.radius * TRendererSoftLights.lightwidthfactor div DEFLIGHTWIDTHFACTOR, LC, LPsl.mo);
    end;
  end;
end;

//==============================================================================
//
// R_DrawLightSingleThread
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawLightSingleThread(const APsl: Pdlsortitem_t);
begin
  if Assigned(APsl.vis) then
    R_DrawVisLight(APsl, 0, 1);
end;

//==============================================================================
//
// R_DrawLightsSingleThread
//
//==============================================================================
class procedure TRendererSoftLights.R_DrawLightsSingleThread(const APass: lightmappass_t);
var
  LI: integer;
begin
  TRendererSoftLightsLocal.R_SetUpLightEffects(APass);
  TRendererSoftLightsLocal.R_SortDlights;
  TRendererSoftLightsLocal.R_GetVisLightProjections;
  for LI := 0 to TRendererDynLights.numdlitems - 1 do
    TRendererSoftLightsLocal.R_DrawLightSingleThread(@TRendererDynLights.dlbuffer[LI]);
end;

//==============================================================================
//
// R_DrawLightMultiThread
//
//==============================================================================
class procedure TRendererSoftLightsLocal.R_DrawLightMultiThread(const APsl: Pdlsortitem_t; const AThreadid, ANumlthreads: integer);
begin
  if Assigned(APsl.vis) then
    R_DrawVisLight(APsl, AThreadid, ANumlthreads);
end;

//==============================================================================
//
// _DrawLightsMultiThread_thr
//
//==============================================================================
class function TRendererSoftLightsLocal._DrawLightsMultiThread_thr(AP: iterator_p): integer; stdcall;
var
  LI: integer;
begin
  for LI := 0 to TRendererDynLights.numdlitems - 1 do
    R_DrawLightMultiThread(@TRendererDynLights.dlbuffer[LI], AP.idx, AP.numidxs);
  result := 0;
end;

//==============================================================================
//
// R_DrawLightsMultiThread
//
//==============================================================================
class procedure TRendererSoftLights.R_DrawLightsMultiThread(const APass: lightmappass_t);
begin
  TRendererSoftLightsLocal.R_SetUpLightEffects(APass);
  TRendererSoftLightsLocal.R_SortDlights;
  TRendererSoftLightsLocal.R_GetVisLightProjections;
  TWorkerRoutines.MT_Iterate(@TRendererSoftLightsLocal._DrawLightsMultiThread_thr, nil);
end;

end.

