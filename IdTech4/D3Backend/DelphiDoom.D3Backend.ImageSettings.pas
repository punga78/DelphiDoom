{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the images                        }
{                                                                              }
{  ID3ImageSettings as fields that start at the defaults of the original.      }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.ImageSettings.Intf;

type
  /// <summary>The settings of the images as fields, with the defaults of Image_init.cpp and RenderSystem_init</summary>
  TD3ImageSettings = class(TInterfacedObject, ID3ImageSettings)
  strict private
    FUseCompression: Boolean;
    FUseNormalCompression: Integer;
    FUseAllFormats: Boolean;
    FDownSize: Integer;
    FDownSizeLimit: Integer;
    FDownSizeSpecular: Integer;
    FDownSizeSpecularLimit: Integer;
    FDownSizeBump: Integer;
    FDownSizeBumpLimit: Integer;
    FForceDownSize: Boolean;
    FColorMipLevels: Boolean;
    FTextureMinFilter: Integer;
    FTextureMaxFilter: Integer;
    FTextureAnisotropy: Single;
    FTextureLodBias: Single;
    FIgnoreGlErrors: Boolean;
    FDeveloper: Boolean;
  public
    /// <summary>The defaults of the original</summary>
    constructor Create;
    /// <summary>image_useCompression</summary>
    function UseCompression: Boolean;
    /// <summary>image_useNormalCompression</summary>
    function UseNormalCompression: Integer;
    /// <summary>image_useAllFormats</summary>
    function UseAllFormats: Boolean;
    /// <summary>image_downSize</summary>
    function DownSize: Integer;
    /// <summary>image_downSizeLimit</summary>
    function DownSizeLimit: Integer;
    /// <summary>image_downSizeSpecular</summary>
    function DownSizeSpecular: Integer;
    /// <summary>image_downSizeSpecularLimit</summary>
    function DownSizeSpecularLimit: Integer;
    /// <summary>image_downSizeBump</summary>
    function DownSizeBump: Integer;
    /// <summary>image_downSizeBumpLimit</summary>
    function DownSizeBumpLimit: Integer;
    /// <summary>image_forceDownSize</summary>
    function ForceDownSize: Boolean;
    /// <summary>image_colorMipLevels</summary>
    function ColorMipLevels: Boolean;
    /// <summary>globalImages->textureMinFilter</summary>
    function TextureMinFilter: Integer;
    /// <summary>globalImages->textureMaxFilter</summary>
    function TextureMaxFilter: Integer;
    /// <summary>globalImages->textureAnisotropy</summary>
    function TextureAnisotropy: Single;
    /// <summary>globalImages->textureLODBias</summary>
    function TextureLodBias: Single;
    /// <summary>r_ignoreGLErrors</summary>
    function IgnoreGlErrors: Boolean;
    /// <summary>com_developer</summary>
    function Developer: Boolean;
    /// <summary>Sets image_useCompression</summary>
    procedure SetUseCompression(const AValue: Boolean);
    /// <summary>Sets image_useNormalCompression</summary>
    procedure SetUseNormalCompression(const AValue: Integer);
    /// <summary>Sets image_useAllFormats</summary>
    procedure SetUseAllFormats(const AValue: Boolean);
    /// <summary>Sets image_downSize and image_downSizeLimit</summary>
    procedure SetDownSize(const AValue, ALimit: Integer);
    /// <summary>Sets image_downSizeSpecular and image_downSizeSpecularLimit</summary>
    procedure SetDownSizeSpecular(const AValue, ALimit: Integer);
    /// <summary>Sets image_downSizeBump and image_downSizeBumpLimit</summary>
    procedure SetDownSizeBump(const AValue, ALimit: Integer);
    /// <summary>Sets image_forceDownSize</summary>
    procedure SetForceDownSize(const AValue: Boolean);
    /// <summary>Sets image_colorMipLevels</summary>
    procedure SetColorMipLevels(const AValue: Boolean);
    /// <summary>Sets the two filters that ChangeTextureFilter computes from image_filter</summary>
    procedure SetTextureFilters(const AMinFilter, AMaxFilter: Integer);
    /// <summary>Sets the anisotropy and the LOD bias</summary>
    procedure SetAnisotropyAndLodBias(const AAnisotropy, ALodBias: Single);
    /// <summary>Sets r_ignoreGLErrors</summary>
    procedure SetIgnoreGlErrors(const AValue: Boolean);
    /// <summary>Sets com_developer</summary>
    procedure SetDeveloper(const AValue: Boolean);
  end;

implementation

const
  // glext.h: the filters of the default image_filter, GL_LINEAR_MIPMAP_LINEAR and GL_LINEAR
  D3_GL_LINEAR_MIPMAP_LINEAR = $2703;
  D3_GL_LINEAR = $2601;

