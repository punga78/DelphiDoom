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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_scale;

{$I Doom32.inc}

interface

uses
  m_fixed,
  tables;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererScales = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variable first
      precisescalefromglobalangle: Boolean = true;
      max_rwscale: integer = 64 * FRACUNIT;
    //==============================================================================
    //
    // R_ScaleFromGlobalAngle
    //
    //==============================================================================
    /// <summary>Texture mapping scale of the current seg at the given view angle, fixed point</summary>
    class function R_ScaleFromGlobalAngle(const AVisangle: angle_t; out AOverflow: boolean): fixed_t; static;
    //==============================================================================
    //
    // R_ScaleFromGlobalAngle_Fixed
    //
    //==============================================================================
    /// <summary>As R_ScaleFromGlobalAngle without the overflow flag</summary>
    class function R_ScaleFromGlobalAngle_Fixed(const AVisangle: angle_t): fixed_t; static;
    //==============================================================================
    //
    // R_ScaleFromGlobalAngle_DBL
    //
    //==============================================================================
    /// <summary>As R_ScaleFromGlobalAngle in floating point</summary>
    class function R_ScaleFromGlobalAngle_DBL(const AVisangle: angle_t): double; static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.X87,
{$ENDIF}
  r_segs,
  r_main;

//==============================================================================
//
// R_ScaleFromGlobalAngle
// Returns the texture mapping scale
//  for the current line (horizontal span)
//  at the given angle.
// rw_distance must be calculated first.
//
// JVAL: SOS -> Here lays a problem with rendering accuracy
//
//==============================================================================
class function TRendererScales.R_ScaleFromGlobalAngle(const AVisangle: angle_t; out AOverflow: boolean): fixed_t;
var
  LAnglea: angle_t;
  LAngleb: angle_t;
  LNum: fixed_t;
  LDen: integer;
begin
  LAnglea := ANG90 + (AVisangle - TRendererMain.viewangle);
  LAngleb := ANG90 + (AVisangle - TRendererSegs.rw_normalangle);

  LNum := TEngineFixedRoutines.FixedMul(TRendererMain.projectiony, TEngineTableRoutines.fixedsine[LAngleb shr FRACBITS]); // JVAL For correct aspect
  LDen := TEngineFixedRoutines.FixedMul(TRendererSegs.rw_distance, TEngineTableRoutines.fixedsine[LAnglea shr FRACBITS]);

// JVAL: SOS -> Using  result := FixedDivEx(num, den); Exit; eliminates rendering
//        precision erros but crash the game as rw_scale & rw_scalestep are 16:16
//        fixed point
  if LDen > TEngineFixedRoutines.FixedInt(LNum) then
  begin
    result := TEngineFixedRoutines.FixedDiv(LNum, LDen);
    // JVAL: Change it to 256 * FRACUNIT ??  - original
    // [kb] use R_WiggleFix clamp
    if result > max_rwscale then
    begin
      result := max_rwscale;
      AOverflow := TRendererScales.precisescalefromglobalangle;
    end
    else if result < 256 then
    begin
      result := 256;
      AOverflow := TRendererScales.precisescalefromglobalangle;
    end
    else
      AOverflow := false;
  end
  else
  begin
    result := max_rwscale;
    AOverflow := TRendererScales.precisescalefromglobalangle;
  end;
end;

//==============================================================================
//
// R_ScaleFromGlobalAngle_Fixed
//
//==============================================================================
class function TRendererScales.R_ScaleFromGlobalAngle_Fixed(const AVisangle: angle_t): fixed_t;
var
  LAnglea: angle_t;
  LAngleb: angle_t;
  LNum: fixed_t;
  LDen: integer;
begin
  LAnglea := ANG90 + (AVisangle - TRendererMain.viewangle);
  LAngleb := ANG90 + (AVisangle - TRendererSegs.rw_normalangle);

  LNum := TEngineFixedRoutines.FixedMul(TRendererMain.projectiony, TEngineTableRoutines.fixedsine[LAngleb shr FRACBITS]); // JVAL For correct aspect
  LDen := TEngineFixedRoutines.FixedMul(TRendererSegs.rw_distance, TEngineTableRoutines.fixedsine[LAnglea shr FRACBITS]);

// JVAL: SOS -> Using  result := FixedDivEx(num, den); Exit; eliminates rendering
//        precision erros but crash the game as rw_scale & rw_scalestep are 16:16
//        fixed point
  if LDen > TEngineFixedRoutines.FixedInt(LNum) then
  begin
    result := TEngineFixedRoutines.FixedDiv(LNum, LDen);
  // JVAL: Change it to 256 * FRACUNIT ??  - original
    if result > max_rwscale {64 * FRACUNIT} then
    begin
      result := max_rwscale{64 * FRACUNIT};
    end
    else if result < 256 then
    begin
      result := 256;
    end;
  end
  else
  begin
    result := max_rwscale{64 * FRACUNIT};
  end;
end;

//==============================================================================
// R_ScaleFromGlobalAngle_DBL
//
//const
//  MINSCALE = 16;
//  MAXSCALE = 2048 * FRACUNIT;
//
//==============================================================================
class function TRendererScales.R_ScaleFromGlobalAngle_DBL(const AVisangle: angle_t): double;
var
  LAnglea: angle_t;
  LAngleb: angle_t;
  LNum: Double;
  LDen: Double;
begin
  LAnglea := ANG90 + (AVisangle - TRendererMain.viewangle);
  LAngleb := ANG90 + (AVisangle - TRendererSegs.rw_normalangle);

{$IFNDEF CPUX86}
  // the same number as the 32 bit FPU (issue #40)
  result := TRendererX87.ScaleFromAngles(TRendererMain.projectiony, TRendererSegs.rw_distance, LAnglea, LAngleb, max_rwscale);
  exit;
{$ENDIF}
  LNum := TRendererMain.projectiony * Sin(LAngleb * ANGLE_T_TO_RAD);
  LDen := TRendererSegs.rw_distance * Sin(LAnglea * ANGLE_T_TO_RAD);

  if LDen = 0 then
  begin
    if LNum < 0 then
      result := 256 //MINSCALE
    else
      result := max_rwscale; //MAXSCALE;
  end
  else
  begin
    result := (LNum / LDen) * FRACUNIT;
    if result < 256 {MINSCALE} then
      result := 256 {MINSCALE}
    else if result > max_rwscale {MAXSCALE} then
      result := max_rwscale {MAXSCALE};
  end;

end;

end.
