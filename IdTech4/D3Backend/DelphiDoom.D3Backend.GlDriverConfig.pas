{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the configuration of a context                 }
{                                                                              }
{  The members of glconfig_t that the backend reads, asked to the driver of a  }
{  context as R_InitOpenGL and R_CheckPortableExtensions ask them              }
{  (renderer\RenderSystem_init.cpp of the Doom 3 GPL Source Code, id           }
{  Software; Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media          }
{  company).                                                                   }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlDriverConfig;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Renderer.Types;

type
  /// <summary>The configuration of the renderer of the context that is current on the device</summary>
  TD3GlDriverConfig = class sealed
  strict private
    class function HasExtension(const AExtensions, AName: AnsiString): Boolean; static;
    class function ReadInteger(const ADevice: ID3GlDevice; const AName: Cardinal): Integer; static;
    class function Version(const AText: AnsiString): Single; static;
  public
    /// <summary>
    ///   R_CheckPortableExtensions on the strings and the integers of the driver (an extension is found as strstr
    ///   finds it, anywhere in GL_EXTENSIONS): the texture units limited to 1..MAX_MULTITEXTURE_UNITS as when the
    ///   context is made, the image units (at least the texture units; asked only with GL_ARB_multitexture, as the
    ///   original, and GL_ARB_fragment_program, which defines the question), the stencil bits, the maximum texture size,
    ///   S3TC, anisotropy, LOD bias (OpenGL 1.4 or GL_EXT_texture_lod), cube maps, 3D textures, the shared palette,
    ///   the stencil wrap, the depth bounds test and the two ARB program extensions; the window is AWidth x AHeight
    /// </summary>
    class function Read(const ADevice: ID3GlDevice; const AWidth, AHeight: Integer): TD3BackendRendererConfig;
      static;
  end;

implementation

uses
  System.SysUtils,
  System.AnsiStrings,
  System.Math,
  dglOpenGL,
  DelphiDoom.D3Backend.Types;

const
  // glConfig.glVersion is a float compared with the double 1.4: a driver of exactly 1.4 is below it (1.4f is
  // 1.39999998), as in the original
  MIN_LOD_BIAS_VERSION: Double = 1.4;
  DEFAULT_TEXTURE_SIZE = 256;

{ TD3GlDriverConfig }

class function TD3GlDriverConfig.HasExtension(const AExtensions, AName: AnsiString): Boolean;
begin
  Result := System.AnsiStrings.AnsiPos(AName, AExtensions) > 0;
end;

class function TD3GlDriverConfig.ReadInteger(const ADevice: ID3GlDevice; const AName: Cardinal): Integer;
begin
  Result := 0;
  ADevice.GetIntegerv(AName, @Result);
end;

class function TD3GlDriverConfig.Version(const AText: AnsiString): Single;
var
  LEnd: Integer;
  LDot: Boolean;
begin
  // glConfig.glVersion = atof( glConfig.version_string ): the number at the start of the text ("1.4.0" is 1.4)
  LEnd := 1;
  LDot := False;
  while (LEnd <= Length(AText)) and ((AText[LEnd] in ['0'..'9']) or ((AText[LEnd] = '.') and not LDot)) do
  begin
    LDot := LDot or (AText[LEnd] = '.');
    Inc(LEnd);
  end;
  if not TryStrToFloat(string(Copy(AText, 1, LEnd - 1)), Result, TFormatSettings.Invariant) then
    Result := 0;
end;

class function TD3GlDriverConfig.Read(const ADevice: ID3GlDevice;
  const AWidth, AHeight: Integer): TD3BackendRendererConfig;
var
  LExtensions: AnsiString;
  LUnits: Integer;
  LImageUnits: Integer;
begin
  Result := TD3BackendRendererConfig.Make(AWidth, AHeight);
  LExtensions := ADevice.GetString(GL_EXTENSIONS);
  LUnits := 1;
  LImageUnits := 0;
  if HasExtension(LExtensions, 'GL_ARB_multitexture') then
  begin
    LUnits := ReadInteger(ADevice, GL_MAX_TEXTURE_UNITS_ARB);
    // without the extension the question is GL_INVALID_ENUM, an error that GL_CheckErrors would report later
    if HasExtension(LExtensions, 'GL_ARB_fragment_program') then
      LImageUnits := ReadInteger(ADevice, GL_MAX_TEXTURE_IMAGE_UNITS_ARB);
  end;
  Result.Gl.MaxTextureUnits := EnsureRange(LUnits, 1, MAX_MULTITEXTURE_UNITS);
  Result.Gl.MaxTextureImageUnits := Max(LImageUnits, Result.Gl.MaxTextureUnits);
  Result.Gl.StencilBits := ReadInteger(ADevice, GL_STENCIL_BITS);
  Result.Gl.CubeMapAvailable := HasExtension(LExtensions, 'GL_ARB_texture_cube_map');
  Result.Gl.Texture3DAvailable := HasExtension(LExtensions, 'GL_EXT_texture3D');
  Result.Gl.StencilWrapAvailable := HasExtension(LExtensions, 'GL_EXT_stencil_wrap');
  Result.Gl.DepthBoundsTestAvailable := HasExtension(LExtensions, 'GL_EXT_depth_bounds_test');

  Result.Images.MaxTextureSize := ReadInteger(ADevice, GL_MAX_TEXTURE_SIZE);
  if Result.Images.MaxTextureSize <= 0 then
    Result.Images.MaxTextureSize := DEFAULT_TEXTURE_SIZE;
  Result.Images.TextureCompressionAvailable := HasExtension(LExtensions, 'GL_ARB_texture_compression') and
    HasExtension(LExtensions, 'GL_EXT_texture_compression_s3tc');
  Result.Images.AnisotropicAvailable := HasExtension(LExtensions, 'GL_EXT_texture_filter_anisotropic');
  Result.Images.TextureLodBiasAvailable := (Version(ADevice.GetString(GL_VERSION)) >= MIN_LOD_BIAS_VERSION) or
    HasExtension(LExtensions, 'GL_EXT_texture_lod');
  Result.Images.SharedTexturePaletteAvailable := HasExtension(LExtensions, 'GL_EXT_shared_texture_palette');
  Result.Images.CubeMapAvailable := Result.Gl.CubeMapAvailable;

  Result.Programs.VertexProgramAvailable := HasExtension(LExtensions, 'GL_ARB_vertex_program');
  Result.Programs.FragmentProgramAvailable := HasExtension(LExtensions, 'GL_ARB_fragment_program');
end;

end.
