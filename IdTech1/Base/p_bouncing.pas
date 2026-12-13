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
//  Boucnhing
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_bouncing;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TBouncingRoutines = class sealed
  public
    /// <summary>Bounces a mobj off a wall</summary>
    class procedure P_WallBounceMobj(const AMo: Pmobj_t; const ALine: Pline_t); static;
  end;

implementation

uses
  m_fixed,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.VectorMath,
  p_map,
  r_main;

type
  /// <summary>
  ///   The routine whose signature needs a type of the implementation uses: with it in the interface class the unit
  ///   would be initialised in another order
  /// </summary>
  // stile-ok: S05 the local class of the unit
  TBouncingLocalRoutines = class sealed
  public
    /// <summary>Only this unit calls it</summary>
    class function P_PointLineSqrDistance(const AX, AY: fixed_t; const ALine: Pline_t): integer; static;
  end;

//==============================================================================
//
// P_PointLineSqrDistance
//
//==============================================================================
class function TBouncingLocalRoutines.P_PointLineSqrDistance(const AX, AY: fixed_t; const ALine: Pline_t): integer;
var
  LA, LB, LC, LD: integer;
  LDot: int64;
  LLen_sq: int64;
  LParam: int64;
  LXx, LYy: integer;
  LDx, LDy: integer;
  LX1, LX2, LY1, LY2: integer;
  LIx, LIy: integer;
begin
  LX1 := ALine.v1.x div FRACUNIT;
  LY1 := ALine.v1.y div FRACUNIT;
  LX2 := ALine.v2.x div FRACUNIT;
  LY2 := ALine.v2.y div FRACUNIT;
  LIx := AX div FRACUNIT;
  LIy := AY div FRACUNIT;

  LA := LIx - LX1;
  LB := LIy - LY1;
  LC := LX2 - LX1;
  LD := LY2 - LY1;

  LDot := (LA * LC) + (LB * LD);
  LLen_sq := (LC * LC) + (LD * LD);
  LParam := -1;
  if LLen_sq <> 0 then
    LParam := (LDot * FRACUNIT) div int64(LLen_sq);

  if LParam < 0 then
  begin
    LXx := LX1;
    LYy := LY1;
  end
  else if LParam > FRACUNIT then
  begin
    LXx := LX2;
    LYy := LY2;
  end
  else
  begin
    LXx := LX1 + (LParam * LC) div FRACUNIT;
    LYy := LY1 + (LParam * LD) div FRACUNIT;
  end;

  LDx := LIx - LXx;
  LDy := LIy - LYy;
  result := (LDx * LDx) + (LDy * LDy);
end;

//==============================================================================
//
// P_WallBounceMobj
//
//==============================================================================
class procedure TBouncingRoutines.P_WallBounceMobj(const AMo: Pmobj_t; const ALine: Pline_t);
var
  LS1, LS2: boolean;
  LD, LWall, LReflect: TVec2;
  LDist1, LDist2: integer;
  LNewx, LNewy: fixed_t;
begin
  LDist1 := TBouncingLocalRoutines.P_PointLineSqrDistance(AMo.x, AMo.y, ALine);
  LDist2 := TBouncingLocalRoutines.P_PointLineSqrDistance(AMo.x + AMo.momx, AMo.y + AMo.momy, ALine);
  LS1 := TRendererMain.R_PointOnLineSide(AMo.x, AMo.y, ALine);
  LS2 := TRendererMain.R_PointOnLineSide(AMo.x + AMo.momx, AMo.y + AMo.momy, ALine);
  if (LS1 <> LS2) or ((LS1 = LS2) and (LDist2 < LDist1)) then
  begin
    LD[0] := AMo.momx / FRACUNIT;
    LD[1] := AMo.momy / FRACUNIT;
    LWall[0] := ALine.dx / FRACUNIT;
    LWall[1] := ALine.dy / FRACUNIT;
    TVectorMath.CalculateReflect2(LD, LWall, LReflect);
    AMo.momx := Round(LReflect[0] * FRACUNIT);
    AMo.momy := Round(LReflect[1] * FRACUNIT);
    AMo.angle := TRendererMain.R_PointToAngle2(0, 0, AMo.momx, AMo.momy);
  end;
  LNewx := AMo.x + AMo.momx;
  LNewy := AMo.y + AMo.momy;
  if TMapBaseRoutines.P_TryMove(AMo, LNewx, LNewy) then
  begin
    AMo.x := LNewx;
    AMo.y := LNewy;
  end;
end;

end.

