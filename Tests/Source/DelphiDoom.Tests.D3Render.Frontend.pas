{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the frontend of the D3Render library                   }
{                                                                              }
{  The four rooms of TD3RenderSample with fake materials: ambient surfaces     }
{  and their sort, lights and their interactions, shadows as a decision,       }
{  portals, invalidation, a posed MD5. The expected values are derived by      }
{  hand from the source (tr_light.cpp, Interaction.cpp, tr_main.cpp) or        }
{  computed independently in the test.                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.Frontend;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.Tests.D3Render.FakeMaterials;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderFrontend = class
  strict private
    FMaterialsObject: TD3FakeMaterials;
    FMaterials: IInterface;
    FWorld: ID3RenderWorld;
    FScenes: ID3RenderScenes;
    function Eye: TIdVec3;
    function Render: TD3SceneResult;
    function AddBox(const AMaterial: AnsiString; const AOrigin: TIdVec3; const AHalf: Single): Integer;
    function AddLight(const AShader: AnsiString; const ARadius: Single): Integer;
    function FindLight(const AScene: TD3SceneResult; const AHandle: Integer; out ALight: TD3SceneLight): Boolean;
    class function HasHandle(const ASurfaces: TArray<TD3DrawSurf>; const AHandle: Integer): Boolean; static;
    procedure CloseFirstPortal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAggiungereIlPavimentoDiOgniAreaVista;
    [Test]
    procedure DovrebbeTogliereLeSuperficiDietroUnPortaleChiuso;
    [Test]
    procedure DovrebbeOrdinareLeSuperficiPerSortEPoiPerOrdineDiAggiunta;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoDueVolte;
    [Test]
    procedure DovrebbeIlluminareEOmbreggiareConUnaLucePuntiforme;
    [Test]
    procedure DovrebbeTogliereLaLuceCheNonAggiungeLuce;
    [Test]
    procedure DovrebbeTogliereLaLuceSoppressaNellaVista;
    [Test]
    procedure DovrebbeNonFareOmbreConNoShadows;
    [Test]
    procedure DovrebbeMettereLeSuperficiTraslucideNellaLoroLista;
    [Test]
    procedure DovrebbeMettereNoSelfShadowNelleListeLocali;
    [Test]
    procedure DovrebbeUsareIlPrelightAlPostoDelleOmbreDelMondo;
    [Test]
    procedure DovrebbeTenereLEntitaDietroLaPortaSoloPerLOmbra;
    [Test]
    procedure DovrebbeLiberareLeInterazioniQuandoCambiaUnaDefinizione;
    [Test]
    procedure DovrebbeDisegnareUnMd5PosatoDaiGiunti;
    [Test]
    procedure DovrebbeNonDisegnareUnMd5SenzaGiunti;
    [Test]
    procedure DovrebbeDareITriangoliDellaPosaAUnMd5;
    [Test]
    procedure DovrebbeAggiungereIlLatoPosterioreDelleSuperficiADueFacce;
    [Test]
    procedure DovrebbeAccumulareLOffsetDelSortInSingolaPrecisione;
    [Test]
    procedure DovrebbeTenereLOrdineDegliUgualiNellOrdinamento;
    [Test]
    procedure DovrebbeDareGliStessiSortDelProgrammaC;
    [Test]
    [TestCase('nebbia', 'True')]
    [TestCase('fusione', 'False')]
    procedure DovrebbeDareLeSuperficiAllaLuceDiNebbiaODiFusioneSenzaOmbre(const AFog: Boolean);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Models.Md5.Intf, DelphiDoom.Models.Md5.Factory, DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.ModelFactory, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.RenderState,
  DelphiDoom.D3Render.DrawSurfSorter, DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.ProcAreaModel,
  DelphiDoom.D3Render.DrawPass.Types, DelphiDoom.D3Render.DrawViewPlan, DelphiDoom.Tests.D3Render.Sample,
  DelphiDoom.Tests.IdLib.Fakes;

const
  SFloor = 'textures/base/floor';
  SGlass = 'textures/glass';
  SDecal = 'textures/noself';
  SDark = 'lights/dark';
  SMesh =
    'MD5Version 10'#10'commandline ""'#10'numJoints 2'#10'numMeshes 1'#10 +
    'joints {'#10'"origin" -1 ( 0 0 0 ) ( 0 0 0 )'#10'"head" 0 ( 0 0 64 ) ( 0 0 0 )'#10'}'#10 +
    'mesh {'#10'shader "textures/t/skin"'#10'numverts 3'#10 +
    'vert 0 ( 0 0 ) 0 1'#10'vert 1 ( 1 0 ) 1 1'#10'vert 2 ( 0 1 ) 2 1'#10 +
    'numtris 1'#10'tri 0 0 1 2'#10'numweights 3'#10 +
    'weight 0 0 1.0 ( 0 0 0 )'#10'weight 1 0 1.0 ( 8 0 0 )'#10'weight 2 0 1.0 ( 0 8 0 )'#10'}'#10;
  // the first four handles are the models of the four areas
  NUM_AREA_MODELS = 4;
  SORT_GOLDEN = '..\..\..\..\Tests\Data\D3Render\sort_offset.golden.txt';

function Surface(const AMaterial: AnsiString; const AHalf: Single): TD3ModelSurface;
begin
  Result.MaterialName := AMaterial;
  Result.Bounds := TGeoBounds.Make(TIdVec3.Create(-AHalf, -AHalf, -AHalf), TIdVec3.Create(AHalf, AHalf, AHalf));
  Result.NumIndexes := 36;
  Result.HasSilEdges := True;
end;

function Identity(const ATranslation: TIdVec3): TD3JointMat;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result[0] := 1;
  Result[5] := 1;
  Result[10] := 1;
  Result[3] := ATranslation.X;
  Result[7] := ATranslation.Y;
  Result[11] := ATranslation.Z;
end;

{ TTestD3RenderFrontend }

procedure TTestD3RenderFrontend.Setup;
var
  LFiles: IIdLibFileSystem;
begin
  FMaterialsObject := TD3FakeMaterials.Create;
  FMaterials := FMaterialsObject as ID3RenderMaterials;
  LFiles := TD3RenderSample.Files;
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil, FMaterialsObject as ID3RenderMaterials);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(FWorld, ID3RenderScenes, FScenes));
end;

