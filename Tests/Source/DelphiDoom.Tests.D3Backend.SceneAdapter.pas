{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scene adapter                 }
{                                                                              }
{  A scene of the frontend built by hand (two entities, shared triangles, a    }
{  decal, a light with interactions and a prelight shadow, a fog light, the    }
{  subviews) and the view of the backend that the adapter makes of it, with   }
{  fakes of the definitions, the materials and the shadows and the real        }
{  vertex cache of the frame.                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SceneAdapter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.D3Backend.DynamicStageImages.Intf,
  DelphiDoom.Tests.D3Backend.FakeRenderDefs,
  DelphiDoom.Tests.D3Backend.FakeMaterials,
  DelphiDoom.Tests.D3Backend.FakeShadowAdapter;

type
  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendSceneAdapter = class
  strict private
    FDefs: TTestD3BackendRenderDefs;
    FDefsReference: IInterface;
    FMaterials: TTestD3BackendMaterials;
    FMaterialsReference: IInterface;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FShadows: TTestD3BackendShadowAdapter;
    FShadowsReference: IInterface;
    FAdapter: TD3BackendSceneAdapter;
    FTriangles: ID3TriSurface;
    function RenderView: TD3RenderView;
    function Surface(const AEntity: Integer; const AMaterial: AnsiString): TD3DrawSurf;
    function Scene: TD3SceneResult;
    function SceneWithLight: TD3SceneResult;
    function SubviewScene(const AStageKind: TD3SubviewKind): TD3SceneResult;
    function ScratchImages: ID3BackendDynamicStageImages;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeDareUnoSpazioPerOgniEntitaConLaMatriceDelModello;
    [Test]
    procedure DovrebbeDareLoSpostamentoDelTempoDelleCinematiche;
    [Test]
    procedure DovrebbeDareLaVistaDellaScena;
    [Test]
    procedure DovrebbeMettereNellaCacheUnaVoltaSolaGliStessiTriangoli;
    [Test]
    procedure DovrebbeCopiarePosizioniECoordinateDiUnaSuperficieSenzaVerticiInteri;
    [Test]
    procedure DovrebbeLasciareSenzaCacheUnaSuperficieSenzaTriangoli;
    [Test]
    procedure DovrebbeDareAOgniVistaIVerticiDelleDecalcomanie;
    [Test]
    procedure DovrebbeDareLeSuperficiDiLuceSullaCacheDellaSuperficieAmbiente;
    [Test]
    procedure DovrebbeUsareIlMaterialeDiDefaultDiUnaLuceSenzaShader;
    [Test]
    procedure DovrebbeDareOrigineEProiezioneDellaLuce;
    [Test]
    procedure DovrebbeMettereNellaCacheIlVolumeDiUnaLuceDiNebbia;
    [Test]
    procedure DovrebbeDareLEccezioneDiUnaLuceConOmbreSenzaAdattatore;
    [Test]
    procedure DovrebbeAggiungereLoSpazioDelMondoPerUnOmbraDelPrelight;
    [Test]
    procedure DovrebbeDareLEccezioneDiUnEntitaFuoriDallaVista;
    [Test]
    procedure DovrebbeDareLeSottovistePrimaDellaVistaConLaCopiaDegliStadi;
    [Test]
    procedure DovrebbeRifiutareLaCopiaSenzaLeImmaginiDegliStadi;
    [Test]
    procedure DovrebbeCopiareGliStadiNelleImmaginiDellOriginale;
    [Test]
    procedure DovrebbeDimenticareLeManiglieDelFotogrammaPrima;
    [Test]
    procedure DovrebbeContareLeGuiNonDisegnate;
    [Test]
    procedure DovrebbeDareLeCoordinateDinamicheDiUnCielo;
    [Test]
    procedure DovrebbeAggiungereLoSpazioDelMondoPerUnaLuceDiNebbia;
    [Test]
    procedure DovrebbeDareAllaLuceSenzaFalloffQuelloDellaLuceDiDefault;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.TriSurface,
  DelphiDoom.D3Render.TexturedTriSurface,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.Tests.D3Backend.FakeMaterial,
  DelphiDoom.Tests.D3Backend.FakeNamingResolver;

const
  ENTITY_A = 3;
  ENTITY_B = 5;
  POINT_LIGHT = 7;
  FOG_LIGHT = 8;

procedure AreEqualMatrices(const AExpected, AActual: TD3Matrix4; const AMessage: string);
var
  LIndex: Integer;
begin
  for LIndex := 0 to 15 do
    Assert.AreEqual(AExpected[LIndex], AActual[LIndex], 0, Format('%s[%d]', [AMessage, LIndex]));
end;

{ TTestD3BackendSceneAdapter }

procedure TTestD3BackendSceneAdapter.Setup;
var
  LEntity: TD3RenderEntityParms;
  LLight: TD3RenderLightParms;
begin
  FDefs := TTestD3BackendRenderDefs.Create;
  FDefsReference := FDefs;
  LEntity := Default(TD3RenderEntityParms);
  LEntity.Axis := TIdMat3.Identity;
  LEntity.Origin := TIdVec3.Create(10, 20, 30);
  FDefs.SetEntity(ENTITY_A, LEntity);
  // turned by 90 degrees around z
  LEntity.Axis := TIdMat3.Create(0, 1, 0, -1, 0, 0, 0, 0, 1);
  LEntity.Origin := TIdVec3.Create(-4, 0, 2);
  FDefs.SetEntity(ENTITY_B, LEntity);
  LLight := Default(TD3RenderLightParms);
  LLight.PointLight := True;
  LLight.Axis := TIdMat3.Identity;
  LLight.Origin := TIdVec3.Create(64, 0, 0);
  LLight.LightCenter := TIdVec3.Create(0, 0, 8);
  LLight.LightRadius := TIdVec3.Create(100, 200, 300);
  FDefs.SetLight(POINT_LIGHT, LLight);
  LLight.Shader := 'lights/fog';
  FDefs.SetLight(FOG_LIGHT, LLight);

  FMaterials := TTestD3BackendMaterials.Create;
  FMaterialsReference := FMaterials;
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FShadows := TTestD3BackendShadowAdapter.Create;
  FShadowsReference := FShadows;
  FAdapter := TD3BackendSceneAdapter.Create(FMaterials, FDefs, FCache, FShadows);
  FTriangles := TD3TriSurface.Create([TIdVec3.Create(0, 0, 0), TIdVec3.Create(64, 0, 0), TIdVec3.Create(0, 64, 0),
    TIdVec3.Create(64, 64, 0)], [0, 1, 2, 2, 1, 3], [0, 1, 2, 2, 1, 3], nil, False);
end;

procedure TTestD3BackendSceneAdapter.TearDown;
begin
  FTriangles := nil;
  FAdapter.Free;
  FShadowsReference := nil;
  FCacheReference := nil;
  FMaterialsReference := nil;
  FDefsReference := nil;
end;

function TTestD3BackendSceneAdapter.RenderView: TD3RenderView;
begin
  Result := Default(TD3RenderView);
  Result.ViewOrigin := TIdVec3.Create(-100, 0, 0);
  Result.ViewAxis := TIdMat3.Identity;
  Result.FovX := 90;
  Result.FovY := 74;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.ZNear := D3_DEFAULT_ZNEAR;
end;

function TTestD3BackendSceneAdapter.Surface(const AEntity: Integer; const AMaterial: AnsiString): TD3DrawSurf;
begin
  Result := Default(TD3DrawSurf);
  Result.EntityHandle := AEntity;
  Result.MaterialName := AMaterial;
  Result.ScissorRect := TD3ScreenRect.Make(10, 20, 300, 400);
  Result.HasGeometry := True;
  Result.Ambient := FTriangles;
  Result.ShaderRegisters := [1, 0, 0.5, 0.25];
end;

function TTestD3BackendSceneAdapter.Scene: TD3SceneResult;
var
  LEntity: TD3ViewDef;
begin
  Result := Default(TD3SceneResult);
  Result.RenderView := RenderView;
  LEntity.ScissorRect := TD3ScreenRect.Make(0, 0, 639, 479);
  LEntity.Handle := ENTITY_A;
  Result.ViewEntities := [LEntity];
  LEntity.Handle := ENTITY_B;
  Result.ViewEntities := Result.ViewEntities + [LEntity];
  Result.DrawSurfs := [Surface(ENTITY_A, 'textures/a'), Surface(ENTITY_B, 'textures/b')];
end;

function TTestD3BackendSceneAdapter.SceneWithLight: TD3SceneResult;
var
  LLight: TD3SceneLight;
  LLit: TD3DrawSurf;
begin
  Result := Scene;
  LLight := Default(TD3SceneLight);
  LLight.Handle := POINT_LIGHT;
  LLight.ScissorRect := TD3ScreenRect.Make(5, 6, 7, 8);
  LLight.ViewInsideLight := True;
  LLight.ShaderRegisters := [1, 1, 1, 1];
  LLit := Surface(ENTITY_B, 'textures/b');
  LLit.LightTris.Indexes := [2, 1, 3];
  LLight.GlobalInteractions := [LLit];
  Result.ViewLights := [LLight];
end;

procedure TTestD3BackendSceneAdapter.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3BackendSceneAdapter.Create(nil, FDefs, FCache, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3BackendSceneAdapter.Create(FMaterials, nil, FCache, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3BackendSceneAdapter.Create(FMaterials, FDefs, nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareUnoSpazioPerOgniEntitaConLaMatriceDelModello;
var
  LView: TD3BackendView;
  LSetup: TD3ViewSetup;
  LModel: TD3Matrix4;
begin
  LView := FAdapter.View(Scene);
  Assert.AreEqual(2, Integer(Length(LView.Spaces)));
  Assert.AreEqual(0, LView.DrawSurfs[0].Space);
  Assert.AreEqual(1, LView.DrawSurfs[1].Space);
  LSetup := TD3ViewSetup.Create(RenderView);
  try
    LModel := TD3Transform.AxisToModelMatrix(TIdMat3.Create(0, 1, 0, -1, 0, 0, 0, 0, 1), TIdVec3.Create(-4, 0, 2));
    AreEqualMatrices(LModel, LView.Spaces[1].ModelMatrix, 'model');
    AreEqualMatrices(TD3MatrixProduct.Multiply(LModel, LSetup.ModelViewMatrix), LView.Spaces[1].ModelViewMatrix,
      'modelview');
  finally
    LSetup.Free;
  end;
  Assert.AreEqual(Single(30), LView.Spaces[0].ModelMatrix[14], 'origine in z');
  Assert.IsFalse(LView.Spaces[0].WeaponDepthHack);
  Assert.AreEqual(Single(0), LView.Spaces[0].ModelDepthHack);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLoSpostamentoDelTempoDelleCinematiche;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
begin
  LScene := Scene;
  LScene.RenderView.Time := 2000;
  LScene.RenderView.ShaderParms[D3_SHADERPARM_CINEMATIC_TIME] := 1.5;
  LView := FAdapter.View(LScene);
  Assert.AreEqual(Single(1.5), LView.CinematicTimeOffset, 'renderView.shaderParms[11]');
  Assert.AreEqual(Single(2), LView.FloatTime, 1E-6);
  // the other parameters of the view are not the offset
  LScene.RenderView.ShaderParms[D3_SHADERPARM_CINEMATIC_TIME] := 0;
  LScene.RenderView.ShaderParms[10] := 4;
  Assert.AreEqual(Single(0), FAdapter.View(LScene).CinematicTimeOffset);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLaVistaDellaScena;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
  LSetup: TD3ViewSetup;
begin
  LScene := Scene;
  LScene.RenderView.IsMirror := True;
  LScene.RenderView.HasClipPlane := True;
  LScene.RenderView.ClipPlane := TGeoPlane.Make(0, 0, 1, -16);
  LView := FAdapter.View(LScene);
  Assert.IsTrue(LView.HasViewEntities);
  Assert.IsTrue(LView.IsMirror);
  Assert.AreEqual(1, LView.NumClipPlanes);
  Assert.AreEqual(Single(-16), LView.ClipPlane.D);
  Assert.AreEqual(479, Integer(LView.Viewport.Y2));
  LSetup := TD3ViewSetup.Create(LScene.RenderView);
  try
    AreEqualMatrices(LSetup.ProjectionMatrix, LView.ProjectionMatrix, 'projection');
    Assert.AreEqual(Integer(LSetup.Scissor.X2), Integer(LView.Scissor.X2));
  finally
    LSetup.Free;
  end;
  // the passes of the plan: the depth fill, the light scale and the shader passes
  Assert.AreEqual(3, Integer(Length(LView.Passes)));
  Assert.AreEqual(Ord(TD3DrawPassKind.FillDepth), Ord(LView.Passes[0].Kind));
  Assert.AreEqual('textures/a', string(LView.DrawSurfs[0].Material.Name));
  Assert.AreEqual(Single(0.25), LView.DrawSurfs[0].ShaderRegisters[3]);
  Assert.AreEqual(300, Integer(LView.DrawSurfs[0].ScissorRect.X2));
end;

procedure TTestD3BackendSceneAdapter.DovrebbeMettereNellaCacheUnaVoltaSolaGliStessiTriangoli;
var
  LView: TD3BackendView;
begin
  LView := FAdapter.View(Scene);
  Assert.AreEqual(1, FCache.Count);
  Assert.AreEqual(LView.DrawSurfs[0].Geometry.AmbientCache, LView.DrawSurfs[1].Geometry.AmbientCache);
  Assert.AreEqual(4, LView.DrawSurfs[0].Geometry.NumVerts);
  Assert.AreEqual(6, Integer(Length(LView.DrawSurfs[0].Geometry.Indexes)));
  // a second view of the same frame finds the triangles in the cache
  FAdapter.View(Scene);
  Assert.AreEqual(1, FCache.Count);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeCopiarePosizioniECoordinateDiUnaSuperficieSenzaVerticiInteri;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
  LVertex: PD3DrawVert;
begin
  LScene := Scene;
  LScene.DrawSurfs[1].Ambient := TD3TexturedTriSurface.Create([TIdVec3.Create(1, 2, 3)],
    [TIdVec2.Create(0.5, 0.75)], [0, 0, 0], [0, 0, 0], nil, False);
  LView := FAdapter.View(LScene);
  LVertex := FCache.Position(LView.DrawSurfs[1].Geometry.AmbientCache);
  Assert.AreEqual(Single(3), LVertex.Xyz[2]);
  Assert.AreEqual(Single(0.75), LVertex.St[1]);
  Assert.AreEqual(Single(0), LVertex.Normal[2]);
  // the two surfaces have positions only
  Assert.AreEqual(2, FAdapter.PartialSurfaces);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeLasciareSenzaCacheUnaSuperficieSenzaTriangoli;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
begin
  LScene := Scene;
  LScene.DrawSurfs[1].HasGeometry := False;
  LScene.DrawSurfs[1].Ambient := nil;
  LView := FAdapter.View(LScene);
  Assert.AreEqual(D3_NO_VERTEX_CACHE, LView.DrawSurfs[1].Geometry.AmbientCache);
  Assert.AreEqual(0, Integer(Length(LView.DrawSurfs[1].Geometry.Indexes)));
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareAOgniVistaIVerticiDelleDecalcomanie;
var
  LScene: TD3SceneResult;
  LDecal: TD3DecalVertex;
  LFirst, LSecond: TD3BackendView;
  LVertex: PD3DrawVert;
begin
  LScene := Scene;
  LDecal := Default(TD3DecalVertex);
  LDecal.Xyz := TIdVec3.Create(4, 5, 6);
  LDecal.S := 0.125;
  LDecal.Color[0] := 200;
  LDecal.Color[3] := 50;
  LScene.DrawSurfs[1].Ambient := nil;
  LScene.DrawSurfs[1].IsDecal := True;
  LScene.DrawSurfs[1].DecalVerts := [LDecal, LDecal, LDecal];
  LScene.DrawSurfs[1].DecalIndexes := [0, 1, 2];
  LFirst := FAdapter.View(LScene);
  LSecond := FAdapter.View(LScene);
  Assert.AreNotEqual(LFirst.DrawSurfs[1].Geometry.AmbientCache, LSecond.DrawSurfs[1].Geometry.AmbientCache);
  LVertex := FCache.Position(LSecond.DrawSurfs[1].Geometry.AmbientCache);
  Assert.AreEqual(Single(5), LVertex.Xyz[1]);
  Assert.AreEqual(Single(0.125), LVertex.St[0]);
  Assert.AreEqual(200, Integer(LVertex.Color[0]));
  Assert.AreEqual(50, Integer(LVertex.Color[3]));
  Assert.AreEqual(3, LSecond.DrawSurfs[1].Geometry.NumVerts);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLeSuperficiDiLuceSullaCacheDellaSuperficieAmbiente;
var
  LView: TD3BackendView;
  LLight: TD3BackendLight;
begin
  LView := FAdapter.View(SceneWithLight);
  Assert.AreEqual(1, Integer(Length(LView.Lights)));
  LLight := LView.Lights[0];
  Assert.IsTrue(LLight.HasInteractions);
  Assert.AreEqual(1, Integer(Length(LLight.GlobalInteractions)));
  Assert.AreEqual(0, Integer(Length(LLight.LocalInteractions)));
  Assert.AreEqual(LView.DrawSurfs[1].Geometry.AmbientCache, LLight.GlobalInteractions[0].Geometry.AmbientCache);
  Assert.AreEqual(3, LLight.GlobalInteractions[0].Geometry.Indexes[2]);
  Assert.AreEqual(3, Integer(Length(LLight.GlobalInteractions[0].Geometry.Indexes)));
  Assert.AreEqual(1, LLight.GlobalInteractions[0].Space);
  Assert.AreEqual(1, FCache.Count);
  Assert.AreEqual(7, Integer(LLight.Parms.ScissorRect.X2));
  Assert.IsTrue(LLight.Parms.ViewInsideLight);
  Assert.AreEqual(Single(1), LLight.ShaderRegisters[2]);
  // the plan has the passes of the light
  Assert.AreEqual(Ord(TD3DrawPassKind.BeginLight), Ord(LView.Passes[1].Kind));
end;

procedure TTestD3BackendSceneAdapter.DovrebbeUsareIlMaterialeDiDefaultDiUnaLuceSenzaShader;
var
  LLight: TD3RenderLightParms;
begin
  Assert.AreEqual(D3_DEFAULT_POINT_LIGHT, string(FAdapter.View(SceneWithLight).Lights[0].Material.Name));
  FDefs.GetRenderLight(POINT_LIGHT, LLight);
  LLight.PointLight := False;
  LLight.Target := TIdVec3.Create(0, 0, -100);
  LLight.Right := TIdVec3.Create(50, 0, 0);
  LLight.Up := TIdVec3.Create(0, 50, 0);
  LLight.EndPoint := TIdVec3.Create(0, 0, -100);
  FDefs.SetLight(POINT_LIGHT, LLight);
  Assert.AreEqual(D3_DEFAULT_PROJECTED_LIGHT, string(FAdapter.View(SceneWithLight).Lights[0].Material.Name));
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareOrigineEProiezioneDellaLuce;
var
  LLight: TD3BackendLight;
begin
  LLight := FAdapter.View(SceneWithLight).Lights[0];
  // origin plus the light center turned by the axis
  Assert.AreEqual(Single(64), LLight.Parms.GlobalLightOrigin.X);
  Assert.AreEqual(Single(8), LLight.Parms.GlobalLightOrigin.Z);
  // a point light of radius 100 in x: s goes from 0 to 1 across the box, centred on the origin of the light
  Assert.AreEqual(Single(0.005), LLight.Parms.LightProject[0].A, 1E-9);
  Assert.AreEqual(Single(0.5 - 64 * 0.005), LLight.Parms.LightProject[0].D, 1E-6);
  Assert.IsFalse(LLight.Parms.FogLight);
  Assert.AreEqual(D3_NO_VERTEX_CACHE, LLight.Parms.FrustumTrisCache);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeMettereNellaCacheIlVolumeDiUnaLuceDiNebbia;
var
  LScene: TD3SceneResult;
  LLight: TD3BackendLight;
  LVertex: PD3DrawVert;
begin
  LScene := SceneWithLight;
  LScene.ViewLights[0].Handle := FOG_LIGHT;
  LScene.ViewLights[0].FogLight := True;
  LScene.ViewLights[0].FogPlane := TGeoPlane.Make(0, 0, -1, 300);
  LScene.ViewLights[0].FrustumVerts := [TIdVec3.Create(1, 1, 1), TIdVec3.Create(2, 2, 2), TIdVec3.Create(3, 3, 3)];
  LScene.ViewLights[0].FrustumIndexes := [0, 1, 2];
  LLight := FAdapter.View(LScene).Lights[0];
  Assert.AreEqual('lights/fog', string(LLight.Material.Name));
  Assert.IsTrue(LLight.Parms.FogLight);
  Assert.AreEqual(Single(300), LLight.Parms.FogPlane.D);
  Assert.AreEqual(3, LLight.Parms.FrustumTrisNumVerts);
  LVertex := FCache.Position(LLight.Parms.FrustumTrisCache);
  Inc(LVertex);
  Assert.AreEqual(Single(2), LVertex.Xyz[0]);
  Assert.AreEqual(2, LLight.Parms.FrustumTrisIndexes[2]);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLEccezioneDiUnaLuceConOmbreSenzaAdattatore;
var
  LAdapter: TD3BackendSceneAdapter;
  LScene: TD3SceneResult;
begin
  LScene := SceneWithLight;
  LScene.ViewLights[0].GlobalShadows := [Surface(ENTITY_A, '')];
  LAdapter := TD3BackendSceneAdapter.Create(FMaterials, FDefs, FCache, nil);
  try
    Assert.WillRaise(
      procedure
      var
        LView: TD3BackendView;
      begin
        LView := LAdapter.View(LScene);
      end, ED3BackendException);
    // without shadows no adapter is needed
    Assert.AreEqual(1, Integer(Length(LAdapter.View(SceneWithLight).Lights)));
  finally
    LAdapter.Free;
  end;
end;

procedure TTestD3BackendSceneAdapter.DovrebbeAggiungereLoSpazioDelMondoPerUnOmbraDelPrelight;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
  LSetup: TD3ViewSetup;
begin
  LScene := SceneWithLight;
  LScene.ViewLights[0].GlobalShadows := [Surface(D3_WORLD_SPACE, '')];
  LView := FAdapter.View(LScene);
  Assert.AreEqual(1, FShadows.Calls);
  Assert.AreEqual(1, FShadows.Shadows);
  Assert.AreEqual(2, FShadows.LastSpace);
  Assert.AreEqual(3, Integer(Length(LView.Spaces)));
  Assert.AreEqual(Single(1), LView.Spaces[2].ModelMatrix[10]);
  Assert.AreEqual(Single(0), LView.Spaces[2].ModelMatrix[12]);
  // R_SetViewMatrix leaves [15] at 0 (memset): kept
  Assert.AreEqual(Single(0), LView.Spaces[2].ModelMatrix[15]);
  LSetup := TD3ViewSetup.Create(RenderView);
  try
    AreEqualMatrices(LSetup.ModelViewMatrix, LView.Spaces[2].ModelViewMatrix, 'world');
  finally
    LSetup.Free;
  end;
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLEccezioneDiUnEntitaFuoriDallaVista;
var
  LScene: TD3SceneResult;
begin
  LScene := Scene;
  LScene.DrawSurfs[1].EntityHandle := 99;
  Assert.WillRaise(
    procedure
    var
      LView: TD3BackendView;
    begin
      LView := FAdapter.View(LScene);
    end, ED3BackendException);
end;

function TTestD3BackendSceneAdapter.SubviewScene(const AStageKind: TD3SubviewKind): TD3SceneResult;
var
  LMirror, LInner: TD3SceneResult;
  LRequest: TD3SubviewRequest;
begin
  LInner := Scene;
  LInner.RenderView.Viewport := TD3ScreenRect.Make(0, 0, 63, 31);
  LMirror := Scene;
  LMirror.RenderView.IsMirror := True;
  LRequest := Default(TD3SubviewRequest);
  LRequest.Kind := AStageKind;
  LRequest.MaterialName := 'textures/camera';
  LRequest.Stage.Kind := AStageKind;
  LRequest.Stage.StageIndex := 0;
  LRequest.SceneIndex := 0;
  LMirror.Subviews := [LRequest];
  LMirror.SubviewScenes := [LInner];

  Result := Scene;
  LRequest := Default(TD3SubviewRequest);
  LRequest.Kind := TD3SubviewKind.MirrorSurface;
  LRequest.SceneIndex := 0;
  Result.Subviews := [LRequest];
  // a subview without a view makes no command
  LRequest.Kind := TD3SubviewKind.MirrorRender;
  LRequest.SceneIndex := -1;
  Result.Subviews := Result.Subviews + [LRequest];
  Result.SubviewScenes := [LMirror];
end;

function TTestD3BackendSceneAdapter.ScratchImages: ID3BackendDynamicStageImages;
var
  LResolver: TTestD3BackendNamingResolver;
  LReference: TMaterialImageReference;
  LScratch: ID3BackendImage;
begin
  LResolver := TTestD3BackendNamingResolver.Create;
  try
    LReference := Default(TMaterialImageReference);
    LReference.Name := '_scratch';
    LScratch := LResolver.ResolveImage(LReference);
    LReference.Name := '_scratch2';
    Result := TD3DynamicStageImages.Create(LScratch, LResolver.ResolveImage(LReference));
  finally
    LResolver.Free;
  end;
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLeSottovistePrimaDellaVistaConLaCopiaDegliStadi;
var
  LAdapter: TD3BackendSceneAdapter;
  LCommands: TArray<TD3BackendCommand>;
begin
  LAdapter := TD3BackendSceneAdapter.Create(FMaterials, FDefs, FCache, FShadows, ScratchImages);
  try
    LCommands := LAdapter.Commands(SubviewScene(TD3SubviewKind.RemoteRender));
  finally
    LAdapter.Free;
  end;
  // the remote view of the mirror, its copy into the image, the mirror (no copy: a surface), the view
  Assert.AreEqual(4, Integer(Length(LCommands)));
  Assert.AreEqual(Ord(TD3BackendCommandKind.DrawView), Ord(LCommands[0].Kind));
  Assert.AreEqual(63, Integer(LCommands[0].View.Viewport.X2));
  Assert.AreEqual(Ord(TD3BackendCommandKind.CopyRender), Ord(LCommands[1].Kind));
  Assert.AreEqual(Ord(TD3BackendCommandKind.DrawView), Ord(LCommands[2].Kind));
  Assert.IsTrue(LCommands[2].View.IsMirror);
  Assert.AreEqual(Ord(TD3BackendCommandKind.DrawView), Ord(LCommands[3].Kind));
  Assert.IsFalse(LCommands[3].View.IsMirror);
  // CaptureRenderToImage: the crop of the subview at 0, 0, into _scratch (a remote stage without an image)
  Assert.AreEqual(0, LCommands[1].CopyX);
  Assert.AreEqual(0, LCommands[1].CopyY);
  Assert.AreEqual(64, LCommands[1].CopyWidth);
  Assert.AreEqual(32, LCommands[1].CopyHeight);
  Assert.AreEqual('_scratch', string(LCommands[1].CopyImage.Name));
end;

procedure TTestD3BackendSceneAdapter.DovrebbeRifiutareLaCopiaSenzaLeImmaginiDegliStadi;
begin
  Assert.WillRaise(
    procedure
    begin
      FAdapter.Commands(SubviewScene(TD3SubviewKind.MirrorRender));
    end, ED3BackendException);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeCopiareGliStadiNelleImmaginiDellOriginale;
var
  LAdapter: TD3BackendSceneAdapter;
  LImages: ID3BackendDynamicStageImages;
  LCommands: TArray<TD3BackendCommand>;
begin
  LImages := ScratchImages;
  LAdapter := TD3BackendSceneAdapter.Create(FMaterials, FDefs, FCache, FShadows, LImages);
  try
    // an xray stage takes _scratch2, and the stage keeps it for the surfaces of the view
    LCommands := LAdapter.Commands(SubviewScene(TD3SubviewKind.XRayRender));
    Assert.AreEqual('_scratch2', string(LCommands[1].CopyImage.Name));
    Assert.AreEqual('_scratch2', string(LImages.StageImage(FMaterials.FindMaterial('textures/camera'), 0).Name));
    // a mirror stage of the same material takes _scratch
    LCommands := LAdapter.Commands(SubviewScene(TD3SubviewKind.MirrorRender));
    Assert.AreEqual('_scratch', string(LCommands[1].CopyImage.Name));
    Assert.AreEqual('_scratch', string(LImages.StageImage(FMaterials.FindMaterial('textures/camera'), 0).Name));
  finally
    LAdapter.Free;
  end;
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDimenticareLeManiglieDelFotogrammaPrima;
var
  LFirst, LSecond: TD3BackendView;
begin
  LFirst := FAdapter.View(Scene);
  FCache.EndFrame;
  FAdapter.BeginFrame;
  LSecond := FAdapter.View(Scene);
  Assert.AreEqual(1, FCache.Count);
  Assert.AreEqual(1, LSecond.DrawSurfs[0].Geometry.AmbientCache);
  Assert.AreEqual(LFirst.DrawSurfs[0].Geometry.AmbientCache, LSecond.DrawSurfs[0].Geometry.AmbientCache);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeContareLeGuiNonDisegnate;
var
  LScene: TD3SceneResult;
begin
  LScene := Scene;
  SetLength(LScene.GuiSurfaces, 2);
  FAdapter.View(LScene);
  Assert.AreEqual(2, FAdapter.GuiSurfaces);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareLeCoordinateDinamicheDiUnCielo;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
  LCoordinates: PSingle;
begin
  // R_SkyboxTexGen of R_AddDrawSurf: the vertexes from the eye (-100, 0, 0) in the space of the entity at (10, 20, 30)
  LScene := Scene;
  LScene.DrawSurfs[0].MaterialName := 'sky/box';
  LView := FAdapter.View(LScene);
  Assert.AreEqual(D3_NO_VERTEX_CACHE, LView.DrawSurfs[1].DynamicTexCoords);
  Assert.AreNotEqual(D3_NO_VERTEX_CACHE, LView.DrawSurfs[0].DynamicTexCoords);
  LCoordinates := PSingle(FCache.Position(LView.DrawSurfs[0].DynamicTexCoords));
  // the second vertex (64, 0, 0): three floats after the first three
  Inc(LCoordinates, 3);
  Assert.AreEqual(Single(174), LCoordinates^);
  Inc(LCoordinates);
  Assert.AreEqual(Single(20), LCoordinates^);
  Inc(LCoordinates);
  Assert.AreEqual(Single(30), LCoordinates^);
  Assert.AreEqual(Single(-100), LView.ViewOrigin.X);
  Assert.IsFalse(LView.IsXraySubview);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeAggiungereLoSpazioDelMondoPerUnaLuceDiNebbia;
var
  LScene: TD3SceneResult;
  LView: TD3BackendView;
begin
  LView := FAdapter.View(SceneWithLight);
  Assert.IsFalse(LView.HasWorldSpace);
  LScene := SceneWithLight;
  LScene.ViewLights[0].Handle := FOG_LIGHT;
  LScene.ViewLights[0].FogLight := True;
  LScene.ViewLights[0].FrustumVerts := [TIdVec3.Create(1, 1, 1), TIdVec3.Create(2, 2, 2), TIdVec3.Create(3, 3, 3)];
  LScene.ViewLights[0].FrustumIndexes := [0, 1, 2];
  LView := FAdapter.View(LScene);
  // RB_FogPass draws the frustum in viewDef->worldSpace: a space after the two entities, with the view matrix
  Assert.IsTrue(LView.HasWorldSpace);
  Assert.AreEqual(2, LView.WorldSpace);
  Assert.AreEqual<Integer>(3, Length(LView.Spaces));
  Assert.IsFalse(LView.Spaces[LView.WorldSpace].HasEntityDef);
  Assert.IsTrue(LView.Spaces[0].HasEntityDef);
end;

procedure TTestD3BackendSceneAdapter.DovrebbeDareAllaLuceSenzaFalloffQuelloDellaLuceDiDefault;
var
  LResolver: ID3BackendImageResolver;
  LDefaultFalloff, LOwnFalloff: ID3BackendImage;
  LReference: TMaterialImageReference;
  LLight: TD3RenderLightParms;
begin
  LResolver := TTestD3BackendNamingResolver.Create;
  LReference := Default(TMaterialImageReference);
  LReference.Name := 'makeintensity(lights/squarelight1a)';
  LDefaultFalloff := LResolver.ResolveImage(LReference);
  LReference.Name := 'lights/own';
  LOwnFalloff := LResolver.ResolveImage(LReference);
  (FMaterials.FindMaterial(D3_DEFAULT_POINT_LIGHT) as TTestD3BackendMaterial).SetLightMembers(False, False,
    LDefaultFalloff);
  // R_DeriveLightData: a shader without lightFalloffImage takes the one of the default shader of its kind
  FDefs.GetRenderLight(POINT_LIGHT, LLight);
  LLight.Shader := 'lights/nofalloff';
  FDefs.SetLight(POINT_LIGHT, LLight);
  Assert.AreSame(LDefaultFalloff, FAdapter.View(SceneWithLight).Lights[0].FalloffImage);
  (FMaterials.FindMaterial('lights/nofalloff') as TTestD3BackendMaterial).SetLightMembers(False, False, LOwnFalloff);
  Assert.AreSame(LOwnFalloff, FAdapter.View(SceneWithLight).Lights[0].FalloffImage);
end;

end.
