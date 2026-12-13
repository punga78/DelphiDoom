{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - Upload32 without OpenGL                    }
{                                                                              }
{  ResampleTexture, R_MipMap, R_LightScaleTexture and Upload32 of              }
{  renderer\tr_image.c (and the tables of R_SetColorMappings), up to the       }
{  calls of qglTexImage2D, which are data here. Based on the Quake III Arena   }
{  GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software, Inc.    }
{  This unit is derived from the Quake III Arena source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Processor;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Texture.Types;

type
  /// <summary>
  ///   The levels and the parameters of the texture of an image. Not ported: R_MipMap2 (r_simpleMipMaps 0),
  ///   r_texturebits 16 and 32, texture compression and r_colorMipLevels. The gamma is the one of a card without a
  ///   gamma ramp (in the texels): the ramp of the screen is never touched
  /// </summary>
  TQ3TextureProcessor = class sealed
  strict private
    const
      MAX_RESAMPLE_WIDTH = 2048;
    class function PowerOfTwo(AValue: Integer; ARoundDown: Boolean): Integer; static;
    class function HasAlpha(const AImage: TQ3RenderImage): Boolean; static;
  public
    /// <summary>
    ///   Upload32 of an RGBA image. The pixels of AImage are not changed (level 0 may be the same array).
    ///   EQ3RenderException when the image has fewer bytes than its size or must be resampled to more than 2048
    ///   texels of width
    /// </summary>
    class function Build(const AImage: TQ3RenderImage; const AParams: TQ3TextureParams; AIsLightmap: Boolean;
      const ASettings: TQ3TextureSettings): TQ3TextureData; static;
    /// <summary>ResampleTexture: four samples for each texel of the new size</summary>
    class function Resample(const AImage: TQ3RenderImage; AWidth, AHeight: Integer): TQ3RenderImage; static;
    /// <summary>R_MipMap with r_simpleMipMaps 1: half the size (at least 1), a box filter that truncates</summary>
    class function MipMap(const AImage: TQ3RenderImage): TQ3RenderImage; static;
    /// <summary>
    ///   R_LightScaleTexture without a gamma ramp: the gamma on the colors and, unless AOnlyGamma, the intensity
    ///   before it; the alpha stays. AImage is not changed
    /// </summary>
    class function LightScale(const AImage: TQ3RenderImage; AOnlyGamma: Boolean;
      AGamma, AIntensity: Single): TQ3RenderImage; static;
  end;

implementation

uses
  System.Math, DelphiDoom.Q3Render.Backend.Gl;

resourcestring
  SBadPixels = 'A texture of %d x %d with %d bytes';
  SResampleWidth = 'ResampleTexture: max width (%d)';

class function TQ3TextureProcessor.PowerOfTwo(AValue: Integer; ARoundDown: Boolean): Integer;
begin
  Result := 1;
  while Result < AValue do
    Result := Result shl 1;
  if ARoundDown and (Result > AValue) then
    Result := Result shr 1;
end;

class function TQ3TextureProcessor.HasAlpha(const AImage: TQ3RenderImage): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to AImage.Width * AImage.Height - 1 do
    if AImage.Pixels[LIndex * 4 + 3] <> 255 then
      Exit(True);
  Result := False;
end;

class function TQ3TextureProcessor.Resample(const AImage: TQ3RenderImage; AWidth, AHeight: Integer): TQ3RenderImage;
var
  LFirst, LSecond: TArray<Integer>;
  LStep, LFraction: Cardinal;
  LRow1, LRow2, LX, LY, LChannel, LOutput: Integer;
  LResult: TQ3RenderImage;
begin
  if AWidth > MAX_RESAMPLE_WIDTH then
    raise EQ3RenderException.CreateFmt(SResampleWidth, [AWidth]);
  LResult.Width := AWidth;
  LResult.Height := AHeight;
  SetLength(LResult.Pixels, AWidth * AHeight * 4);
  // 16.16 fixed point: the two columns read for each texel of a row
  LStep := Cardinal(AImage.Width) * $10000 div Cardinal(AWidth);
  SetLength(LFirst, AWidth);
  SetLength(LSecond, AWidth);
  LFraction := LStep shr 2;
  for LX := 0 to AWidth - 1 do
  begin
    LFirst[LX] := 4 * Integer(LFraction shr 16);
    Inc(LFraction, LStep);
  end;
  LFraction := 3 * (LStep shr 2);
  for LX := 0 to AWidth - 1 do
  begin
    LSecond[LX] := 4 * Integer(LFraction shr 16);
    Inc(LFraction, LStep);
  end;
  LOutput := 0;
  for LY := 0 to AHeight - 1 do
  begin
    // (int)((i+0.25)*inheight/outheight) and +0.75, in integers: the same values
    LRow1 := AImage.Width * 4 * Integer((Int64(4 * LY + 1) * AImage.Height) div (4 * Int64(AHeight)));
    LRow2 := AImage.Width * 4 * Integer((Int64(4 * LY + 3) * AImage.Height) div (4 * Int64(AHeight)));
    for LX := 0 to AWidth - 1 do
      for LChannel := 0 to 3 do
      begin
        LResult.Pixels[LOutput] := (AImage.Pixels[LRow1 + LFirst[LX] + LChannel] +
          AImage.Pixels[LRow1 + LSecond[LX] + LChannel] + AImage.Pixels[LRow2 + LFirst[LX] + LChannel] +
          AImage.Pixels[LRow2 + LSecond[LX] + LChannel]) shr 2;
        Inc(LOutput);
      end;
  end;
  Result := LResult;
end;

class function TQ3TextureProcessor.MipMap(const AImage: TQ3RenderImage): TQ3RenderImage;
var
  LRow, LX, LY, LChannel, LInput, LOutput: Integer;
  LResult: TQ3RenderImage;
begin
  if (AImage.Width = 1) and (AImage.Height = 1) then
    Exit(AImage);
  LResult.Width := Max(1, AImage.Width shr 1);
  LResult.Height := Max(1, AImage.Height shr 1);
  SetLength(LResult.Pixels, LResult.Width * LResult.Height * 4);
  LOutput := 0;
  // one side is already 1: pairs of texels along the other one
  if (AImage.Width shr 1 = 0) or (AImage.Height shr 1 = 0) then
  begin
    for LX := 0 to LResult.Width * LResult.Height - 1 do
      for LChannel := 0 to 3 do
      begin
        LResult.Pixels[LOutput] := (AImage.Pixels[LX * 8 + LChannel] + AImage.Pixels[LX * 8 + 4 + LChannel]) shr 1;
        Inc(LOutput);
      end;
    Exit(LResult);
  end;
  LRow := AImage.Width * 4;
  for LY := 0 to LResult.Height - 1 do
    for LX := 0 to LResult.Width - 1 do
    begin
      LInput := LY * 2 * LRow + LX * 8;
      for LChannel := 0 to 3 do
      begin
        LResult.Pixels[LOutput] := (AImage.Pixels[LInput + LChannel] + AImage.Pixels[LInput + 4 + LChannel] +
          AImage.Pixels[LInput + LRow + LChannel] + AImage.Pixels[LInput + LRow + 4 + LChannel]) shr 2;
        Inc(LOutput);
      end;
    end;
  Result := LResult;
end;

class function TQ3TextureProcessor.LightScale(const AImage: TQ3RenderImage; AOnlyGamma: Boolean;
  AGamma, AIntensity: Single): TQ3RenderImage;
var
  LTable: array[Byte] of Byte;
  LGamma, LIntensity, LBase, LExponent, LScaled: Single;
  LValue, LStep, LIndex, LChannel: Integer;
  LResult: TQ3RenderImage;
begin
  // the limits of R_SetColorMappings
  LGamma := EnsureRange(AGamma, 0.5, 3.0);
  LIntensity := Max(1.0, AIntensity);
  if AOnlyGamma then
    LIntensity := 1;
  if (LGamma = 1) and (LIntensity = 1) then
    Exit(AImage);
  for LValue := 0 to High(Byte) do
  begin
    // s_intensitytable, then s_gammatable (no overbright without a gamma ramp, so no shift)
    LScaled := LValue * LIntensity;
    LStep := Min(High(Byte), Trunc(LScaled));
    if LGamma = 1 then
      LTable[LValue] := LStep
    else
    begin
      // i/255.0f and 1.0f/g are floats in the C, pow works in double
      LBase := LStep / High(Byte);
      LExponent := 1 / LGamma;
      LTable[LValue] := Min(High(Byte), Trunc(High(Byte) * Power(Double(LBase), Double(LExponent)) + 0.5));
    end;
  end;
  LResult := AImage;
  LResult.Pixels := Copy(AImage.Pixels);
  for LIndex := 0 to LResult.Width * LResult.Height - 1 do
    for LChannel := 0 to 2 do
      LResult.Pixels[LIndex * 4 + LChannel] := LTable[LResult.Pixels[LIndex * 4 + LChannel]];
  Result := LResult;
end;

class function TQ3TextureProcessor.Build(const AImage: TQ3RenderImage; const AParams: TQ3TextureParams;
  AIsLightmap: Boolean; const ASettings: TQ3TextureSettings): TQ3TextureData;
var
  LImage: TQ3RenderImage;
  LWidth, LHeight, LCount: Integer;
  LAsItIs: Boolean;
begin
  if (AImage.Width < 1) or (AImage.Height < 1) or
    (Length(AImage.Pixels) < Int64(AImage.Width) * AImage.Height * 4) then
    raise EQ3RenderException.CreateFmt(SBadPixels, [AImage.Width, AImage.Height, Length(AImage.Pixels)]);
  LImage := AImage;
  LWidth := PowerOfTwo(AImage.Width, ASettings.RoundImagesDown);
  LHeight := PowerOfTwo(AImage.Height, ASettings.RoundImagesDown);
  if (LWidth <> AImage.Width) or (LHeight <> AImage.Height) then
    LImage := Resample(AImage, LWidth, LHeight);
  if AParams.PicMip then
  begin
    LWidth := LWidth shr ASettings.PicMip;
    LHeight := LHeight shr ASettings.PicMip;
  end;
  LWidth := Max(1, LWidth);
  LHeight := Max(1, LHeight);
  // both sides come down together; the C can bring a side to 0 here and then never ends
  while (LWidth > ASettings.MaxTextureSize) or (LHeight > ASettings.MaxTextureSize) do
  begin
    LWidth := Max(1, LWidth shr 1);
    LHeight := Max(1, LHeight shr 1);
  end;
  Result := Default(TQ3TextureData);
  Result.Components := 3;
  // the alpha is looked for before the picmip
  if (not AIsLightmap) and HasAlpha(LImage) then
    Result.Components := 4;
  // Upload32 sends an image without mipmaps and already at its size before R_LightScaleTexture (goto done)
  LAsItIs := not AParams.MipMap and (LImage.Width = LWidth) and (LImage.Height = LHeight);
  while (LImage.Width > LWidth) or (LImage.Height > LHeight) do
    LImage := MipMap(LImage);
  if not LAsItIs then
    LImage := LightScale(LImage, not AParams.MipMap, ASettings.Gamma, ASettings.Intensity);
  SetLength(Result.Levels, 1);
  Result.Levels[0] := LImage;
  if AParams.MipMap then
  begin
    LCount := 1;
    while (LImage.Width > 1) or (LImage.Height > 1) do
    begin
      LImage := MipMap(LImage);
      SetLength(Result.Levels, LCount + 1);
      Result.Levels[LCount] := LImage;
      Inc(LCount);
    end;
    // r_textureMode "GL_LINEAR_MIPMAP_NEAREST"
    Result.MinFilter := GL_LINEAR_MIPMAP_NEAREST;
  end
  else
    Result.MinFilter := GL_LINEAR;
  Result.MagFilter := GL_LINEAR;
  if AParams.Clamp then
    Result.Wrap := GL_CLAMP
  else
    Result.Wrap := GL_REPEAT;
end;

end.
