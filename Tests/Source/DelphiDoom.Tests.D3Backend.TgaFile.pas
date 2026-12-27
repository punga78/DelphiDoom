{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 ARB2 backend - the TGA file of a capture    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.TgaFile;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Backend.TgaFile;

type
  /// <summary>TD3TgaFile: R_WriteTGA and the conversion of CaptureRenderToFile, expected from the source</summary>
  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendTgaFile = class
  public
    /// <summary>The header: type 2, the sizes in two bytes, 32 bits, the flip bit only without AFlipVertical</summary>
    [Test]
    [TestCase('DalBasso', 'True,0')]
    [TestCase('DallAlto', 'False,32')]
    procedure LIntestazioneDovrebbeEssereQuellaDiRWriteTga(const AFlipVertical: Boolean; const ADescriptor: Integer);
    /// <summary>The pixels: RGBA written as BGRA, the alpha of the pixels kept</summary>
    [Test]
    procedure IPixelDovrebberoPassareDaRgbaABgra;
    /// <summary>Fewer pixels than the sizes say is an EArgumentException</summary>
    [Test]
    procedure TroppoPochiPixelDovrebberoEssereUnErrore;
    /// <summary>
    ///   CaptureRenderToFile: ( width + 3 ) * height pixels of 3 bytes, the alpha at 255, copied pixel after
    ///   pixel (the padding of the rows is not taken out)
    /// </summary>
    [Test]
    procedure LaLetturaDovrebbeAggiungereLAlfaComeLOriginale;
  end;

implementation

procedure TTestD3BackendTgaFile.LIntestazioneDovrebbeEssereQuellaDiRWriteTga(const AFlipVertical: Boolean;
  const ADescriptor: Integer);
var
  LRgba, LTga: TBytes;
  LIndex: Integer;
begin
  SetLength(LRgba, 300 * 2 * 4);
  LTga := TD3TgaFile.Encode(LRgba, 300, 2, AFlipVertical);
  Assert.AreEqual(18 + 300 * 2 * 4, Integer(Length(LTga)));
  for LIndex := 0 to 17 do
    case LIndex of
      2:
        Assert.AreEqual(2, Integer(LTga[LIndex]), 'type');
      12:
        Assert.AreEqual(300 and 255, Integer(LTga[LIndex]), 'width low');
      13:
        Assert.AreEqual(1, Integer(LTga[LIndex]), 'width high');
      14:
        Assert.AreEqual(2, Integer(LTga[LIndex]), 'height low');
      16:
        Assert.AreEqual(32, Integer(LTga[LIndex]), 'bits');
      17:
        Assert.AreEqual(ADescriptor, Integer(LTga[LIndex]), 'descriptor');
    else
      Assert.AreEqual(0, Integer(LTga[LIndex]), Format('byte %d', [LIndex]));
    end;
end;

procedure TTestD3BackendTgaFile.IPixelDovrebberoPassareDaRgbaABgra;
var
  LTga: TBytes;
begin
  LTga := TD3TgaFile.Encode(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8), 2, 1, True);
  Assert.AreEqual(26, Integer(Length(LTga)));
  Assert.AreEqual('3,2,1,4,7,6,5,8', Format('%d,%d,%d,%d,%d,%d,%d,%d', [LTga[18], LTga[19], LTga[20], LTga[21],
    LTga[22], LTga[23], LTga[24], LTga[25]]));
end;

procedure TTestD3BackendTgaFile.TroppoPochiPixelDovrebberoEssereUnErrore;
begin
  Assert.WillRaise(
    procedure
    var
      LTga: TBytes;
    begin
      LTga := TD3TgaFile.Encode(TBytes.Create(1, 2, 3, 4), 2, 1, True);
    end, EArgumentException);
end;

procedure TTestD3BackendTgaFile.LaLetturaDovrebbeAggiungereLAlfaComeLOriginale;
var
  LRead, LRgba: TBytes;
  LIndex: Integer;
begin
  Assert.AreEqual((2 + 3) * 2 * 3, TD3TgaFile.ReadBufferSize(2, 2));
  SetLength(LRead, TD3TgaFile.ReadBufferSize(2, 2));
  for LIndex := 0 to Length(LRead) - 1 do
    LRead[LIndex] := LIndex;
  LRgba := TD3TgaFile.RgbaFromRead(LRead, 2, 2);
  Assert.AreEqual((2 + 3) * 2 * 4, Integer(Length(LRgba)));
  // pixel after pixel as they were read, the padding of the rows included: the third is bytes 6..8
  Assert.AreEqual('6,7,8,255', Format('%d,%d,%d,%d', [LRgba[8], LRgba[9], LRgba[10], LRgba[11]]));
  for LIndex := 0 to (2 + 3) * 2 - 1 do
    Assert.AreEqual(255, Integer(LRgba[LIndex * 4 + 3]), Format('alpha %d', [LIndex]));
  Assert.WillRaise(
    procedure
    var
      LShort: TBytes;
    begin
      LShort := TD3TgaFile.RgbaFromRead(Copy(LRead, 0, 10), 2, 2);
    end, EArgumentException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3BackendTgaFile);

end.
