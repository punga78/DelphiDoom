{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the internal format of an image                }
{                                                                              }
{  Port of idImage::SelectInternalFormat of renderer\Image_load.cpp            }
{  (id Software, Doom 3, GPL v3).                                              }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageFormatSelector;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.ImageSettings.Intf;

type
  /// <summary>
  ///   The GL internal format of the pixels of an image (one picture, or the six faces of a cube) for the quality it
  ///   is asked with: a normal map is DXT5 (or the 8 bit palette, or RGBA8), a specular map DXT1, a diffuse map DXT1 or
  ///   DXT3 with its alpha; the other images keep their quality, or the smallest format that holds them
  /// </summary>
  TD3ImageFormatSelector = class
  strict private
    FSettings: ID3ImageSettings;
    FConfig: TD3ImageConfig;
  public
    /// <summary>The selector reads the settings at every call; EArgumentNilException if they are nil</summary>
    constructor Create(const ASettings: ID3ImageSettings; const AConfig: TD3ImageConfig);
    /// <summary>
    ///   SelectInternalFormat: AFaces are the pictures of AWidth x AHeight pixels of 4 bytes; AMonochrome is true when
    ///   the red, green and blue of every pixel are within 16 of each other
    /// </summary>
    function Select(const AFaces: array of TBytes; const AWidth, AHeight: Integer;
      const AMinimumDepth: TMaterialTextureDepth; out AMonochrome: Boolean): Cardinal;
    /// <summary>A new glConfig (the original reads the global at every call)</summary>
    procedure SetConfig(const AConfig: TD3ImageConfig);
  end;

implementation

uses
  dglOpenGL;

resourcestring
  SFormatSelectorSettingsNil = 'The format selector needs the settings of the images';

{ TD3ImageFormatSelector }

constructor TD3ImageFormatSelector.Create(const ASettings: ID3ImageSettings; const AConfig: TD3ImageConfig);
begin
  inherited Create;
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SFormatSelectorSettingsNil);
  FSettings := ASettings;
  FConfig := AConfig;
end;

function TD3ImageFormatSelector.Select(const AFaces: array of TBytes; const AWidth, AHeight: Integer;
  const AMinimumDepth: TMaterialTextureDepth; out AMonochrome: Boolean): Cardinal;
var
  LDepth: TMaterialTextureDepth;
  LCount, LFace, LIndex, LAt: Integer;
  LAlphaOr, LAlphaAnd: Integer;
  LRgbDiffer, LRgbaDiffer: Integer;
  LOr, LAnd: Integer;
  LScan: TBytes;
  LNeedAlpha: Boolean;
begin
  LDepth := AMinimumDepth;
  // determine if the rgb channels are all the same and if either all rgb or all alpha are 255
  LCount := AWidth * AHeight;
  LRgbDiffer := 0;
  LRgbaDiffer := 0;
  // rgbOr and rgbAnd of the original are never read (the alpha only test is under #if 0)
  LAlphaOr := 0;
  LAlphaAnd := -1;
  AMonochrome := True;
  for LFace := 0 to High(AFaces) do
  begin
    LScan := AFaces[LFace];
    for LIndex := 0 to LCount - 1 do
    begin
      LAt := LIndex * 4;
      LAlphaOr := LAlphaOr or LScan[LAt + 3];
      LAlphaAnd := LAlphaAnd and LScan[LAt + 3];
      LOr := LScan[LAt] or LScan[LAt + 1] or LScan[LAt + 2];
      LAnd := LScan[LAt] and LScan[LAt + 1] and LScan[LAt + 2];
      // if rgb are all the same, the or and and will match
      LRgbDiffer := LRgbDiffer or (LOr xor LAnd);
      // the "isMonochrome" test is more lax than rgbDiffer: the NV20 mono path allows a few units of difference
      if AMonochrome and ((Abs(LScan[LAt] - LScan[LAt + 1]) > 16) or (Abs(LScan[LAt] - LScan[LAt + 2]) > 16)) then
        AMonochrome := False;
      LOr := LOr or LScan[LAt + 3];
      LAnd := LAnd and LScan[LAt + 3];
      LRgbaDiffer := LRgbaDiffer or (LOr xor LAnd);
    end;
  end;

  // all 0 implies that the alpha channel isn't needed: some tools write a 0 alpha instead of 255
  LNeedAlpha := not ((LAlphaAnd = 255) or (LAlphaOr = 0));

  // catch normal maps first
  if LDepth = TMaterialTextureDepth.Bump then
  begin
    if FSettings.UseCompression and (FSettings.UseNormalCompression = 1) and FConfig.SharedTexturePaletteAvailable then
      Exit(GL_COLOR_INDEX8_EXT);
    if FSettings.UseCompression and (FSettings.UseNormalCompression <> 0) and FConfig.TextureCompressionAvailable then
      Exit(GL_COMPRESSED_RGBA_S3TC_DXT5_EXT);
    // the alpha channel is always needed for bump maps, for swizzling
    Exit(GL_RGBA8);
  end;

  // allow a complete override of image compression with a cvar
  if not FSettings.UseCompression then
    LDepth := TMaterialTextureDepth.HighQuality;

  if LDepth = TMaterialTextureDepth.Specular then
  begin
    // any alpha channel is assumed to be unintentional
    if FConfig.TextureCompressionAvailable then
      Exit(GL_COMPRESSED_RGB_S3TC_DXT1_EXT);
    Exit(GL_RGB5);
  end;
  if LDepth = TMaterialTextureDepth.Diffuse then
  begin
    // an alpha channel can be intentional, for alpha tested textures
    if FConfig.TextureCompressionAvailable then
    begin
      if not LNeedAlpha then
        Exit(GL_COMPRESSED_RGB_S3TC_DXT1_EXT);
      Exit(GL_COMPRESSED_RGBA_S3TC_DXT3_EXT);
    end;
    if (LAlphaAnd = 255) or (LAlphaOr = 0) then
      Exit(GL_RGB5);
    Exit(GL_RGBA4);
  end;

  // a fallback for the drivers that do not handle intensity, alpha, luminance and luminance alpha: rgb is
  // pretended to vary, which prevents any of the more compact forms
  if not FSettings.UseAllFormats then
  begin
    LRgbDiffer := 1;
    LRgbaDiffer := 1;
  end;

  // cases without alpha
  if not LNeedAlpha then
  begin
    if LDepth = TMaterialTextureDepth.HighQuality then
      Exit(GL_RGB8);
    if FConfig.TextureCompressionAvailable then
      Exit(GL_COMPRESSED_RGB_S3TC_DXT1_EXT);
    Exit(GL_RGB5);
  end;

  // cases with alpha
  if LRgbaDiffer = 0 then
  begin
    if (LDepth <> TMaterialTextureDepth.HighQuality) and FConfig.TextureCompressionAvailable then
      Exit(GL_COMPRESSED_RGBA_S3TC_DXT3_EXT);
    Exit(GL_INTENSITY8);
  end;
  if LDepth = TMaterialTextureDepth.HighQuality then
    Exit(GL_RGBA8);
  if FConfig.TextureCompressionAvailable then
    Exit(GL_COMPRESSED_RGBA_S3TC_DXT3_EXT);
  if LRgbDiffer = 0 then
    Exit(GL_LUMINANCE8_ALPHA8);
  Result := GL_RGBA4;
end;

procedure TD3ImageFormatSelector.SetConfig(const AConfig: TD3ImageConfig);
begin
  FConfig := AConfig;
end;

end.
