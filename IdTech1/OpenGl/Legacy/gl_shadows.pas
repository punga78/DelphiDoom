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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

//
// JVAL
//
// Simple shadows using existing lightmap texture
//

unit gl_shadows;

{$I Doom32.inc}

interface

uses
  m_fixed,
  r_dynlights;

const
  SHADOWSDRAWRANGE = 2048 * FRACUNIT;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlShadowRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variable
    const
      gl_drawshadows: boolean = true;
    /// <summary>Creates the texture of the dynamic shadows</summary>
    class procedure gld_InitDynamicShadows; static;
    /// <summary>Releases the texture of the dynamic shadows</summary>
    class procedure gld_DynamicShadowsDone; static;
    /// <summary>Texture of the dynamic shadow</summary>
    class function gld_GetDynamicShadow(const ARadious: integer): PGLDRenderLight; static;
  end;


implementation

uses
  d_delphi,
  gl_defs;

const
  SHADOWSTEP = 16;
  NUMSHADOWS = 16;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlShadowsData = class sealed
  public
    class var
      shadows: array[0..NUMSHADOWS - 1] of GLDRenderLight;
  end;

//==============================================================================
//
// gld_InitDynamicShadows
//
//==============================================================================
class procedure TGlShadowRoutines.gld_InitDynamicShadows;
var
  LI: integer;
begin
  ZeroMemory(@TGlShadowsData.shadows, SizeOf(TGlShadowsData.shadows));
  for LI := 0 to NUMSHADOWS - 1 do
  begin
    TGlShadowsData.shadows[LI].r := 0.0;
    TGlShadowsData.shadows[LI].g := 0.0;
    TGlShadowsData.shadows[LI].b := 0.0;
    TGlShadowsData.shadows[LI].radius := (1 + LI) * SHADOWSTEP / MAP_COEFF;
    TGlShadowsData.shadows[LI].x := 0.0;
    TGlShadowsData.shadows[LI].y := 0.0;
    TGlShadowsData.shadows[LI].z := 0.0;
    TGlShadowsData.shadows[LI].shadow := true;
  end;
end;

//==============================================================================
//
// gld_DynamicShadowsDone
//
//==============================================================================
class procedure TGlShadowRoutines.gld_DynamicShadowsDone;
begin
end;

//==============================================================================
//
// gld_GetDynamicShadow
//
//==============================================================================
class function TGlShadowRoutines.gld_GetDynamicShadow(const ARadious: integer): PGLDRenderLight;
var
  LIdx: integer;
begin
  LIdx := ARadious div SHADOWSTEP;
  if LIdx < 0 then
    LIdx := 0
  else if LIdx >= NUMSHADOWS then
    LIdx := NUMSHADOWS - 1;
  result := @TGlShadowsData.shadows[LIdx];
end;

end.
