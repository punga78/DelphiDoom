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

unit am_textured;

{$I Doom32.inc}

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
    /// <summary>Chooses the routine that draws a pixel of the floors: 8 or 32 bits, opaque or in overlay mode</summary>
    class procedure AM_setSubSectorDrawFuncs; static;

    /// <summary>
    ///   Draws the floors of the subsectors seen on the automap, with their flats (in more threads when
    ///   usemultithread is set); AWindow: the window on the map of IdTech1\Automap, read once for the frame
    /// </summary>
    class procedure AM_drawSubSectors(const AWindow: TAutomapWindow); static;

    /// <summary>Creates the threads that draw the floors</summary>
    class procedure AM_InitTextured; static;

    /// <summary>Frees the threads that draw the floors</summary>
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
  drawpoint_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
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
  dssparams_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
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
    class procedure AM_DrawSeg8(AX, AY, AColor: integer; const AAmColormap: PByteArray); static;
    class procedure AM_DrawSeg8Transparent(AX, AY, AColor: integer; const AAmColormap: PByteArray); static;
    class procedure AM_DrawSeg32(AX, AY, AColor: integer; const AAmColormap: PLongWordArray); static;
    class procedure AM_DrawSeg32Transparent(AX, AY, AColor: integer; const AAmColormap: PLongWordArray); static;
{$ENDIF}
{$IFNDEF OPENGL}
    class procedure AM_DecodeUV(var AX, AY: integer; const ASize: integer); static;
    class procedure AM_DecodeAngleUV(var AX, AY: integer; const ASize: integer;
      const AFangX, AFangY, AFangSin, AFangCos: fixed_t); static;
{$ENDIF}
    class procedure AM_DrawTexturedTriangle(const AList: seg_ap3; const ALump: integer; const ASector: Psector_t;
      const AMinX, AMaxX: integer; const
{$IFDEF OPENGL}ALightLevel: integer
{$ELSE}AAmColormap: pointer
{$ENDIF};
      const AWindow: TAutomapWindow); static;
    class function AM_dodrawSubSectors(AParms: dssparams_p): integer; static;
{$IFNDEF OPENGL}stdcall;
{$ENDIF}
  end;

{$IFNDEF OPENGL}

//==============================================================================
//
// AM_DrawSeg8
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg8(AX, AY, AColor: integer; const AAmColormap: PByteArray);
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if AY <= TRendererDraw.viewwindowy then
      exit;
    if AY >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if AX <= TRendererDraw.viewwindowx then
      exit;
    if AX >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  TAutomapRoutines.fb[AY * TAutomapRoutines.f_w + AX] := AAmColormap[AColor];
end;

//==============================================================================
//
// AM_DrawSeg8Transparent
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg8Transparent(AX, AY, AColor: integer; const AAmColormap: PByteArray);
var
  LB: PByte;
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if AY <= TRendererDraw.viewwindowy then
      exit;
    if AY >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if AX <= TRendererDraw.viewwindowx then
      exit;
    if AX >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  LB := @TAutomapRoutines.fb[AY * TAutomapRoutines.f_w + AX];
  LB^ := TRendererTrans8.averagetrans8table[LB^ shl 8 + AAmColormap[AColor]];
end;

//==============================================================================
//
// AM_DrawSeg32
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg32(AX, AY, AColor: integer; const AAmColormap: PLongWordArray);
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if AY <= TRendererDraw.viewwindowy then
      exit;
    if AY >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if AX <= TRendererDraw.viewwindowx then
      exit;
    if AX >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  TAutomapRoutines.fb32[AY * TAutomapRoutines.f_w + AX] := AAmColormap[AColor];
end;

//==============================================================================
//
// AM_DrawSeg32Transparent
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawSeg32Transparent(AX, AY, AColor: integer; const AAmColormap: PLongWordArray);
var
  LPl: PLongWord;
