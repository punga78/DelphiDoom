{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewSceneBuilder, TD3ViewScene, TD3ViewBatch    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.SceneBuilder;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.Scene;

type
  /// <summary>From the .proc file to the batches</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewSceneBuilder = class
  strict private
    FScene: TD3ViewScene;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRaggruppareSoloIMaterialiDaDisegnare;
    [Test]
    procedure DovrebbePortareIlModelloDoveStaLaSuaEntita;
    [Test]
    procedure DovrebbeDisegnarePerUltimiGliSfumati;
    [Test]
    procedure DovrebbeSbiancareIVerticiConUnaTexture;
  end;

implementation

uses
  DelphiDoom.Decl.Intf, DelphiDoom.MapFile.Map, DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.Doom3.View.Batch,
  DelphiDoom.Doom3.View.MapEntities, DelphiDoom.Doom3.View.MaterialPicker, DelphiDoom.Doom3.View.SceneBuilder,
  DelphiDoom.Tests.Doom3.View.Data;

procedure TTestD3ViewSceneBuilder.Setup;
var
  LDecls: IDeclManager;
  LProc: TProcFile;
  LMap: TMapFile;
  LEntities: TD3ViewMapEntities;
  LPicker: TD3ViewMaterialPicker;
  LBuilder: TD3ViewSceneBuilder;
begin
  LDecls := TD3ViewTestData.CreateDecls;
  LProc := nil;
  LMap := nil;
  LEntities := nil;
  LPicker := nil;
  LBuilder := nil;
  try
    LProc := TD3ViewTestData.ParseProc;
    LMap := TD3ViewTestData.ParseMap(TD3ViewTestData.MAP);
    LEntities := TD3ViewMapEntities.Create(LMap);
    LPicker := TD3ViewMaterialPicker.Create(LDecls);
    LBuilder := TD3ViewSceneBuilder.Create(LPicker);
    FScene := LBuilder.Build(LProc, LEntities);
  finally
    LBuilder.Free;
    LPicker.Free;
    LEntities.Free;
    LMap.Free;
    LProc.Free;
  end;
end;

procedure TTestD3ViewSceneBuilder.TearDown;
begin
  FScene.Free;
end;

procedure TTestD3ViewSceneBuilder.DovrebbeRaggruppareSoloIMaterialiDaDisegnare;
begin
  Assert.AreEqual<Integer>(2, FScene.Batches.Count);
  Assert.AreEqual(2, FScene.TriangleCount);
  Assert.IsNull(FScene.Find('textures/t/caulk'));
  Assert.AreEqual(3, FScene.Find('TEXTURES/T/WALL').VertexCount);
end;

procedure TTestD3ViewSceneBuilder.DovrebbePortareIlModelloDoveStaLaSuaEntita;
var
  LBatch: TD3ViewBatch;
begin
  LBatch := FScene.Find('textures/t/decal');
  // (1, 0, 0) turned by 90 degrees and moved to (100, 0, 8)
  Assert.AreEqual(100.0, Double(LBatch.Vertices[0].Position.X), 0.001);
  Assert.AreEqual(1.0, Double(LBatch.Vertices[0].Position.Y), 0.001);
  Assert.AreEqual(8.0, Double(LBatch.Vertices[0].Position.Z), 0.001);
  Assert.AreEqual(0.0, Double(FScene.Mins.X), 0.001);
  Assert.AreEqual(8.0, Double(FScene.Maxs.Z), 0.001);
end;

procedure TTestD3ViewSceneBuilder.DovrebbeDisegnarePerUltimiGliSfumati;
var
  LOrder: TArray<TD3ViewBatch>;
begin
  LOrder := FScene.DrawOrder;
  Assert.AreEqual<Integer>(2, Length(LOrder));
  Assert.AreEqual('textures/t/decal', LOrder[1].Name);
  Assert.AreEqual(Integer(D3_VIEW_FLAT_ALPHA), Integer(LOrder[1].Vertices[0].Color.Alpha));
end;

procedure TTestD3ViewSceneBuilder.DovrebbeSbiancareIVerticiConUnaTexture;
var
  LBatch: TD3ViewBatch;
begin
  LBatch := FScene.Find('textures/t/wall');
  Assert.IsTrue(LBatch.Vertices[0].Color.Red < 255);
  LBatch.SetTexture(3);
  Assert.AreEqual(3, LBatch.Texture);
  Assert.AreEqual(255, Integer(LBatch.Vertices[2].Color.Red));
  Assert.AreEqual(255, Integer(LBatch.Vertices[2].Color.Blue));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewSceneBuilder);

end.
