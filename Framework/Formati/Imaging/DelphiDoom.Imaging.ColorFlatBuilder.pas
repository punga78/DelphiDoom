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
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf;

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
      // slots of the cache of the searches (a power of 2); no color of 24 bits is the empty key
      CacheSlots = 65536;
      NoColor = Cardinal($FFFFFFFF);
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
  LKeys: TArray<Cardinal>;
  LValues: TBytes;
  LSlot: Integer;
  LSquare: Integer;
  LSide: Integer;
  LStep: Int64;
  LX, LY: Integer;
  LRowStart: Integer;
  LColor: Cardinal;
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

  // a flat has far more pixels than colors: the last search of each slot is kept. The size is fixed, a true
  // color flat of a big side has millions of colors
  SetLength(LKeys, CacheSlots);
  SetLength(LValues, CacheSlots);
  for LSlot := 0 to CacheSlots - 1 do
    LKeys[LSlot] := NoColor;

  for LY := 0 to LSide - 1 do
  begin
    LRowStart := (Integer((LStep * LY) shr 16) mod AHeight) * AWidth;
    for LX := 0 to LSide - 1 do
    begin
      LColor := AColors[LRowStart + Integer((LStep * LX) shr 16) mod AWidth] and $FFFFFF;
      // a flat has no transparency: black is written as the darkest color that is not black
      if LColor = 0 then
        LColor := $010101;
      LSlot := (LColor xor (LColor shr 12)) and (CacheSlots - 1);
      if LKeys[LSlot] <> LColor then
      begin
        LKeys[LSlot] := LColor;
        LValues[LSlot] := Byte(FColors.Nearest(APalette, LColor, 0, IMAGING_PALETTE_SIZE - 1));
      end;
      AFlat[LY * LSide + LX] := LValues[LSlot];
    end;
  end;
  Result := True;
end;

end.