procedure TTestD3RenderFrontend.TearDown;
begin
  FScenes := nil;
  FWorld := nil;
  FMaterials := nil;
  FMaterialsObject := nil;
end;

function TTestD3RenderFrontend.Eye: TIdVec3;
begin
  // low over the floor of area 0, looking along +x: the floor is seen from x = 96 on
  Result := TIdVec3.Create(64, 64, 32);
end;

function TTestD3RenderFrontend.Render: TD3SceneResult;
begin
  Result := FScenes.RenderScene(TD3RenderSample.View(Eye, 0));
end;

function TTestD3RenderFrontend.AddBox(const AMaterial: AnsiString; const AOrigin: TIdVec3;
  const AHalf: Single): Integer;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TD3RenderModelFactory.CreateSurfaceModel('box', [Surface(AMaterial, AHalf)]);
  LParms.Axis := TGeoMat3.Identity;
  LParms.Origin := AOrigin;
  Result := FWorld.Defs.AddEntityDef(LParms);
end;

function TTestD3RenderFrontend.AddLight(const AShader: AnsiString; const ARadius: Single): Integer;
var
  LParms: TD3RenderLightParms;
begin
  LParms := Default(TD3RenderLightParms);
  LParms.Origin := TIdVec3.Create(64, 64, 64);
  LParms.Axis := TGeoMat3.Identity;
  LParms.PointLight := True;
  LParms.LightRadius := TIdVec3.Create(ARadius, ARadius, ARadius);
  LParms.Shader := AShader;
  Result := FWorld.Defs.AddLightDef(LParms);
end;

function TTestD3RenderFrontend.FindLight(const AScene: TD3SceneResult; const AHandle: Integer;
  out ALight: TD3SceneLight): Boolean;
var
  LLight: TD3SceneLight;
begin
  for LLight in AScene.ViewLights do
    if LLight.Handle = AHandle then
    begin
      ALight := LLight;
      Exit(True);
    end;
  ALight := Default(TD3SceneLight);
  Result := False;
end;

class function TTestD3RenderFrontend.HasHandle(const ASurfaces: TArray<TD3DrawSurf>; const AHandle: Integer): Boolean;
var
  LSurface: TD3DrawSurf;
