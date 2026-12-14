{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the enlargement with smooth edges (issue 207):    }
{  Scale2x, Scale3x and Scale4x on a buffer of cells                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.EdgeScaler;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.EdgeScaler;

type
  [TestFixture]
  [Category('XcomSurface')]
  TTestXcomEdgeScaler = class
  strict private
    // 5 x 5 cells of value 1 with a diagonal of value 2
    function Diagonal: TArray<Cardinal>;
    function Enlarged(AFactor: Integer; const ASource: TArray<Cardinal>; AWidth, AHeight: Integer): TArray<Cardinal>;
  public
    [Test]
    [TestCase('doppio', '2')]
    [TestCase('triplo', '3')]
    [TestCase('quadruplo', '4')]
    procedure UnaZonaUniformeDovrebbeRestareUguale(AFactor: Integer);
    [Test]
    procedure ADoppioUnaDiagonaleDovrebbeSmussarsi;
    [Test]
    procedure ATriploDovrebbeCambiareSoloLAngoloDellaDiagonale;
    [Test]
    procedure AQuadruploDovrebbeEssereIlDoppioDelDoppio;
    [Test]
    [TestCase('doppio', '2')]
    [TestCase('triplo', '3')]
    [TestCase('quadruplo', '4')]
    procedure NonDovrebbeInventareValori(AFactor: Integer);
    [Test]
    procedure UnBucoDovrebbeRestareBucoENonEssereGuardato;
    [Test]
    [TestCase('uno', '1')]
    [TestCase('cinque', '5')]
    procedure UnFattoreSconosciutoDovrebbeSollevare(AFactor: Integer);
    [Test]
    procedure UnaSorgenteTroppoCortaDovrebbeSollevare;
  end;

implementation

const
  SIDE = 5;

function TTestXcomEdgeScaler.Diagonal: TArray<Cardinal>;
var
  LIndex: Integer;
begin
  SetLength(Result, SIDE * SIDE);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := 1;
  for LIndex := 0 to SIDE - 1 do
    Result[LIndex * SIDE + LIndex] := 2;
end;

function TTestXcomEdgeScaler.Enlarged(AFactor: Integer; const ASource: TArray<Cardinal>;
  AWidth, AHeight: Integer): TArray<Cardinal>;
var
  LWork: TArray<Cardinal>;
begin
  Result := nil;
  LWork := nil;
  TXcomEdgeScaler.Expand(AFactor, ASource, AWidth, AHeight, Result, LWork);
end;

procedure TTestXcomEdgeScaler.UnaZonaUniformeDovrebbeRestareUguale(AFactor: Integer);
var
  LSource: TArray<Cardinal>;
  LValue: Cardinal;
begin
  LSource := [7, 7, 7, 7, 7, 7];
  for LValue in Enlarged(AFactor, LSource, 3, 2) do
    Assert.AreEqual<Cardinal>(7, LValue);
end;

procedure TTestXcomEdgeScaler.ADoppioUnaDiagonaleDovrebbeSmussarsi;
var
  LResult: TArray<Cardinal>;
begin
  LResult := Enlarged(2, Diagonal, SIDE, SIDE);
  // the cell (3, 2), beside the diagonal: only its bottom left pixel takes the color of the line
  Assert.AreEqual<Cardinal>(1, LResult[4 * 10 + 6]);
  Assert.AreEqual<Cardinal>(1, LResult[4 * 10 + 7]);
  Assert.AreEqual<Cardinal>(2, LResult[5 * 10 + 6]);
  Assert.AreEqual<Cardinal>(1, LResult[5 * 10 + 7]);
end;

procedure TTestXcomEdgeScaler.ATriploDovrebbeCambiareSoloLAngoloDellaDiagonale;
var
  LResult: TArray<Cardinal>;
  LX: Integer;
  LY: Integer;
begin
  LResult := Enlarged(3, Diagonal, SIDE, SIDE);
  for LY := 0 to 2 do
    for LX := 0 to 2 do
      if (LX = 0) and (LY = 2) then
        Assert.AreEqual<Cardinal>(2, LResult[(6 + LY) * 15 + 9 + LX])
      else
        Assert.AreEqual<Cardinal>(1, LResult[(6 + LY) * 15 + 9 + LX], Format('%d,%d', [LX, LY]));
end;

procedure TTestXcomEdgeScaler.AQuadruploDovrebbeEssereIlDoppioDelDoppio;
var
  LExpected: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
  LIndex: Integer;
begin
  LExpected := Enlarged(2, Enlarged(2, Diagonal, SIDE, SIDE), SIDE * 2, SIDE * 2);
  LResult := Enlarged(4, Diagonal, SIDE, SIDE);
  Assert.AreEqual<Integer>(Length(LExpected), Length(LResult));
  for LIndex := 0 to High(LExpected) do
    Assert.AreEqual<Cardinal>(LExpected[LIndex], LResult[LIndex], IntToStr(LIndex));
end;

procedure TTestXcomEdgeScaler.NonDovrebbeInventareValori(AFactor: Integer);
var
  LSource: TArray<Cardinal>;
  LIndex: Integer;
  LValue: Cardinal;
begin
  SetLength(LSource, 16 * 16);
  for LIndex := 0 to High(LSource) do
    LSource[LIndex] := Cardinal((LIndex * 7 + LIndex div 16) mod 3 + 1);
  for LValue in Enlarged(AFactor, LSource, 16, 16) do
    Assert.IsTrue((LValue >= 1) and (LValue <= 3));
end;

procedure TTestXcomEdgeScaler.UnBucoDovrebbeRestareBucoENonEssereGuardato;
var
  LSource: TArray<Cardinal>;
  LResult: TArray<Cardinal>;
begin
  LSource := Diagonal;
  // the pixel of the line left of the cell (3, 2) is covered
  LSource[2 * SIDE + 2] := TXcomEdgeScaler.HOLE;
  LResult := Enlarged(2, LSource, SIDE, SIDE);
  Assert.AreEqual<Cardinal>(TXcomEdgeScaler.HOLE, LResult[4 * 10 + 4]);
  Assert.AreEqual<Cardinal>(TXcomEdgeScaler.HOLE, LResult[5 * 10 + 5]);
  Assert.AreEqual<Cardinal>(1, LResult[5 * 10 + 6]);
end;

procedure TTestXcomEdgeScaler.UnFattoreSconosciutoDovrebbeSollevare(AFactor: Integer);
begin
  Assert.IsFalse(TXcomEdgeScaler.Supports(AFactor));
  Assert.WillRaise(
    procedure
    begin
      Enlarged(AFactor, Diagonal, SIDE, SIDE);
    end, EArgumentOutOfRangeException);
end;

procedure TTestXcomEdgeScaler.UnaSorgenteTroppoCortaDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      Enlarged(2, Diagonal, SIDE, SIDE + 1);
    end, EArgumentException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomEdgeScaler);

end.
