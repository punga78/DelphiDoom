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
end;

end.
