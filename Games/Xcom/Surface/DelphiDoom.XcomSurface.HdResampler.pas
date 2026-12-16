{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - a picture of the HD pack brought to the  }
{  scale of the screen (issue 217)                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdResampler;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Brings a picture drawn at a scale (pixels of the picture for a pixel of the sprite) to another, in whole
  ///   numbers only: the same bytes at 32 and at 64 bits. A scale that divides the one of the picture takes the
  ///   average of the square of pixels each pixel covers (alpha premultiplied, so that the transparent pixels do not
  ///   darken the edge); any other takes the nearest pixel
  /// </summary>
  TXcomHdResampler = class
  strict private
    class function Average(const ASource: TArray<Cardinal>; ASourceWidth, AX, AY, AFactor: Integer): Cardinal;
      static;
  public
    /// <summary>
    ///   The picture of ASourceWidth x ASourceHeight pixels at the scale ASourceScale, brought to ATargetScale
    ///   (pixels $AARRGGBB, rows from the top). The size of the result is the source size / ASourceScale x
    ///   ATargetScale; the source sizes must be multiples of ASourceScale
    /// </summary>
    class function Resample(const ASource: TArray<Cardinal>; ASourceWidth, ASourceHeight, ASourceScale,
      ATargetScale: Integer): TArray<Cardinal>; static;
  end;

implementation

const
  SHdResamplerSize = 'XcomHdResampler: the size of the picture is not a multiple of its scale';

class function TXcomHdResampler.Average(const ASource: TArray<Cardinal>; ASourceWidth, AX, AY,
  AFactor: Integer): Cardinal;
var
  LX: Integer;
  LY: Integer;
  LPixel: Cardinal;
  LAlpha: Cardinal;
  LSumAlpha: Cardinal;
  LSumRed: Cardinal;
  LSumGreen: Cardinal;
  LSumBlue: Cardinal;
  LCount: Cardinal;
begin
  LSumAlpha := 0;
  LSumRed := 0;
  LSumGreen := 0;
  LSumBlue := 0;
  for LY := AY to AY + AFactor - 1 do
    for LX := AX to AX + AFactor - 1 do
    begin
      LPixel := ASource[LY * ASourceWidth + LX];
      LAlpha := LPixel shr 24;
      Inc(LSumAlpha, LAlpha);
      Inc(LSumRed, ((LPixel shr 16) and $FF) * LAlpha);
      Inc(LSumGreen, ((LPixel shr 8) and $FF) * LAlpha);
      Inc(LSumBlue, (LPixel and $FF) * LAlpha);
    end;
  if LSumAlpha = 0 then
    Exit(0);
  LCount := Cardinal(AFactor * AFactor);
  // back from premultiplied: the color is the weighted average, the alpha the plain one, both rounded
  Result := (((LSumAlpha + LCount div 2) div LCount) shl 24)
    or (((LSumRed + LSumAlpha div 2) div LSumAlpha) shl 16)
    or (((LSumGreen + LSumAlpha div 2) div LSumAlpha) shl 8)
    or ((LSumBlue + LSumAlpha div 2) div LSumAlpha);
end;

class function TXcomHdResampler.Resample(const ASource: TArray<Cardinal>; ASourceWidth, ASourceHeight, ASourceScale,
  ATargetScale: Integer): TArray<Cardinal>;
var
  LSpriteWidth: Integer;
  LSpriteHeight: Integer;
  LWidth: Integer;
  LHeight: Integer;
  LX: Integer;
  LY: Integer;
  LFactor: Integer;
begin
  if (ASourceScale <= 0) or (ATargetScale <= 0) or (ASourceWidth <= 0) or (ASourceHeight <= 0)
    or (ASourceWidth mod ASourceScale <> 0) or (ASourceHeight mod ASourceScale <> 0)
    or (Length(ASource) < ASourceWidth * ASourceHeight) then
    raise EArgumentException.Create(SHdResamplerSize);
  LSpriteWidth := ASourceWidth div ASourceScale;
  LSpriteHeight := ASourceHeight div ASourceScale;
  LWidth := LSpriteWidth * ATargetScale;
  LHeight := LSpriteHeight * ATargetScale;
  SetLength(Result, LWidth * LHeight);
  if ASourceScale = ATargetScale then
  begin
    Move(ASource[0], Result[0], LWidth * LHeight * SizeOf(Cardinal));
    Exit;
  end;
  if ASourceScale mod ATargetScale = 0 then
  begin
    LFactor := ASourceScale div ATargetScale;
    for LY := 0 to LHeight - 1 do
      for LX := 0 to LWidth - 1 do
        Result[LY * LWidth + LX] := Average(ASource, ASourceWidth, LX * LFactor, LY * LFactor, LFactor);
    Exit;
  end;
  // the pixel whose square holds the center of the target pixel
  for LY := 0 to LHeight - 1 do
    for LX := 0 to LWidth - 1 do
      Result[LY * LWidth + LX] := ASource[((2 * LY + 1) * ASourceScale div (2 * ATargetScale)) * ASourceWidth
        + (2 * LX + 1) * ASourceScale div (2 * ATargetScale)];
end;

end.
