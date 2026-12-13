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
//  Chase camera, teleport zoom effect
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_camera;

{$I Doom32.inc}

interface

uses
  d_player,
  m_fixed,
  p_mobj_h;

//==============================================================================
//
// R_AdjustChaseCamera
//
//==============================================================================
procedure R_AdjustChaseCamera;

//==============================================================================
//
// R_AdjustTeleportZoom
//
//==============================================================================
procedure R_AdjustTeleportZoom(const APlayer: Pplayer_t);

var
  chasecamera: boolean;
  chasecamera_viewxy: integer;
  chasecamera_viewz: integer;

const
  CHASECAMERA_XY_MIN = 8;
  CHASECAMERA_XY_MAX = 128;
  CHASECAMERA_Z_MIN = -8;
  CHASECAMERA_Z_MAX = 64;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererCameras = class sealed
  public
    /// <summary>Moves the view behind the player for the chase camera</summary>
    class procedure R_AdjustChaseCamera; static;
    /// <summary>Applies the field of view zoom of a teleport</summary>
    class procedure R_AdjustTeleportZoom(const APlayer: Pplayer_t); static;
  end;

implementation

uses
  d_delphi,
  tables,
  p_3dfloors,
  p_sight,
  p_map,
  udmf_telept,
  r_defs,
  r_main,
  r_data,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.X87,
{$ENDIF}
  r_draw;

const
  CAMERARADIOUS = 8 * FRACUNIT;

procedure R_AdjustChaseCamera;
begin
  TRendererCameras.R_AdjustChaseCamera;
end;

procedure R_AdjustTeleportZoom(const APlayer: Pplayer_t);
begin
  TRendererCameras.R_AdjustTeleportZoom(APlayer);
end;

//==============================================================================
// R_AdjustChaseCamera
//
// P_AdjustChaseCamera
//
// JVAL: Adjust the chace camera position
//       A bit clumsy but works OK
//
//==============================================================================
class procedure TRendererCameras.R_AdjustChaseCamera;
var
  LC_an: angle_t;
  LCx, LCy, LCz: fixed_t;
  LDx, LDy: fixed_t;
  LLoops: integer;
  LSec: Psector_t;
  LSec2: Psector_t;
  LCeilz, LFloorz: fixed_t;
begin
  if chasecamera then
  begin
    LC_an := (viewangle + ANG180) shr FRACBITS;
    LDx := chasecamera_viewxy * fixedcosine[LC_an];
    LDy := chasecamera_viewxy * fixedsine[LC_an];

    LLoops := 0;
    repeat
      LCx := viewx + LDx;
      LCy := viewy + LDy;

      LSec := TRendererMain.R_PointInSubSector(LCx, LCy).sector;
      LCz := viewz + chasecamera_viewz * FRACUNIT; // JVAL: Slopes
      LCeilz := T3dFloorRoutines.P_3dCeilingHeight(LSec, LCx, LCy, LCz) +
               TMapBaseRoutines.P_SectorJumpOverhead(LSec
{$IFDEF HERETIC_OR_HEXEN}, viewplayer
{$ENDIF}) - 1 - CAMERARADIOUS; // JVAL: 3d floors
      if LCz > LCeilz then
        LCz := LCeilz
      else
      begin
        LFloorz := T3dFloorRoutines.P_3dFloorHeight(LSec, LCx, LCy, LCz) + CAMERARADIOUS; // JVAL: Slopes
        if LCz < LFloorz then
          LCz := LFloorz
      end;

      if {(sec.renderflags and SRF_SLOPED <> 0) or} TSightRoutines.P_CheckCameraSight(LCx, LCy, LCz, viewplayer.mo) then // JVAL: Slopes
        if not T3dFloorRoutines.P_PtInSolidFloor2(LCx, LCy, LCz, CAMERARADIOUS) then  // JVAL: 3d Floors
          break;

      LDx := LDx * 31 div 32;
      LDy := LDy * 31 div 32;
      inc(LLoops);
    until LLoops > 64;
{$IFNDEF OPENGL}
    if LLoops > 1 then
      TRendererDraw.R_PlayerViewBlanc(aprox_black);
{$ENDIF}
    viewx := LCx;
    viewy := LCy;

    LSec2 := TRendererMain.R_PointInSubsector(viewx, viewy).sector;
    LFloorz := T3dFloorRoutines.P_3dFloorHeight(LSec2, viewx, viewy, LCz);  // JVAL: Slopes
    if LCz < LFloorz then
      LCz := LFloorz + CAMERARADIOUS; // JVAL: Slopes
    LCeilz := T3dFloorRoutines.P_3dCeilingHeight(LSec2, viewx, viewy, LCz) +
             TMapBaseRoutines.P_SectorJumpOverhead(LSec2
{$IFDEF HERETIC_OR_HEXEN}, viewplayer
{$ENDIF});  // JVAL: Slopes
    if LCz > LCeilz then
      LCz := LCeilz - CAMERARADIOUS;  // JVAL: Slopes

    viewz := LCz;
  end;

end;

//==============================================================================
//
// R_AdjustTeleportZoom
//
//==============================================================================
class procedure TRendererCameras.R_AdjustTeleportZoom(const APlayer: Pplayer_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
{$IFDEF CPUX86}
  LDistf: float;
{$ENDIF}
  LDist: fixed_t;
begin
  if APlayer.teleporttics <= 0 then
    exit;

  LMo := APlayer.mo;
  if not Assigned(LMo) then
    exit;

  LAn := LMo.angle div FRACUNIT;

{$IFDEF CPUX86}
  LDistf := Sqr(APlayer.teleporttics / FRACUNIT) / (TELEPORTZOOM / FRACUNIT);
  LDist := Round(LDistf * FRACUNIT);
{$ELSE}
  // issue #40: distf is a Single stored after a quotient computed in 64 bits of mantissa
  LDist := TRendererX87.TeleportDistance(APlayer.teleporttics, TELEPORTZOOM);
{$ENDIF}
  viewx := viewx - TEngineFixedRoutines.FixedMul(LDist, fixedcosine[LAn]);
  viewy := viewy - TEngineFixedRoutines.FixedMul(LDist, fixedsine[LAn]);
end;

end.
