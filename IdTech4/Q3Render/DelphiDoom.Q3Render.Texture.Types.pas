{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the data of a texture                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Types;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Types;

type
  /// <summary>The arguments of R_FindImageFile that change the texture made from an image</summary>
  TQ3TextureParams = record
    MipMap: Boolean;
    PicMip: Boolean;
    /// <summary>GL_CLAMP instead of GL_REPEAT</summary>
    Clamp: Boolean;
    /// <summary>The three arguments in the order of the C</summary>
    class function Make(AMipMap, APicMip, AClamp: Boolean): TQ3TextureParams; static;
  end;

  /// <summary>The cvars and the limit of the card that Upload32 reads</summary>
  TQ3TextureSettings = record
    /// <summary>r_picmip</summary>
    PicMip: Integer;
    /// <summary>r_roundImagesDown</summary>
    RoundImagesDown: Boolean;
    /// <summary>glConfig.maxTextureSize</summary>
    MaxTextureSize: Integer;
    /// <summary>r_gamma of a card without a gamma ramp (0.5..3): 1 changes nothing</summary>
    Gamma: Single;
    /// <summary>r_intensity (at least 1), for the textures with mipmaps: 1 changes nothing</summary>
    Intensity: Single;
    /// <summary>The defaults of tr_init.c (picmip 1, round down) for a card with this limit</summary>
    class function Defaults(AMaxTextureSize: Integer): TQ3TextureSettings; static;
  end;

  /// <summary>What Upload32 gives to OpenGL: the levels and the parameters of the texture</summary>
  TQ3TextureData = record
    /// <summary>The internal format as r_texturebits 0 asks for it: 3 (no alpha) or 4</summary>
    Components: Integer;
    /// <summary>Level 0 first; one level only without mipmaps</summary>
    Levels: TArray<TQ3RenderImage>;
    MinFilter: Cardinal;
    MagFilter: Cardinal;
    /// <summary>GL_CLAMP or GL_REPEAT, for both axes</summary>
    Wrap: Cardinal;
  end;

implementation

class function TQ3TextureParams.Make(AMipMap, APicMip, AClamp: Boolean): TQ3TextureParams;
begin
  Result.MipMap := AMipMap;
  Result.PicMip := APicMip;
  Result.Clamp := AClamp;
end;

class function TQ3TextureSettings.Defaults(AMaxTextureSize: Integer): TQ3TextureSettings;
begin
  Result.PicMip := 1;
  Result.RoundImagesDown := True;
  Result.MaxTextureSize := AMaxTextureSize;
  Result.Gamma := 1;
  Result.Intensity := 1;
end;

end.
