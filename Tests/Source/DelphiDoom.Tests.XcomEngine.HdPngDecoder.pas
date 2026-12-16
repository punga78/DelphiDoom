{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the PNG files of the HD pack of sprites (issue    }
{  217): a PNG made in the test, at its scale and brought to another           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.HdPngDecoder;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomEngine.HdPngDecoder;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdPngDecoder = class
  strict private
    FDecoder: IXcomHdDecoder;
    function MakePng(AWidth, AHeight: Integer; const AColors: array of Cardinal): TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnPngAllaScalaDelloSchermoDovrebbeDareGliStessiPixel;
    [Test]
    procedure UnPngAlDoppioDellaScalaDovrebbeFareLaMedia;
    [Test]
    procedure UnPngCheNonEUnMultiploDelloSpriteDovrebbeEssereRifiutato;
    [Test]
    procedure UnPngConScaleDiverseSuiDueLatiDovrebbeEssereRifiutato;
  end;

implementation

uses
  DelphiDoom.Png.Provider;

procedure TTestXcomHdPngDecoder.Setup;
begin
  FDecoder := TXcomHdPngDecoder.Create(TPngProvider.Client);
end;

procedure TTestXcomHdPngDecoder.TearDown;
begin
  FDecoder := nil;
end;

function TTestXcomHdPngDecoder.MakePng(AWidth, AHeight: Integer; const AColors: array of Cardinal): TBytes;
var
  LPixels: TBytes;
  LIndex: Integer;
  LColor: Cardinal;
begin
  // B, G, R, A for every pixel: the colors in turn, row after row
  SetLength(LPixels, AWidth * AHeight * 4);
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    LColor := AColors[LIndex mod Length(AColors)];
    Move(LColor, LPixels[LIndex * 4], 4);
  end;
  Result := TPngProvider.Client.Encode(LPixels, AWidth, AHeight);
end;

procedure TTestXcomHdPngDecoder.UnPngAllaScalaDelloSchermoDovrebbeDareGliStessiPixel;
var
  LPixels: TArray<Cardinal>;
  LReason: string;
begin
  // a sprite of 2x1 at scale 2: 4x2 pixels, colors with alpha
  Assert.IsTrue(FDecoder.Decode(MakePng(4, 2, [$FF102030, $80405060, $00000000, $FFFFFFFF]), 2, 1, 2, LPixels,
    LReason), LReason);
  Assert.AreEqual(8, Integer(Length(LPixels)));
  Assert.AreEqual(Cardinal($FF102030), LPixels[0]);
  Assert.AreEqual(Cardinal($80405060), LPixels[1]);
  Assert.AreEqual(Cardinal($00000000), LPixels[2]);
  Assert.AreEqual(Cardinal($FFFFFFFF), LPixels[7]);
end;

procedure TTestXcomHdPngDecoder.UnPngAlDoppioDellaScalaDovrebbeFareLaMedia;
var
  LPixels: TArray<Cardinal>;
  LReason: string;
begin
  // a sprite of 1x1 drawn at 2 (white and black in columns), asked at 1: gray
  Assert.IsTrue(FDecoder.Decode(MakePng(2, 2, [$FFFFFFFF, $FF000000]), 1, 1, 1, LPixels, LReason), LReason);
  Assert.AreEqual(1, Integer(Length(LPixels)));
  Assert.AreEqual(Cardinal($FF808080), LPixels[0]);
end;

procedure TTestXcomHdPngDecoder.UnPngCheNonEUnMultiploDelloSpriteDovrebbeEssereRifiutato;
var
  LPixels: TArray<Cardinal>;
  LReason: string;
begin
  Assert.IsFalse(FDecoder.Decode(MakePng(5, 4, [$FFFFFFFF]), 2, 2, 2, LPixels, LReason));
  Assert.Contains(LReason, '5x4');
  Assert.AreEqual(0, Integer(Length(LPixels)));
end;

procedure TTestXcomHdPngDecoder.UnPngConScaleDiverseSuiDueLatiDovrebbeEssereRifiutato;
var
  LPixels: TArray<Cardinal>;
  LReason: string;
begin
  Assert.IsFalse(FDecoder.Decode(MakePng(4, 6, [$FFFFFFFF]), 2, 2, 2, LPixels, LReason));
end;

end.
