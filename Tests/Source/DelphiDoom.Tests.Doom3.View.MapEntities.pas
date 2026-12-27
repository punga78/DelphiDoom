{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewMapEntities and TD3ViewPlacement            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.MapEntities;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.View.MapEntities;

type
  /// <summary>Where the models go and where the player starts</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewMapEntities = class
  strict private
    FEntities: TD3ViewMapEntities;
    procedure CheckVector(const AExpected, AActual: TIdVec3);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePartireDagliOcchiDelGiocatore;
    [Test]
    procedure DovrebbeSpostareERuotareIlModelloDellEntita;
    [Test]
    procedure DovrebbeRipetereIlModelloPerOgniEntitaCheLoUsa;
    [Test]
    procedure DovrebbeLasciareFermeLeAree;
    [Test]
    procedure DovrebbeDireDiNoSenzaMappa;
  end;

implementation

uses
  DelphiDoom.MapFile.Map, DelphiDoom.Doom3.View.Placement, DelphiDoom.Doom3.View.Types,
  DelphiDoom.Tests.Doom3.View.Data;

const
  COPIES: AnsiString =
    '{ "classname" "func_static" "name" "copy_1" "model" "shared" "origin" "1 0 0" }'#10 +
    '{ "classname" "func_static" "name" "copy_2" "model" "shared" "origin" "2 0 0" ' +
    '"rotation" "0 0 1 0 1 0 -1 0 0" }'#10;

procedure TTestD3ViewMapEntities.Setup;
var
  LMap: TMapFile;
begin
  LMap := TD3ViewTestData.ParseMap(TD3ViewTestData.MAP + COPIES);
  try
    FEntities := TD3ViewMapEntities.Create(LMap);
  finally
    LMap.Free;
  end;
end;

procedure TTestD3ViewMapEntities.TearDown;
begin
  FEntities.Free;
end;

procedure TTestD3ViewMapEntities.CheckVector(const AExpected, AActual: TIdVec3);
begin
  Assert.AreEqual(Double(AExpected.X), Double(AActual.X), 0.001);
  Assert.AreEqual(Double(AExpected.Y), Double(AActual.Y), 0.001);
  Assert.AreEqual(Double(AExpected.Z), Double(AActual.Z), 0.001);
end;

procedure TTestD3ViewMapEntities.DovrebbePartireDagliOcchiDelGiocatore;
var
  LPose: TD3ViewPose;
begin
  Assert.IsTrue(FEntities.TryGetStart(LPose));
  CheckVector(TIdVec3.Create(10, 20, 30 + D3_VIEW_EYE_HEIGHT), LPose.Position);
  Assert.AreEqual(180.0, Double(LPose.Yaw), 0.001);
end;

procedure TTestD3ViewMapEntities.DovrebbeSpostareERuotareIlModelloDellEntita;
var
  LPlacements: TArray<TD3ViewPlacement>;
begin
  LPlacements := FEntities.PlacementsFor('Func_Static_1');
  Assert.AreEqual<Integer>(1, Length(LPlacements));
  // turned 90 degrees: the X of the model goes along +Y
  CheckVector(TIdVec3.Create(100, 1, 8), LPlacements[0].Apply(TIdVec3.Create(1, 0, 0)));
end;

procedure TTestD3ViewMapEntities.DovrebbeRipetereIlModelloPerOgniEntitaCheLoUsa;
var
  LPlacements: TArray<TD3ViewPlacement>;
begin
  LPlacements := FEntities.PlacementsFor('shared');
  Assert.AreEqual<Integer>(2, Length(LPlacements));
  CheckVector(TIdVec3.Create(1, 1, 0), LPlacements[0].Apply(TIdVec3.Create(0, 1, 0)));
  CheckVector(TIdVec3.Create(2, 0, 1), LPlacements[1].Apply(TIdVec3.Create(1, 0, 0)));
end;

procedure TTestD3ViewMapEntities.DovrebbeLasciareFermeLeAree;
var
  LPlacements: TArray<TD3ViewPlacement>;
begin
  LPlacements := FEntities.PlacementsFor('_area0');
  Assert.AreEqual<Integer>(1, Length(LPlacements));
  CheckVector(TIdVec3.Create(3, 4, 5), LPlacements[0].Apply(TIdVec3.Create(3, 4, 5)));
end;

procedure TTestD3ViewMapEntities.DovrebbeDireDiNoSenzaMappa;
var
  LEntities: TD3ViewMapEntities;
  LPose: TD3ViewPose;
begin
  LEntities := TD3ViewMapEntities.Create(nil);
  try
    Assert.IsFalse(LEntities.TryGetStart(LPose));
  finally
    LEntities.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewMapEntities);

end.
