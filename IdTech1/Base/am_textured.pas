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
//   Textured AutoMap.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit am_textured;

interface

uses
  DelphiDoom.Automap.Types;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TAutomapTextured = class sealed
  public
    //==============================================================================
    //
    // AM_setSubSectorDrawFuncs
    //
    //==============================================================================
    class procedure AM_setSubSectorDrawFuncs; static;
    //==============================================================================
    //
    // AM_drawSubSectors
    //
    // AWindow: the window on the map of IdTech1\Automap, read once for the frame
    //
    //==============================================================================
    class procedure AM_drawSubSectors(const AWindow: TAutomapWindow); static;
    //==============================================================================
    //
    // AM_InitTextured
    //
    //==============================================================================
    class procedure AM_InitTextured; static;
    //==============================================================================
    //
    // AM_ShutDownTextured
    //
    //==============================================================================
    class procedure AM_ShutDownTextured; static;
  end;


implementation

uses
  d_delphi,
  doomdef,
  doomdata,
  am_map,
  DelphiDoom.Automap.Rotation,
  DelphiDoom.Automap.Transform,
{$IFNDEF OPENGL}
  i_system,
  i_threads,
  r_hires,
  r_draw,
  r_trans8,
  r_flatinfo,
  w_wad,
  z_zone,
{$ELSE}
  r_precalc,
  gl_automap,
{$ENDIF}
  r_data,
  r_defs,
  r_main,
  p_setup,
  m_fixed,
  tables;

type
  drawpoint_t = record
    x, y: integer;
  end;

  drawtriangle_t = array[0..2] of drawpoint_t;

{$IFNDEF OPENGL}
  drawsegfunc_t = procedure(const xx, yy, cc: integer; const amcolormap: pointer);

const
  MAXDSSTHREADS = 14;
{$ENDIF}

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TAutomapTexturedData = class sealed
  public
{$IFNDEF OPENGL}
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      numdssthreads: integer = 1;
{$ENDIF}
    class var
{$IFNDEF OPENGL}
      drawsegfunc: drawsegfunc_t;
{$ENDIF}
      pla, pla2: angle_t;
      plx, ply: fixed_t;
      amsin, amcos: fixed_t;
      f_mx: integer;
      amvalidcount: integer;
{$IFNDEF OPENGL}
      dssthreads: array[0..MAXDSSTHREADS - 2] of TDThread;
{$ENDIF}
  end;

type
  seg_ap3 = array[0..2] of Pseg_t;


type
  dssparams_t = record
    minx, maxx: integer;
    // the window on the map, the same for all the threads
    window: TAutomapWindow;
  end;
  dssparams_p = ^dssparams_t;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TAutomapTexturedLocal = class sealed
  public
{$IFNDEF OPENGL}
    class procedure AM_DrawSeg8(xx, yy, cc: integer; const amcolormap: PByteArray); static;
    class procedure AM_DrawSeg8Transparent(xx, yy, cc: integer; const amcolormap: PByteArray); static;
    class procedure AM_DrawSeg32(xx, yy, cc: integer; const amcolormap: PLongWordArray); static;
    class procedure AM_DrawSeg32Transparent(xx, yy, cc: integer; const amcolormap: PLongWordArray); static;
{$ENDIF}
{$IFNDEF OPENGL}
    class procedure AM_DecodeUV(var xx, yy: integer; const sz: integer); static;
    class procedure AM_DecodeAngleUV(var xx, yy: integer; const sz: integer;
      const fangx, fangy, fangsin, fangcos: fixed_t); static;
{$ENDIF}
    class procedure AM_DrawTexturedTriangle(const lst: seg_ap3; const lump: integer; const sec: Psector_t;
      const aminx, amaxx: integer; const
{$IFDEF OPENGL}lightlevel: integer
{$ELSE}amcolormap: pointer
{$ENDIF};
      const window: TAutomapWindow); static;
    class function AM_dodrawSubSectors(parms: dssparams_p): integer; static;
{$IFNDEF OPENGL}stdcall;
{$ENDIF}
  end;

{$IFNDEF OPENGL}