begin
  for LSurface in ASurfaces do
    if LSurface.EntityHandle = AHandle then
      Exit(True);
  Result := False;
end;

procedure TTestD3RenderFrontend.CloseFirstPortal;
var
  LHandle: Integer;
begin
  // the portal between area 0 and area 1, at x = 128
  LHandle := FWorld.Portals.FindPortal(TGeoBounds.Make(TIdVec3.Create(127, 1, 1), TIdVec3.Create(129, 127, 127)));
  Assert.IsTrue(LHandle > 0);
  FWorld.Portals.SetPortalState(LHandle, D3_PS_BLOCK_ALL);
end;

procedure TTestD3RenderFrontend.DovrebbeAggiungereIlPavimentoDiOgniAreaVista;
var
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LArea: Integer;
begin
  LScene := Render;
  Assert.AreEqual(0, LScene.View.AreaNum);
  // one floor for each area reached, each seen (the floor of area 0 from x = 96)
  Assert.AreEqual(Integer(Length(LScene.View.Areas)), Integer(Length(LScene.DrawSurfs)));
  Assert.AreEqual(Integer(Length(LScene.View.Areas)), LScene.NumVisibleEntities);
  Assert.AreEqual(0, LScene.NumShadowEntities);
  for LArea in LScene.View.Areas do
    Assert.IsTrue(HasHandle(LScene.DrawSurfs, LArea), Format('floor of area %d', [LArea]));
  for LSurface in LScene.DrawSurfs do
  begin
    Assert.AreEqual(0, LSurface.SurfaceIndex);
    Assert.AreEqual(string(SFloor), string(LSurface.MaterialName));
  end;
end;

procedure TTestD3RenderFrontend.DovrebbeTogliereLeSuperficiDietroUnPortaleChiuso;
var
  LOpen, LClosed: TD3SceneResult;
begin
  LOpen := Render;
  Assert.IsTrue(Length(LOpen.DrawSurfs) > 1);
  CloseFirstPortal;
  LClosed := Render;
  // only the floor of area 0 is left
  Assert.AreEqual(1, Integer(Length(LClosed.DrawSurfs)));
  Assert.AreEqual(0, LClosed.DrawSurfs[0].EntityHandle);
end;

procedure TTestD3RenderFrontend.DovrebbeOrdinareLeSuperficiPerSortEPoiPerOrdineDiAggiunta;
var
  LScene: TD3SceneResult;
  LIndex, LGlass: Integer;
begin
  FMaterialsObject.SetMaterial(TD3FakeMaterials.Info(SGlass, 10, TD3MaterialCoverage.Translucent));
  // a glass box in front of the eye, in area 0
  LGlass := AddBox(SGlass, TIdVec3.Create(110, 64, 32), 8);
  LScene := Render;
  Assert.IsTrue(HasHandle(LScene.DrawSurfs, LGlass));
  // the translucent surface (sort 10) is drawn last
  Assert.AreEqual(LGlass, LScene.DrawSurfs[High(LScene.DrawSurfs)].EntityHandle);
  // every surface has its own offset: the sorts grow strictly
  for LIndex := 1 to High(LScene.DrawSurfs) do
    Assert.IsTrue(LScene.DrawSurfs[LIndex - 1].Sort < LScene.DrawSurfs[LIndex].Sort);
  // the opaque ones (sort 0) are below 1e-4
  for LIndex := 0 to High(LScene.DrawSurfs) - 1 do
    Assert.IsTrue(LScene.DrawSurfs[LIndex].Sort < 0.0001);
end;

procedure TTestD3RenderFrontend.DovrebbeDareLoStessoRisultatoDueVolte;
var
  LFirst, LSecond: TD3SceneResult;
  LIndex: Integer;
begin
  AddBox(SFloor, TIdVec3.Create(110, 64, 32), 8);
  AddLight('', 100);
  LFirst := Render;
  LSecond := Render;
  Assert.AreEqual(Integer(Length(LFirst.DrawSurfs)), Integer(Length(LSecond.DrawSurfs)));
  for LIndex := 0 to High(LFirst.DrawSurfs) do
  begin
    Assert.AreEqual(LFirst.DrawSurfs[LIndex].EntityHandle, LSecond.DrawSurfs[LIndex].EntityHandle);
    Assert.AreEqual(LFirst.DrawSurfs[LIndex].Sort, LSecond.DrawSurfs[LIndex].Sort);
  end;
  Assert.AreEqual(Integer(Length(LFirst.ViewLights)), Integer(Length(LSecond.ViewLights)));
  Assert.AreEqual(Integer(Length(LFirst.ViewLights[0].GlobalInteractions)),
    Integer(Length(LSecond.ViewLights[0].GlobalInteractions)));
  Assert.AreEqual(Integer(Length(LFirst.ViewLights[0].GlobalShadows)),
    Integer(Length(LSecond.ViewLights[0].GlobalShadows)));
