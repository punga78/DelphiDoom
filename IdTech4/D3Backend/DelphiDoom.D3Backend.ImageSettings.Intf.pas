{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the images (contract)             }
{                                                                              }
{  The image_* cvars and the members of idImageManager that the uploads of     }
{  the images read (the filters that ChangeTextureFilter computes), with       }
{  r_ignoreGLErrors and com_developer. Written for the repository.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The settings of the uploads of the images. They are read at every upload, as the original reads its idCVar
  /// </summary>
  ID3ImageSettings = interface
    ['{5A8C1E37-2D94-4B6F-A0C3-E71B49F26D58}']
    /// <summary>image_useCompression (default true): false asks every image in high quality</summary>
    function UseCompression: Boolean;
    /// <summary>image_useNormalCompression (default 2: DXT5 with red in alpha; 1: 8 bit palette)</summary>
    function UseNormalCompression: Integer;
    /// <summary>image_useAllFormats (default true): intensity and luminance with alpha allowed</summary>
    function UseAllFormats: Boolean;
    /// <summary>image_downSize (default 0)</summary>
    function DownSize: Integer;
    /// <summary>image_downSizeLimit (default 256)</summary>
    function DownSizeLimit: Integer;
    /// <summary>image_downSizeSpecular (default 0)</summary>
    function DownSizeSpecular: Integer;
    /// <summary>image_downSizeSpecularLimit (default 64)</summary>
    function DownSizeSpecularLimit: Integer;
    /// <summary>image_downSizeBump (default 0)</summary>
    function DownSizeBump: Integer;
    /// <summary>image_downSizeBumpLimit (default 128)</summary>
    function DownSizeBumpLimit: Integer;
    /// <summary>image_forceDownSize (default false)</summary>
    function ForceDownSize: Boolean;
    /// <summary>image_colorMipLevels (default false): every mip level of a diffuse map blended with a colour</summary>
    function ColorMipLevels: Boolean;
    /// <summary>globalImages->textureMinFilter (GL_LINEAR_MIPMAP_LINEAR with the default image_filter)</summary>
    function TextureMinFilter: Integer;
    /// <summary>globalImages->textureMaxFilter (GL_LINEAR with the default image_filter)</summary>
    function TextureMaxFilter: Integer;
    /// <summary>globalImages->textureAnisotropy (image_anisotropy limited to 1..maxTextureAnisotropy)</summary>
    function TextureAnisotropy: Single;
    /// <summary>globalImages->textureLODBias (image_lodbias, default 0)</summary>
    function TextureLodBias: Single;
    /// <summary>r_ignoreGLErrors (default true): GL_CheckErrors prints nothing</summary>
    function IgnoreGlErrors: Boolean;
    /// <summary>com_developer (default false): the default image is a grey square with a white border</summary>
    function Developer: Boolean;
  end;

implementation

end.
