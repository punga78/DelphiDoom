{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the enlargement of the sprites of the HD pack     }
{  (issue 217): geometric pictures made in the test                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdUpscaler;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.HdUpscaler;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdUpscaler = class
  public
    [Test]
    [TestCase('2x', '2')]
    [TestCase('3x', '3')]
    [TestCase('4x', '4')]
    procedure UnQuadratoPienoDovrebbeRestarePienoDelSuoColore(AScale: Integer);
    [Test]
    procedure LIndiceZeroDovrebbeRestareTrasparente;
    [Test]
    procedure IlModoNettoDovrebbeUsareSoloIColoriDellImmagine;
    [Test]
    procedure LaSagomaDovrebbeRestareQuellaDellImmagine;
    [Test]
    procedure IlConfineTraDueColoriDovrebbeAvereColoriIntermedi;
    [Test]
    procedure UnColoreFuoriDallaPaletteDovrebbeSollevare;
    [Test]
    procedure UnImmaginePiuPiccolaDellaSuaMisuraDovrebbeSollevare;
  end;

implementation

const
  RED = Cardinal($00FF0000);
  BLUE = Cardinal($000000FF);

function Colors: TArray<Cardinal>;
begin
  Result := [Cardinal(0), RED, BLUE];
end;

procedure TTestXcomHdUpscaler.UnQuadratoPienoDovrebbeRestarePienoDelSuoColore(AScale: Integer);
var
  LPixels: TArray<Cardinal>;
  LPixel: Cardinal;
begin
  LPixels := TXcomHdUpscaler.Upscale([1, 1, 1, 1], 2, 2, Colors, AScale, False);
  Assert.AreEqual(4 * AScale * AScale, Integer(Length(LPixels)));
  for LPixel in LPixels do
    Assert.AreEqual(Cardinal($FFFF0000), LPixel);
end;

procedure TTestXcomHdUpscaler.LIndiceZeroDovrebbeRestareTrasparente;
var
  LPixels: TArray<Cardinal>;
  LPixel: Cardinal;
begin
  LPixels := TXcomHdUpscaler.Upscale([0, 0, 0, 0], 2, 2, Colors, 2, False);
  for LPixel in LPixels do
    Assert.AreEqual(Cardinal(0), LPixel);
end;

procedure TTestXcomHdUpscaler.IlModoNettoDovrebbeUsareSoloIColoriDellImmagine;
var
  LPixels: TArray<Cardinal>;
  LPixel: Cardinal;
begin
  // a diagonal of red over blue, with a hole in a corner
  LPixels := TXcomHdUpscaler.Upscale([1, 2, 2, 2, 1, 2, 2, 2, 0], 3, 3, Colors, 3, True);
  for LPixel in LPixels do
    Assert.IsTrue((LPixel = 0) or (LPixel = Cardinal($FFFF0000)) or (LPixel = Cardinal($FF0000FF)),
      IntToHex(LPixel, 8));
end;

procedure TTestXcomHdUpscaler.LaSagomaDovrebbeRestareQuellaDellImmagine;
const
  // a staircase: the lower left triangle of a 4 x 4 square
  STAIRS: array[0..15] of Byte = (1, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 0, 1, 1, 1, 1);
var
  LPixels: TArray<Cardinal>;
  LX: Integer;
  LY: Integer;
begin
  LPixels := TXcomHdUpscaler.Upscale([1, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 0, 1, 1, 1, 1], 4, 4, Colors, 2, False);
  for LY := 0 to 7 do
    for LX := 0 to 7 do
      if STAIRS[(LY div 2) * 4 + LX div 2] = 0 then
        Assert.AreEqual(Cardinal(0), LPixels[LY * 8 + LX])
      else
        Assert.AreEqual(Cardinal($FFFF0000), LPixels[LY * 8 + LX]);
end;

procedure TTestXcomHdUpscaler.IlConfineTraDueColoriDovrebbeAvereColoriIntermedi;
var
  LPixels: TArray<Cardinal>;
  LPixel: Cardinal;
  LMixed: Integer;
begin
  LPixels := TXcomHdUpscaler.Upscale([1, 2, 2, 2, 1, 1, 2, 2, 1, 1, 1, 2, 1, 1, 1, 1], 4, 4, Colors, 2, False);
  LMixed := 0;
  for LPixel in LPixels do
  begin
    Assert.AreEqual(Cardinal(255), LPixel shr 24);
    if (LPixel <> Cardinal($FFFF0000)) and (LPixel <> Cardinal($FF0000FF)) then
      Inc(LMixed);
  end;
  Assert.IsTrue(LMixed > 0, 'no in-between color');
end;

procedure TTestXcomHdUpscaler.UnColoreFuoriDallaPaletteDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomHdUpscaler.Upscale([3], 1, 1, Colors, 2, False);
    end, EArgumentException);
end;

procedure TTestXcomHdUpscaler.UnImmaginePiuPiccolaDellaSuaMisuraDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomHdUpscaler.Upscale([1], 2, 2, Colors, 2, False);
    end, EArgumentException);
end;

end.