end;

procedure TTestD3RenderFrontend.DovrebbeIlluminareEOmbreggiareConUnaLucePuntiforme;
var
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle: Integer;
begin
  LHandle := AddLight('', 100);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  // the default material of a point light was asked for
  Assert.IsTrue(FMaterialsObject.Asked.Contains(D3_DEFAULT_POINT_LIGHT));
  // the eye (64 64 32) is inside the box of the light
  Assert.IsTrue(LLight.ViewInsideLight);
  // the floor of area 0 is lit, and casts a shadow (a static world model without prelight)
  Assert.IsTrue(HasHandle(LLight.GlobalInteractions, 0));
  Assert.IsTrue(HasHandle(LLight.GlobalShadows, 0));
  Assert.AreEqual(0, Integer(Length(LLight.LocalInteractions)));
  Assert.AreEqual(0, Integer(Length(LLight.TranslucentInteractions)));
  Assert.IsTrue(FScenes.NumInteractions > 0);
  Assert.IsFalse(LLight.ScissorRect.IsEmpty);
end;

procedure TTestD3RenderFrontend.DovrebbeTogliereLaLuceCheNonAggiungeLuce;
var
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle: Integer;
begin
  FMaterialsObject.SetMaterial(TD3FakeMaterials.Info(SDark, 0, TD3MaterialCoverage.Opaque), False);
  LHandle := AddLight(SDark, 100);
  LScene := Render;
  // the finder saw it, the frontend dropped it before making interactions
  Assert.AreEqual(1, Integer(Length(LScene.View.Lights)));
  Assert.IsFalse(FindLight(LScene, LHandle, LLight));
  Assert.AreEqual(0, FScenes.NumInteractions);
end;

procedure TTestD3RenderFrontend.DovrebbeDareLeSuperficiAllaLuceDiNebbiaODiFusioneSenzaOmbre(const AFog: Boolean);
var
  LInfo: TD3MaterialInfo;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle, LIndex, LFound: Integer;
  LPasses: TArray<TD3DrawPass>;
begin
  // a fog or blend light: kept even if no stage adds light, lights the floor like any light (CreateInteraction does
  // not tell them apart), casts no shadow, and is drawn by RB_STD_FogAllLights after the shader passes
  LInfo := TD3FakeMaterials.Info('lights/fogorblend', 0, TD3MaterialCoverage.Opaque);
  LInfo.IsFogLight := AFog;
  LInfo.IsBlendLight := not AFog;
  LInfo.LightCastsShadows := False;
  FMaterialsObject.SetMaterial(LInfo, False);
  LHandle := AddLight(LInfo.Name, 100);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  Assert.AreEqual(AFog, LLight.FogLight);
  Assert.AreEqual(not AFog, LLight.BlendLight);
  Assert.IsTrue(HasHandle(LLight.GlobalInteractions, 0));
  Assert.AreEqual(0, Integer(Length(LLight.GlobalShadows) + Length(LLight.LocalShadows)));
  LPasses := TD3DrawViewPlan.Plan(LScene);
  LFound := -1;
  for LIndex := 0 to High(LPasses) do
  begin
    // no interaction pass for it
    Assert.IsFalse(LPasses[LIndex].Kind = TD3DrawPassKind.BeginLight);
    if LPasses[LIndex].Kind in [TD3DrawPassKind.FogLight, TD3DrawPassKind.BlendLight] then
      LFound := LIndex;
  end;
  Assert.IsTrue(LFound > 0);
  if AFog then
    Assert.IsTrue(LPasses[LFound].Kind = TD3DrawPassKind.FogLight)
  else
    Assert.IsTrue(LPasses[LFound].Kind = TD3DrawPassKind.BlendLight);
  Assert.AreEqual(Integer(Length(LLight.GlobalInteractions) + Length(LLight.LocalInteractions)),
    LPasses[LFound].NumSurfaces);
  // after the shader passes
  Assert.IsTrue(LPasses[LFound - 1].Kind = TD3DrawPassKind.ShaderPasses);