{ TD3ImageSettings }

constructor TD3ImageSettings.Create;
begin
  inherited Create;
  FUseCompression := True;
  FUseNormalCompression := 2;
  FUseAllFormats := True;
  FDownSizeLimit := 256;
  FDownSizeSpecularLimit := 64;
  FDownSizeBumpLimit := 128;
  FTextureMinFilter := D3_GL_LINEAR_MIPMAP_LINEAR;
  FTextureMaxFilter := D3_GL_LINEAR;
  FTextureAnisotropy := 1;
  FTextureLodBias := 0;
  FIgnoreGlErrors := True;
end;

function TD3ImageSettings.UseCompression: Boolean;
begin
  Result := FUseCompression;
end;

function TD3ImageSettings.UseNormalCompression: Integer;
begin
  Result := FUseNormalCompression;
end;

function TD3ImageSettings.UseAllFormats: Boolean;
begin
  Result := FUseAllFormats;
end;

function TD3ImageSettings.DownSize: Integer;
begin
  Result := FDownSize;
end;

function TD3ImageSettings.DownSizeLimit: Integer;
begin
  Result := FDownSizeLimit;
end;

function TD3ImageSettings.DownSizeSpecular: Integer;
begin
  Result := FDownSizeSpecular;
end;

function TD3ImageSettings.DownSizeSpecularLimit: Integer;
begin
  Result := FDownSizeSpecularLimit;
end;

function TD3ImageSettings.DownSizeBump: Integer;
begin
  Result := FDownSizeBump;
end;

function TD3ImageSettings.DownSizeBumpLimit: Integer;
begin
  Result := FDownSizeBumpLimit;
end;

function TD3ImageSettings.ForceDownSize: Boolean;
begin
  Result := FForceDownSize;
end;

function TD3ImageSettings.ColorMipLevels: Boolean;
begin
  Result := FColorMipLevels;
end;

function TD3ImageSettings.TextureMinFilter: Integer;
begin
  Result := FTextureMinFilter;
end;

function TD3ImageSettings.TextureMaxFilter: Integer;
begin
  Result := FTextureMaxFilter;
end;

function TD3ImageSettings.TextureAnisotropy: Single;
begin
  Result := FTextureAnisotropy;
end;

function TD3ImageSettings.TextureLodBias: Single;
begin
  Result := FTextureLodBias;
end;

function TD3ImageSettings.IgnoreGlErrors: Boolean;
begin
  Result := FIgnoreGlErrors;
end;

function TD3ImageSettings.Developer: Boolean;
begin
  Result := FDeveloper;
end;

procedure TD3ImageSettings.SetUseCompression(const AValue: Boolean);
begin
  FUseCompression := AValue;
end;

procedure TD3ImageSettings.SetUseNormalCompression(const AValue: Integer);
begin
  FUseNormalCompression := AValue;
end;

procedure TD3ImageSettings.SetUseAllFormats(const AValue: Boolean);
begin
  FUseAllFormats := AValue;
end;

procedure TD3ImageSettings.SetDownSize(const AValue, ALimit: Integer);
begin
  FDownSize := AValue;
  FDownSizeLimit := ALimit;
end;

procedure TD3ImageSettings.SetDownSizeSpecular(const AValue, ALimit: Integer);
begin
  FDownSizeSpecular := AValue;
  FDownSizeSpecularLimit := ALimit;
end;

procedure TD3ImageSettings.SetDownSizeBump(const AValue, ALimit: Integer);
begin
  FDownSizeBump := AValue;
  FDownSizeBumpLimit := ALimit;
end;

procedure TD3ImageSettings.SetForceDownSize(const AValue: Boolean);
begin
  FForceDownSize := AValue;
end;

procedure TD3ImageSettings.SetColorMipLevels(const AValue: Boolean);
begin
  FColorMipLevels := AValue;
end;

procedure TD3ImageSettings.SetTextureFilters(const AMinFilter, AMaxFilter: Integer);
begin
  FTextureMinFilter := AMinFilter;
  FTextureMaxFilter := AMaxFilter;
end;

procedure TD3ImageSettings.SetAnisotropyAndLodBias(const AAnisotropy, ALodBias: Single);
begin
  FTextureAnisotropy := AAnisotropy;
  FTextureLodBias := ALodBias;
end;

procedure TD3ImageSettings.SetIgnoreGlErrors(const AValue: Boolean);
begin
  FIgnoreGlErrors := AValue;
end;

procedure TD3ImageSettings.SetDeveloper(const AValue: Boolean);
begin
  FDeveloper := AValue;
end;

end.
