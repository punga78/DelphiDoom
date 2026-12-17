{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of a picture of the HD pack of sprites (issue 217):  }
{  size, identity, the cells of the sprite that the picture covers whole       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdImage;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.HdImage;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdImage = class
  public
    [Test]
    procedure UnaCellaTuttaOpacaDovrebbeEssereCoperta;
    [Test]
    procedure UnSoloPixelNonOpacoDovrebbeLasciareLaCellaScoperta;
    [Test]
    procedure UnaMisuraNonMultiplaDovrebbeLasciareScopertaLaCellaParziale;
    [Test]
    procedure PixelCheNonRiempionoLaMisuraDovrebberoSollevare;
    [Test]
    procedure DueImmaginiDovrebberoAvereIdDiversi;
  end;

implementation

procedure TTestXcomHdImage.UnaCellaTuttaOpacaDovrebbeEssereCoperta;
var
  LPixels: TArray<Cardinal>;
  LImage: TXcomHdImage;
  LIndex: Integer;
begin
  // a sprite of 2x1 at scale 2: the left cell all opaque, the right one all transparent
  SetLength(LPixels, 4 * 2);
  for LIndex := 0 to High(LPixels) do
    if LIndex mod 4 < 2 then
      LPixels[LIndex] := $FF102030
    else
      LPixels[LIndex] := $00102030;
  LImage := TXcomHdImage.Create(4, 2, 2, LPixels);
  try
    Assert.AreEqual(2, Integer(Length(LImage.OpaqueCells)));
    Assert.AreEqual(Byte(1), LImage.OpaqueCells[0]);
    Assert.AreEqual(Byte(0), LImage.OpaqueCells[1]);
  finally
    LImage.Free;
  end;
end;

procedure TTestXcomHdImage.UnSoloPixelNonOpacoDovrebbeLasciareLaCellaScoperta;
var
  LPixels: TArray<Cardinal>;
  LImage: TXcomHdImage;
  LIndex: Integer;
begin
  // a sprite of 1x2 at scale 3: the bottom cell has one pixel with alpha 254 in its last corner
  SetLength(LPixels, 3 * 6);
  for LIndex := 0 to High(LPixels) do
    LPixels[LIndex] := $FFFFFFFF;
  LPixels[High(LPixels)] := $FEFFFFFF;
  LImage := TXcomHdImage.Create(3, 6, 3, LPixels);
  try
    Assert.AreEqual(Byte(1), LImage.OpaqueCells[0]);
    Assert.AreEqual(Byte(0), LImage.OpaqueCells[1]);
  finally
    LImage.Free;
  end;
end;

procedure TTestXcomHdImage.UnaMisuraNonMultiplaDovrebbeLasciareScopertaLaCellaParziale;
var
  LPixels: TArray<Cardinal>;
  LImage: TXcomHdImage;
  LIndex: Integer;
begin
  // 5x4 at scale 2: two whole cells on a row, two rows; the fifth column is not a cell
  SetLength(LPixels, 5 * 4);
  for LIndex := 0 to High(LPixels) do
    LPixels[LIndex] := $FF000000;
  LImage := TXcomHdImage.Create(5, 4, 2, LPixels);
  try
    Assert.AreEqual(4, Integer(Length(LImage.OpaqueCells)));
    for LIndex := 0 to 3 do
      Assert.AreEqual(Byte(1), LImage.OpaqueCells[LIndex]);
  finally
    LImage.Free;
  end;
end;

procedure TTestXcomHdImage.PixelCheNonRiempionoLaMisuraDovrebberoSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomHdImage.Create(2, 2, 1, [1, 2, 3]).Free;
    end, EArgumentException);
end;

procedure TTestXcomHdImage.DueImmaginiDovrebberoAvereIdDiversi;
var
  LFirst: TXcomHdImage;
  LSecond: TXcomHdImage;
begin
  LFirst := TXcomHdImage.Create(1, 1, 1, [$FF000000]);
  LSecond := TXcomHdImage.Create(1, 1, 1, [$FF000000]);
  try
    Assert.AreNotEqual(LFirst.Id, LSecond.Id);
  finally
    LSecond.Free;
    LFirst.Free;
  end;
end;

end.
