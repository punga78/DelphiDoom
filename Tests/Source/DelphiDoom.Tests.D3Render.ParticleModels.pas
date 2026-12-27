{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the particle models of the Doom 3 render world         }
{                                                                              }
{  The models of the .prt names (TD3ParticleModelResolver), the model of a     }
{  particle system and its snapshot, the world that finds them and the         }
{  frontend that makes them for the view. Expected values worked out by hand   }
{  from Model_prt.cpp. Written for the repository.                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ParticleModels;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Decl.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ModelResolver.Intf, DelphiDoom.D3Render.ModelResolution.Intf;

type
  /// <summary>
  ///   A fountain of ten particles that live one second, spread over the cycle (bunching 1): at the time t (ms, below
  ///   one second) the particles 0 .. t div 100 are alive
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderParticleModels = class
  strict private
    FManager: IDeclManager;
    FResolver: ID3RenderModelResolver;
    function Snapshot(const ATime: Integer): ID3RenderModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareNilPerUnNomeCheNonEUnaParticella;
    [Test]
    procedure DovrebbeDareLoStessoModelloPerLoStessoNomeInOgniMaiuscola;
    [Test]
    procedure DovrebbeEssereUnModelloContinuoVuotoFuoriDaUnaVista;
    [Test]
    [TestCase('al tempo 0 una particella', '0,1')]
    [TestCase('a 500 ms sei particelle', '500,6')]
    [TestCase('a 999 ms dieci particelle', '999,10')]
    procedure DovrebbeFareLeParticelleViveAlTempoDellaVista(const ATime, AParticles: Integer);
    [Test]
    procedure DovrebbeDareGliIndiciDiOgniQuadrato;
    [Test]
    procedure DovrebbeDareIVerticiDelDisegnoConIColori;
    [Test]
    procedure DovrebbeNonFareNullaConSkipParticles;
    [Test]
    procedure DovrebbeTrovareIlModelloNelMondoConLaStrategia;
    [Test]
    procedure DovrebbeRifiutareUnaStrategiaNil;
    [Test]
    procedure DovrebbeDisegnareLeParticelleDellEntitaNellaVista;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Static.Types, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Particle.Types, DelphiDoom.Decl.Particle.Intf,
  DelphiDoom.Decl.Particle.Generator, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.ViewDynamicModel.Intf,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.SurfaceVertexes.Intf, DelphiDoom.D3Render.ParticleModel.Intf,
  DelphiDoom.D3Render.ParticleSurface.Intf, DelphiDoom.D3Render.ParticleModels,
  DelphiDoom.D3Render.ParticleFactory, DelphiDoom.Tests.D3Render.Sample, DelphiDoom.Tests.D3Render.FakeMaterials;

const
  SFountainText: AnsiString =
    'particle test_fountain' + #10 +
    '{' + #10 +
    '  {' + #10 +
    '    count 10' + #10 +
    '    material textures/particles/test_fountain' + #10 +
    '    time 1' + #10 +
    '    bunching 1' + #10 +
    '    distribution rect 1 1 1' + #10 +
    '    size 2' + #10 +
    // the stage defaults are fadeIn 0.1 and fadeOut 0.25 (idParticleStage::Default): no fade here
    '    fadeIn 0' + #10 +
    '    fadeOut 0' + #10 +
    '    color 1 0.5 0.25 1' + #10 +
    '  }' + #10 +
    '}' + #10;
  SFountain: AnsiString = 'test_fountain.prt';
  SFountainMaterial: AnsiString = 'textures/particles/test_fountain';

function ViewAt(const ATime: Integer): TD3RenderView;
begin
  Result := TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0);
  Result.Time := ATime;
end;

function EntityParms(const AModel: ID3RenderModel): TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.Model := AModel;
  Result.Axis := TIdMat3.Identity;
  // in front of the eye, over the floor of area 0
  Result.Origin := TIdVec3.Create(160, 64, 32);
end;

{ TTestD3RenderParticleModels }

procedure TTestD3RenderParticleModels.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('particles/test.prt', SFountainText);
  FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
  FManager.GetRegistry.RegisterDeclFolder('particles', '.prt', DECL_PARTICLE);
  FResolver := TD3ParticleFactory.CreateModelResolver(FManager, nil);
end;

procedure TTestD3RenderParticleModels.TearDown;
begin
  FResolver := nil;
  FManager := nil;
end;

function TTestD3RenderParticleModels.Snapshot(const ATime: Integer): ID3RenderModel;
var
  LModel: ID3RenderModel;
  LView: ID3ViewDynamicRenderModel;
begin
  LModel := FResolver.FindModel(SFountain);
  Assert.IsTrue(Supports(LModel, ID3ViewDynamicRenderModel, LView));
  Result := LView.InstantiateForView(EntityParms(LModel), ViewAt(ATime));
end;

procedure TTestD3RenderParticleModels.DovrebbeDareNilPerUnNomeCheNonEUnaParticella;
begin
  Assert.IsNull(FResolver.FindModel('models/box.lwo'));
  Assert.IsNull(FResolver.FindModel('test_fountain'));
  Assert.IsNull(FResolver.FindModel('particles.prt/box'));
  Assert.IsNull(FResolver.FindModel(''));
