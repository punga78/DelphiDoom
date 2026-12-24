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
//  Slopes.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_slopes;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_defs;

const
  SLOPECOUNTDOWN = 4;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSlopeRoutines = class sealed
  public
    //==============================================================================
    //
    // P_FloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the floor height of sector SEC at (X, Y): the value of the floor plane equation when the sector has
    ///   SRF_SLOPEFLOOR, otherwise its flat floorheight.
    /// </summary>
    class function P_FloorHeight(const ASec: Psector_t; const AX, AY: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_FloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Finds the sector of the subsector at (X, Y) with R_PointInSubSector and returns its floor height there,
    ///   taking a sloped floor into account.
    /// </summary>
    class function P_FloorHeight(const AX, AY: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_CeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the ceiling height of sector SEC at (X, Y): the value of the ceiling plane equation when the sector
    ///   has SRF_SLOPECEILING, otherwise its flat ceilingheight.
    /// </summary>
    class function P_CeilingHeight(const ASec: Psector_t; const AX, AY: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_CeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Finds the sector of the subsector at (X, Y) with R_PointInSubSector and returns its ceiling height there,
    ///   taking a sloped ceiling into account.
    /// </summary>
    class function P_CeilingHeight(const AX, AY: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_SlopesSetup
    //
    //==============================================================================
    /// <summary>
    ///   Called when a level is loaded: scans all lines and, for the slope specials (386 to 391 in Doom, Heretic and
    ///   Strife, 252 in Hexen), aligns the floor and/or ceiling plane of the front or back sector to the other side
    ///   with P_SlopesAlignPlane.
    /// </summary>
    class procedure P_SlopesSetup; static;
    //==============================================================================
    //
    // P_DynamicSlope
    //
    //==============================================================================
    /// <summary>
    ///   Recomputes the slope planes of sector SEC (or of its slopesec) from its slope line when the heights of the
    ///   reference sector change, using the same special numbers as P_SlopesSetup, then fixes the mobjs standing in
    ///   the sector with P_FixSlopedMobjs. Does nothing if the sector has no slope line.
    /// </summary>
    class procedure P_DynamicSlope(const ASec: Psector_t); static;
    //==============================================================================
    //
    // P_SlopesAlignPlane
    //
    //==============================================================================
    /// <summary>
    ///   Tilts the floor or ceiling (FLAG is SRF_SLOPEFLOOR or SRF_SLOPECEILING) of SEC so that it reaches the height
    ///   of the reference sector across LINE, storing the plane coefficients in the sector and the per line slope
    ///   steps used by the renderer. With CALCPIVOTLINE False the plane already in the sector is kept and only the
    ///   steps are computed.
    /// </summary>
    class procedure P_SlopesAlignPlane(const ASec: Psector_t; const ALine: Pline_t; const AFlag: Cardinal;
      const ACalcpivotline: boolean = true); static;
    /// <summary>
    ///   Computes the plane through the three points (X1,Y1,Z1), (X2,Y2,Z2), (X3,Y3,Z3) as the cross product of two
    ///   edge vectors: FA, FB, FC are the normal and FD the constant so that FA*x + FB*y + FC*z + FD = 0.
    /// </summary>
    class procedure calc_slope_plane(
      const AX1, AY1, AZ1: float;
      const AX2, AY2, AZ2: float;
      const AX3, AY3, AZ3: float;
      out AFa, AFb, AFc, AFd: float); static;
    //==============================================================================
    //
    // PS_SetFloorSlope
    //
    //==============================================================================
    /// <summary>
    ///   Script entry point that sets the floor of sector SECID from three points. If the three Z values are equal
    ///   the floor becomes flat at that height (slope flags cleared, P_ChangeSector called); otherwise the plane is
    ///   computed, the slope flags and interpolation are set and the mobjs of the sector are repositioned. Ignores an
    ///   invalid sector number.
    /// </summary>
    class procedure PS_SetFloorSlope(const ASecid: integer; const AX1, AY1, AZ1: fixed_t;
      const AX2, AY2, AZ2: fixed_t; const AX3, AY3, AZ3: fixed_t); static;
    //==============================================================================
    //
    // PS_SetCeilingSlope
    //
    //==============================================================================
    /// <summary>
    ///   Script entry point that sets the ceiling of sector SECID from three points. If the three Z values are equal
    ///   the ceiling becomes flat at that height (slope flags cleared, P_ChangeSector called); otherwise the plane is
    ///   computed, the slope flags and interpolation are set and the mobjs of the sector are repositioned. Ignores an
    ///   invalid sector number.
    /// </summary>
    class procedure PS_SetCeilingSlope(const ASecid: integer; const AX1, AY1, AZ1: fixed_t;
      const AX2, AY2, AZ2: fixed_t; const AX3, AY3, AZ3: fixed_t); static;
  end;


implementation

uses
  doomdata,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.VectorMath,
  p_gravity,
  p_map,
  p_setup,
  p_mobj_h,
  p_spec_h,
  p_spec,
  r_main;

type
  zvertex_t = record
    zc, zf: fixed_t;
  end;
  Pzvertex_t = ^zvertex_t;
  zvertex_tArray = array[0..$FFF] of zvertex_t;
  Pzvertex_tArray = ^zvertex_tArray;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSlopeLocalRoutines = class sealed
  public
    class function ZatPointFloor(const ASector: Psector_t; const AX, AY: fixed_t): fixed_t; static;
    class function ZatPointCeiling(const ASector: Psector_t; const AX, AY: fixed_t): fixed_t; static;
    class function zvertex(const AV: Pvertex_t; const AA: Pzvertex_tArray): Pzvertex_t; static;
    class function linelen(const AL: Pline_t): float; static;
    class procedure P_FixSlopedMobjs(const ASector: Psector_t); static;
  end;

//==============================================================================
//
// ZatPointFloor
//
//==============================================================================
class function TSlopeLocalRoutines.ZatPointFloor(const ASector: Psector_t; const AX, AY: fixed_t): fixed_t;
begin
  result := Round(((-ASector.fa * (AX / FRACUNIT) - ASector.fb * (AY / FRACUNIT) - ASector.fd) * ASector.fic) * FRACUNIT);
end;

//==============================================================================
//
// ZatPointCeiling
//
//==============================================================================
class function TSlopeLocalRoutines.ZatPointCeiling(const ASector: Psector_t; const AX, AY: fixed_t): fixed_t;
begin
  result := Round(((-ASector.ca * (AX / FRACUNIT) - ASector.cb * (AY / FRACUNIT) - ASector.cd) * ASector.cic) * FRACUNIT);
end;

//==============================================================================
//
// P_FloorHeight
//
//==============================================================================
class function TSlopeRoutines.P_FloorHeight(const ASec: Psector_t; const AX, AY: fixed_t): fixed_t;
begin
  if ASec.renderflags and SRF_SLOPEFLOOR <> 0 then
    result := TSlopeLocalRoutines.ZatPointFloor(ASec, AX, AY)
  else
    result := ASec.floorheight;
end;

//==============================================================================
//
// P_FloorHeight
//
//==============================================================================
class function TSlopeRoutines.P_FloorHeight(const AX, AY: fixed_t): fixed_t;
begin
  result := P_FloorHeight(TRendererMain.R_PointInSubSector(AX, AY).sector, AX, AY);
end;

//==============================================================================
//
// P_CeilingHeight
//
//==============================================================================
class function TSlopeRoutines.P_CeilingHeight(const ASec: Psector_t; const AX, AY: fixed_t): fixed_t;
begin
  if ASec.renderflags and SRF_SLOPECEILING <> 0 then
    result := TSlopeLocalRoutines.ZatPointCeiling(ASec, AX, AY)
  else
    result := ASec.ceilingheight;
end;

//==============================================================================
//
// P_CeilingHeight
//
//==============================================================================
class function TSlopeRoutines.P_CeilingHeight(const AX, AY: fixed_t): fixed_t;
begin
  result := P_CeilingHeight(TRendererMain.R_PointInSubSector(AX, AY).sector, AX, AY);
end;

//==============================================================================
//
// zvertex
//
//==============================================================================
class function TSlopeLocalRoutines.zvertex(const AV: Pvertex_t; const AA: Pzvertex_tArray): Pzvertex_t;
var
  LId: integer;
begin
  LId := TDelphiRoutines.pDiff(AV, TSetupBaseRoutines.vertexes, SizeOf(vertex_t));
  if LId < 0 then
    result := nil
  else if LId >= TSetupBaseRoutines.numvertexes then
    result := nil
  else
    result := @AA[LId];
end;

//==============================================================================
//
// linelen
//
//==============================================================================
class function TSlopeLocalRoutines.linelen(const AL: Pline_t): float;
var
  LDx, LDy: float;
begin
  LDx := AL.dx / FRACUNIT;
  LDy := AL.dy / FRACUNIT;
  result := sqrt(LDx * LDx + LDy * LDy);
end;

//==============================================================================
//
// P_SlopesAlignPlane
//
//==============================================================================
class procedure TSlopeRoutines.P_SlopesAlignPlane(const ASec: Psector_t; const ALine: Pline_t; const AFlag: Cardinal;
  const ACalcpivotline: boolean = true);
var
  LRefsec: Psector_t;
  LI, LJ: integer;
  LSide: integer;
  LBestdist, LDist: integer;
  LRefvert: Pvertex_t;
  LRefline: Pline_t;
  LSrcheight, LDestheight: fixed_t;
  LV1, LV2, LCross: TVec3;
  LVert: Pvertex_t;
  LSid: integer;
  LZvertexes: Pzvertex_tArray;
  LSd: Pside_t;
  LStart: integer;
begin
  if ACalcpivotline then
  begin
{$IFDEF HEXEN}
    if ALine.arg1 <> 0 then
{$ELSE}
    if ALine.tag <> 0 then
{$ENDIF}
    begin
      LStart := -1;
      LSid := TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LStart);
      if LSid < 0 then
        exit;
      LRefsec := @TSetupBaseRoutines.sectors[LSid];
    end
    else if ALine.flags and ML_TWOSIDED <> 0 then
    begin
      LRefsec := ALine.backsector;
      if LRefsec = ASec then
        LRefsec := ALine.frontsector;
      if not Assigned(LRefsec) then
        exit;
    end
    else
      exit;

    LRefvert := ALine.v1;

    ASec.slopeline := ALine;
    LRefsec.slopesec := ASec;
    if AFlag = SRF_SLOPEFLOOR then
    begin
      LSrcheight := ASec.floorheight;
      LDestheight := LRefsec.floorheight;
    end
    else
    begin
      LSrcheight := ASec.ceilingheight;
      LDestheight := LRefsec.ceilingheight;
    end;

    if LSrcheight = LDestheight then
    begin
      ASec.renderflags := ASec.renderflags and not SRF_SLOPED;
      for LI := 0 to ASec.linecount - 1 do
      begin
        LRefline := ASec.lines[LI];
        if LRefline.frontsector.renderflags and SRF_SLOPED = 0 then
        begin
          if not Assigned(LRefline.backsector) then
            LRefline.renderflags := LRefline.renderflags and not LRF_SLOPED
          else if LRefline.backsector.renderflags and SRF_SLOPED = 0 then // JVAL: Sos
            LRefline.renderflags := LRefline.renderflags and not LRF_SLOPED;
        end;
        exit;
      end;
    end;

    if AFlag = SRF_SLOPEFLOOR then
      ASec.renderflags := ASec.renderflags or SRF_SLOPEFLOOR
    else
      ASec.renderflags := ASec.renderflags or SRF_SLOPECEILING;

    LBestdist := 0;
    for LI := 0 to ASec.linecount - 1 do
    begin
      // First vertex
      LVert := ASec.lines[LI].v1;
      LDist := abs(
        ((ALine.v1.y - LVert.y) div FRACUNIT) * (ALine.dx div FRACUNIT) -
        ((ALine.v1.x - LVert.x) div FRACUNIT) * (ALine.dy div FRACUNIT)
      );
      if LDist > LBestdist then
      begin
        LBestdist := LDist;
        LRefvert := LVert;
      end;
      // Second vertex
      LVert := ASec.lines[LI].v2;
      LDist := abs(
        ((ALine.v1.y - LVert.y) div FRACUNIT) * (ALine.dx div FRACUNIT) -
        ((ALine.v1.x - LVert.x) div FRACUNIT) * (ALine.dy div FRACUNIT)
      );
      if LDist > LBestdist then
      begin
        LBestdist := LDist;
        LRefvert := LVert;
      end;
    end;

    LV1[0] := ALine.dx / FRACUNIT;
    LV1[1] := ALine.dy / FRACUNIT;
    LV1[2] := 0.0;
    LV2[0] := (LRefvert.x - ALine.v1.x) / FRACUNIT;
    LV2[1] := (LRefvert.y - ALine.v1.y) / FRACUNIT;
    LV2[2] := (LSrcheight - LDestheight) / FRACUNIT;

    TVectorMath.Cross3(LV1, LV2, LCross);
    TVectorMath.Normalize3(LCross);

    if ((LCross[2] < 0) and (AFlag = SRF_SLOPEFLOOR)) or ((LCross[2] > 0) and (AFlag = SRF_SLOPECEILING)) then
    begin
      LCross[0] := -LCross[0];
      LCross[1] := -LCross[1];
      LCross[2] := -LCross[2];
    end;

    if AFlag = SRF_SLOPEFLOOR then
    begin
      ASec.fa := LCross[0];
      ASec.fb := LCross[1];
      ASec.fic := 1.0 / LCross[2];
      ASec.fd := -LCross[0] * (ALine.v1.x / FRACUNIT) -
                 LCross[1] * (ALine.v1.y / FRACUNIT) -
                 LCross[2] * (LDestheight / FRACUNIT);
    end
    else
    begin
      ASec.ca := LCross[0];
      ASec.cb := LCross[1];
      ASec.cic := 1.0 / LCross[2];
      ASec.cd := -LCross[0] * (ALine.v1.x / FRACUNIT) -
                 LCross[1] * (ALine.v1.y / FRACUNIT) -
                 LCross[2] * (LDestheight / FRACUNIT);
    end;
  end;

  LZvertexes := TDelphiRoutines.mallocz(TSetupBaseRoutines.numvertexes * SizeOf(zvertex_t));

  for LI := TSetupBaseRoutines.numsubsectors - 1 downto 0 do
    if TSetupBaseRoutines.subsectors[LI].sector = ASec then
      for LJ := TSetupBaseRoutines.subsectors[LI].firstline + TSetupBaseRoutines.subsectors[LI].numlines - 1 downto TSetupBaseRoutines.subsectors[LI].firstline do
      begin
        if AFlag = SRF_SLOPEFLOOR then
          TSlopeLocalRoutines.zvertex(TSetupBaseRoutines.segs[LJ].v1, LZvertexes).zf := TSlopeLocalRoutines.ZatPointFloor(ASec, TSetupBaseRoutines.segs[LJ].v1.x, TSetupBaseRoutines.segs[LJ].v1.y)
        else
          TSlopeLocalRoutines.zvertex(TSetupBaseRoutines.segs[LJ].v1, LZvertexes).zc := TSlopeLocalRoutines.ZatPointCeiling(ASec, TSetupBaseRoutines.segs[LJ].v1.x, TSetupBaseRoutines.segs[LJ].v1.y);
      end;

  for LI := ASec.linecount - 1 downto 0 do
  begin
    LRefline := ASec.lines[LI];
    LSd := @TSetupBaseRoutines.sides[LRefline.sidenum[0]];
    if LSd.sector = ASec then
      LSide := 0
    else
      LSide := 1;
    LRefline.renderflags := LRefline.renderflags or LRF_SLOPED;
    if AFlag = SRF_SLOPEFLOOR then
      LRefline.flslopestep[LSide] :=
        ((TSlopeLocalRoutines.zvertex(LRefline.v1, LZvertexes).zf - TSlopeLocalRoutines.zvertex(LRefline.v2, LZvertexes).zf) / FRACUNIT) / TSlopeLocalRoutines.linelen(LRefline)
    else
      LRefline.clslopestep[LSide] :=
        ((TSlopeLocalRoutines.zvertex(LRefline.v1, LZvertexes).zc - TSlopeLocalRoutines.zvertex(LRefline.v2, LZvertexes).zc) / FRACUNIT) / TSlopeLocalRoutines.linelen(LRefline);
  end;

  TDelphiRoutines.memfree(Pointer(LZvertexes), SizeOf(zvertex_t));
end;

//==============================================================================
//
// P_FixSlopedMobjs
//
//==============================================================================
class procedure TSlopeLocalRoutines.P_FixSlopedMobjs(const ASector: Psector_t);
var
  LMo: Pmobj_t;
  LGrav: fixed_t;
begin
  LMo := ASector.thinglist;
  while Assigned(LMo) do
  begin
    if LMo.flags and MF_NOGRAVITY <> 0 then
      LGrav := 0
    else
      LGrav := TEngineFixedRoutines.FixedMul(TGravityRoutines.P_GetSectorGravity(ASector), LMo.gravity);

    LMo.floorz := TSlopeRoutines.P_FloorHeight(ASector, LMo.x, LMo.y);
    LMo.ceilingz := TSlopeRoutines.P_CeilingHeight(ASector, LMo.x, LMo.y);

    if LMo.z - LGrav < LMo.floorz then
      LMo.z := LMo.floorz
    else if LMo.z + LMo.height > LMo.ceilingz then
      LMo.z := LMo.ceilingz - LMo.height;

    LMo := LMo.snext;
  end;
end;

//==============================================================================
//
// P_DynamicSlope
//
//==============================================================================
class procedure TSlopeRoutines.P_DynamicSlope(const ASec: Psector_t);
var
 LS: Psector_t;
 LSl: Pline_t;
begin
  if Assigned(ASec.slopesec) then
    LS := ASec.slopesec
  else
    LS := ASec;
  LSl := LS.slopeline;
  if Assigned(LSl) then
  begin
{$IFDEF HEXEN}
    if LSl.special = 252 then
    begin
      if LSl.arg2 <> 0 then
      begin
        if LSl.arg4 <> 0 then
          P_SlopesAlignPlane(LS, LSl, SRF_SLOPEFLOOR);
        if LSl.arg5 <> 0 then
          P_SlopesAlignPlane(LS, LSl, SRF_SLOPECEILING);
      end;
      if LSl.arg3 <> 0 then
      begin
        if LSl.arg4 <> 0 then
          P_SlopesAlignPlane(LS, LSl, SRF_SLOPEFLOOR);
        if LSl.arg5 <> 0 then
          P_SlopesAlignPlane(LS, LSl, SRF_SLOPECEILING);
      end;
    end;
{$ELSE}
    if (LSl.special = 386) or
       (LSl.special = 388) or
       (LSl.special = 389) or
       (LSl.special = 391) then
      P_SlopesAlignPlane(LS, LSl, SRF_SLOPEFLOOR);
    if (LSl.special = 387) or
       (LSl.special = 388) or
       (LSl.special = 390) or
       (LSl.special = 391) then
      P_SlopesAlignPlane(LS, LSl, SRF_SLOPECEILING);
{$ENDIF}
    TSlopeLocalRoutines.P_FixSlopedMobjs(LS);
  end;
end;

//==============================================================================
//
// P_SlopesSetup
//
//==============================================================================
class procedure TSlopeRoutines.P_SlopesSetup;
var
  LI: integer;
begin
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
{$IFDEF HEXEN}
    if TSetupBaseRoutines.lines[LI].special = 252 then
    begin
      if TSetupBaseRoutines.lines[LI].arg2 <> 0 then
      begin
        if TSetupBaseRoutines.lines[LI].arg4 <> 0 then
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
        if TSetupBaseRoutines.lines[LI].arg5 <> 0 then
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
      end;
      if TSetupBaseRoutines.lines[LI].arg3 <> 0 then
      begin
        if TSetupBaseRoutines.lines[LI].arg4 <> 0 then
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
        if TSetupBaseRoutines.lines[LI].arg5 <> 0 then
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
      end;
    end;
{$ELSE}
    case TSetupBaseRoutines.lines[LI].special of
    // JVAL: Use same specials as Eternity Engine
      386:  // The floor of the front sector is sloped to reach the height of
            // the back sector floor.
        P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
      387:  // The ceiling of the front sector is sloped to reach the height of
            // the back sector ceiling.
        P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
      388:  // The floor and the ceiling of the front sector are sloped to reach
            // the height of the back sector floor and ceiling respectively.
        begin
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].frontsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
        end;
      389:  // The floor of the back sector is sloped to reach the height of
            // the front sector floor.
        P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
      390:  // The ceiling of the front sector is sloped to reach the height of
            // the front sector ceiling.
        P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
      391:  // The floor and the ceiling of the back sector are sloped to reach
            // the height of the front sector floor and ceiling respectively.
        begin
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPEFLOOR);
          P_SlopesAlignPlane(TSetupBaseRoutines.lines[LI].backsector, @TSetupBaseRoutines.lines[LI], SRF_SLOPECEILING);
        end;
    end
{$ENDIF}
  end;
end;

class procedure TSlopeRoutines.calc_slope_plane(
  const AX1, AY1, AZ1: float;
  const AX2, AY2, AZ2: float;
  const AX3, AY3, AZ3: float;
  out AFa, AFb, AFc, AFd: float);
var
  LA1, LB1, LC1: float;
  LA2, LB2, LC2: float;
begin
  LA1 := AX2 - AX1;
  LB1 := AY2 - AY1;
  LC1 := AZ2 - AZ1;
  LA2 := AX3 - AX1;
  LB2 := AY3 - AY1;
  LC2 := AZ3 - AZ1;
  AFa := LB1 * LC2 - LB2 * LC1;
  AFb := LA2 * LC1 - LA1 * LC2;
  AFc := LA1 * LB2 - LB1 * LA2;
  AFd := (- AFa * AX1 - AFb * AY1 - AFc * AZ1);
end;

//==============================================================================
//
// PS_SetFloorSlope
//
//==============================================================================
class procedure TSlopeRoutines.PS_SetFloorSlope(const ASecid: integer; const AX1, AY1, AZ1: fixed_t;
  const AX2, AY2, AZ2: fixed_t; const AX3, AY3, AZ3: fixed_t);
var
  LFx1, LFy1, LFz1: float;
  LFx2, LFy2, LFz2: float;
  LFx3, LFy3, LFz3: float;
  LFa, LFb, LFc, LFd: float;
  LSec: Psector_t;
begin
  if (ASecid < 0) or (ASecid >= TSetupBaseRoutines.numsectors) then
    exit;

  LSec := @TSetupBaseRoutines.sectors[ASecid];
  if (AZ1 = AZ2) and (AZ2 = AZ3) then
  begin
    LSec.renderflags := LSec.renderflags and not SRF_SLOPEFLOOR;
    LSec.renderflags := LSec.renderflags and not SRF_INTERPOLATE_FLOORSLOPE;
    LSec.floorheight := AZ1;
    TMapBaseRoutines.P_ChangeSector(LSec, true);
  end
  else
  begin
    LFx1 := AX1 / FRACUNIT;
    LFy1 := AY1 / FRACUNIT;
    LFz1 := AZ1 / FRACUNIT;
    LFx2 := AX2 / FRACUNIT;
    LFy2 := AY2 / FRACUNIT;
    LFz2 := AZ2 / FRACUNIT;
    LFx3 := AX3 / FRACUNIT;
    LFy3 := AY3 / FRACUNIT;
    LFz3 := AZ3 / FRACUNIT;
    calc_slope_plane(
      LFx1, LFy1, LFz1,
      LFx2, LFy2, LFz2,
      LFx3, LFy3, LFz3,
      LFa, LFb, LFc, LFd);
    LSec.fa := LFa;
    LSec.fb := LFb;
    LSec.fic := 1 / LFc;
    LSec.fd := LFd;
    LSec.renderflags := LSec.renderflags or SRF_SLOPEFLOOR;
    P_SlopesAlignPlane(LSec, nil, SRF_SLOPEFLOOR, false);
    LSec.slopeline := LSec.lines[0];
    LSec.slopeline.renderflags := LSec.slopeline.renderflags or LRF_SLOPED;
    LSec.renderflags := LSec.renderflags or SRF_INTERPOLATE_FLOORSLOPE;
    TSlopeLocalRoutines.P_FixSlopedMobjs(LSec);
  end;
end;

//==============================================================================
//
// PS_SetCeilingSlope
//
//==============================================================================
class procedure TSlopeRoutines.PS_SetCeilingSlope(const ASecid: integer; const AX1, AY1, AZ1: fixed_t;
  const AX2, AY2, AZ2: fixed_t; const AX3, AY3, AZ3: fixed_t);
var
  LFx1, LFy1, LFz1: float;
  LFx2, LFy2, LFz2: float;
  LFx3, LFy3, LFz3: float;
  LCa, LCb, LCc, LCd: float;
  LSec: Psector_t;
begin
  if (ASecid < 0) or (ASecid >= TSetupBaseRoutines.numsectors) then
    exit;

  LSec := @TSetupBaseRoutines.sectors[ASecid];
  if (AZ1 = AZ2) and (AZ2 = AZ3) then
  begin
    LSec.renderflags := LSec.renderflags and not SRF_SLOPECEILING;
    LSec.renderflags := LSec.renderflags and not SRF_INTERPOLATE_CEILINGSLOPE;
    LSec.ceilingheight := AZ1;
    TMapBaseRoutines.P_ChangeSector(LSec, true);
  end
  else
  begin
    LFx1 := AX1 / FRACUNIT;
    LFy1 := AY1 / FRACUNIT;
    LFz1 := AZ1 / FRACUNIT;
    LFx2 := AX2 / FRACUNIT;
    LFy2 := AY2 / FRACUNIT;
    LFz2 := AZ2 / FRACUNIT;
    LFx3 := AX3 / FRACUNIT;
    LFy3 := AY3 / FRACUNIT;
    LFz3 := AZ3 / FRACUNIT;
    calc_slope_plane(
      LFx1, LFy1, LFz1,
      LFx2, LFy2, LFz2,
      LFx3, LFy3, LFz3,
      LCa, LCb, LCc, LCd);
    LSec.ca := LCa;
    LSec.cb := LCb;
    LSec.cic := 1 / LCc;
    LSec.cd := LCd;
    LSec.renderflags := LSec.renderflags or SRF_SLOPECEILING;
    P_SlopesAlignPlane(LSec, nil, SRF_SLOPECEILING, false);
    LSec.slopeline := LSec.lines[0];
    LSec.slopeline.renderflags := LSec.slopeline.renderflags or LRF_SLOPED;
    LSec.renderflags := LSec.renderflags or SRF_INTERPOLATE_CEILINGSLOPE;
    TSlopeLocalRoutines.P_FixSlopedMobjs(LSec);
  end;
end;

end.

