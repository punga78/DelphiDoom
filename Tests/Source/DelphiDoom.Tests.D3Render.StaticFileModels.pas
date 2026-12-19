{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 render world - the static models found by   }
{  file name                                                                   }
{                                                                              }
{  The resolver of the .ase, .lwo and .ma names over the model manager of      }
{  Framework\Formati\Models, with the files in memory (the cubes of            }
{  Tests\Data\Models\static). The expected values come from the static model   }
{  the manager reads, which has its own parity with the C++.                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.StaticFileModels;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Models.Source.Intf,
  DelphiDoom.Models.Manager.Intf, DelphiDoom.D3Render.ModelResolver.Intf, DelphiDoom.Tests.D3Render.FakeModelFiles;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderStaticFileModels = class
  strict private
    FFiles: TD3FakeModelFiles;
    FFilesRef: IModelFileSource;
    FManager: IRenderModelManager;
    FResolver: ID3RenderModelResolver;
  public
    /// <summary>The manager with the standard loaders and the two cubes, and the resolver with a cleanup</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the resolver and the manager</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The same name, in any case, gives the same model, read once</summary>
    [Test]
    procedure DovrebbeDareLoStessoModelloPerLoStessoNome;
    /// <summary>Particles, MD5 meshes and names without an extension are not of the resolver</summary>
    [Test]
    [TestCase('particella', 'models/rig.prt')]
    [TestCase('md5', 'models/rig.md5mesh')]
    [TestCase('senza estensione', 'models/rig')]
    [TestCase('punto in cartella', 'models.lwo/rig')]
    procedure NonDovrebbeRisolvereAltriNomi(const AName: string);
    /// <summary>The surfaces of the render model are those of the static model of the manager</summary>
    [Test]
    [TestCase('lwo', 'models/cube.lwo')]
    [TestCase('ase', 'models/cube.ase')]
    procedure DovrebbeDareLeSuperficiDelModelloStatico(const AName: string);
    /// <summary>A file that is not there gives the default cube, counted</summary>
    [Test]
    procedure DovrebbeDareIlCuboDiDefaultPerUnFileMancante;
    /// <summary>Without a cleanup the surfaces have no triangles</summary>
    [Test]
    procedure NonDovrebbeDareTriangoliSenzaPulizia;
    /// <summary>A nil manager is refused</summary>
    [Test]
    procedure DovrebbeRifiutareUnGestoreNil;
  end;

implementation

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.Triangles,
  DelphiDoom.Models.Manager.Factory, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.StaticFileModel.Intf, DelphiDoom.D3Render.StaticFileModels,
  DelphiDoom.D3Render.StaticFileFactory, DelphiDoom.Tests.Shared.Files;

const
  SArea = 'Models\static';
  SCubeLwo = 'models/cube.lwo';
  SCubeAse = 'models/cube.ase';

{ TTestD3RenderStaticFileModels }

procedure TTestD3RenderStaticFileModels.Setup;
begin
  FFiles := TD3FakeModelFiles.Create;
  FFilesRef := FFiles;
  FFiles.AddFromDisk(SCubeLwo, TTestFiles.DataFile(SArea, 'cube.lwo'));
  FFiles.AddFromDisk(SCubeAse, TTestFiles.DataFile(SArea, 'cube.ase'));
  FManager := TRenderModelManagerFactory.CreateManager(FFilesRef,
    TRenderModelManagerFactory.CreateStandardLoaders(FFilesRef, TStaticLoadOptions.Default, nil, nil, nil), nil);
  FManager.Init;
  FResolver := TD3StaticFileFactory.CreateModelResolver(FManager, nil);
end;

procedure TTestD3RenderStaticFileModels.TearDown;
begin
  FResolver := nil;
  if Assigned(FManager) then
    FManager.Shutdown;
  FManager := nil;
  FFiles := nil;
  FFilesRef := nil;
end;

procedure TTestD3RenderStaticFileModels.DovrebbeDareLoStessoModelloPerLoStessoNome;
var
  LFirst, LSecond: ID3RenderModel;
  LReads: Integer;
begin
  LFirst := FResolver.FindModel(SCubeLwo);
  Assert.IsNotNull(LFirst);
  LReads := FFiles.Reads;
  LSecond := FResolver.FindModel('MODELS/Cube.LWO');
  Assert.IsTrue(LFirst = LSecond, 'the same model');
  Assert.AreEqual(LReads, FFiles.Reads, 'read once');
  Assert.AreEqual(1, (FResolver as TD3StaticFileModelResolver).NumModels);
end;

procedure TTestD3RenderStaticFileModels.NonDovrebbeRisolvereAltriNomi(const AName: string);
begin
  Assert.IsNull(FResolver.FindModel(AnsiString(AName)));
  Assert.AreEqual(0, FFiles.Reads, 'no file read');
end;

procedure TTestD3RenderStaticFileModels.DovrebbeDareLeSuperficiDelModelloStatico(const AName: string);
var
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LStatic: ID3StaticFileModel;
  LSource: IRenderModel;
  LSurface: TStaticSurface;
  LIndex, LVertexes, LIndexes: Integer;
begin
  LModel := FResolver.FindModel(AnsiString(AName));
  Assert.IsNotNull(LModel);
  // the same model of the manager (already read by the resolver)
  LSource := FManager.FindModel(AnsiString(AName));
  Assert.IsFalse(LSource.IsDefaultModel, 'read');
  Assert.IsTrue(Supports(LModel, ID3RenderModelSurfaces, LSurfaces));
  Assert.IsTrue(Supports(LModel, ID3RenderModelGeometry, LGeometry));
  Assert.IsTrue(Supports(LModel, ID3StaticFileModel, LStatic));
  Assert.AreEqual(AName, string(LModel.Name));
  Assert.IsFalse(LModel.IsStaticWorldModel);
  Assert.IsFalse(LModel.NeedsPortalSky);
  Assert.IsFalse(LStatic.IsDefaultModel);
  Assert.IsTrue(LModel.Bounds.Compare(LSource.Static.Bounds), 'bounds');
  Assert.AreEqual(LSource.Static.NumSurfaces, LSurfaces.NumSurfaces);
  LVertexes := 0;
  LIndexes := 0;
  for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LSurface := LSource.Static.Surfaces[LIndex];
    Assert.AreEqual(string(LSurface.MaterialName), string(LSurfaces.Surface(LIndex).MaterialName));
    Assert.AreEqual(LSurface.Triangles.NumIndexes, LSurfaces.Surface(LIndex).NumIndexes);
    Assert.IsTrue(LSurfaces.Surface(LIndex).HasSilEdges);
    Assert.IsTrue(LSurfaces.Surface(LIndex).Bounds.Compare(LSurface.Triangles.CalcBounds), 'bounds of the surface');
    // the cleanup of the finished triangles keeps them
    Assert.IsNotNull(LGeometry.SurfaceGeometry(LIndex));
    Assert.AreEqual(LSurface.Triangles.NumIndexes, LGeometry.SurfaceGeometry(LIndex).NumIndexes);
    Inc(LVertexes, LSurface.Triangles.NumVerts);
    Inc(LIndexes, LSurface.Triangles.NumIndexes);
  end;
  Assert.AreEqual(LVertexes, LStatic.NumVertexes);
  Assert.AreEqual(LIndexes, LStatic.NumIndexes);
  Assert.IsTrue(LIndexes > 0);
end;

procedure TTestD3RenderStaticFileModels.DovrebbeDareIlCuboDiDefaultPerUnFileMancante;
var
  LModel: ID3RenderModel;
  LStatic: ID3StaticFileModel;
begin
  LModel := FResolver.FindModel('models/missing.lwo');
  Assert.IsNotNull(LModel, 'the default model, as the original');
  Assert.IsTrue(Supports(LModel, ID3StaticFileModel, LStatic));
  Assert.IsTrue(LStatic.IsDefaultModel);
  Assert.IsTrue(LStatic.NumIndexes > 0, 'the cube has triangles');
  Assert.AreEqual(1, (FResolver as TD3StaticFileModelResolver).NumDefaultModels);
end;

procedure TTestD3RenderStaticFileModels.NonDovrebbeDareTriangoliSenzaPulizia;
var
  LResolver: ID3RenderModelResolver;
  LGeometry: ID3RenderModelGeometry;
begin
  LResolver := TD3StaticFileModelResolver.Create(FManager, nil);
  Assert.IsTrue(Supports(LResolver.FindModel(SCubeAse), ID3RenderModelGeometry, LGeometry));
  Assert.IsNull(LGeometry.SurfaceGeometry(0));
end;

procedure TTestD3RenderStaticFileModels.DovrebbeRifiutareUnGestoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3StaticFileModelResolver.Create(nil, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderStaticFileModels);

end.
