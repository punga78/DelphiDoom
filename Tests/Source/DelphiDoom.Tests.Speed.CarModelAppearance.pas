{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TSpeedCarModelAppearance                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.CarModelAppearance;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedCarModelAppearance = class(TObject)
  public
    [Test]
    procedure DovrebbeCopiareLeDistanzeDelleGomme;
    [Test]
    procedure DovrebbeDareLAngoloDiSterzoInGradi;
    [Test]
    procedure DovrebbeDareLeTextureDellaLivreaDellaTabella;
    [Test]
    procedure DovrebbeDareSoloLeGommePerUnAutoFuoriDallaTabella;
  end;

implementation

uses
  DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData, DelphiDoom.Speed.Types,
  DelphiDoom.Speed.CarModelAppearance;

function NewCar(const ACarInfo: Integer): TRacingCarState;
begin
  Result := Default(TRacingCarState);
  Result.CarInfo := ACarInfo;
  Result.TireDistance[0] := 1.5;
  Result.TireDistance[1] := -2.25;
  Result.TireDistance[2] := 300.125;
  Result.TireDistance[3] := 0.0;
  Result.TireAngle := -15 * Integer(ANG1);
end;

procedure TTestSpeedCarModelAppearance.DovrebbeCopiareLeDistanzeDelleGomme;
var
  LAppearance: TSpeedModelAppearance;
begin
  LAppearance := TSpeedCarModelAppearance.FromCar(NewCar(1));
  Assert.AreEqual(Double(1.5), LAppearance.TireDistances[0], 0.0);
  Assert.AreEqual(Double(-2.25), LAppearance.TireDistances[1], 0.0);
  Assert.AreEqual(Double(300.125), LAppearance.TireDistances[2], 0.0);
  Assert.AreEqual(Double(0.0), LAppearance.TireDistances[3], 0.0);
end;

procedure TTestSpeedCarModelAppearance.DovrebbeDareLAngoloDiSterzoInGradi;
var
  LCar: TRacingCarState;
begin
  LCar := NewCar(1);
  Assert.AreEqual(Single(-15.0), TSpeedCarModelAppearance.FromCar(LCar).TireAngle);
  LCar.TireAngle := Integer(ANG1) div 2;
  Assert.AreEqual(Single(LCar.TireAngle / ANG1), TSpeedCarModelAppearance.FromCar(LCar).TireAngle);
end;

procedure TTestSpeedCarModelAppearance.DovrebbeDareLeTextureDellaLivreaDellaTabella;
var
  LAppearance: TSpeedModelAppearance;
begin
  LAppearance := TSpeedCarModelAppearance.FromCar(NewCar(1));
  Assert.AreEqual(RACING_CAR_DATA[1].OriginalTexture1, LAppearance.OriginalTextures[0]);
  Assert.AreEqual(RACING_CAR_DATA[1].Texture1, LAppearance.Textures[0]);
  Assert.AreEqual(RACING_CAR_DATA[1].OriginalTexture2, LAppearance.OriginalTextures[1]);
  Assert.AreEqual(RACING_CAR_DATA[1].Texture2, LAppearance.Textures[1]);
  Assert.AreEqual('f_1_4_01_03.png', LAppearance.Textures[0]);
end;

procedure TTestSpeedCarModelAppearance.DovrebbeDareSoloLeGommePerUnAutoFuoriDallaTabella;
var
  LAppearance: TSpeedModelAppearance;
begin
  LAppearance := TSpeedCarModelAppearance.FromCar(NewCar(RACING_CAR_COUNT));
  Assert.AreEqual(Double(1.5), LAppearance.TireDistances[0], 0.0);
  Assert.AreEqual('', LAppearance.Textures[0]);
  Assert.AreEqual('', LAppearance.OriginalTextures[1]);
  LAppearance := TSpeedCarModelAppearance.FromCar(NewCar(-1));
  Assert.AreEqual('', LAppearance.Textures[1]);
end;

end.
