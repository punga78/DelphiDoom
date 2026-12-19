{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom formats library - an image as a PNG file Derived from      }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.PngEncoder;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.Png.IndexedEncoder.Intf, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Image,
  DelphiDoom.Xcom.Intf;

type
  /// <summary>
  ///   The rules of X-COM for the common encoder of Framework\Formati\Png: the palette is the one of the image and the pixels of
  ///   index 0 are transparent when asked (they keep their color). The file is 8 bit RGBA
  /// </summary>
  TXcomPngEncoder = class(TInterfacedObject, IXcomImageEncoder)
  strict private
    FEncoder: IPngIndexedEncoder;
  public
    /// <param name="AEncoder">The encoder of the pictures with a palette</param>
    /// <summary>Creates the encoder on top of the indexed PNG encoder.</summary>
    constructor Create(const AEncoder: IPngIndexedEncoder);
    /// <summary>Encodes the image as PNG, optionally with color zero transparent.</summary>
    function Encode(const AImage: TXcomImage; ATransparentZero: Boolean): TBytes;
  end;

implementation

uses
  DelphiDoom.Png.IndexedImage;

constructor TXcomPngEncoder.Create(const AEncoder: IPngIndexedEncoder);
begin
  inherited Create;
  if not Assigned(AEncoder) then
    raise EArgumentNilException.Create('AEncoder');
  FEncoder := AEncoder;
end;

function TXcomPngEncoder.Encode(const AImage: TXcomImage; ATransparentZero: Boolean): TBytes;
var
  LTransparent: Integer;
begin
  if (AImage.Width <= 0) or (AImage.Height <= 0) or (Length(AImage.Pixels) <> AImage.Width * AImage.Height) then
    raise EXcomException.CreateFmt(SXcomImageInvalid, [Length(AImage.Pixels), AImage.Width, AImage.Height]);
  if not AImage.HasPalette then
    raise EXcomException.Create(SXcomNoPalette);
  if ATransparentZero then
    LTransparent := 0
  else
    LTransparent := PNG_INDEXED_OPAQUE;
  Result := FEncoder.Encode(TIndexedImage.Wrap(AImage.Width, AImage.Height, AImage.Pixels),
    AImage.Palette.ToRgbBytes, LTransparent, ptcPalette);
end;

end.
