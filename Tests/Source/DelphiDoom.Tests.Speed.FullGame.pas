{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the speed library - a game with all eight circuits     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.FullGame;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework,
  DelphiDoom.GameData.Intf, DelphiDoom.Speed.Intf, DelphiDoom.Speed.SkyTextures, DelphiDoom.Tests.Speed.Fakes;

type
  /// <summary>
  ///   The shareware has only two circuits: E1M3 to E1M8 are checked here on a container made in memory
  ///   with the files of all eight
  /// </summary>
  [TestFixture]
  [Category('speed')]
  TTestSpeedFullGame = class(TObject)
  strict private
    FLogReference: IInterface;
    FWad: IGameWadComposer;
    FSkies: TArray<TSpeedSkyEntry>;
    FMapInfo: string;
    function BuildGame: TBytes;
    function MapBlock(ACircuit: Integer): string;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;

    [Test]
    procedure DovrebbeFareGliOttoLivelliConIlLoroFlat;
    [Test]
    procedure DovrebbeDareAOgniCircuitoIlSuoCielo;
    [Test]
    procedure DovrebbeScrivereNomeCieloEMusicaDiOgniCircuito;
  end;

implementation

uses
  DelphiDoom.GameData.Factory, DelphiDoom.Speed.Factory, DelphiDoom.Speed.UmapInfoBuilder,
  DelphiDoom.Tests.Speed.JclBuilder;

const
  CIRCUIT_COUNT = 8;
  SKY_WIDTH = 320;

{ TTestSpeedFullGame }

function TTestSpeedFullGame.BuildGame: TBytes;
var
  LBuilder: TJclBuilder;
  LCircuit: Integer;
  LName: string;
begin
  LBuilder := TJclBuilder.Create;
  try
    LBuilder.Add('GRAFS.PAL', TJclBuilder.RandomBytes(11, 768, 63));
    LBuilder.Add('GRAFS.DAT', TJclBuilder.RandomBytes(12, 70 * 4096, 255));
    LBuilder.Add('CIRCUITS.LST', TJclBuilder.CircuitsText(CIRCUIT_COUNT));
    LBuilder.Add('MENUS.S3M', TJclBuilder.RandomBytes(81, 100, 255));
    for LCircuit := 0 to CIRCUIT_COUNT - 1 do
    begin
      LName := Format('MAP%.2d', [LCircuit]);
      LBuilder.Add(LName + '.DAT', TJclBuilder.MapFile(200 + LCircuit, 20, 4));
      LBuilder.Add(LName + '.SEC', TJclBuilder.SectorFile(300 + LCircuit, 6, 4));
      LBuilder.Add(LName + '.PTH', TJclBuilder.PathFile(400 + LCircuit, 5));
      LBuilder.Add(Format('NUBES%d.PIX', [LCircuit]), TJclBuilder.RandomBytes(500 + LCircuit, SKY_WIDTH * 70, 255));
      LBuilder.Add(Format('MOUNT%d.PIX', [LCircuit]), TJclBuilder.RandomBytes(600 + LCircuit, SKY_WIDTH * 40, 255));
      LBuilder.Add(Format('HASTE%d.S3M', [LCircuit + 1]), TJclBuilder.RandomBytes(700 + LCircuit, 100, 255));
    end;
    Result := LBuilder.Build;
  finally
    LBuilder.Free;
  end;
end;

procedure TTestSpeedFullGame.SetupFixture;
var
  LLog: TFakeLog;
begin
  LLog := TFakeLog.Create;
  FLogReference := LLog;
  FWad := TGameDataFactory.CreateWadComposer;
  TSpeedFactory.CreateTranslator(LLog).Translate(TSpeedFactory.OpenContainerBytes(BuildGame), FWad);
  FSkies := TSpeedFactory.AppendSkyTextures(FWad);
  FMapInfo := TSpeedUmapInfoBuilder.Build(FWad, FSkies);
end;

procedure TTestSpeedFullGame.TearDownFixture;
begin
  FSkies := nil;
  FWad := nil;
  FLogReference := nil;
end;

function TTestSpeedFullGame.MapBlock(ACircuit: Integer): string;
var
  LStart, LEnd: Integer;
begin
  LStart := FMapInfo.IndexOf(Format('MAP E1M%d'#13#10, [ACircuit]));
  Assert.IsTrue(LStart >= 0, Format('UMAPINFO di E1M%d', [ACircuit]));
  LEnd := FMapInfo.IndexOf('}', LStart);
  Result := FMapInfo.Substring(LStart, LEnd - LStart);
end;

procedure TTestSpeedFullGame.DovrebbeFareGliOttoLivelliConIlLoroFlat;
var
  LCircuit: Integer;
begin
  for LCircuit := 1 to CIRCUIT_COUNT do
  begin
    Assert.IsTrue(FWad.IndexOf(Format('E1M%d', [LCircuit])) >= 0, Format('E1M%d', [LCircuit]));
    Assert.IsTrue(FWad.IndexOf(Format('FMAP%.2d', [LCircuit - 1])) >= 0, Format('FMAP%.2d', [LCircuit - 1]));
  end;
end;

procedure TTestSpeedFullGame.DovrebbeDareAOgniCircuitoIlSuoCielo;
var
  LCircuit: Integer;
begin
  Assert.AreEqual(CIRCUIT_COUNT, Integer(Length(FSkies)));
  for LCircuit := 1 to CIRCUIT_COUNT do
  begin
    Assert.AreEqual(Format('E1M%d', [LCircuit]), FSkies[LCircuit - 1].Level);
    Assert.AreEqual(Format('SKYE1M%d', [LCircuit]), FSkies[LCircuit - 1].Texture);
  end;
end;

procedure TTestSpeedFullGame.DovrebbeScrivereNomeCieloEMusicaDiOgniCircuito;
var
  LCircuit: Integer;
  LBlock: string;
begin
  for LCircuit := 1 to CIRCUIT_COUNT do
  begin
    LBlock := MapBlock(LCircuit);
    Assert.Contains(LBlock, Format('levelname = "Circuit %d of Speed"', [LCircuit - 1]));
    Assert.Contains(LBlock, Format('skytexture = "SKYE1M%d"', [LCircuit]));
    Assert.Contains(LBlock, Format('music = "D_E1M%d"', [LCircuit]));
  end;
end;

end.
