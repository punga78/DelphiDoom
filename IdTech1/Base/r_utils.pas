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
//  Rendering utility functions
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_utils;

{$I Doom32.inc}

interface

uses
  m_fixed;

//==============================================================================
//
// R_PointToScreenBufferEx2
//
//==============================================================================

//==============================================================================
//
// R_ColumnToScreenBuffer
//
//==============================================================================

//==============================================================================
//
// R_PointToScreen
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererProjections = class sealed
  public
    //==============================================================================
    //
    // R_PointToScreenBuffer
    //
    //==============================================================================
    /// <summary>Screen position of a point of the world, false when it is behind the view</summary>
    class function R_PointToScreenBuffer(const AWx, AWy, AWz: fixed_t; var AX, AY: Integer): boolean; static;
    //==============================================================================
    //
    // R_PointToScreenBufferEx
    //
    //==============================================================================
    /// <summary>Screen position of a point of the world with the floating point projection</summary>
    class function R_PointToScreenBufferEx(const AWx, AWy, AWz: fixed_t; var AX, AY: Integer): boolean; static;
  end;

implementation

uses
  d_delphi,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.X87,
{$ENDIF}
  r_main,
  r_draw;

//==============================================================================
//
// R_PointToScreenBuffer
//
//==============================================================================
class function TRendererProjections.R_PointToScreenBuffer(const AWx, AWy, AWz: fixed_t; var AX, AY: Integer): boolean;
var
  LTr_x: fixed_t;
  LTr_y: fixed_t;
  LGxt: fixed_t;
  LGyt: fixed_t;
  LTx: fixed_t;
  LTz: fixed_t;
  LXscale: fixed_t;
begin
  result := true;
  LTr_x := AWx - TRendererMain.viewx;
  LTr_y := AWy - TRendererMain.viewy;
  LGxt := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos);
  LGyt := -TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);
  LTz := LGxt - LGyt;
  if LTz < 0 then
  begin
    result := false;
    exit;
  end;

  LXscale := TEngineFixedRoutines.FixedDiv(TRendererMain.projection, LTz);
  if LXscale <= 0 then
  begin
    result := false;
    exit;
  end;

  LGxt := -TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewsin);
  LGyt := TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewcos);
  LTx := -(LGyt + LGxt);

  AX := TRendererMain.centerx + TEngineFixedRoutines.FixedInt(TEngineFixedRoutines.FixedMul(LTx, LXscale));
  if AX >= TRendererDraw.viewwidth then
  begin
    result := false;
    exit;
  end
  else if AX < 0 then
  begin
    result := false;
    exit;
  end;

  LXscale := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LTz);
  AY := TRendererMain.centery - TEngineFixedRoutines.FixedInt(TEngineFixedRoutines.FixedMul(AWz - TRendererMain.viewz, LXscale));
  if AY >= TRendererDraw.viewheight then
  begin
    result := false;
    exit;
  end
  else if AY < 0 then
  begin
    result := false;
    exit;
  end;
end;

//==============================================================================
//
// R_PointToScreenBufferEx
//
//==============================================================================
class function TRendererProjections.R_PointToScreenBufferEx(const AWx, AWy, AWz: fixed_t; var AX, AY: Integer): boolean;
var
  LX1, LY1: float;
  LTr_x: float;
  LTr_y: float;
  LTr_z: float;
  LTx: float;
  LTz: float;
  LXscale: float;
  LYscale: float;
  LDcos, LDsin: float;
{$IFNDEF CPUX86}
  LInside: boolean;
{$ENDIF}
begin
{$IFNDEF CPUX86}
  // issue #40: every intermediate value is a Single stored after an expression of the 32 bit FPU (64 bits of
  // mantissa); the old code below runs only where the class gives up (a point on the plane of the view)
  if TRendererX87.ScreenPoint(AWx - TRendererMain.viewx, AWy - TRendererMain.viewy, AWz - TRendererMain.viewz, TRendererMain.viewcos, TRendererMain.viewsin, TRendererMain.projection, TRendererMain.projectiony,
    TRendererMain.centerx, TRendererMain.centery, TRendererDraw.viewwidth, TRendererDraw.viewheight, AX, AY, LInside) then
  begin
    result := LInside;
    while (abs(AX) > FRACUNIT) or (abs(AY) > FRACUNIT) do
    begin
      AX := AX div 2;
      AY := AY div 2;
    end;
    exit;
  end;
{$ENDIF}
  result := true;
  LTr_x := (AWx - TRendererMain.viewx) / FRACUNIT;
  LTr_y := (AWy - TRendererMain.viewy) / FRACUNIT;
  LTr_z := (AWz - TRendererMain.viewz) / FRACUNIT;
  LDcos := TRendererMain.viewcos / FRACUNIT;
  LDsin := TRendererMain.viewsin / FRACUNIT;
  LTz := LTr_x * LDcos + LTr_y * LDsin;

  LXscale := TRendererMain.projection / FRACUNIT / LTz;

  LTx := LTr_x * LDsin - LTr_y * LDcos;

  LX1 := TRendererMain.centerx + LTx * LXscale;

  result := result and (LX1 < TRendererDraw.viewwidth) and (LX1 >= 0);

  LYscale := TRendererMain.projectiony / FRACUNIT / LTz;
  LY1 := TRendererMain.centery - LTr_z * LYscale;

  result := result and (LY1 < TRendererDraw.viewheight) and (LY1 >= 0);

  AX := trunc(LX1);
  AY := trunc(LY1);
  while (abs(AX) > FRACUNIT) or (abs(AY) > FRACUNIT) do
  begin
    AX := AX div 2;
    AY := AY div 2;
  end;
end;

end.
