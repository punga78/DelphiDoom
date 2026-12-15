{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the smooth light of a tile (issue 211)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.TileLight;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomBattlescape.TileLight;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomTileLight = class
  strict private
    class function Alone(AShade: Integer): TXcomLightNeighbours; static;
  public
    [Test]
    procedure SenzaVicineDovrebbeEssereUniforme;
    [Test]
    procedure VicineConLaStessaOmbraDovrebberoEssereUniformi;
    [Test]
    procedure VersoUnaVicinaPiuScuraDovrebbeScurirsi;
    [Test]
    procedure DueTegoleDovrebberoCoincidereSulLatoComune;
    [Test]
    procedure SopraIlPavimentoDovrebbeAvereLaLuceDelPiedeDellaColonna;
  end;

implementation

class function TTestXcomTileLight.Alone(AShade: Integer): TXcomLightNeighbours;
var
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      Result[LX, LY] := TXcomTileLight.NOT_LIT;
  Result[1, 1] := AShade;
end;

procedure TTestXcomTileLight.SenzaVicineDovrebbeEssereUniforme;
var
  LLight: TXcomTileLight;
  LX: Integer;
  LY: Integer;
begin
  LLight.Build(Alone(7));
  Assert.IsTrue(LLight.Uniform);
  for LY := 0 to 39 do
    for LX := 0 to 31 do
      Assert.AreEqual(7 * TXcomTileLight.LEVEL, LLight.ShadeAt(LX, LY));
end;

procedure TTestXcomTileLight.VicineConLaStessaOmbraDovrebberoEssereUniformi;
var
  LLight: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
  LX: Integer;
  LY: Integer;
begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
      LNeighbours[LX, LY] := 9;
  LLight.Build(LNeighbours);
  Assert.IsTrue(LLight.Uniform);
end;

procedure TTestXcomTileLight.VersoUnaVicinaPiuScuraDovrebbeScurirsi;
var
  LLight: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
begin
  LNeighbours := Alone(4);
  // the neighbour further along x: down and to the right on the screen
  LNeighbours[2, 1] := 12;
  LLight.Build(LNeighbours);
  Assert.IsFalse(LLight.Uniform);
  // the lower right side has the mean, 8; the opposite one keeps 4
  Assert.AreEqual(8 * TXcomTileLight.LEVEL, LLight.ShadeAt(24, 36));
  Assert.AreEqual(4 * TXcomTileLight.LEVEL, LLight.ShadeAt(7, 27));
  Assert.IsTrue(LLight.ShadeAt(16, 32) > 4 * TXcomTileLight.LEVEL);
  Assert.IsTrue(LLight.ShadeAt(16, 32) < 8 * TXcomTileLight.LEVEL);
end;

procedure TTestXcomTileLight.DueTegoleDovrebberoCoincidereSulLatoComune;
var
  LFirst: TXcomTileLight;
  LSecond: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
  LStep: Integer;
begin
  LNeighbours := Alone(4);
  LNeighbours[2, 1] := 12;
  LFirst.Build(LNeighbours);
  LNeighbours := Alone(12);
  LNeighbours[0, 1] := 4;
  LSecond.Build(LNeighbours);
  // the second tile is 16 pixels to the right and 8 down: the same pixels along the side they share
  for LStep := 1 to 6 do
    Assert.IsTrue(Abs(LFirst.ShadeAt(32 - 2 * LStep, 32 + LStep) -
      LSecond.ShadeAt(16 - 2 * LStep, 24 + LStep)) <= TXcomTileLight.LEVEL div 2,
      Format('step %d', [LStep]));
end;

procedure TTestXcomTileLight.SopraIlPavimentoDovrebbeAvereLaLuceDelPiedeDellaColonna;
var
  LLight: TXcomTileLight;
  LNeighbours: TXcomLightNeighbours;
begin
  LNeighbours := Alone(4);
  LNeighbours[2, 1] := 12;
  LLight.Build(LNeighbours);
  // column 24: the floor starts at row 28 (the back side), everything above has its value
  Assert.AreEqual(LLight.ShadeAt(24, 0), LLight.ShadeAt(24, 10));
  Assert.AreEqual(LLight.ShadeAt(24, 10), LLight.ShadeAt(24, 27));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomTileLight);

end.