begin
// JVAL Clip line if in overlay mode
  if TAutomapRoutines.amstate = am_overlay then
  begin
    if AY <= TRendererDraw.viewwindowy then
      exit;
    if AY >= TRendererDraw.viewwindowy + TRendererDraw.viewheight then
      exit;
    if AX <= TRendererDraw.viewwindowx then
      exit;
    if AX >= TRendererDraw.viewwindowx + TRendererDraw.viewwidth then
      exit;
  end;
  LPl := @TAutomapRoutines.fb32[AY * TAutomapRoutines.f_w + AX];
  LPl^ := TRendererHires.R_ColorMean(LPl^, AAmColormap[AColor]);
end;
{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
//
// AM_DecodeUV
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DecodeUV(var AX, AY: integer; const ASize: integer);
var
  LTmpX: fixed_t;
begin
  if TAutomapRoutines.allowautomaprotate then
  begin
    LTmpX := TAutomapTexturedData.plx +
      TEngineFixedRoutines.FixedMul(AX - TAutomapTexturedData.plx, TAutomapTexturedData.amcos) -
      TEngineFixedRoutines.FixedMul(AY - TAutomapTexturedData.ply, TAutomapTexturedData.amsin);

    AY := TAutomapTexturedData.ply +
      TEngineFixedRoutines.FixedMul(AX - TAutomapTexturedData.plx, TAutomapTexturedData.amsin) +
      TEngineFixedRoutines.FixedMul(AY - TAutomapTexturedData.ply, TAutomapTexturedData.amcos);

    AX := LTmpX;
  end;
  AY := ASize - (AY div MAPUNIT) and ASize;
  AX := (AX div MAPUNIT) and ASize;
end;

//==============================================================================
//
// AM_DecodeAngleUV
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DecodeAngleUV(var AX, AY: integer; const ASize: integer;
  const AFangX, AFangY, AFangSin, AFangCos: fixed_t);
var
  LTmpX: fixed_t;
begin
  if TAutomapRoutines.allowautomaprotate then
  begin
    LTmpX := TAutomapTexturedData.plx +
      TEngineFixedRoutines.FixedMul(AX - TAutomapTexturedData.plx, TAutomapTexturedData.amcos) -
      TEngineFixedRoutines.FixedMul(AY - TAutomapTexturedData.ply, TAutomapTexturedData.amsin);

    AY := TAutomapTexturedData.ply +
      TEngineFixedRoutines.FixedMul(AX - TAutomapTexturedData.plx, TAutomapTexturedData.amsin) +
      TEngineFixedRoutines.FixedMul(AY - TAutomapTexturedData.ply, TAutomapTexturedData.amcos);

    AX := LTmpX;
  end;

  LTmpX := AFangX +
    TEngineFixedRoutines.FixedMul(AX - AFangX, AFangCos) -
    TEngineFixedRoutines.FixedMul(AY - AFangY, AFangSin);

  AY := AFangY +
    TEngineFixedRoutines.FixedMul(AX - AFangX, AFangSin) +
    TEngineFixedRoutines.FixedMul(AY - AFangY, AFangCos);

  AX := LTmpX;

  AY := ASize - (AY div MAPUNIT) and ASize;
  AX := (AX div MAPUNIT) and ASize;
end;
{$ENDIF}

//==============================================================================
//
// AM_DrawTexturedTriangle
//
//==============================================================================
class procedure TAutomapTexturedLocal.AM_DrawTexturedTriangle(const AList: seg_ap3; const ALump: integer; const ASector: Psector_t;
  const AMinX, AMaxX: integer; const
{$IFDEF OPENGL}ALightLevel: integer
{$ELSE}AAmColormap: pointer
{$ENDIF};
  const AWindow: TAutomapWindow);
{$IFNDEF OPENGL}
var
  LData: PByteArray;
  LFlatWidth: integer;
  LFlat: integer;
  LFang: angle_t;
  LFangX, LFangY: fixed_t;
  LFangSin, LFangCos: fixed_t;

  procedure fillLeftFlatTriangle(AV1, AV2, AV3: drawpoint_t); // stile-ok: S10 scambia i vertici nella sua copia
  var
    LInvSlope1, LInvSlope2: fixed_t;
    LCurY1, LCurY2: fixed_t;
    LI, LJ: integer;
    LV: drawpoint_t;
    LDu, LDv: integer;
    LIUp: integer;
    LIDown: integer;
    LJUp: integer;
    LJDown: integer;
    LX, LY: integer;
  begin
    if AV2.y > AV3.y then
    begin
      LV := AV3;
      AV3 := AV2;
      AV2 := LV;
    end;
    LInvSlope1 := Round((AV2.y - AV1.y) / (AV2.x - AV1.x) * FRACUNIT);
    LInvSlope2 := Round((AV3.y - AV1.y) / (AV3.x - AV1.x) * FRACUNIT);

    LCurY1 := AV1.y * FRACUNIT;
    LCurY2 := LCurY1;

    LIUp := AV2.x;
    if LIUp >= AMaxX then
      LIUp := AMaxX - 1;
    LIDown := AV1.x;
    if LIDown < AMinX then
    begin
      LIDown := AMinX;
      LCurY1 := LCurY1 + (LIDown - AV1.x) * LInvSlope1;
      LCurY2 := LCurY2 + (LIDown - AV1.x) * LInvSlope2;
    end;

    LX := (LIDown - TAutomapRoutines.f_x) * AWindow.ScaleFrameToMap + AWindow.MapX;
    for LI := LIDown to LIUp do
    begin
      LJUp := LCurY2 div FRACUNIT + 1;
      if LJUp >= 0 then
      begin
        if LJUp >= TAutomapTexturedData.f_mx then
          LJUp := TAutomapTexturedData.f_mx - 1;
        LJDown := LCurY1 div FRACUNIT;
        if LJDown < 0 then
          LJDown := 0;

        LY := AWindow.MapY - (LJDown - TAutomapRoutines.f_y - TAutomapTexturedData.f_mx) * AWindow.ScaleFrameToMap;
        for LJ := LJDown to LJUp do
        begin
          LDu := LX;
          LDv := LY;
          if LFang <> 0 then
            AM_DecodeAngleUV(LDu, LDv, LFlatWidth - 1, LFangX, LFangY, LFangSin, LFangCos)
          else
            AM_DecodeUV(LDu, LDv, LFlatWidth - 1);
{$IFDEF DOOM_OR_STRIFE}
          if ASector.floor_xoffs <> 0 then
            LDu := (LDu + (ASector.floor_xoffs div FRACUNIT)) and (LFlatWidth - 1);
          if ASector.floor_yoffs <> 0 then
            LDv := (LDv + (ASector.floor_yoffs div FRACUNIT)) and (LFlatWidth - 1);
{$ENDIF}
          TAutomapTexturedData.drawsegfunc(LI, LJ, LData[LDu + LDv * LFlatWidth], AAmColormap);
          LY := LY - AWindow.ScaleFrameToMap;
        end;
      end;
      LCurY1 := LCurY1 + LInvSlope1;
      LCurY2 := LCurY2 + LInvSlope2;
      LX := LX + AWindow.ScaleFrameToMap;
    end;
  end;

  procedure fillRightFlatTriangle(AV1, AV2, AV3: drawpoint_t); // stile-ok: S10 scambia i vertici nella sua copia
  var
    LInvSlope1, LInvSlope2: fixed_t;
    LCurY1, LCurY2: fixed_t;
    LI, LJ: integer;
    LV: drawpoint_t;
    LDu, LDv: integer;
    LIDown: integer;
    LIUp: integer;
    LJUp: integer;
    LJDown: integer;
    LX, LY: integer;
  begin
    if AV2.y < AV1.y then
    begin
      LV := AV2;
      AV2 := AV1;
      AV1 := LV;
    end;
    LInvSlope1 := Round((AV3.y - AV1.y) / (AV3.x - AV1.x) * FRACUNIT);
    LInvSlope2 := Round((AV3.y - AV2.y) / (AV3.x - AV2.x) * FRACUNIT);

    LCurY1 := AV3.y * FRACUNIT;
    LCurY2 := LCurY1;

    LIDown := AV1.x + 1;
    if LIDown < AMinX then
      LIDown := AMinX;

    LIUp := AV3.x;
    if LIUp >= AMaxX then
    begin
      LIUp := AMaxX - 1;
      LCurY1 := LCurY1 - (AV3.x - LIUp) * LInvSlope1;
      LCurY2 := LCurY2 - (AV3.x - LIUp) * LInvSlope2;
    end;

    LX := (LIUp - TAutomapRoutines.f_x) * AWindow.ScaleFrameToMap + AWindow.MapX;
    for LI := LIUp downto LIDown do
    begin
      LCurY1 := LCurY1 - LInvSlope1;
      LCurY2 := LCurY2 - LInvSlope2;

      LJUp := LCurY2 div FRACUNIT + 1;
      if LJUp >= 0 then
      begin
        if LJUp >= TAutomapTexturedData.f_mx then
          LJUp := TAutomapTexturedData.f_mx - 1;
        LJDown := LCurY1 div FRACUNIT;
        if LJDown < 0 then
          LJDown := 0;

        LY := AWindow.MapY - (LJDown - TAutomapRoutines.f_y - TAutomapTexturedData.f_mx) * AWindow.ScaleFrameToMap;
        for LJ := LJDown to LJUp do
        begin
          LDu := LX;
          LDv := LY;
          if LFang <> 0 then
            AM_DecodeAngleUV(LDu, LDv, LFlatWidth - 1, LFangX, LFangY, LFangSin, LFangCos)
          else
            AM_DecodeUV(LDu, LDv, LFlatWidth - 1);
{$IFDEF DOOM_OR_STRIFE}
          if ASector.floor_xoffs <> 0 then
            LDu := (LDu + (ASector.floor_xoffs div FRACUNIT)) and (LFlatWidth - 1);
          if ASector.floor_yoffs <> 0 then
            LDv := (LDv + (ASector.floor_yoffs div FRACUNIT)) and (LFlatWidth - 1);
{$ENDIF}
          TAutomapTexturedData.drawsegfunc(LI, LJ, LData[LDu + LDv * LFlatWidth], AAmColormap);
          LY := LY - AWindow.ScaleFrameToMap;
        end;
      end;
      LX := LX - AWindow.ScaleFrameToMap;
    end;
  end;
{$ENDIF}
var
  LV1, LV2, LV3
{$IFNDEF OPENGL}, LV4
{$ENDIF}: drawpoint_t;
{$IFDEF OPENGL}
  LTmpUv, LDu0, LDv0, LDu1, LDv1, LDu2, LDv2: integer;
  LCLight: Cardinal;
{$ENDIF}
  LT: drawtriangle_t;
  LV: Pvertex_t;
  LI: integer;
begin
  LV := AList[0].v1;
  LT[0].x := LV.x div FRACTOMAPUNIT;
  LT[0].y := LV.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  LDu0 := -LV.y;
  LDv0 := LV.x;
{$ENDIF}
  LV := AList[1].v1;
  LT[1].x := LV.x div FRACTOMAPUNIT;
  LT[1].y := LV.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  LDu1 := -LV.y;
  LDv1 := LV.x;
{$ENDIF}
  LV := AList[2].v1;
  LT[2].x := LV.x div FRACTOMAPUNIT;
  LT[2].y := LV.y div FRACTOMAPUNIT;
{$IFDEF OPENGL}
  LDu2 := -LV.y;
  LDv2 := LV.x;
{$ENDIF}
  for LI := 0 to 2 do
  begin
    if TAutomapRoutines.allowautomaprotate then
      TAutomapRotation.Rotate(LT[LI].x, LT[LI].y, TAutomapTexturedData.pla2, TAutomapTexturedData.plx, TAutomapTexturedData.ply);
    LT[LI].x := TAutomapTransform.MapToFrameX(AWindow, LT[LI].x);
    LT[LI].y := TAutomapTransform.MapToFrameY(AWindow, LT[LI].y);
  end;

  if LT[1].x < LT[0].x then
  begin
    LV1 := LT[1];
    LT[1] := LT[0];
    LT[0] := LV1;
{$IFDEF OPENGL}
    LTmpUv := LDu1;
    LDu1 := LDu0;
    LDu0 := LTmpUv;
    LTmpUv := LDv1;
    LDv1 := LDv0;
    LDv0 := LTmpUv;
{$ENDIF}
  end;

  if LT[2].x < LT[1].x then
  begin
    LV1 := LT[2];
    LT[2] := LT[1];
    LT[1] := LV1;
{$IFDEF OPENGL}
    LTmpUv := LDu2;
    LDu2 := LDu1;
    LDu1 := LTmpUv;
    LTmpUv := LDv2;
    LDv2 := LDv1;
    LDv1 := LTmpUv;
{$ENDIF}
  end;

  if LT[1].x < LT[0].x then
  begin
    LV1 := LT[1];
    LT[1] := LT[0];
    LT[0] := LV1;
{$IFDEF OPENGL}
    LTmpUv := LDu1;
    LDu1 := LDu0;
    LDu0 := LTmpUv;
    LTmpUv := LDv1;
    LDv1 := LDv0;
    LDv0 := LTmpUv;
{$ENDIF}
  end;

  if LT[2].x < AMinX then
    Exit;

  if LT[0].x >= AMaxX then
    Exit;

  if LT[0].y < 0 then
    if LT[1].y < 0 then
      if LT[2].y < 0 then
        Exit;

  if LT[0].y >= TAutomapTexturedData.f_mx then
    if LT[1].y >= TAutomapTexturedData.f_mx then
      if LT[2].y >= TAutomapTexturedData.f_mx then
        Exit;

  LV1 := LT[0];
  LV2 := LT[1];
  LV3 := LT[2];

{$IFNDEF OPENGL}
  LFlat := ASector.floorpic;

  if TRendererData.flats[TRendererData.flats[LFlat].translation].size <= 0 then
    LFlatWidth := 64
  else
    LFlatWidth := dsscalesize[TRendererData.flats[TRendererData.flats[LFlat].translation].size].flatsize;

  LFang := ASector.floorangle;
  if LFang <> 0 then
  begin
    LFangX := ASector.flooranglex div FRACTOMAPUNIT;
    LFangY := ASector.floorangley div FRACTOMAPUNIT;
    LFangSin := TEngineTableRoutines.fixedsine[(ANGLE_MAX - LFang) shr FRACBITS];
    LFangCos := TEngineTableRoutines.fixedcosine[(ANGLE_MAX - LFang) shr FRACBITS];
  end;

  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_LEVEL);

  if LV2.x = LV3.x then
  begin
    fillLeftFlatTriangle(LV1, LV2, LV3);
    Exit;
  end;

  if LV1.x = LV2.x then
  begin
    fillRightFlatTriangle(LV1, LV2, LV3);
    Exit;
  end;

  LV4.y := round(LV1.y + ((LV2.x - LV1.x) / (LV3.x - LV1.x)) * (LV3.y - LV1.y));
  LV4.x := LV2.x;

  fillLeftFlatTriangle(LV1, LV2, LV4);
  fillRightFlatTriangle(LV2, LV4, LV3);
{$ELSE}
  LCLight := TRendererPrecalc.precal8_tolong[TDelphiRoutines.ibetween(ALightLevel, 0, 255)];

  TGlAutomapRoutines.gld_AddAutomapTriangle(
    LV1.x, LV1.y, LDu0, LDv0,
    LV2.x, LV2.y, LDu1, LDv1,
    LV3.x, LV3.y, LDu2, LDv2,
    LCLight,
    ALump,
    ASector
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
class function TAutomapTexturedLocal.AM_dodrawSubSectors(AParms: dssparams_p): integer;
{$IFNDEF OPENGL}stdcall;
{$ENDIF}
var
  LI, LJ: integer;
  LSubSector: Psubsector_t;
  LSeg: Pseg_t;
  LList: seg_ap3;
  LDrawIt: boolean;
  LWasDrawned: boolean;
  LLump: integer;
{$IFDEF OPENGL}
  LLightLevel: integer;
{$ELSE}
  LCmap: integer;
  LAmColormap: pointer;
{$ENDIF}
begin
  for LI := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    LSubSector := @TSetupBaseRoutines.subsectors[LI];

    if LSubSector.numlines < 3 then
      continue;

    if LSubSector.sector.renderflags and SRF_HIDDEN <> 0 then
      continue;

    if TAutomapRoutines.am_cheating <> 0 then
      LDrawIt := true
    else
    begin
      LDrawIt := false;
      LSeg := @TSetupBaseRoutines.segs[LSubSector.firstline];
      for LJ := 0 to LSubSector.numlines - 1 do
      begin
        if not LSeg.miniseg then
          if LSeg.linedef.flags and ML_MAPPED <> 0 then
          begin
            LDrawIt := True;
            Break;
          end;
        inc(LSeg);
      end;
    end;

    if LDrawIt then
    begin
{$IFDEF OPENGL}
      LLightLevel := LSubSector.sector.lightlevel;
{$ELSE}
      LCmap := (LSubSector.sector.lightlevel) div 8;
      if LCmap > 31 then
        LCmap := 31
      else if LCmap < 0 then
        LCmap := 0;
      if LSubSector.sector.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        if TRendererHires.videomode = vm32bit then
          LAmColormap := @TRendererData.fog_colormaps32[(31 - LCmap) * 256]
        else
          LAmColormap := @TRendererData.fog_colormaps[(31 - LCmap) * 256];
      end
      else
      begin
        if TRendererHires.videomode = vm32bit then
          LAmColormap := @TRendererData.colormaps32[(31 - LCmap) * 256]
        else
          LAmColormap := @TRendererData.colormaps[(31 - LCmap) * 256];
      end;
{$ENDIF}

      LSeg := @TSetupBaseRoutines.segs[LSubSector.firstline];
      LSeg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
      LSeg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
      LList[0] := LSeg;
      Inc(LSeg);
      LSeg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
      LSeg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
      LList[2] := LSeg;
      LLump := TRendererData.R_GetLumpForFlat(LSubSector.sector.floorpic);
      for LJ := 2 to LSubSector.numlines - 1 do
      begin
        Inc(LSeg);
        LSeg.v1.amvalidcount := TAutomapTexturedData.amvalidcount;
        LSeg.v2.amvalidcount := TAutomapTexturedData.amvalidcount;
        LList[1] := LList[2];
        LList[2] := LSeg;

        AM_DrawTexturedTriangle(LList, LLump, LSubSector.sector, AParms.minx, AParms.maxx,
{$IFDEF OPENGL}LLightLevel
{$ELSE}LAmColormap
{$ENDIF}, AParms.window);
      end;
    end;

  end;

  if TAutomapRoutines.am_cheating = 0 then
    for LI := 0 to TSetupBaseRoutines.numsubsectors - 1 do
    begin
      LSubSector := @TSetupBaseRoutines.subsectors[LI];

      if LSubSector.numlines < 3 then
        continue;

      if LSubSector.sector.renderflags and SRF_HIDDEN <> 0 then
        continue;

      LWasDrawned := false;
      LSeg := @TSetupBaseRoutines.segs[LSubSector.firstline];
      for LJ := 0 to LSubSector.numlines - 1 do
      begin
        if not LSeg.miniseg then
          if LSeg.linedef.flags and ML_MAPPED <> 0 then
          begin
            LWasDrawned := True;
            Break;
          end;
        inc(LSeg);
      end;
      if LWasDrawned then
        continue;

      LDrawIt := false;
      LSeg := @TSetupBaseRoutines.segs[LSubSector.firstline];
      for LJ := 0 to LSubSector.numlines - 1 do
      begin
        if LSeg.miniseg then
          if LSeg.v1.amvalidcount = TAutomapTexturedData.amvalidcount then
            if LSeg.v2.amvalidcount = TAutomapTexturedData.amvalidcount then
            begin
              LDrawIt := True;
              Break;
            end;
        inc(LSeg);
      end;

      if LDrawIt then
      begin
{$IFDEF OPENGL}
        LLightLevel := LSubSector.sector.lightlevel;
{$ELSE}
        LCmap := (LSubSector.sector.lightlevel) div 8;
        if LCmap > 31 then
          LCmap := 31
        else if LCmap < 0 then
          LCmap := 0;
        if TRendererHires.videomode = vm32bit then
          LAmColormap := @TRendererData.colormaps32[(31 - LCmap) * 256]
        else
          LAmColormap := @TRendererData.colormaps[(31 - LCmap) * 256];
{$ENDIF}

        LSeg := @TSetupBaseRoutines.segs[LSubSector.firstline];
        LList[0] := LSeg;
        Inc(LSeg);
        LList[2] := LSeg;
        LLump := TRendererData.R_GetLumpForFlat(LSubSector.sector.floorpic);
        for LJ := 2 to LSubSector.numlines - 1 do
        begin
          Inc(LSeg);
          LList[1] := LList[2];
          LList[2] := LSeg;
          AM_DrawTexturedTriangle(LList, LLump, LSubSector.sector, AParms.minx, AParms.maxx,
{$IFDEF OPENGL}LLightLevel
{$ELSE}LAmColormap
{$ENDIF}, AParms.window);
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
  LParms:
{$IFNDEF OPENGL}array[0..MAXDSSTHREADS - 1] of
{$ENDIF} dssparams_t;
{$IFNDEF OPENGL}
  LI: integer;
  LL, LH: integer;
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
    for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
      TWadRoutines.W_CacheLumpNum(TRendererData.R_GetLumpForFlat(TSetupBaseRoutines.sectors[LI].floorpic), PU_LEVEL);

    TAutomapTexturedData.numdssthreads := TSystemRoutines.I_GetNumCPUs;
    if TAutomapTexturedData.numdssthreads > MAXDSSTHREADS then
      TAutomapTexturedData.numdssthreads := MAXDSSTHREADS
    else if TAutomapTexturedData.numdssthreads < 2 then
      TAutomapTexturedData.numdssthreads := 2;

    LL := 1;
    LH := 0;
    for LI := 0 to TAutomapTexturedData.numdssthreads - 1 do
    begin
      LParms[LI].minx := LL;
      LParms[LI].window := AWindow;
      if LI = TAutomapTexturedData.numdssthreads - 1 then
        LParms[LI].maxx := TAutomapRoutines.f_w - 1
      else
      begin
        LH := LH + TAutomapRoutines.f_w div TAutomapTexturedData.numdssthreads;
        LParms[LI].maxx := LH;
        LL := LH;
        TAutomapTexturedData.dssthreads[LI].Activate(@LParms[LI]);
      end;
    end;
    TAutomapTexturedLocal.AM_dodrawSubSectors(@LParms[TAutomapTexturedData.numdssthreads - 1]);
    for LI := 0 to TAutomapTexturedData.numdssthreads - 2 do
      TAutomapTexturedData.dssthreads[LI].Wait;
  end
  else
{$ENDIF}
  begin
    LParms
{$IFNDEF OPENGL}[0]
{$ENDIF}.minx := 1;
    LParms
{$IFNDEF OPENGL}[0]
{$ENDIF}.window := AWindow;
    LParms
{$IFNDEF OPENGL}[0]
{$ENDIF}.maxx := TAutomapRoutines.f_w - 1;
    TAutomapTexturedLocal.AM_dodrawSubSectors(@LParms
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
  LI: integer;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  for LI := 0 to MAXDSSTHREADS - 2 do
    TAutomapTexturedData.dssthreads[LI] := TDThread.Create(@TAutomapTexturedLocal.AM_dodrawSubSectors);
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
  LI: integer;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  for LI := 0 to MAXDSSTHREADS - 2 do
    TAutomapTexturedData.dssthreads[LI].Free;
{$ENDIF}
end;

end.

