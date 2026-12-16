{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the resampler of the HD pack of sprites (issue    }
{  217): same scale, average of the squares, nearest pixel                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdResampler;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.HdResampler;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdResampler = class
  public
    [Test]
    procedure LaStessaScalaDovrebbeCopiareIPixel;
    [Test]
    procedure DaQuattroADueDovrebbeFareLaMediaDeiQuadrati;
    [Test]
    procedure LaMediaNonDovrebbeScurireIBordiTrasparenti;
    [Test]
    procedure DaDueATreDovrebbePrendereIlPixelPiuVicino;
    [Test]
    procedure UnaMisuraNonMultiplaDovrebbeSollevare;
  end;

implementation

procedure TTestXcomHdResampler.LaStessaScalaDovrebbeCopiareIPixel;
var
  LSource: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
begin
  LSource := [1, 2, 3, 4];
  LResult := TXcomHdResampler.Resample(LSource, 2, 2, 2, 2);
  Assert.AreEqual(4, Integer(Length(LResult)));
  Assert.AreEqual(Cardinal(3), LResult[2]);
end;

procedure TTestXcomHdResampler.DaQuattroADueDovrebbeFareLaMediaDeiQuadrati;
var
  LSource: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
  LIndex: Integer;
begin
  // a sprite of 1x1 drawn at 4: the top half white, the bottom half black, all opaque
  SetLength(LSource, 16);
  for LIndex := 0 to 15 do
    if LIndex < 8 then
      LSource[LIndex] := $FFFFFFFF
    else
      LSource[LIndex] := $FF000000;
  LResult := TXcomHdResampler.Resample(LSource, 4, 4, 4, 2);
  Assert.AreEqual(4, Integer(Length(LResult)));
  Assert.AreEqual(Cardinal($FFFFFFFF), LResult[0]);
  Assert.AreEqual(Cardinal($FFFFFFFF), LResult[1]);
  Assert.AreEqual(Cardinal($FF000000), LResult[2]);
  // to 1: half white, half black, the average 127.5 rounds up
  LResult := TXcomHdResampler.Resample(LSource, 4, 4, 4, 1);
  Assert.AreEqual(Cardinal($FF808080), LResult[0]);
end;

procedure TTestXcomHdResampler.LaMediaNonDovrebbeScurireIBordiTrasparenti;
var
  LSource: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
begin
  // red opaque beside black transparent: the color stays red, the alpha is half
  LSource := [$FFFF0000, $00000000, $FFFF0000, $00000000];
  LResult := TXcomHdResampler.Resample(LSource, 2, 2, 2, 1);
  Assert.AreEqual(Cardinal($80FF0000), LResult[0]);
end;

procedure TTestXcomHdResampler.DaDueATreDovrebbePrendereIlPixelPiuVicino;
var
  LSource: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
begin
  LSource := [1, 2, 3, 4];
  LResult := TXcomHdResampler.Resample(LSource, 2, 2, 2, 3);
  Assert.AreEqual(9, Integer(Length(LResult)));
  // centers at 1/6, 3/6, 5/6 of the sprite: source pixels 0, 1, 1
  Assert.AreEqual(Cardinal(1), LResult[0]);
  Assert.AreEqual(Cardinal(2), LResult[1]);
  Assert.AreEqual(Cardinal(2), LResult[2]);
  Assert.AreEqual(Cardinal(4), LResult[8]);
end;

procedure TTestXcomHdResampler.UnaMisuraNonMultiplaDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomHdResampler.Resample([1, 2, 3], 3, 1, 2, 1);
    end, EArgumentException);
end;

end.
