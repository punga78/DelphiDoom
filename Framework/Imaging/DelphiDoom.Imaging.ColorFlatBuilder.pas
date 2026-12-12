{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - a flat of Doom from a picture of 32 bit colors}
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ColorFlatBuilder;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils,
  System.Math,
  System.Generics.Collections,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.Intf;

type
  /// <summary>
  ///   R_TextureAsFlat of r_pk3textures.pas without the engine: a picture whose side is a multiple of the other
  ///   is repeated to a square, the square is scaled (nearest pixel) to a side that is a power of two from 64 to
  ///   4096, and every color becomes the nearest color of the palette (black counts as $010101)
  /// </summary>
  TImagingColorFlatBuilder = class(TInterfacedObject, IImagingColorFlatBuilder)
  strict private
    const
      MaxFlatSide = 4096;
  strict private
    FColors: IImagingColorIndex;
    class function FlatSide(ASquareSide: Integer): Integer; static;
  public
    /// <summary>Raises EArgumentNilException when AColors is nil</summary>
    constructor Create(const AColors: IImagingColorIndex);
    /// <summary>The contract is IImagingColorFlatBuilder.Build</summary>
    function Build(const AColors: TImagingPixels; AWidth, AHeight: Integer; const APalette: TImagingPixels;
      out AFlat: TBytes): Boolean;
  end;

implementation

{ TImagingColorFlatBuilder }

constructor TImagingColorFlatBuilder.Create(const AColors: IImagingColorIndex);
begin
  inherited Create;
  if not Assigned(AColors) then
    raise EArgumentNilException.Create('AColors');
  FColors := AColors;
end;

class function TImagingColorFlatBuilder.FlatSide(ASquareSide: Integer): Integer;
begin
  Result := IMAGING_FLAT_SIDE;
  while (Result < ASquareSide) and (Result < MaxFlatSide) do
    Result := Result * 2;
end;

function TImagingColorFlatBuilder.Build(const AColors: TImagingPixels; AWidth, AHeight: Integer;
  const APalette: TImagingPixels; out AFlat: TBytes): Boolean;
var
  LIndexes: TDictionary<Cardinal, Byte>;
  LSquare: Integer;
  LSide: Integer;
  LStep: Int64;
  LX, LY: Integer;
  LRowStart: Integer;
  LColor: Cardinal;
  LIndex: Byte;
begin
  AFlat := nil;
  if (AWidth < 0) or (AHeight < 0) or (Int64(Length(AColors)) < Int64(AWidth) * AHeight) then
    raise EImagingException.Create(SImagingFlatPictureTooSmall);
  if Length(APalette) < IMAGING_PALETTE_SIZE then
    raise EImagingException.Create(SImagingBadPalette);

  if (AWidth = 0) or (AHeight = 0) then
    Exit(False);
  if (AWidth mod AHeight <> 0) and (AHeight mod AWidth <> 0) then
    Exit(False);

  LSquare := Max(AWidth, AHeight);
  LSide := FlatSide(LSquare);
  // 16.16 step of the old TTexture.ScaleTo; 1 when the square already has the side of the flat
  LStep := (Int64(LSquare) shl 16) div LSide;
  SetLength(AFlat, LSide * LSide);

  // the search is asked once for each color: a flat has far more pixels than colors
  LIndexes := TDictionary<Cardinal, Byte>.Create;
  try
    for LY := 0 to LSide - 1 do
    begin
      LRowStart := (Integer((LStep * LY) shr 16) mod AHeight) * AWidth;
      for LX := 0 to LSide - 1 do
      begin
        LColor := AColors[LRowStart + Integer((LStep * LX) shr 16) mod AWidth] and $FFFFFF;
        // a flat has no transparency: black is written as the darkest color that is not black
        if LColor = 0 then
          LColor := $010101;
        if not LIndexes.TryGetValue(LColor, LIndex) then
        begin
          LIndex := Byte(FColors.Nearest(APalette, LColor, 0, IMAGING_PALETTE_SIZE - 1));
          LIndexes.Add(LColor, LIndex);
        end;
        AFlat[LY * LSide + LX] := LIndex;
      end;
    end;
  finally
    LIndexes.Free;
  end;
  Result := True;
end;

end.