//==============================================================================
//
// AM_DrawSeg8
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg8(xx, yy, cc: integer; const amcolormap: PByteArray);
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if yy <= TRendererDraw.viewwindowy then
      exit;
    if yy >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if xx <= TRendererDraw.viewwindowx then
      exit;
    if xx >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  TAutomapRoutines.fb[yy * TAutomapRoutines.f_w + xx] := amcolormap[cc];
end;

//==============================================================================
//
// AM_DrawSeg8Transparent
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg8Transparent(xx, yy, cc: integer; const amcolormap: PByteArray);
var
  b: PByte;
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if yy <= TRendererDraw.viewwindowy then
      exit;
    if yy >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if xx <= TRendererDraw.viewwindowx then
      exit;
    if xx >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  b := @TAutomapRoutines.fb[yy * TAutomapRoutines.f_w + xx];
  b^ := TRendererTrans8.averagetrans8table[b^ shl 8 + amcolormap[cc]];
end;

//==============================================================================
//
// AM_DrawSeg32
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg32(xx, yy, cc: integer; const amcolormap: PLongWordArray);
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if yy <= TRendererDraw.viewwindowy then
      exit;
    if yy >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if xx <= TRendererDraw.viewwindowx then
      exit;
    if xx >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  TAutomapRoutines.fb32[yy * TAutomapRoutines.f_w + xx] := amcolormap[cc];
end;

//==============================================================================
//
// AM_DrawSeg32Transparent
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg32Transparent(xx, yy, cc: integer; const amcolormap: PLongWordArray);
var
  pl: PLongWord;
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if yy <= TRendererDraw.viewwindowy then
      exit;
    if yy >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if xx <= TRendererDraw.viewwindowx then
      exit;
    if xx >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  pl := @TAutomapRoutines.fb32[yy * TAutomapRoutines.f_w + xx];
  pl^ := TRendererHires.R_ColorMean(pl^, amcolormap[cc]);
