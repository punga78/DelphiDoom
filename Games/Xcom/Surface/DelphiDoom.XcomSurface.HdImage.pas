{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - a sprite of the HD pack in colors with   }
{  alpha, at the scale of the screen (issue 217)                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.HdImage;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The picture that takes the place of a sprite of the game when the frame is composed in true color: Width x
  ///   Height pixels $AARRGGBB (alpha not premultiplied, rows from the top), Scale pixels of the screen for every
  ///   pixel of the sprite (Width = sprite width x Scale). It does not change once made; Id tells two pictures apart
  ///   (a new one every time one is made, also for the same file)
  /// </summary>
  TXcomHdImage = class
  strict private
    class var FNextId: Integer;
    var
      FWidth: Integer;
      FHeight: Integer;
      FScale: Integer;
      FPixels: TArray<Cardinal>;
      FId: Integer;
      FOpaqueCells: TBytes;
    procedure FindOpaqueCells;
  public
    /// <summary>A picture of AWidth x AHeight pixels (APixels holds them all, it is kept, not copied)</summary>
    constructor Create(AWidth, AHeight, AScale: Integer; const APixels: TArray<Cardinal>);
    /// <summary>The width in pixels of the screen</summary>
    property Width: Integer read FWidth;
    /// <summary>The height in pixels of the screen</summary>
    property Height: Integer read FHeight;
    /// <summary>Pixels of the screen for a pixel of the sprite</summary>
    property Scale: Integer read FScale;
    /// <summary>The pixels, $AARRGGBB</summary>
    property Pixels: TArray<Cardinal> read FPixels;
    /// <summary>Different for every picture made in this run</summary>
    property Id: Integer read FId;
    /// <summary>
    ///   One byte for every pixel of the sprite (Width div Scale by Height div Scale, rows from the top): 1 when the
    ///   Scale x Scale pixels of the picture that take its place are all opaque (alpha 255), 0 otherwise
    /// </summary>
    property OpaqueCells: TBytes read FOpaqueCells;
  end;

implementation

const
  SHdImageSize = 'XcomHdImage: the pixels do not fill the size';

constructor TXcomHdImage.Create(AWidth, AHeight, AScale: Integer; const APixels: TArray<Cardinal>);
begin
  inherited Create;
  if (AWidth <= 0) or (AHeight <= 0) or (AScale <= 0) or (Length(APixels) <> AWidth * AHeight) then
    raise EArgumentException.Create(SHdImageSize);
  FWidth := AWidth;
  FHeight := AHeight;
  FScale := AScale;
  FPixels := APixels;
  Inc(FNextId);
  FId := FNextId;
  FindOpaqueCells;
end;

procedure TXcomHdImage.FindOpaqueCells;
var
  LCellsWide: Integer;
  LCellsHigh: Integer;
  LCellX: Integer;
  LCellY: Integer;
  LX: Integer;
  LY: Integer;
  LOpaque: Boolean;
begin
  // a partial cell at the right or at the bottom (a size that is not a multiple of the scale) stays 0
  LCellsWide := FWidth div FScale;
  LCellsHigh := FHeight div FScale;
  SetLength(FOpaqueCells, LCellsWide * LCellsHigh);
  for LCellY := 0 to LCellsHigh - 1 do
    for LCellX := 0 to LCellsWide - 1 do
    begin
      LOpaque := True;
      for LY := LCellY * FScale to LCellY * FScale + FScale - 1 do
        for LX := LCellX * FScale to LCellX * FScale + FScale - 1 do
          if FPixels[LY * FWidth + LX] shr 24 <> $FF then
            LOpaque := False;
      FOpaqueCells[LCellY * LCellsWide + LCellX] := Ord(LOpaque);
    end;
end;

end.