end;

procedure TTestD3RenderParticleModels.DovrebbeDareLoStessoModelloPerLoStessoNomeInOgniMaiuscola;
var
  LFirst, LSecond: ID3RenderModel;
begin
  LFirst := FResolver.FindModel(SFountain);
  LSecond := FResolver.FindModel('Test_Fountain.PRT');
  Assert.IsNotNull(LFirst);
  Assert.IsTrue(LFirst = LSecond, 'stessa istanza');
  Assert.AreEqual(1, (FResolver as TD3ParticleModelResolver).NumModels);
  Assert.AreEqual(string(SFountain), string(LFirst.Name));
end;

procedure TTestD3RenderParticleModels.DovrebbeEssereUnModelloContinuoVuotoFuoriDaUnaVista;
var
  LModel: ID3RenderModel;
  LDynamic: ID3DynamicRenderModel;
  LParticle: ID3ParticleRenderModel;
  LDecl: IDeclParticle;
begin
  LModel := FResolver.FindModel(SFountain);
  Assert.IsTrue(Supports(LModel, ID3DynamicRenderModel, LDynamic));
  Assert.IsTrue(Supports(LModel, ID3ParticleRenderModel, LParticle));
  Assert.IsTrue(Supports(FManager.FindType(DECL_PARTICLE, 'test_fountain', False), IDeclParticle, LDecl));
  Assert.IsTrue(LDynamic.DynamicKind = TD3DynamicModelKind.ContinuousModel);
  Assert.IsNull(LDynamic.InstantiateDynamicModel(EntityParms(LModel)), 'senza vista');
  Assert.IsTrue(LModel.Bounds.Compare(LDecl.GetBounds), 'i limiti della dichiarazione');
  Assert.AreEqual(Single(0), LParticle.DepthHack);
  Assert.IsFalse(LModel.IsStaticWorldModel);
end;

procedure TTestD3RenderParticleModels.DovrebbeFareLeParticelleViveAlTempoDellaVista(const ATime, AParticles: Integer);
var
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LParticles: ID3ParticleSurface;
  LSnapshot: ID3RenderModel;
begin
  LSnapshot := Snapshot(ATime);
  Assert.IsTrue(Supports(LSnapshot, ID3RenderModelSurfaces, LSurfaces));
  Assert.IsTrue(Supports(LSnapshot, ID3RenderModelGeometry, LGeometry));
  Assert.AreEqual(1, LSurfaces.NumSurfaces);
  Assert.AreEqual(string(SFountainMaterial), string(LSurfaces.Surface(0).MaterialName));
  Assert.AreEqual(6 * AParticles, LSurfaces.Surface(0).NumIndexes);
  Assert.IsTrue(Supports(LGeometry.SurfaceGeometry(0), ID3ParticleSurface, LParticles));
  Assert.AreEqual(AParticles, LParticles.NumParticles);
  Assert.AreEqual(0, LParticles.StageNum);
  Assert.AreEqual(4 * AParticles, LGeometry.SurfaceGeometry(0).NumVerts);
end;

procedure TTestD3RenderParticleModels.DovrebbeDareGliIndiciDiOgniQuadrato;
const
  EXPECTED: array[0..11] of Integer = (0, 2, 3, 0, 3, 1, 4, 6, 7, 4, 7, 5);
var
  LTris: ID3TriSurface;
  LIndex: Integer;
  LDecl: IDeclParticle;
begin
  Assert.IsTrue(Supports(Snapshot(150), ID3RenderModelGeometry));
  LTris := (Snapshot(150) as ID3RenderModelGeometry).SurfaceGeometry(0);
  Assert.AreEqual(12, LTris.NumIndexes);
  for LIndex := 0 to High(EXPECTED) do
    Assert.AreEqual(EXPECTED[LIndex], LTris.Indexes[LIndex], Format('indice %d', [LIndex]));
  Assert.AreEqual(0, Integer(Length(LTris.SilEdges)), 'nessun bordo di silhouette');
  Assert.IsFalse(LTris.PerfectHull);
  Assert.AreEqual(4, Integer(Length(LTris.FacePlanes)), 'un piano per triangolo');
  // the bounds of the stage, not those of the vertexes (Model_prt.cpp: "just always draw the particles")
  Assert.IsTrue(Supports(FManager.FindType(DECL_PARTICLE, 'test_fountain', False), IDeclParticle, LDecl));
  Assert.IsTrue(LTris.Bounds.Compare(LDecl.GetStage(0).Bounds));
end;

procedure TTestD3RenderParticleModels.DovrebbeDareIVerticiDelDisegnoConIColori;
var
  LTris: ID3TriSurface;
  LParticles: ID3ParticleSurface;
  LDraw: TArray<TStaticDrawVert>;
  LVerts: TArray<TParticleVertex>;
  LIndex: Integer;