end;

procedure TTestD3RenderFrontend.DovrebbeTogliereLaLuceSoppressaNellaVista;
var
  LParms: TD3RenderLightParms;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle: Integer;
  LView: TD3RenderView;
begin
  LHandle := AddLight('', 100);
  Assert.IsTrue(FWorld.Defs.GetRenderLight(LHandle, LParms));
  LParms.SuppressLightInViewId := 7;
  FWorld.Defs.UpdateLightDef(LHandle, LParms);
  LView := TD3RenderSample.View(Eye, 0);
  LView.ViewId := 7;
  LScene := FScenes.RenderScene(LView);
  Assert.IsFalse(FindLight(LScene, LHandle, LLight));
  // another view sees it
  LView.ViewId := 8;
  LScene := FScenes.RenderScene(LView);
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
end;

procedure TTestD3RenderFrontend.DovrebbeNonFareOmbreConNoShadows;
var
  LParms: TD3RenderLightParms;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle: Integer;
begin
  LHandle := AddLight('', 100);
  Assert.IsTrue(FWorld.Defs.GetRenderLight(LHandle, LParms));
  LParms.NoShadows := True;
  FWorld.Defs.UpdateLightDef(LHandle, LParms);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  Assert.IsTrue(HasHandle(LLight.GlobalInteractions, 0));
  Assert.AreEqual(0, Integer(Length(LLight.GlobalShadows)));
  Assert.AreEqual(0, Integer(Length(LLight.LocalShadows)));
end;

procedure TTestD3RenderFrontend.DovrebbeMettereLeSuperficiTraslucideNellaLoroLista;
var
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle, LGlass: Integer;
begin
  FMaterialsObject.SetMaterial(TD3FakeMaterials.Info(SGlass, 10, TD3MaterialCoverage.Translucent));
  LGlass := AddBox(SGlass, TIdVec3.Create(110, 64, 32), 8);
  LHandle := AddLight('', 100);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  Assert.IsTrue(HasHandle(LLight.TranslucentInteractions, LGlass));
  Assert.IsFalse(HasHandle(LLight.GlobalInteractions, LGlass));
  // a translucent surface still casts its shadow (the material says it does)
  Assert.IsTrue(HasHandle(LLight.GlobalShadows, LGlass));
end;

procedure TTestD3RenderFrontend.DovrebbeMettereNoSelfShadowNelleListeLocali;
var
  LInfo: TD3MaterialInfo;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle, LBox: Integer;
begin
  LInfo := TD3FakeMaterials.Info(SDecal, 0, TD3MaterialCoverage.Opaque);
  LInfo.NoSelfShadow := True;
  FMaterialsObject.SetMaterial(LInfo);
  LBox := AddBox(SDecal, TIdVec3.Create(110, 64, 32), 8);
  LHandle := AddLight('', 100);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  Assert.IsTrue(HasHandle(LLight.LocalInteractions, LBox));
  Assert.IsTrue(HasHandle(LLight.LocalShadows, LBox));
  Assert.IsFalse(HasHandle(LLight.GlobalInteractions, LBox));
  Assert.IsFalse(HasHandle(LLight.GlobalShadows, LBox));
end;

procedure TTestD3RenderFrontend.DovrebbeUsareIlPrelightAlPostoDelleOmbreDelMondo;
var
  LParms: TD3RenderLightParms;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LHandle, LBox, LArea: Integer;
  LShadow: TD3ModelSurface;
