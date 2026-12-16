{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - a PNG file of the HD pack of sprites      }
{  turned into a picture at the scale of the screen (issue 217)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.HdPngDecoder;

interface

uses
  System.SysUtils, DelphiDoom.Png.Client, DelphiDoom.XcomSurface.Hd.Intf;

type
  /// <summary>
  ///   IXcomHdDecoder for PNG files of any kind (the PNG library gives B, G, R, A). The picture must be the sprite a
  ///   whole number of times larger, the same on both sides (that number is its scale); it is then brought to the
  ///   scale of the screen by TXcomHdResampler. The PNG client is not owned
  /// </summary>
  TXcomHdPngDecoder = class(TInterfacedObject, IXcomHdDecoder)
  strict private
    FPng: TPngClient;
  public
    /// <summary>A decoder on a PNG client (not owned, not nil)</summary>
    constructor Create(APng: TPngClient);
    /// <summary>IXcomHdDecoder.Decode</summary>
    function Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
      out APixels: TArray<Cardinal>; out AReason: string): Boolean;
  end;

implementation

uses
  DelphiDoom.XcomSurface.HdResampler;

const
  SNotWhole = 'the PNG is %dx%d: it must be the sprite (%dx%d) a whole number of times larger';

constructor TXcomHdPngDecoder.Create(APng: TPngClient);
begin
  inherited Create;
  if not Assigned(APng) then
    raise EArgumentNilException.Create('APng');
  FPng := APng;
end;

function TXcomHdPngDecoder.Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
  out APixels: TArray<Cardinal>; out AReason: string): Boolean;
var
  LImage: TPngImage;
  LWidth: Integer;
  LHeight: Integer;
  LSource: TArray<Cardinal>;
begin
  APixels := nil;
  AReason := '';
  LImage := FPng.Decode(AData);
  LWidth := LImage.Info.Width;
  LHeight := LImage.Info.Height;
  if (ASpriteWidth <= 0) or (ASpriteHeight <= 0) or (LWidth mod ASpriteWidth <> 0)
    or (LHeight mod ASpriteHeight <> 0) or (LWidth div ASpriteWidth <> LHeight div ASpriteHeight)
    or (LWidth < ASpriteWidth) then
  begin
    AReason := Format(SNotWhole, [LWidth, LHeight, ASpriteWidth, ASpriteHeight]);
    Exit(False);
  end;
  // B, G, R, A in memory is $AARRGGBB in a little endian Cardinal
  SetLength(LSource, LWidth * LHeight);
  Move(LImage.Pixels[0], LSource[0], LWidth * LHeight * SizeOf(Cardinal));
  APixels := TXcomHdResampler.Resample(LSource, LWidth, LHeight, LWidth div ASpriteWidth, AScale);
  Result := True;
end;

end.
