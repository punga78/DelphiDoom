{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the uploads of the images (types)              }
{                                                                              }
{  The members of glconfig_t that idImage reads when it gives a texture to     }
{  GL. Written for the repository.                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Image.Types;

{$I DelphiDoom.D3Backend.inc}

interface

const
  /// <summary>idImage::TEXTURE_NOT_LOADED: the texnum of an image that GL does not have (-1 as a GLuint)</summary>
  D3_TEXTURE_NOT_LOADED = Cardinal($FFFFFFFF);

type
  /// <summary>The members of glconfig_t that the uploads of the images read</summary>
  TD3ImageConfig = record
    /// <summary>glConfig.isInitialized: without a context an image keeps its parameters and gets no texture</summary>
    IsInitialized: Boolean;
    /// <summary>glConfig.maxTextureSize: a bigger image is halved on both sides until it fits</summary>
    MaxTextureSize: Integer;
    /// <summary>glConfig.textureCompressionAvailable (GL_ARB_texture_compression and the S3TC formats)</summary>
    TextureCompressionAvailable: Boolean;
    /// <summary>glConfig.sharedTexturePaletteAvailable (the 8 bit normal maps of the NV paths)</summary>
    SharedTexturePaletteAvailable: Boolean;
    /// <summary>glConfig.anisotropicAvailable (GL_EXT_texture_filter_anisotropic)</summary>
    AnisotropicAvailable: Boolean;
    /// <summary>glConfig.textureLODBiasAvailable (GL_EXT_texture_lod_bias)</summary>
    TextureLodBiasAvailable: Boolean;
    /// <summary>glConfig.cubeMapAvailable: without it a cube image gets no texture</summary>
    CubeMapAvailable: Boolean;
    /// <summary>
    ///   A context of the ARB2 path: 2048 texels, S3TC, anisotropy and LOD bias, cube maps, no shared palette
    /// </summary>
    class function Make: TD3ImageConfig; static;
  end;

implementation

{ TD3ImageConfig }

class function TD3ImageConfig.Make: TD3ImageConfig;
begin
  Result.IsInitialized := True;
  Result.MaxTextureSize := 2048;
  Result.TextureCompressionAvailable := True;
  Result.SharedTexturePaletteAvailable := False;
  Result.AnisotropicAvailable := True;
  Result.TextureLodBiasAvailable := True;
  Result.CubeMapAvailable := True;
end;

end.