begin
  LTris := (Snapshot(300) as ID3RenderModelGeometry).SurfaceGeometry(0);
  Assert.IsTrue(Supports(LTris, ID3ParticleSurface, LParticles));
  LDraw := (LTris as ID3SurfaceVertexes).DrawVerts;
  LVerts := LParticles.ParticleVerts;
  Assert.AreEqual(Integer(Length(LVerts)), Integer(Length(LDraw)));
  for LIndex := 0 to High(LVerts) do
  begin
    // color 1 0.5 0.25 1, no fade: 255 128 64 255 (FtoiFast rounds 127.5 and 63.75 to the nearest)
    Assert.AreEqual(255, Integer(LDraw[LIndex].Color.R));
    Assert.AreEqual(128, Integer(LDraw[LIndex].Color.G));
    Assert.AreEqual(64, Integer(LDraw[LIndex].Color.B));
    Assert.AreEqual(255, Integer(LDraw[LIndex].Color.A));
    Assert.AreEqual(LVerts[LIndex].St[0], LDraw[LIndex].St.X);
    Assert.AreEqual(LVerts[LIndex].St[1], LDraw[LIndex].St.Y);
    Assert.AreEqual(LVerts[LIndex].Xyz.X, LDraw[LIndex].Xyz.X);
    Assert.IsTrue(LTris.Verts[LIndex].Compare(TIdVec3.Create(LVerts[LIndex].Xyz.X, LVerts[LIndex].Xyz.Y,
      LVerts[LIndex].Xyz.Z)));
  end;
end;

procedure TTestD3RenderParticleModels.DovrebbeNonFareNullaConSkipParticles;
var
  LResolver: TD3ParticleModelResolver;
  LResolverRef: ID3RenderModelResolver;
  LModel: ID3RenderModel;
begin
  LResolver := TD3ParticleModelResolver.Create(FManager, TParticleGenerator.Create(nil));
  LResolverRef := LResolver;
  LResolver.SkipParticles := True;
  LModel := LResolver.FindModel(SFountain);
  Assert.IsNull((LModel as ID3ViewDynamicRenderModel).InstantiateForView(EntityParms(LModel), ViewAt(500)));
end;

procedure TTestD3RenderParticleModels.DovrebbeTrovareIlModelloNelMondoConLaStrategia;
var
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LResolution: ID3RenderModelResolution;
  LFiles: IIdLibFileSystem;
begin
  LFiles := TD3RenderSample.Files;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3FakeMaterials.Create);
  Assert.IsTrue(LWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));
  Assert.IsTrue(Supports(LWorld, ID3RenderModelResolution, LResolution));
  Assert.IsNull(LScenes.FindProcModel(SFountain), 'senza strategia');
  LResolution.AddModelResolver(FResolver);
  Assert.AreEqual(1, LResolution.NumModelResolvers);
  Assert.IsTrue(LScenes.FindProcModel(SFountain) = FResolver.FindModel(SFountain));
  // the models of the .proc come first
  Assert.IsNotNull(LScenes.FindProcModel('_area0'));
  Assert.IsNull(LScenes.FindProcModel('models/box.lwo'));
end;

procedure TTestD3RenderParticleModels.DovrebbeRifiutareUnaStrategiaNil;
var
  LWorld: ID3RenderWorld;
  LFiles: IIdLibFileSystem;
begin
  LFiles := TD3RenderSample.Files;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3FakeMaterials.Create);
  Assert.WillRaise(
    procedure
    begin
      (LWorld as ID3RenderModelResolution).AddModelResolver(nil);
    end, EArgumentNilException);
end;

procedure TTestD3RenderParticleModels.DovrebbeDisegnareLeParticelleDellEntitaNellaVista;
var
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LFiles: IIdLibFileSystem;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LParticles: ID3ParticleSurface;
  LHandle, LFound: Integer;

  function Particles(const AScene: TD3SceneResult): Integer;
  var
    LDraw: TD3DrawSurf;
  begin
    Result := -1;
    for LDraw in AScene.DrawSurfs do
      if (LDraw.EntityHandle = LHandle) and Supports(LDraw.Ambient, ID3ParticleSurface, LParticles) then
        Exit(LParticles.NumParticles);
  end;

begin
  LFiles := TD3RenderSample.Files;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3FakeMaterials.Create);
  Assert.IsTrue(LWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));
  (LWorld as ID3RenderModelResolution).AddModelResolver(FResolver);
  LHandle := LWorld.Defs.AddEntityDef(EntityParms(LScenes.FindProcModel(SFountain)));
  // a new snapshot at every frame, for the time of its view
  LScene := LScenes.RenderScene(ViewAt(500));
  Assert.AreEqual(6, Particles(LScene), 'a 500 ms');
  LScene := LScenes.RenderScene(ViewAt(0));
  Assert.AreEqual(1, Particles(LScene), 'a 0 ms');
  LFound := 0;
  for LSurface in LScene.DrawSurfs do
    if LSurface.EntityHandle = LHandle then
    begin
      Inc(LFound);
      Assert.AreEqual(string(SFountainMaterial), string(LSurface.MaterialName));
      Assert.AreEqual(6, LSurface.Ambient.NumIndexes);
    end;
  Assert.AreEqual(1, LFound, 'una superficie');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderParticleModels);

end.
