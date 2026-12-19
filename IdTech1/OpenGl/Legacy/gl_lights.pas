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

unit gl_lights;

{$I Doom32.inc}

interface

uses
  d_delphi;

const
  GL_LIGHTBOOSTFACTOR = 192;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlUplightRoutines = class sealed
  strict private
    class procedure gld_BindLightTexture; static;
  public
    /// <summary>Sets the colour and the texture of the light boost</summary>
    class procedure gld_SetUplight(const AR, AG, AB: float); static;
  end;


implementation

uses
  m_fixed,
  dglOpenGl,
  gl_defs,
  gl_tex,
  r_lights,
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlLightsData = class sealed
  public
    class var
      lighttexture: PGLTexture;
  end;

//==============================================================================
//
// gld_BindLightTexture
//
//==============================================================================
class procedure TGlUplightRoutines.gld_BindLightTexture;
var
  LBuffer: PLongWordArray;
  LI: integer;
  LC: byte;
begin
  TGlTextureRoutines.last_gltexture := nil;
  if not Assigned(TGlLightsData.lighttexture) then
  begin
    TGlLightsData.lighttexture := TZoneRoutines.Z_Malloc(SizeOf(GLTexture), PU_STATIC, nil);
    ZeroMemory(TGlLightsData.lighttexture, SizeOf(GLTexture));
    TGlLightsData.lighttexture.mipmap := TGlTextureRoutines.use_mipmapping;
    TGlLightsData.lighttexture.realtexwidth := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.realtexheight := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.leftoffset := 0;
    TGlLightsData.lighttexture.topoffset := 0;
    TGlLightsData.lighttexture.tex_width := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.tex_height := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.width := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.height := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.buffer_width := LIGHTBOOSTSIZE;
    TGlLightsData.lighttexture.buffer_height := LIGHTBOOSTSIZE;
    if TGlLightsData.lighttexture.buffer_width <> 0 then
      TGlLightsData.lighttexture.inv_buffer_width := 1.0 / TGlLightsData.lighttexture.buffer_width
    else
      TGlLightsData.lighttexture.inv_buffer_width := 0.0;
    if TGlLightsData.lighttexture.buffer_height <> 0 then
      TGlLightsData.lighttexture.inv_buffer_height := 1.0 / TGlLightsData.lighttexture.buffer_height
    else
      TGlLightsData.lighttexture.inv_buffer_height := 0.0;
    TGlLightsData.lighttexture.buffer_size := LIGHTBOOSTSIZE * LIGHTBOOSTSIZE * SizeOf(Cardinal);
    TGlLightsData.lighttexture.textype := GLDT_LIGHT;
    glGenTextures(1, @TGlLightsData.lighttexture.glTexID[Ord(CR_DEFAULT)]);
    glBindTexture(GL_TEXTURE_2D, TGlLightsData.lighttexture.glTexID[Ord(CR_DEFAULT)]);
    if not Assigned(TRendererLightsState.lightboost) then
      TRendererLights.R_InitLightBoost;
    LBuffer := TDelphiRoutines.malloc(TGlLightsData.lighttexture.buffer_size);
    // JVAL: Translate lightboost to texture
    for LI := 0 to LIGHTBOOSTSIZE * LIGHTBOOSTSIZE - 1 do
    begin
      LC := (TRendererLightsState.lightboost[LI] - FRACUNIT) shr 8;
      LBuffer[LI] := LC + LC shl 8 + LC shl 16 + LC shl 24;
    end;
    if TGlTextureRoutines.use_mipmapping then
    begin
      gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                        TGlLightsData.lighttexture.buffer_width, TGlLightsData.lighttexture.buffer_height,
                        GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
      if TGlDefsState.gl_texture_filter_anisotropic then
        glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
    end
    else
    begin
      glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                   TGlLightsData.lighttexture.buffer_width, TGlLightsData.lighttexture.buffer_height,
                   0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
    end;
    TDelphiRoutines.memfree(pointer(LBuffer), TGlLightsData.lighttexture.buffer_size);
  end;
  glBindTexture(GL_TEXTURE_2D, TGlLightsData.lighttexture.glTexID[Ord(CR_DEFAULT)]);
end;

//==============================================================================
//
// gld_SetUplight
//
//==============================================================================
class procedure TGlUplightRoutines.gld_SetUplight(const AR, AG, AB: float);
begin
  TGlUplightRoutines.gld_BindLightTexture;
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glAlphaFunc(GL_GEQUAL, 0.01);
  glColor4f(AR, AG, AB, 0.5);
end;

end.