end;
{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
//
// AM_DecodeUV
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DecodeUV(var xx, yy: integer; const sz: integer);
var
  tmpx: fixed_t;
begin
  if TAutomapRoutines.allowautomaprotate then
  begin
    tmpx := TAutomapTexturedData.plx +
      TEngineFixedRoutines.FixedMul(xx - TAutomapTexturedData.plx, TAutomapTexturedData.amcos) -
      TEngineFixedRoutines.FixedMul(yy - TAutomapTexturedData.ply, TAutomapTexturedData.amsin);

    yy := TAutomapTexturedData.ply +
      TEngineFixedRoutines.FixedMul(xx - TAutomapTexturedData.plx, TAutomapTexturedData.amsin) +
      TEngineFixedRoutines.FixedMul(yy - TAutomapTexturedData.ply, TAutomapTexturedData.amcos);

    xx := tmpx;
  end;
  yy := sz - (yy div MAPUNIT) and sz;
  xx := (xx div MAPUNIT) and sz;
end;

//==============================================================================
//
// AM_DecodeAngleUV
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DecodeAngleUV(var xx, yy: integer; const sz: integer;
  const fangx, fangy, fangsin, fangcos: fixed_t);
var
  tmpx: fixed_t;
begin
  if TAutomapRoutines.allowautomaprotate then
  begin
    tmpx := TAutomapTexturedData.plx +
      TEngineFixedRoutines.FixedMul(xx - TAutomapTexturedData.plx, TAutomapTexturedData.amcos) -
      TEngineFixedRoutines.FixedMul(yy - TAutomapTexturedData.ply, TAutomapTexturedData.amsin);

    yy := TAutomapTexturedData.ply +
      TEngineFixedRoutines.FixedMul(xx - TAutomapTexturedData.plx, TAutomapTexturedData.amsin) +
      TEngineFixedRoutines.FixedMul(yy - TAutomapTexturedData.ply, TAutomapTexturedData.amcos);

    xx := tmpx;
  end;

  tmpx := fangx +
    TEngineFixedRoutines.FixedMul(xx - fangx, fangcos) -
    TEngineFixedRoutines.FixedMul(yy - fangy, fangsin);

  yy := fangy +
    TEngineFixedRoutines.FixedMul(xx - fangx, fangsin) +
    TEngineFixedRoutines.FixedMul(yy - fangy, fangcos);

  xx := tmpx;

  yy := sz - (yy div MAPUNIT) and sz;
  xx := (xx div MAPUNIT) and sz;
end;
{$ENDIF}

//==============================================================================
//
// AM_DrawTexturedTriangle
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawTexturedTriangle(const lst: seg_ap3; const lump: integer; const sec: Psector_t;
  const aminx, amaxx: integer; const
{$IFDEF OPENGL}lightlevel: integer
{$ELSE}amcolormap: pointer
{$ENDIF};
  const window: TAutomapWindow);
{$IFNDEF OPENGL}
var
  data: PByteArray;
  flat_width: integer;
  flat: integer;
  fang: angle_t;
  fangx, fangy: fixed_t;
  fangsin, fangcos: fixed_t;

  procedure fillLeftFlatTriangle(v1, v2, v3: drawpoint_t);
  var
    invslope1, invslope2: fixed_t;
    cury1, cury2: fixed_t;
    i, j: integer;
    v: drawpoint_t;
    du, dv: integer;
    iup: integer;
    idown: integer;
    jup: integer;
    jdown: integer;
    xx, yy: integer;
  begin
    if v2.y > v3.y then
    begin
      v := v3;
      v3 := v2;
      v2 := v;
    end;
    invslope1 := Round((v2.y - v1.y) / (v2.x - v1.x) * FRACUNIT);
    invslope2 := Round((v3.y - v1.y) / (v3.x - v1.x) * FRACUNIT);

    cury1 := v1.y * FRACUNIT;
    cury2 := cury1;

    iup := v2.x;
    if iup >= amaxx then
      iup := amaxx - 1;
    idown := v1.x;
    if idown < aminx then
    begin
      idown := aminx;
      cury1 := cury1 + (idown - v1.x) * invslope1;
      cury2 := cury2 + (idown - v1.x) * invslope2;
    end;

    xx := (idown - TAutomapRoutines.f_x) * window.ScaleFrameToMap + window.MapX;
    for i := idown to iup do
    begin
      jup := cury2 div FRACUNIT + 1;
      if jup >= 0 then
      begin
        if jup >= TAutomapTexturedData.f_mx then
          jup := TAutomapTexturedData.f_mx - 1;
        jdown := cury1 div FRACUNIT;
        if jdown < 0 then
          jdown := 0;

        yy := window.MapY - (jdown - TAutomapRoutines.f_y - TAutomapTexturedData.f_mx) * window.ScaleFrameToMap;
        for j := jdown to jup do
        begin
          du := xx;
          dv := yy;
          if fang <> 0 then
            AM_DecodeAngleUV(du, dv, flat_width - 1, fangx, fangy, fangsin, fangcos)
          else
            AM_DecodeUV(du, dv, flat_width - 1);
{$IFDEF DOOM_OR_STRIFE}
          if sec.floor_xoffs <> 0 then
            du := (du + (sec.floor_xoffs div FRACUNIT)) and (flat_width - 1);
          if sec.floor_yoffs <> 0 then
            dv := (dv + (sec.floor_yoffs div FRACUNIT)) and (flat_width - 1);
{$ENDIF}
          TAutomapTexturedData.drawsegfunc(i, j, data[du + dv * flat_width], amcolormap);
          yy := yy - window.ScaleFrameToMap;
        end;
      end;
      cury1 := cury1 + invslope1;
      cury2 := cury2 + invslope2;
      xx := xx + window.ScaleFrameToMap;
    end;
  end;

  procedure fillRightFlatTriangle(v1, v2, v3: drawpoint_t);
  var
    invslope1, invslope2: fixed_t;
    cury1, cury2: fixed_t;
    i, j: integer;
    v: drawpoint_t;
    du, dv: integer;
    idown: integer;
    iup: integer;
    jup: integer;
    jdown: integer;
    xx, yy: integer;
  begin
    if v2.y < v1.y then
    begin
      v := v2;
      v2 := v1;
      v1 := v;
    end;
    invslope1 := Round((v3.y - v1.y) / (v3.x - v1.x) * FRACUNIT);
    invslope2 := Round((v3.y - v2.y) / (v3.x - v2.x) * FRACUNIT);

    cury1 := v3.y * FRACUNIT;
    cury2 := cury1;

    idown := v1.x + 1;
    if idown < aminx then
      idown := aminx;

    iup := v3.x;
    if iup >= amaxx then
    begin
      iup := amaxx - 1;
      cury1 := cury1 - (v3.x - iup) * invslope1;
      cury2 := cury2 - (v3.x - iup) * invslope2;
    end;

    xx := (iup - TAutomapRoutines.f_x) * window.ScaleFrameToMap + window.MapX;
    for i := iup downto idown do
    begin
      cury1 := cury1 - invslope1;
      cury2 := cury2 - invslope2;

      jup := cury2 div FRACUNIT + 1;
      if jup >= 0 then
      begin
        if jup >= TAutomapTexturedData.f_mx then
          jup := TAutomapTexturedData.f_mx - 1;
        jdown := cury1 div FRACUNIT;
        if jdown < 0 then
          jdown := 0;

        yy := window.MapY - (jdown - TAutomapRoutines.f_y - TAutomapTexturedData.f_mx) * window.ScaleFrameToMap;
        for j := jdown to jup do
        begin
          du := xx;
          dv := yy;
          if fang <> 0 then
            AM_DecodeAngleUV(du, dv, flat_width - 1, fangx, fangy, fangsin, fangcos)
          else
            AM_DecodeUV(du, dv, flat_width - 1);
{$IFDEF DOOM_OR_STRIFE}
          if sec.floor_xoffs <> 0 then
            du := (du + (sec.floor_xoffs div FRACUNIT)) and (flat_width - 1);
          if sec.floor_yoffs <> 0 then
            dv := (dv + (sec.floor_yoffs div FRACUNIT)) and (flat_width - 1);
{$ENDIF}
          TAutomapTexturedData.drawsegfunc(i, j, data[du + dv * flat_width], amcolormap);
          yy := yy - window.ScaleFrameToMap;
        end;
      end;
      xx := xx - window.ScaleFrameToMap;
    end;
  end;
{$ENDIF}
var
  v1, v2, v3
{$IFNDEF OPENGL}, v4
{$ENDIF}: drawpoint_t;
{$IFDEF OPENGL}
  tmpuv, du0, dv0, du1, dv1, du2, dv2: integer;
  clight: Cardinal;
{$ENDIF}
  t: drawtriangle_t;
  v: Pvertex_t;
  i: integer;
begin
  v := lst[0].v1;
  t[0].x := v.x div FRACTOMAPUNIT;
  t[0].y := v.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  du0 := -v.y;
  dv0 := v.x;
{$ENDIF}
  v := lst[1].v1;
  t[1].x := v.x div FRACTOMAPUNIT;
  t[1].y := v.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  du1 := -v.y;
  dv1 := v.x;
{$ENDIF}
  v := lst[2].v1;
  t[2].x := v.x div FRACTOMAPUNIT;
  t[2].y := v.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  du2 := -v.y;
  dv2 := v.x;
{$ENDIF}
  for i := 0 to 2 do
  begin
    if TAutomapRoutines.allowautomaprotate then
      TAutomapRotation.Rotate(t[i].x, t[i].y, TAutomapTexturedData.pla2, TAutomapTexturedData.plx, TAutomapTexturedData.ply);
    t[i].x := TAutomapTransform.MapToFrameX(window, t[i].x);
    t[i].y := TAutomapTransform.MapToFrameY(window, t[i].y);
  end;

  if t[1].x < t[0].x then
  begin
    v1 := t[1];
    t[1] := t[0];
    t[0] := v1;
{$IFDEF OPENGL}
    tmpuv := du1;
    du1 := du0;
    du0 := tmpuv;
    tmpuv := dv1;
    dv1 := dv0;
    dv0 := tmpuv;
{$ENDIF}
  end;

  if t[2].x < t[1].x then
  begin
    v1 := t[2];
    t[2] := t[1];
    t[1] := v1;
{$IFDEF OPENGL}
    tmpuv := du2;
    du2 := du1;
    du1 := tmpuv;
    tmpuv := dv2;
    dv2 := dv1;
    dv1 := tmpuv;
{$ENDIF}
  end;

  if t[1].x < t[0].x then
  begin
    v1 := t[1];
    t[1] := t[0];
    t[0] := v1;
{$IFDEF OPENGL}
    tmpuv := du1;
    du1 := du0;
    du0 := tmpuv;
    tmpuv := dv1;
    dv1 := dv0;
    dv0 := tmpuv;
{$ENDIF}
  end;

  if t[2].x < aminx then
    Exit;

  if t[0].x >= amaxx then
    Exit;

  if t[0].y < 0 then
    if t[1].y < 0 then
      if t[2].y < 0 then
        Exit;

  if t[0].y >= TAutomapTexturedData.f_mx then
    if t[1].y >= TAutomapTexturedData.f_mx then
      if t[2].y >= TAutomapTexturedData.f_mx then
        Exit;

  v1 := t[0];
  v2 := t[1];
  v3 := t[2];

{$IFNDEF OPENGL}
  flat := sec.floorpic;

  if TRendererData.flats[TRendererData.flats[flat].translation].size <= 0 then
    flat_width := 64
  else
    flat_width := dsscalesize[TRendererData.flats[TRendererData.flats[flat].translation].size].flatsize;

  fang := sec.floorangle;
  if fang <> 0 then
  begin
    fangx := sec.flooranglex div FRACTOMAPUNIT;
    fangy := sec.floorangley div FRACTOMAPUNIT;
    fangsin := TEngineTableRoutines.fixedsine[(ANGLE_MAX - fang) shr FRACBITS];
    fangcos := TEngineTableRoutines.fixedcosine[(ANGLE_MAX - fang) shr FRACBITS];
  end;

  data := TWadRoutines.W_CacheLumpNum(lump, PU_LEVEL);

  if v2.x = v3.x then
  begin
    fillLeftFlatTriangle(v1, v2, v3);
    Exit;
  end;

  if v1.x = v2.x then
  begin
    fillRightFlatTriangle(v1, v2, v3);
    Exit;
  end;

  v4.y := round(v1.y + ((v2.x - v1.x) / (v3.x - v1.x)) * (v3.y - v1.y));
  v4.x := v2.x;

  fillLeftFlatTriangle(v1, v2, v4);
  fillRightFlatTriangle(v2, v4, v3);
{$ELSE}
  clight := TRendererPrecalc.precal8_tolong[TDelphiRoutines.ibetween(lightlevel, 0, 255)];

  TGlAutomapRoutines.gld_AddAutomapTriangle(
    v1.x, v1.y, du0, dv0,
    v2.x, v2.y, du1, dv1,
    v3.x, v3.y, du2, dv2,
    clight,
    lump,
    sec
  );
{$ENDIF}
end;

//==============================================================================
//
// AM_setSubSectorDrawFuncs
//
//==============================================================================
class procedure TAutomapTextured.AM_setSubSectorDrawFuncs;
begin
{$IFNDEF OPENGL}
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if TRendererHires.videomode = vm32bit then
      TAutomapTexturedData.drawsegfunc := @TAutomapTexturedLocal.AM_DrawSeg32Transparent
    else
      TAutomapTexturedData.drawsegfunc := @TAutomapTexturedLocal.AM_DrawSeg8Transparent;
  end
  else
  begin
    if TRendererHires.videomode = vm32bit then
      TAutomapTexturedData.drawsegfunc := @TAutomapTexturedLocal.AM_DrawSeg32
    else
      TAutomapTexturedData.drawsegfunc := @TAutomapTexturedLocal.AM_DrawSeg8;
  end;
{$ENDIF}
end;

//==============================================================================
//
// AM_dodrawSubSectors
//
//==============================================================================
class function TAutomapTexturedLocal.AM_dodrawSubSectors(parms: dssparams_p): integer;
{$IFNDEF OPENGL}stdcall;
{$ENDIF}
var
  i, j: integer;
  ssector: Psubsector_t;
  seg: Pseg_t;
  lst: seg_ap3;
  drawit: boolean;
  wasdrawned: boolean;
  lump: integer;
{$IFDEF OPENGL}
  lightlevel: integer;
{$ELSE}
  cmap: integer;
  amcolormap: pointer;
{$ENDIF}
begin
  for i := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    ssector := @TSetupBaseRoutines.subsectors[i];

    if ssector.numlines < 3 then
      continue;

    if ssector.sector.renderflags and SRF_HIDDEN <> 0 then
      continue;

    if TAutomapRoutines.am_cheating <> 0 then
      drawit := true
    else
    begin
      drawit := false;
      seg := @TSetupBaseRoutines.segs[ssector.firstline];
      for j := 0 to ssector.numlines - 1 do
      begin
        if not seg.miniseg then
          if seg.linedef.flags and ML_MAPPED <> 0 then
          begin
            drawit := True;
            Break;
          end;
        inc(seg);
      end;
    end;

    if drawit then
    begin
{$IFDEF OPENGL}
      lightlevel := ssector.sector.lightlevel;
{$ELSE}
      cmap := (ssector.sector.lightlevel) div 8;
      if cmap > 31 then
        cmap := 31
      else if cmap < 0 then
        cmap := 0;
      if ssector.sector.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        if TRendererHires.videomode = vm32bit then
          amcolormap := @TRendererData.fog_colormaps32[(31 - cmap) * 256]
        else
          amcolormap := @TRendererData.fog_colormaps[(31 - cmap) * 256];
      end
      else
      begin
        if TRendererHires.videomode = vm32bit then
          amcolormap := @TRendererData.colormaps32[(31 - cmap) * 256]
        else
          amcolormap := @TRendererData.colormaps[(31 - cmap) * 256];
      end;
{$ENDIF}

      seg := @TSetupBaseRoutines.segs[ssector.firstline];
      seg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
      seg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
      lst[0] := seg;
      Inc(seg);
      seg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
      seg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
      lst[2] := seg;
      lump := TRendererData.R_GetLumpForFlat(ssector.sector.floorpic);
      for j := 2 to ssector.numlines - 1 do
      begin
        Inc(seg);
        seg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
        seg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
        lst[1] := lst[2];
        lst[2] := seg;

        AM_DrawTexturedTriangle(lst, lump, ssector.sector, parms.minx, parms.maxx,
{$IFDEF OPENGL}lightlevel
{$ELSE}amcolormap
{$ENDIF}, parms.window);
      end;
    end;

  end;

  if TAutomapRoutines.am_cheating = 0 then
    for i := 0 to TSetupBaseRoutines.numsubsectors - 1 do
    begin
      ssector := @TSetupBaseRoutines.subsectors[i];

      if ssector.numlines < 3 then
        continue;

      if ssector.sector.renderflags and SRF_HIDDEN <> 0 then
        continue;

      wasdrawned := false;
      seg := @TSetupBaseRoutines.segs[ssector.firstline];
      for j := 0 to ssector.numlines - 1 do
      begin
        if not seg.miniseg then
          if seg.linedef.flags and ML_MAPPED <> 0 then
          begin
            wasdrawned := True;
            Break;
          end;
        inc(seg);
      end;
      if wasdrawned then
        continue;

      drawit := false;
      seg := @TSetupBaseRoutines.segs[ssector.firstline];
      for j := 0 to ssector.numlines - 1 do
      begin
        if seg.miniseg then
          if seg.v1.amvalidcount = TAutomapTexturedData.amvalidcount then
            if seg.v2.amvalidcount = TAutomapTexturedData.amvalidcount then
            begin
              drawit := True;
              Break;
            end;
        inc(seg);
      end;

      if drawit then
      begin
{$IFDEF OPENGL}
        lightlevel := ssector.sector.lightlevel;
{$ELSE}
        cmap := (ssector.sector.lightlevel) div 8;
        if cmap > 31 then
          cmap := 31
        else if cmap < 0 then
          cmap := 0;
        if TRendererHires.videomode = vm32bit then
          amcolormap := @TRendererData.colormaps32[(31 - cmap) * 256]
        else
          amcolormap := @TRendererData.colormaps[(31 - cmap) * 256];
{$ENDIF}

        seg := @TSetupBaseRoutines.segs[ssector.firstline];
        lst[0] := seg;
        Inc(seg);
        lst[2] := seg;
        lump := TRendererData.R_GetLumpForFlat(ssector.sector.floorpic);
        for j := 2 to ssector.numlines - 1 do
        begin
          Inc(seg);
          lst[1] := lst[2];
          lst[2] := seg;
          AM_DrawTexturedTriangle(lst, lump, ssector.sector, parms.minx, parms.maxx,
{$IFDEF OPENGL}lightlevel
{$ELSE}amcolormap
{$ENDIF}, parms.window);
        end;
      end;

    end;

  result := 0;
end;

//==============================================================================
//
// AM_drawSubSectors
//
//==============================================================================
class procedure TAutomapTextured.AM_drawSubSectors(const AWindow: TAutomapWindow);
var
  parms:
{$IFNDEF OPENGL}array[0..MAXDSSTHREADS - 1] of
{$ENDIF} dssparams_t;
{$IFNDEF OPENGL}
  i: integer;
  l, h: integer;
{$ENDIF}
begin
  Inc(TAutomapTexturedData.amvalidcount);
  TAutomapTexturedData.pla := TAutomapRoutines.plr.mo.angle - ANG90;
  TAutomapTexturedData.pla2 := ANG90 - TAutomapRoutines.plr.mo.angle;
  TAutomapTexturedData.plx := TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT;
  TAutomapTexturedData.ply := TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT;
  TAutomapTexturedData.amsin := TEngineTableRoutines.fixedsine[TAutomapTexturedData.pla shr FRACBITS];
  TAutomapTexturedData.amcos := TEngineTableRoutines.fixedcosine[TAutomapTexturedData.pla shr FRACBITS];

  TAutomapTexturedData.f_mx := TAutomapRoutines.f_h;
  if TAutomapRoutines.amstate = am_overlay then
    if TRendererMain.screenblocks >= 10 then
      TAutomapTexturedData.f_mx := TGameDefState.SCREENWIDTH;

{$IFNDEF OPENGL}
  if TSystemRoutines.usemultithread then
  begin
    // Precache floor textures
    for i := 0 to TSetupBaseRoutines.numsectors - 1 do
      TWadRoutines.W_CacheLumpNum(TRendererData.R_GetLumpForFlat(TSetupBaseRoutines.sectors[i].floorpic), PU_LEVEL);

    TAutomapTexturedData.numdssthreads := TSystemRoutines.I_GetNumCPUs;
    if TAutomapTexturedData.numdssthreads > MAXDSSTHREADS then
      TAutomapTexturedData.numdssthreads := MAXDSSTHREADS
    else if TAutomapTexturedData.numdssthreads < 2 then
      TAutomapTexturedData.numdssthreads := 2;

    l := 1;
    h := 0;
    for i := 0 to TAutomapTexturedData.numdssthreads - 1 do
    begin
      parms[i].minx := l;
      parms[i].window := AWindow;
      if i = TAutomapTexturedData.numdssthreads - 1 then
        parms[i].maxx := TAutomapRoutines.f_w - 1
      else
      begin
        h := h + TAutomapRoutines.f_w div TAutomapTexturedData.numdssthreads;
        parms[i].maxx := h;
        l := h;
        TAutomapTexturedData.dssthreads[i].Activate(@parms[i]);
      end;
    end;
    TAutomapTexturedLocal.AM_dodrawSubSectors(@parms[TAutomapTexturedData.numdssthreads - 1]);
    for i := 0 to TAutomapTexturedData.numdssthreads - 2 do
      TAutomapTexturedData.dssthreads[i].Wait;
  end
  else
{$ENDIF}
  begin
    parms
{$IFNDEF OPENGL}[0]
{$ENDIF}.minx := 1;
    parms
{$IFNDEF OPENGL}[0]
{$ENDIF}.window := AWindow;
    parms
{$IFNDEF OPENGL}[0]
{$ENDIF}.maxx := TAutomapRoutines.f_w - 1;
    TAutomapTexturedLocal.AM_dodrawSubSectors(@parms
{$IFNDEF OPENGL}[0]
{$ENDIF});
  end;
end;

//==============================================================================
//
// AM_InitTextured
//
//==============================================================================
class procedure TAutomapTextured.AM_InitTextured;
{$IFNDEF OPENGL}
var
  i: integer;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  for i := 0 to MAXDSSTHREADS - 2 do
    TAutomapTexturedData.dssthreads[i] := TDThread.Create(@TAutomapTexturedLocal.AM_dodrawSubSectors);
{$ENDIF}
end;

//==============================================================================
//
// AM_ShutDownTextured
//
//==============================================================================
class procedure TAutomapTextured.AM_ShutDownTextured;
{$IFNDEF OPENGL}
var
  i: integer;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  for i := 0 to MAXDSSTHREADS - 2 do
    TAutomapTexturedData.dssthreads[i].Free;
{$ENDIF}
end;

end.

