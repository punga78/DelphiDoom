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
// Volumetric dynamic lightmap using a single 3D texture
//

unit gl_lightmaps;

{$I Doom32.inc}

interface

uses
  d_delphi,
  dglOpenGL,
  DelphiDoom.Engine.GlLightmap.Types;

var
  gl_uselightmaps: boolean = true;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlLightmapRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      canuselightmaps: boolean = true;
  strict private
    class procedure Vox_ExportLightmap(const AFname: string); static;
  public
    /// <summary>Creates the dynamic lightmap and its 3D texture</summary>
    class procedure gld_InitLightmap; static;
    /// <summary>Releases the dynamic lightmap</summary>
    class procedure gld_LightmapDone; static;
    /// <summary>Computes the lightmap of the frame and binds it</summary>
    class procedure gld_ActivateLightmap; static;
    /// <summary>Stops the use of the lightmap</summary>
    class procedure gld_DeactivateLightmap; static;
    /// <summary>Suspends the lightmap for the things that must not receive it</summary>
    class procedure gld_PauseLightmap; static;
    /// <summary>Resumes the lightmap after gld_PauseLightmap</summary>
    class procedure gld_ResumeLightmap; static;
  end;


implementation

uses
  System.SysUtils,
  c_cmds,
  gl_defs,
  DelphiDoom.Engine.GlLightmap.Calculator;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlLightmapsData = class sealed
  public
    class var
      // The state and the calculation of the lightmap (DelphiDoom.Engine.GlLightmap.Calculator)
      FLightmap: TEngineGlLightmapCalculator;
      lightmap_tex_num: GLUint;
  end;

//==============================================================================
//
// Vox_ExportLightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.Vox_ExportLightmap(const AFname: string);
begin
  TGlLightmapsData.FLightmap.Export(AFname);
end;

//==============================================================================
//
// gld_InitLightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_InitLightmap;
begin
  glGenTextures(1, @TGlLightmapsData.lightmap_tex_num);

  TGlLightmapsData.FLightmap := TEngineGlLightmapCalculator.Create;

  TConsoleCommandRoutines.C_AddCmd('vox_exportlightmap', @TGlLightmapRoutines.Vox_ExportLightmap);
end;

//==============================================================================
//
// gld_LightmapDone
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_LightmapDone;
begin
  FreeAndNil(TGlLightmapsData.FLightmap);
  glDeleteTextures(1, @TGlLightmapsData.lightmap_tex_num);
end;

//==============================================================================
// gld_ActivateLightmap
//
// JVAL
//
// Activate Lightmap 3D texture, calls gld_CalculateLightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_ActivateLightmap;
var
  LTexGenSPlane, LTexGenTPlane, LTexGenRPlane: TVector4f;
begin
  glActiveTextureARB(GL_TEXTURE1_ARB);
  glEnable(GL_TEXTURE_3D);

  glTexEnvi(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_COMBINE_ARB);
  glTexEnvi(GL_TEXTURE_ENV, GL_RGB_SCALE_ARB, 2);
  glPixelStorei(GL_UNPACK_ALIGNMENT, 4);

  glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_WRAP_S, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_WRAP_T, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_WRAP_R, GL_CLAMP);

  glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MAG_FILTER, GL_LINEAR); //GL_NEAREST); //gl_tex_filter);
  glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MIN_FILTER, GL_LINEAR); //GL_NEAREST); //gl_tex_filter);

  glEnable(GL_TEXTURE_GEN_S);
  glEnable(GL_TEXTURE_GEN_T);
  glEnable(GL_TEXTURE_GEN_R);

  glTexGeni(GL_S, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
  glTexGeni(GL_T, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
  glTexGeni(GL_R, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);

  LTexGenSPlane[0] := MAP_COEFF / (LIGHTMAPSIZEX * LIGHTMAPUNIT);
  LTexGenSPlane[1] := 0.0;
  LTexGenSPlane[2] := 0.0;
  LTexGenSPlane[3] := 0.0;

  LTexGenTPlane[0] := 0.0;
  LTexGenTPlane[1] := MAP_COEFF / (LIGHTMAPSIZEY * LIGHTMAPUNIT);
  LTexGenTPlane[2] := 0.0;
  LTexGenTPlane[3] := 0.0;

  LTexGenRPlane[0] := 0.0;
  LTexGenRPlane[1] := 0.0;
  LTexGenRPlane[2] := MAP_COEFF / (LIGHTMAPSIZEZ * LIGHTMAPUNIT);
  LTexGenRPlane[3] := 0.0;

  glTexGenfv(GL_S, GL_OBJECT_PLANE, @LTexGenSPlane);
  glTexGenfv(GL_T, GL_OBJECT_PLANE, @LTexGenTPlane);
  glTexGenfv(GL_R, GL_OBJECT_PLANE, @LTexGenRPlane);

  if not TGlLightmapsData.FLightmap.Defined then
  begin
    glBindTexture(GL_TEXTURE_3D, TGlLightmapsData.lightmap_tex_num);
    glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_BASE_LEVEL, 0);
    glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MAX_LEVEL, 0);
  end;

  TGlLightmapsData.FLightmap.Calculate;
  TGlLightmapsData.FLightmap.PlaceTexture;

  glActiveTextureARB(GL_TEXTURE0_ARB);
  glEnable(GL_TEXTURE_2D);
end;

//==============================================================================
// gld_DeactivateLightmap
//
// JVAL
//
// Deactivate Lightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_DeactivateLightmap;
begin
  glActiveTextureARB(GL_TEXTURE1_ARB);
  glMatrixMode(GL_TEXTURE);
  glPopMatrix;
  glMatrixMode(GL_MODELVIEW);
  glDisable(GL_TEXTURE_3D);
  glActiveTextureARB(GL_TEXTURE0_ARB);
  glEnable(GL_TEXTURE_2D);
end;

//==============================================================================
//
// gld_PauseLightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_PauseLightmap;
begin
  glActiveTextureARB(GL_TEXTURE1_ARB);
  glDisable(GL_TEXTURE_3D);
  glActiveTextureARB(GL_TEXTURE0_ARB);
end;

//==============================================================================
//
// gld_ResumeLightmap
//
//==============================================================================
class procedure TGlLightmapRoutines.gld_ResumeLightmap;
begin
  glActiveTextureARB(GL_TEXTURE1_ARB);
  glEnable(GL_TEXTURE_3D);
  glActiveTextureARB(GL_TEXTURE0_ARB);
end;


end.
