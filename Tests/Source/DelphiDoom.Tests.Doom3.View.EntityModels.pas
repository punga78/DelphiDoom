{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 map viewer - the models of the entities     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.EntityModels;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Tests.Wad.MemoryDisk;

type
  /// <summary>Characters, heads and modelDefs on a made up game</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewEntityModels = class
  strict private
    FDisk: IGameDisk;
    FFileSystem: IGameFileSystem;
    FDecls: IDeclManager;
    procedure Populate(const AEntity: AnsiString; const AModels, AHeads, ATriangles: Integer);
  public
    /// <summary>A disk with a cube as md5mesh and its declarations</summary>
    [Setup]
    procedure Setup;
    /// <summary>Releases the declarations and the file system</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>La mesh, la skin e l'offset si ereditano</summary>
    [Test]
    procedure DovrebbeSeguireLEreditaDelModelDef;
    /// <summary>Un nome che non e' file ne' modelDef non ha modello</summary>
    [Test]
    procedure DovrebbeNonRisolvereUnNomeSconosciuto;
    /// <summary>La posa di riferimento ha vertici e giunti, e il file si legge una volta</summary>
    [Test]
    procedure DovrebbeLeggereLaPosaDiRiferimento;
    /// <summary>Il corpo e la testa dell'entityDef finiscono nella scena</summary>
    [Test]
    procedure DovrebbeAggiungereCorpoETesta;
    /// <summary>Le entita' nascoste non si disegnano</summary>
    [Test]
    procedure DovrebbeSaltareLeEntitaNascoste;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Base, DelphiDoom.Decl.Factory, DelphiDoom.MapFile.Map,
  DelphiDoom.Doom3.View.Model, DelphiDoom.Doom3.View.ModelDefs, DelphiDoom.Doom3.View.ModelLibrary,
  DelphiDoom.Doom3.View.EntityModels, DelphiDoom.Doom3.View.MaterialPicker, DelphiDoom.Doom3.View.SceneBuilder,
  DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.MapEntities, DelphiDoom.Doom3.View.Types,
  DelphiDoom.Tests.Doom3.View.Data;

const
  SMesh =
    'MD5Version 10'#10'commandline ""'#10'numJoints 2'#10'numMeshes 1'#10 +
    'joints {'#10'"origin" -1 ( 0 0 0 ) ( 0 0 0 )'#10'"head" 0 ( 0 0 64 ) ( 0 0 0 )'#10'}'#10 +
    'mesh {'#10'shader "textures/t/wall"'#10'numverts 3'#10 +
    'vert 0 ( 0 0 ) 0 1'#10'vert 1 ( 1 0 ) 1 1'#10'vert 2 ( 0 1 ) 2 1'#10 +
    'numtris 1'#10'tri 0 0 1 2'#10'numweights 3'#10 +
    'weight 0 0 1.0 ( 0 0 0 )'#10'weight 1 0 1.0 ( 8 0 0 )'#10'weight 2 0 1.0 ( 0 8 0 )'#10'}'#10;
  SDefs =
    'model body_base { mesh models/t/body.md5mesh skin skins/t/red offset ( 0 0 5 ) }'#10 +
    'model body { inherit body_base anim idle idle.md5anim { frame 1 sound x } }'#10 +
    'model head_model { mesh models/t/body.md5mesh }'#10 +
    'entityDef ai_guy { "model" "body" "def_head" "head_model" "head_joint" "Head" }'#10;

procedure TTestD3ViewEntityModels.Setup;
var
  LDisk: TMemoryGameDisk;
begin
  LDisk := TD3ViewTestData.CreateDisk;
  FDisk := LDisk;
  LDisk.AddText(TD3ViewTestData.GAME_FOLDER + 'models\t\body.md5mesh', SMesh);
  LDisk.AddText(TD3ViewTestData.GAME_FOLDER + 'def\t.def', SDefs);
  FFileSystem := TD3ViewTestData.CreateFileSystem(FDisk);
  FDecls := TDeclFactory.CreateStandardManagerOnFileSystem(FFileSystem);
  FDecls.GetRegistry.RegisterDeclType('model', DECL_MODELDEF,
    function: IDecl
    begin
      Result := TDecl.Create;
    end);
  FDecls.GetRegistry.RegisterDeclFolder('def', '.def', DECL_ENTITYDEF);
end;

procedure TTestD3ViewEntityModels.TearDown;
begin
  FDecls := nil;
  FFileSystem := nil;
  FDisk := nil;
end;

procedure TTestD3ViewEntityModels.DovrebbeSeguireLEreditaDelModelDef;
var
  LDefs: TD3ViewModelDefs;
  LInfo: TD3ViewModelInfo;
begin
  LDefs := TD3ViewModelDefs.Create(FDecls);
  try
    Assert.IsTrue(LDefs.TryResolve('body', LInfo));
    Assert.AreEqual('models/t/body.md5mesh', LInfo.MeshPath);
    Assert.AreEqual('skins/t/red', LInfo.Skin);
    Assert.AreEqual(5, LInfo.Offset.Z, 0.001);
  finally
    LDefs.Free;
  end;
end;

procedure TTestD3ViewEntityModels.DovrebbeNonRisolvereUnNomeSconosciuto;
var
  LDefs: TD3ViewModelDefs;
  LInfo: TD3ViewModelInfo;
begin
  LDefs := TD3ViewModelDefs.Create(FDecls);
  try
    Assert.IsFalse(LDefs.TryResolve('func_static_1', LInfo));
    Assert.IsFalse(LDefs.TryResolve('', LInfo));
  finally
    LDefs.Free;
  end;
end;

procedure TTestD3ViewEntityModels.DovrebbeLeggereLaPosaDiRiferimento;
var
  LLibrary: TD3ViewModelLibrary;
  LModel: TD3ViewModel;
begin
  LLibrary := TD3ViewModelLibrary.Create(FFileSystem);
  try
    LModel := LLibrary.Find('models/t/body.md5mesh');
    Assert.IsNotNull(LModel);
    Assert.AreEqual<Integer>(1, LModel.Surfaces.Count);
    Assert.AreEqual<Integer>(3, LModel.Surfaces[0].NumVertices);
    Assert.AreEqual(8, LModel.Surfaces[0].Vertices[1].Position.X, 0.001);
    Assert.IsTrue(LModel = LLibrary.Find('Models\T\Body.md5mesh'));
    Assert.IsNull(LLibrary.Find('models/t/missing.lwo'));
  finally
    LLibrary.Free;
  end;
end;

procedure TTestD3ViewEntityModels.Populate(const AEntity: AnsiString; const AModels, AHeads, ATriangles: Integer);
var
  LDefs: TD3ViewModelDefs;
  LLibrary: TD3ViewModelLibrary;
  LModels: TD3ViewEntityModels;
  LPicker: TD3ViewMaterialPicker;
  LBuilder: TD3ViewSceneBuilder;
  LScene: TD3ViewScene;
  LMap: TMapFile;
  LEntities: TD3ViewMapEntities;
begin
  LDefs := TD3ViewModelDefs.Create(FDecls);
  LLibrary := TD3ViewModelLibrary.Create(FFileSystem);
  LModels := TD3ViewEntityModels.Create(FDecls, LDefs, LLibrary, nil);
  LPicker := TD3ViewMaterialPicker.Create(FDecls);
  LBuilder := TD3ViewSceneBuilder.Create(LPicker);
  LScene := TD3ViewScene.Create;
  LMap := TD3ViewTestData.ParseMap('Version 2'#10'{ "classname" "worldspawn" }'#10 + AEntity);
  LEntities := TD3ViewMapEntities.Create(LMap);
  try
    LModels.AddTo(LScene, LBuilder, LMap, LEntities);
    Assert.AreEqual(AModels, LModels.ModelCount);
    Assert.AreEqual(AHeads, LModels.HeadCount);
    Assert.AreEqual(0, LModels.FailureCount);
    Assert.AreEqual(ATriangles, LScene.TriangleCount);
  finally
    LEntities.Free;
    LMap.Free;
    LScene.Free;
    LBuilder.Free;
    LPicker.Free;
    LModels.Free;
    LLibrary.Free;
    LDefs.Free;
  end;
end;

procedure TTestD3ViewEntityModels.DovrebbeAggiungereCorpoETesta;
begin
  Populate('{ "classname" "ai_guy" "name" "guy_1" "origin" "100 0 0" }'#10, 1, 1, 2);
end;

procedure TTestD3ViewEntityModels.DovrebbeSaltareLeEntitaNascoste;
begin
  Populate('{ "classname" "ai_guy" "name" "guy_1" "hide" "1" }'#10, 0, 0, 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewEntityModels);

end.
