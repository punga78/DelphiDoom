{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - fotogramma BMP in PNG (DUnitX)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FrameConverter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Png.Intf,
  DelphiDoom.Png.Client,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.FrameConverter.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpFrameConverter = class
  strict private
    FConverter: IMcpFrameConverter;
    FPng: TPngClient;
    procedure AssertRefused(const ABitmap: TBytes);
    class function BottomUp(const ABitmap: TBytes): TBytes; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareUnPngOpacoConIColoriDelBmp;
    [Test]
    procedure DovrebbeLeggereLeRigheDalBassoConAltezzaPositiva;
    [Test]
    procedure DovrebbeRifiutareUnBmpA24Bit;
    [Test]
    procedure DovrebbeRifiutareUnBmpTroncato;
    [Test]
    procedure DovrebbeRifiutareCioCheNonEUnBmp;
    [Test]
    procedure DovrebbeRifiutareUnPngNil;
  end;

implementation

uses
  DelphiDoom.Zlib.Provider,
  DelphiDoom.Png.Engine,
  DelphiDoom.Mcp.FrameConverter,
  DelphiDoom.Tests.Mcp.FakeProcessRunner;

{ TTestMcpFrameConverter }

procedure TTestMcpFrameConverter.Setup;
begin
  FConverter := TMcpFrameConverter.Create(TPngEngine.Create(TZlibProvider.Zlib));
  FPng := TPngClient.Create(TPngEngine.Create(TZlibProvider.Zlib));
end;

procedure TTestMcpFrameConverter.TearDown;
begin
  FPng.Free;
  FConverter := nil;
end;

procedure TTestMcpFrameConverter.AssertRefused(const ABitmap: TBytes);
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.BitmapToPng(ABitmap);
    end, EMcpToolException);
end;

class function TTestMcpFrameConverter.BottomUp(const ABitmap: TBytes): TBytes;
var
  LHeight: Integer;
begin
  // the same picture stored from the bottom: positive height, rows swapped
  Result := Copy(ABitmap);
  LHeight := 2;
  Move(LHeight, Result[22], SizeOf(LHeight));
  Move(ABitmap[54], Result[62], 8);
  Move(ABitmap[62], Result[54], 8);
end;

procedure TTestMcpFrameConverter.DovrebbeDareUnPngOpacoConIColoriDelBmp;
var
  LFrame: TMcpFrameImage;
  LImage: TPngImage;
begin
  LFrame := FConverter.BitmapToPng(TFakeMcpProcessRunner.FrameBitmap);
  Assert.AreEqual(2, LFrame.Width);
  Assert.AreEqual(2, LFrame.Height);
  LImage := FPng.Decode(LFrame.Png);
  Assert.AreEqual(2, Integer(LImage.Info.Width));
  // B, G, R, A: the first pixel is red and opaque (the BMP has 0 in the fourth byte)
  Assert.AreEqual(0, Integer(LImage.Pixels[0]));
  Assert.AreEqual(0, Integer(LImage.Pixels[1]));
  Assert.AreEqual($FF, Integer(LImage.Pixels[2]));
  Assert.AreEqual($FF, Integer(LImage.Pixels[3]), 'alfa');
  // the third pixel (bottom left) is blue
  Assert.AreEqual($FF, Integer(LImage.Pixels[8]));
  Assert.AreEqual(0, Integer(LImage.Pixels[10]));
  Assert.AreEqual($FF, Integer(LImage.Pixels[11]), 'alfa');
end;

procedure TTestMcpFrameConverter.DovrebbeLeggereLeRigheDalBassoConAltezzaPositiva;
var
  LTop: TPngImage;
  LBottom: TPngImage;
begin
  LTop := FPng.Decode(FConverter.BitmapToPng(TFakeMcpProcessRunner.FrameBitmap).Png);
  LBottom := FPng.Decode(FConverter.BitmapToPng(BottomUp(TFakeMcpProcessRunner.FrameBitmap)).Png);
  Assert.AreEqual(Integer(Length(LTop.Pixels)), Integer(Length(LBottom.Pixels)));
  Assert.IsTrue(CompareMem(Pointer(LTop.Pixels), Pointer(LBottom.Pixels), Length(LTop.Pixels)));
end;

procedure TTestMcpFrameConverter.DovrebbeRifiutareUnBmpA24Bit;
var
  LBitmap: TBytes;
begin
  LBitmap := TFakeMcpProcessRunner.FrameBitmap;
  LBitmap[28] := 24;
  AssertRefused(LBitmap);
end;

procedure TTestMcpFrameConverter.DovrebbeRifiutareUnBmpTroncato;
begin
  AssertRefused(Copy(TFakeMcpProcessRunner.FrameBitmap, 0, 60));
end;

procedure TTestMcpFrameConverter.DovrebbeRifiutareCioCheNonEUnBmp;
begin
  AssertRefused(TEncoding.ASCII.GetBytes('non e'' un bitmap, ma e'' abbastanza lungo da avere le intestazioni'));
  AssertRefused(nil);
end;

procedure TTestMcpFrameConverter.DovrebbeRifiutareUnPngNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpFrameConverter.Create(nil).Free;
    end, EArgumentNilException);
end;

end.