begin
  LBox := AddBox(SFloor, TIdVec3.Create(110, 64, 32), 8);
  LParms := Default(TD3RenderLightParms);
  LParms.Origin := TIdVec3.Create(64, 64, 64);
  LParms.Axis := TGeoMat3.Identity;
  LParms.PointLight := True;
  LParms.LightRadius := TIdVec3.Create(100, 100, 100);
  // a prelight shadow model in front of the eye (any model with bounds will do)
  LShadow := Surface(SFloor, 0);
  LShadow.Bounds := TGeoBounds.Make(TIdVec3.Create(90, 40, 0), TIdVec3.Create(130, 90, 60));
  LParms.PrelightModel := TD3RenderModelFactory.CreateSurfaceModel('_prelight_test', [LShadow]);
  LHandle := FWorld.Defs.AddLightDef(LParms);
  LScene := Render;
  Assert.IsTrue(FindLight(LScene, LHandle, LLight));
  // the prelight shadow is in world space; the areas cast no shadow of their own, the box does
  Assert.IsTrue(HasHandle(LLight.GlobalShadows, D3_WORLD_SPACE));
  for LArea := 0 to NUM_AREA_MODELS - 1 do
    Assert.IsFalse(HasHandle(LLight.GlobalShadows, LArea), Format('area %d', [LArea]));
  Assert.IsTrue(HasHandle(LLight.GlobalShadows, LBox));
end;

procedure TTestD3RenderFrontend.DovrebbeTenereLEntitaDietroLaPortaSoloPerLOmbra;
var
  LScene: TD3SceneResult;
  LBox: Integer;
  LDef: TD3ViewDef;
  LFound: Boolean;
begin
  // a box in area 1, inside the box of the light (x up to 164), behind the closed portal
  LBox := AddBox(SFloor, TIdVec3.Create(150, 64, 32), 8);
  AddLight('', 100);
  CloseFirstPortal;
  LScene := Render;
  Assert.IsFalse(HasHandle(LScene.DrawSurfs, LBox));
  LFound := False;
  for LDef in LScene.ViewEntities do
    if LDef.Handle = LBox then
    begin
      LFound := True;
      Assert.IsTrue(LDef.ScissorRect.IsEmpty);
    end;
  Assert.IsTrue(LFound, 'the box is a view entity for its shadow');
  Assert.IsTrue(LScene.NumShadowEntities >= 1);
end;

procedure TTestD3RenderFrontend.DovrebbeLiberareLeInterazioniQuandoCambiaUnaDefinizione;
var
  LLight, LBox, LBefore: Integer;
  LParms: TD3RenderEntityParms;
begin
  LBox := AddBox(SFloor, TIdVec3.Create(110, 64, 32), 8);
  LLight := AddLight('', 100);
  Render;
  LBefore := FScenes.NumInteractions;
  Assert.IsTrue(LBefore > 0);
  // moving the box frees its one interaction
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LBox, LParms));
  LParms.Origin := TIdVec3.Create(100, 64, 32);
  FWorld.Defs.UpdateEntityDef(LBox, LParms);
  Assert.AreEqual(LBefore - 1, FScenes.NumInteractions);
  // the next view makes it again
  Render;
  Assert.AreEqual(LBefore, FScenes.NumInteractions);
  // freeing the light frees all of them (the light is the only one)
  FWorld.Defs.FreeLightDef(LLight);
  Assert.AreEqual(0, FScenes.NumInteractions);
end;

procedure TTestD3RenderFrontend.DovrebbeDisegnareUnMd5PosatoDaiGiunti;
var
  LModel: IMd5Model;
  LParms: TD3RenderEntityParms;
  LHandle: Integer;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LFound: Boolean;
begin
  LModel := TMd5Factory.CreateModelParser.Parse(SMesh, 'models/t/body.md5mesh');
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TD3RenderModelFactory.CreateMd5Model(LModel, FMaterialsObject as ID3RenderMaterials, nil);
  LParms.Axis := TGeoMat3.Identity;
  LParms.Origin := TIdVec3.Create(110, 64, 16);
  // the pose of the game: the root at the origin, the head joint above it
  LParms.Joints := [Identity(TIdVec3.Create(0, 0, 0)), Identity(TIdVec3.Create(0, 0, 64))];
  LHandle := FWorld.Defs.AddEntityDef(LParms);
  LScene := Render;
  LFound := False;
  for LSurface in LScene.DrawSurfs do
    if LSurface.EntityHandle = LHandle then
    begin
      LFound := True;
      Assert.AreEqual('textures/t/skin', string(LSurface.MaterialName));
    end;
  Assert.IsTrue(LFound);
end;

procedure TTestD3RenderFrontend.DovrebbeNonDisegnareUnMd5SenzaGiunti;
var
  LModel: IMd5Model;
  LParms: TD3RenderEntityParms;
  LHandle: Integer;
  LScene: TD3SceneResult;
