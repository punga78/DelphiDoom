{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the shadows of the scene adapter  }
{                                                                              }
{  TD3BackendShadowAdapter with the real shadow cache and the scene adapter   }
{  with fakes of the definitions and of the materials: the shadows of a light  }
{  in its lists, the cache of the turbo shadows shared in a frame, the shadows }
{  without vertexes skipped, and a light with shadows from the scene adapter   }
{  drawn by the light loop with the scissor and the origin of the light.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SceneShadows;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.ShadowAdapter,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.Tests.D3Backend.FakeRenderDefs,
  DelphiDoom.Tests.D3Backend.FakeMaterials;

type
  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendSceneShadows = class
  strict private
    FDefs: TTestD3BackendRenderDefs;
    FDefsReference: IInterface;
    FMaterials: TTestD3BackendMaterials;
    FMaterialsReference: IInterface;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FShadowCache: TD3ShadowCache;
    FShadowCacheReference: IInterface;
    FShadows: TD3BackendShadowAdapter;
    FShadowsReference: IInterface;
    FAdapter: TD3BackendSceneAdapter;
    FTriangles: ID3TriSurface;
    function TurboShadow(const AEntity: Integer): TD3DrawSurf;
    function PrivateShadow(const AEntity: Integer): TD3DrawSurf;
    function Scene(const AShadows: TArray<TD3DrawSurf>): TD3SceneResult;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnaCacheNil;
    [Test]
    procedure DovrebbeMettereLeOmbreNelleListeDellaLuce;
    [Test]
    procedure DovrebbeCondividereNelFotogrammaLaCacheDelleOmbreTurbo;
    [Test]
    procedure DovrebbeSaltareLeOmbreSenzaVertici;
    [Test]
    procedure DovrebbeDareLoSpazioDelMondoAUnOmbraDelPrelight;
    [Test]
    procedure DovrebbeDareAlCicloDelleLuciScissorEOrigineDiUnaLuceConOmbre;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  dglOpenGL,
  DelphiDoom.Logging.Intf,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Mat3,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeInteractionDrawer;

const
  ENTITY_A = 3;
  ENTITY_B = 5;
  POINT_LIGHT = 7;

{ TTestD3BackendSceneShadows }

procedure TTestD3BackendSceneShadows.Setup;
var
  LEntity: TD3RenderEntityParms;
  LLight: TD3RenderLightParms;
begin
  FDefs := TTestD3BackendRenderDefs.Create;
  FDefsReference := FDefs;
  LEntity := Default(TD3RenderEntityParms);
  LEntity.Axis := TGeoMat3.Identity;
  LEntity.Origin := TIdVec3.Create(10, 20, 30);
  FDefs.SetEntity(ENTITY_A, LEntity);
  LEntity.Origin := TIdVec3.Create(-4, 0, 2);
  FDefs.SetEntity(ENTITY_B, LEntity);
  LLight := Default(TD3RenderLightParms);
  LLight.PointLight := True;
  LLight.Axis := TGeoMat3.Identity;
  LLight.Origin := TIdVec3.Create(64, 0, 0);
  LLight.LightCenter := TIdVec3.Create(0, 0, 8);
  LLight.LightRadius := TIdVec3.Create(100, 200, 300);
  FDefs.SetLight(POINT_LIGHT, LLight);

  FMaterials := TTestD3BackendMaterials.Create;
  FMaterialsReference := FMaterials;
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FShadowCache := TD3ShadowCache.Create;
  FShadowCacheReference := FShadowCache;
  FShadows := TD3BackendShadowAdapter.Create(FShadowCache);
  FShadowsReference := FShadows;
  FAdapter := TD3BackendSceneAdapter.Create(FMaterials, FDefs, FCache, FShadows);
  FTriangles := TD3TriSurface.Create([TIdVec3.Create(0, 0, 0), TIdVec3.Create(64, 0, 0), TIdVec3.Create(0, 64, 0)],
    [0, 1, 2], [0, 1, 2], nil, False);
end;

procedure TTestD3BackendSceneShadows.TearDown;
begin
  FTriangles := nil;
  FAdapter.Free;
  FShadowsReference := nil;
  FShadowCacheReference := nil;
  FCacheReference := nil;
  FMaterialsReference := nil;
  FDefsReference := nil;
end;

function TTestD3BackendSceneShadows.TurboShadow(const AEntity: Integer): TD3DrawSurf;
begin
  // a turbo shadow of the vertex program: the indexes of the doubled vertexes of its ambient surface
  Result := Default(TD3DrawSurf);
  Result.EntityHandle := AEntity;
  Result.ScissorRect := TD3ScreenRect.Make(1, 2, 3, 4);
  Result.HasGeometry := True;
  Result.Ambient := FTriangles;
  Result.ShadowVolume.NumVerts := 6;
  Result.ShadowVolume.Indexes := [0, 2, 4, 1, 5, 3];
  Result.ShadowVolume.NumShadowIndexesNoCaps := 3;
  Result.ShadowVolume.NumShadowIndexesNoFrontCaps := 3;
  Result.ShadowVolume.ShadowCapPlaneBits := D3_SHADOW_CAP_INFINITE;
  Assert.IsTrue(Result.ShadowVolume.UsesAmbientVertexes, 'the volume of the test uses the ambient vertexes');
end;

function TTestD3BackendSceneShadows.PrivateShadow(const AEntity: Integer): TD3DrawSurf;
var
  LVertex: TD3ShadowVertex;
begin
  // a static shadow with vertexes of its own
  Result := Default(TD3DrawSurf);
  Result.EntityHandle := AEntity;
  Result.ScissorRect := TD3ScreenRect.Make(5, 6, 70, 80);
  Result.ScissorRect.ZMin := 0.25;
  Result.ScissorRect.ZMax := 0.75;
  Result.ViewInsideShadow := True;
  Result.HasGeometry := True;
  LVertex.X := 1;
  LVertex.Y := 2;
  LVertex.Z := 3;
  LVertex.W := 1;
  Result.ShadowVolume.NumVerts := 3;
  Result.ShadowVolume.Verts := [LVertex, LVertex, LVertex];
  Result.ShadowVolume.Indexes := [0, 1, 2];
  Result.ShadowVolume.NumShadowIndexesNoCaps := 0;
  Result.ShadowVolume.NumShadowIndexesNoFrontCaps := 3;
  Result.ShadowVolume.ShadowCapPlaneBits := 6;
  Assert.IsFalse(Result.ShadowVolume.UsesAmbientVertexes, 'the volume of the test has its own vertexes');
end;

function TTestD3BackendSceneShadows.Scene(const AShadows: TArray<TD3DrawSurf>): TD3SceneResult;
var
  LEntity: TD3ViewDef;
  LLight: TD3SceneLight;
  LLit: TD3DrawSurf;
begin
  Result := Default(TD3SceneResult);
  Result.RenderView.ViewOrigin := TIdVec3.Create(-100, 0, 0);
  Result.RenderView.ViewAxis := TGeoMat3.Identity;
  Result.RenderView.FovX := 90;
  Result.RenderView.FovY := 74;
  Result.RenderView.Viewport := TD3ScreenRect.Make(100, 50, 739, 529);
  Result.RenderView.ZNear := D3_DEFAULT_ZNEAR;
  LEntity.ScissorRect := TD3ScreenRect.Make(0, 0, 639, 479);
  LEntity.Handle := ENTITY_A;
  Result.ViewEntities := [LEntity];
  LEntity.Handle := ENTITY_B;
  Result.ViewEntities := Result.ViewEntities + [LEntity];
  LLight := Default(TD3SceneLight);
  LLight.Handle := POINT_LIGHT;
  LLight.ScissorRect := TD3ScreenRect.Make(5, 6, 107, 208);
  LLight.ViewInsideLight := False;
  LLight.ViewSeesShadowPlaneBits := 2;
  LLight.ShaderRegisters := [1, 1, 1, 1];
  LLit := Default(TD3DrawSurf);
  LLit.EntityHandle := ENTITY_B;
  LLit.MaterialName := 'textures/b';
  LLit.HasGeometry := True;
  LLit.Ambient := FTriangles;
  LLit.LightTris.Indexes := [0, 1, 2];
  LLight.GlobalInteractions := [LLit];
  LLight.GlobalShadows := AShadows;
  Result.ViewLights := [LLight];
end;

procedure TTestD3BackendSceneShadows.DovrebbeRifiutareUnaCacheNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3BackendShadowAdapter.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendSceneShadows.DovrebbeMettereLeOmbreNelleListeDellaLuce;
var
  LScene: TD3SceneResult;
  LLight: TD3BackendLight;
  LShadow: TD3BackendShadowSurface;
  LVertex: PD3ShadowCacheVertex;
begin
  LScene := Scene([TurboShadow(ENTITY_A)]);
  LScene.ViewLights[0].LocalShadows := [PrivateShadow(ENTITY_B)];
  LLight := FAdapter.View(LScene).Lights[0];
  Assert.AreEqual(1, Integer(Length(LLight.Shadows.GlobalShadows)));
  Assert.AreEqual(1, Integer(Length(LLight.Shadows.LocalShadows)));
  Assert.IsTrue(LLight.Shadows.HasShadows);

  LShadow := LLight.Shadows.GlobalShadows[0];
  Assert.AreEqual(0, LShadow.Space);
  Assert.AreEqual(3, Integer(LShadow.ScissorRect.X2));
  Assert.IsFalse(LShadow.ViewInsideShadow);
  Assert.AreEqual(6, Integer(Length(LShadow.Geometry.Indexes)));
  Assert.AreEqual(D3_SHADOW_CAP_INFINITE, LShadow.Geometry.ShadowCapPlaneBits);
  // R_CreateVertexProgramShadowCache: the vertexes of the ambient surface doubled, W 1 then W 0
  LVertex := FShadowCache.Position(LShadow.Geometry.ShadowCache);
  Inc(LVertex, 2);
  Assert.AreEqual(Single(64), LVertex.X);
  Assert.AreEqual(Single(1), LVertex.W);
  Inc(LVertex);
  Assert.AreEqual(Single(64), LVertex.X);
  Assert.AreEqual(Single(0), LVertex.W);

  LShadow := LLight.Shadows.LocalShadows[0];
  Assert.AreEqual(1, LShadow.Space);
  Assert.IsTrue(LShadow.ViewInsideShadow);
  Assert.AreEqual(Single(0.75), LShadow.ScissorRect.ZMax);
  Assert.AreEqual(0, LShadow.Geometry.NumShadowIndexesNoCaps);
  Assert.AreEqual(3, LShadow.Geometry.NumShadowIndexesNoFrontCaps);
  Assert.AreEqual(6, LShadow.Geometry.ShadowCapPlaneBits);
  // R_CreatePrivateShadowCache: the vertexes of the volume as they are
  LVertex := FShadowCache.Position(LShadow.Geometry.ShadowCache);
  Assert.AreEqual(Single(2), LVertex.Y);
  Assert.AreEqual(Single(1), LVertex.W);
  Assert.AreEqual(2, FShadowCache.Count);
  Assert.AreEqual(0, FShadows.Skipped);
end;

procedure TTestD3BackendSceneShadows.DovrebbeCondividereNelFotogrammaLaCacheDelleOmbreTurbo;
var
  LFirst, LSecond, LNext: TD3BackendView;
begin
  // the same surface in two views of a frame: one shadow cache (sint->ambientTris->shadowCache)
  LFirst := FAdapter.View(Scene([TurboShadow(ENTITY_A), TurboShadow(ENTITY_B)]));
  LSecond := FAdapter.View(Scene([TurboShadow(ENTITY_A)]));
  Assert.AreEqual(1, FShadowCache.Count);
  Assert.AreEqual(LFirst.Lights[0].Shadows.GlobalShadows[0].Geometry.ShadowCache,
    LFirst.Lights[0].Shadows.GlobalShadows[1].Geometry.ShadowCache);
  Assert.AreEqual(LFirst.Lights[0].Shadows.GlobalShadows[0].Geometry.ShadowCache,
    LSecond.Lights[0].Shadows.GlobalShadows[0].Geometry.ShadowCache);
  // a new frame makes it again
  FShadowCache.EndFrame;
  FCache.EndFrame;
  FAdapter.BeginFrame;
  LNext := FAdapter.View(Scene([TurboShadow(ENTITY_A)]));
  Assert.AreEqual(1, FShadowCache.Count);
  Assert.AreEqual(1, LNext.Lights[0].Shadows.GlobalShadows[0].Geometry.ShadowCache);
end;

procedure TTestD3BackendSceneShadows.DovrebbeSaltareLeOmbreSenzaVertici;
var
  LWithout, LEmpty, LNoAmbient: TD3DrawSurf;
  LLight: TD3BackendLight;
begin
  LWithout := TurboShadow(ENTITY_A);
  LWithout.HasGeometry := False;
  LEmpty := PrivateShadow(ENTITY_A);
  LEmpty.ShadowVolume.Verts := nil;
  LNoAmbient := TurboShadow(ENTITY_A);
  LNoAmbient.Ambient := nil;
  LLight := FAdapter.View(Scene([LWithout, LEmpty, LNoAmbient])).Lights[0];
  // the original skips an interaction whose shadow cache it cannot make: no shadow, no stencil clear
  Assert.AreEqual(0, Integer(Length(LLight.Shadows.GlobalShadows)));
  Assert.IsFalse(LLight.Shadows.HasShadows);
  Assert.AreEqual(3, FShadows.Skipped);
end;

procedure TTestD3BackendSceneShadows.DovrebbeDareLoSpazioDelMondoAUnOmbraDelPrelight;
var
  LView: TD3BackendView;
begin
  LView := FAdapter.View(Scene([PrivateShadow(D3_WORLD_SPACE)]));
  Assert.AreEqual(3, Integer(Length(LView.Spaces)));
  Assert.AreEqual(2, LView.Lights[0].Shadows.GlobalShadows[0].Space);
  Assert.AreEqual(2, LView.WorldSpace);
end;

procedure TTestD3BackendSceneShadows.DovrebbeDareAlCicloDelleLuciScissorEOrigineDiUnaLuceConOmbre;
var
  LRecorder, LExpected: TTestD3BackendRecorder;
  LRecorderReference, LExpectedReference: IInterface;
  LExpectedDevice: ID3GlDevice;
  LFactory: TD3BackendFactory;
  LPass: TD3LightInteractionPass;
  LView: TD3BackendView;
  LPasses: TArray<TD3DrawPass>;
  LBeginLight: TD3DrawPass;
  LOrigin: array[0..3] of Single;
  LLog: ILog;
begin
  // regression (2026-12-20): the scene adapter wrote the scissor and the origin of the light in Parms while the light
  // loop read them from Shadows: a light with shadows cleared the stencil to an empty scissor and gave the shadow
  // program the origin 0
  LView := FAdapter.View(Scene([PrivateShadow(ENTITY_A)]));
  LRecorder := TTestD3BackendRecorder.Create;
  LRecorderReference := LRecorder;
  LLog := TTestD3BackendLineLog.Create(LRecorder.Lines);
  LFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(LRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, LLog, TD3GlConfig.Make(640, 480, 4, 16));
  try
    LPass := LFactory.CreateLightInteractionPass(LFactory.CreateImages(LFactory.CreateImage('_white',
      TD3TextureType.Texture2D, 5), LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6)), FShadowCache,
      TD3LightPassSettings.Create, TTestD3BackendInteractionDrawer.Create(LRecorder.Lines, LFactory.ViewState,
        function(const ALightIndex: Integer; const AList: TD3DrawPassList): Integer
        begin
          Result := 0;
        end));
    LFactory.ViewState.View := LView;
    LFactory.ViewState.CurrentScissor := LView.Scissor;
    LBeginLight := Default(TD3DrawPass);
    LBeginLight.Kind := TD3DrawPassKind.BeginLight;
    LBeginLight.LightIndex := 0;
    LBeginLight.SubviewIndex := -1;
    LPasses := [LBeginLight];
    LPass.Draw(LView, LPasses);

    // the stencil cleared to the scissor of the light, in the viewport
    Assert.IsTrue(LRecorder.Lines.IndexOf('glScissor(105,56,103,203)') >= 0, LRecorder.Lines.Text);
    Assert.IsTrue(LRecorder.Lines.IndexOf('glClear(1024)') >= 0, 'stencil pulito');
    // outside the light, the view sees the rear cap (viewSeesShadowPlaneBits 2 and cap bits 6): without the front caps
    Assert.IsTrue(LRecorder.Lines.Text.Contains('glDrawElements($0004,3,$1405,'), 'senza i tappi davanti');
    // the origin of the light (64 0 8) in the space of entity A (origin 10 20 30), W 0
    LExpected := TTestD3BackendRecorder.Create;
    LExpectedReference := LExpected;
    LExpectedDevice := TD3RecordingGlDevice.Create(LExpected);
    LOrigin[0] := 54;
    LOrigin[1] := -20;
    LOrigin[2] := -22;
    LOrigin[3] := 0;
    LExpectedDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, D3_PP_LIGHT_ORIGIN, @LOrigin[0]);
    Assert.IsTrue(LRecorder.Lines.IndexOf(LExpected.Lines[LExpected.Lines.Count - 1]) >= 0,
      'origine della luce: ' + LExpected.Lines[LExpected.Lines.Count - 1] + sLineBreak + LRecorder.Lines.Text);
  finally
    LView := Default(TD3BackendView);
    LFactory.Free;
  end;
end;

end.