begin
  LModel := TMd5Factory.CreateModelParser.Parse(SMesh, 'models/t/body.md5mesh');
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TD3RenderModelFactory.CreateMd5Model(LModel, FMaterialsObject as ID3RenderMaterials, nil);
  LParms.Axis := TGeoMat3.Identity;
  LParms.Origin := TIdVec3.Create(110, 64, 16);
  LHandle := FWorld.Defs.AddEntityDef(LParms);
  LScene := Render;
  Assert.IsFalse(HasHandle(LScene.DrawSurfs, LHandle));
end;

procedure TTestD3RenderFrontend.DovrebbeDareITriangoliDellaPosaAUnMd5;
var
  LModel: IMd5Model;
  LDynamic: ID3DynamicRenderModel;
  LParms: TD3RenderEntityParms;
  LPosed: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LVerts: TArray<TIdVec3>;
begin
  LModel := TMd5Factory.CreateModelParser.Parse(SMesh, 'models/t/body.md5mesh');
  Assert.IsTrue(Supports(TD3RenderModelFactory.CreateMd5Model(LModel, FMaterialsObject as ID3RenderMaterials, nil),
    ID3DynamicRenderModel, LDynamic));
  LParms := Default(TD3RenderEntityParms);
  LParms.Axis := TGeoMat3.Identity;
  // the root moved by (10 20 30): every weight is on the root
  LParms.Joints := [Identity(TIdVec3.Create(10, 20, 30)), Identity(TIdVec3.Create(10, 20, 94))];
  LPosed := LDynamic.InstantiateDynamicModel(LParms);
  Assert.IsTrue(Supports(LPosed, ID3RenderModelSurfaces, LSurfaces));
  Assert.IsTrue(Supports(LPosed, ID3RenderModelGeometry, LGeometry));
  Assert.AreEqual(1, LSurfaces.NumSurfaces);
  LTri := LGeometry.SurfaceGeometry(0);
  Assert.IsNotNull(LTri);
  Assert.AreEqual(3, LTri.NumVerts);
  Assert.AreEqual(3, LTri.NumIndexes);
  // an open triangle: three dangling edges, made on the reference pose; UpdateSurface does not copy perfectHull
  Assert.AreEqual(3, Integer(Length(LTri.SilEdges)));
  Assert.IsFalse(LTri.PerfectHull);
  LVerts := LTri.Verts;
  Assert.AreEqual(Single(10), LVerts[0].X, 1e-5);
  Assert.AreEqual(Single(18), LVerts[1].X, 1e-5);
  Assert.AreEqual(Single(28), LVerts[2].Y, 1e-5);
  Assert.AreEqual(Single(30), LVerts[2].Z, 1e-5);
  // the bounds of the surface and of the model are those of the posed vertexes
  Assert.AreEqual(Single(10), LSurfaces.Surface(0).Bounds.Mins.X, 1e-5);
  Assert.AreEqual(Single(18), LSurfaces.Surface(0).Bounds.Maxs.X, 1e-5);
  Assert.AreEqual(Single(28), LPosed.Bounds.Maxs.Y, 1e-5);
  // the face plane: the triangle in the plane z = 30 (idMath::RSqrt is an approximation: 1%)
  Assert.AreEqual(Single(1), Abs(LTri.FacePlanes[0].C), 1e-2);
end;

procedure TTestD3RenderFrontend.DovrebbeAggiungereIlLatoPosterioreDelleSuperficiADueFacce;
const
  REVERSED: array[0..5] of Integer = (1, 0, 2, 4, 3, 5);
var
  LInfo: TD3MaterialInfo;
  LBefore, LAfter: ID3RenderModelSurfaces;
  LIndex, LFloors: Integer;
  LReversed: TArray<Integer>;
begin
  Assert.IsTrue(Supports(FScenes.FindProcModel('_area0'), ID3RenderModelSurfaces, LBefore));
  LFloors := 0;
  for LIndex := 0 to LBefore.NumSurfaces - 1 do
    if LBefore.Surface(LIndex).MaterialName = SFloor then
      Inc(LFloors);
  Assert.IsTrue(LFloors > 0);
  // a two sided lit material: FinishSurfaces adds a reversed copy of each of its surfaces, after the others
  LInfo := TD3FakeMaterials.Info(SFloor, D3_SS_OPAQUE, TD3MaterialCoverage.Opaque);
  LInfo.ShouldCreateBackSides := True;
  FMaterialsObject.SetMaterial(LInfo);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(FScenes.FindProcModel('_area0'), ID3RenderModelSurfaces, LAfter));
  Assert.AreEqual(LBefore.NumSurfaces + LFloors, LAfter.NumSurfaces);
  for LIndex := LBefore.NumSurfaces to LAfter.NumSurfaces - 1 do
  begin
    Assert.AreEqual(string(SFloor), string(LAfter.Surface(LIndex).MaterialName));
    Assert.IsTrue(LAfter.Surface(LIndex).NumIndexes > 0);
  end;
  // the indexes of a back side: the first two of every triangle swapped
  LReversed := TD3ProcAreaModel.ReverseTriangles([0, 1, 2, 3, 4, 5]);
  Assert.AreEqual(6, Integer(Length(LReversed)));
  for LIndex := 0 to 5 do
    Assert.AreEqual(REVERSED[LIndex], LReversed[LIndex]);
end;

procedure TTestD3RenderFrontend.DovrebbeAccumulareLOffsetDelSortInSingolaPrecisione;
const
  STEP: Single = 0.000001;
var
  LState: TD3RenderState;
  LOffset, LExpected: Single;
  LIndex: Integer;
begin
  LState := TD3RenderState.Create;
  try
    LState.BeginView;
    LOffset := 0;
    for LIndex := 0 to 999 do
    begin
      // the sort of the original: shader->GetSort() + tr.sortOffset, then tr.sortOffset += 0.000001f
      LExpected := 10 + LOffset;
      Assert.AreEqual(LExpected, LState.NextSort(10), Format('surface %d', [LIndex]));
      LOffset := LOffset + STEP;
    end;
    // a new view starts again from 0
    LState.BeginView;
    Assert.AreEqual(Single(0), LState.NextSort(0));
  finally
    LState.Free;
  end;
end;

procedure TTestD3RenderFrontend.DovrebbeTenereLOrdineDegliUgualiNellOrdinamento;
var
  LSurfaces, LSorted: TArray<TD3DrawSurf>;
  LIndex: Integer;
begin
  SetLength(LSurfaces, 6);
  for LIndex := 0 to 5 do
  begin
    LSurfaces[LIndex] := Default(TD3DrawSurf);
    LSurfaces[LIndex].EntityHandle := LIndex;
    // two sorts, given alternately
    LSurfaces[LIndex].Sort := 10 * (LIndex mod 2);
  end;
  LSorted := TD3DrawSurfSorter.Sort(LSurfaces);
  Assert.AreEqual(0, LSorted[0].EntityHandle);
  Assert.AreEqual(2, LSorted[1].EntityHandle);
  Assert.AreEqual(4, LSorted[2].EntityHandle);
  Assert.AreEqual(1, LSorted[3].EntityHandle);
  Assert.AreEqual(3, LSorted[4].EntityHandle);
  Assert.AreEqual(5, LSorted[5].EntityHandle);
end;

procedure TTestD3RenderFrontend.DovrebbeDareGliStessiSortDelProgrammaC;
var
  LLines: TStringList;
  LLine: string;
  LParts: TArray<string>;
  LState: TD3RenderState;
  LSort: Single;
  LMaterialSort: string;
  LCount: Integer;
begin
  // the bits that Tools\Verifica\255\sort_offset.c (bcc32c, x87) printed for the sorts 0, 2 and 10
  LLines := TStringList.Create;
  LState := TD3RenderState.Create;
  try
    LLines.LoadFromFile(TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), SORT_GOLDEN)));
    LMaterialSort := '';
    LCount := 0;
    for LLine in LLines do
    begin
      LParts := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if Length(LParts) <> 3 then
        Continue;
      if LParts[0] <> LMaterialSort then
      begin
        LMaterialSort := LParts[0];
        LState.BeginView;
      end;
      LSort := LState.NextSort(StrToFloat(LParts[0], TFormatSettings.Invariant));
      Assert.AreEqual(LParts[2], IntToHex(PCardinal(@LSort)^, 8).ToLower, LLine);
      Inc(LCount);
    end;
    Assert.AreEqual(6000, LCount);
  finally
    LState.Free;
    LLines.Free;
  end;
end;

end.
