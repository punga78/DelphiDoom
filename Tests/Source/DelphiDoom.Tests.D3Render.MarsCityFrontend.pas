{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend on the real mars_city1           }
{                                                                              }
{  Reads maps/game/mars_city1.proc and .map from pak000.pk4 and the materials  }
{  of the PK4 files of Doom 3 (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3  }
{  \base of a parent folder; never in the repository), puts the point lights   }
{  of the map in the world as the game does (idGameEdit::                       }
{  ParseSpawnArgsToRenderLight, the prelight models "_prelight_NAME") and      }
{  renders the view of info_player_start. Without the data the tests pass      }
{  saying so. The values are printed and checked as invariants: there is no    }
{  C++ oracle.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.MarsCityFrontend;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Decl.Intf,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.MapFile.Entity, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  [Category('RealData')]
  TTestD3RenderMarsCityFrontend = class
  strict private
    class var FWorld: ID3RenderWorld;
    class var FScenes: ID3RenderScenes;
    class var FGeometryWorld: ID3RenderWorld;
    class var FGeometryScenes: ID3RenderScenes;
    class var FDecls: IDeclManager;
    class var FStart: TGeoVec3;
    class var FTried: Boolean;
    class var FSaveFolder: string;
    class var FNumLights: Integer;
    class var FNumProjected: Integer;
    class var FNumPrelights: Integer;
    class var FNumInlineModels: Integer;
    class var FNumMissingShaders: Integer;
    class var FFiles: IIdLibFileSystem;
    class var FMapText: AnsiString;
    class var FProcText: AnsiString;
    class function Load: Boolean; static;
    procedure ExportFlowScenario(const AFolder: string);
    class function EntityAxis(const AEntity: TMapEntity): TGeoMat3; static;
    class procedure AddInlineModel(const AEntity: TMapEntity; const AWorld: ID3RenderWorld;
      const AScenes: ID3RenderScenes; const ACount: Boolean); static;
    class procedure AddLights(const AMapText: AnsiString; const AWorld: ID3RenderWorld;
      const AScenes: ID3RenderScenes; const ACount: Boolean); static;
    function View(const AYaw: Single): TD3RenderView;
    function WidestScene(out AYaw: Single): TD3SceneResult;
    procedure Print(const ALabel: string; const AScene: TD3SceneResult);
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [Test]
    procedure DovrebbeDisegnareLaVistaDellaPartenza;
    [Test]
    procedure DovrebbeTogliereSuperficiChiudendoUnPortale;
    [Test]
    procedure DovrebbeDareLoStessoOrdineDiDisegnoOgniVolta;
    [Test]
    procedure DovrebbeFareOmbreDeiModelliCheNonSonoAree;
    [Test]
    procedure DovrebbeFareLaGeometriaDiLuciEOmbre;
    [Test]
    procedure DovrebbeFarFluireLeLuciConIlPrelightAttraversoIPortali;
    [Test]
    procedure DovrebbeMettereDecalcomanieEDecidereGuiESottoviste;
    [Test]
    procedure DovrebbeScrivereUnaVistaConOmbrePerIlBackend;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Zip, System.Math, Winapi.Windows,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Settings.Intf, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.Tests.D3Render.LightFlowParity, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Types, DelphiDoom.MapFile.Factory,
  DelphiDoom.MapFile.Map, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Factory, DelphiDoom.D3Render.ModelFactory, DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface.Intf, System.Generics.Collections,
  DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Render.Sample, DelphiDoom.Tests.D3Render.MarsCity,
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.Decals.Intf,
  DelphiDoom.D3Game.DecalWinding, DelphiDoom.Tests.D3Render.ShadowScenarioWriter;

const
  SNoData = 'Doom 3 data not found (pak000.pk4): test skipped';
  SPak = 'pak000.pk4';
  SProc = 'maps/game/mars_city1.proc';
  SMapFile = 'maps/game/mars_city1.map';
  SMapName = 'maps/game/mars_city1';
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;
  // the folder of the scenario of mars_city1 for the harness of the light flow (outside the repository)
  SFlowFolderVariable = 'DD_D3RENDER_FLOW_FOLDER';
  // the folder of the scenario of mars_city1 for the harness of the stencil shadows of the backend (slice 3)
  SShadowFolderVariable = 'DD_D3SHADOW_FOLDER';

function ReadEntry(const AZip: TZipFile; const AName: string): AnsiString;
var
  LBytes: TBytes;
begin
  AZip.Read(AName, LBytes);
  SetString(Result, PAnsiChar(@LBytes[0]), Length(LBytes));
end;

function ToGeo(const AVector: TIdVec3): TGeoVec3;
begin
  Result := TGeoVec3.Make(AVector.X, AVector.Y, AVector.Z);
end;

{ TTestD3RenderMarsCityFrontend }

class function TTestD3RenderMarsCityFrontend.EntityAxis(const AEntity: TMapEntity): TGeoMat3;
var
  LMatrix: TIdMat3;
  LYaw: Single;
begin
  // the rotation matrix in full form, or the single angle form
  if AEntity.Epairs.GetMatrix('rotation', '1 0 0 0 1 0 0 0 1', LMatrix) then
    Exit(TGeoMat3.Make(LMatrix.Rows[0].X, LMatrix.Rows[0].Y, LMatrix.Rows[0].Z, LMatrix.Rows[1].X,
      LMatrix.Rows[1].Y, LMatrix.Rows[1].Z, LMatrix.Rows[2].X, LMatrix.Rows[2].Y, LMatrix.Rows[2].Z));
  LYaw := DegToRad(AEntity.Epairs.GetFloat('angle', '0'));
  Result := TGeoMat3.Make(Cos(LYaw), Sin(LYaw), 0, -Sin(LYaw), Cos(LYaw), 0, 0, 0, 1);
end;

class procedure TTestD3RenderMarsCityFrontend.AddInlineModel(const AEntity: TMapEntity;
  const AWorld: ID3RenderWorld; const AScenes: ID3RenderScenes; const ACount: Boolean);
var
  LParms: TD3RenderEntityParms;
  LModel: ID3RenderModel;
begin
  // an entity whose model is one of the .proc (func_static and the like: the model has the name of the entity)
  LModel := AScenes.FindProcModel(AEntity.Epairs.GetString('model'));
  if not Assigned(LModel) or LModel.IsStaticWorldModel then
    Exit;
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := LModel;
  LParms.Origin := ToGeo(AEntity.Epairs.GetVector('origin', '0 0 0'));
  LParms.Axis := EntityAxis(AEntity);
  // the guis of the entity (idEntity: "gui", "gui2", "gui3"), seventh slice
  LParms.Guis[0] := AEntity.Epairs.GetString('gui');
  LParms.Guis[1] := AEntity.Epairs.GetString('gui2');
  LParms.Guis[2] := AEntity.Epairs.GetString('gui3');
  AWorld.Defs.AddEntityDef(LParms);
  if ACount then
    Inc(FNumInlineModels);
end;

class procedure TTestD3RenderMarsCityFrontend.AddLights(const AMapText: AnsiString;
  const AWorld: ID3RenderWorld; const AScenes: ID3RenderScenes; const ACount: Boolean);
var
  LFiles: IIdLibFileSystem;
  LMap: TMapFile;
  LIndex: Integer;
  LEntity: TMapEntity;
  LParms: TD3RenderLightParms;
  LVector: TIdVec3;
  LMatrix: TIdMat3;
  LYaw, LRadius: Single;
  LName: AnsiString;
begin
  LFiles := TIdLibMemoryFileSystem.Create;
  LMap := TMapFileFactory.CreateReader(LFiles).ParseText(AMapText, SMapFile);
  try
    for LIndex := 0 to LMap.GetNumEntities - 1 do
    begin
      LEntity := LMap.GetEntity(LIndex);
      if LEntity.Epairs.GetString('classname') <> 'light' then
      begin
        AddInlineModel(LEntity, AWorld, AScenes, ACount);
        Continue;
      end;
      // a projected light has no volume in the render world yet
      if LEntity.Epairs.GetVector('light_target', '', LVector) then
      begin
        if ACount then
          Inc(FNumProjected);
        Continue;
      end;
      LParms := Default(TD3RenderLightParms);
      if not LEntity.Epairs.GetVector('light_origin', '', LVector) then
        LVector := LEntity.Epairs.GetVector('origin');
      LParms.Origin := ToGeo(LVector);
      LParms.PointLight := True;
      LParms.LightCenter := ToGeo(LEntity.Epairs.GetVector('light_center', '0 0 0'));
      if LEntity.Epairs.GetVector('light_radius', '300 300 300', LVector) then
        LParms.LightRadius := ToGeo(LVector)
      else
      begin
        LRadius := LEntity.Epairs.GetFloat('light', '300');
        LParms.LightRadius := TGeoVec3.Make(LRadius, LRadius, LRadius);
      end;
      if LEntity.Epairs.GetMatrix('light_rotation', '1 0 0 0 1 0 0 0 1', LMatrix) or
        LEntity.Epairs.GetMatrix('rotation', '1 0 0 0 1 0 0 0 1', LMatrix) then
        LParms.Axis := TGeoMat3.Make(LMatrix.Rows[0].X, LMatrix.Rows[0].Y, LMatrix.Rows[0].Z, LMatrix.Rows[1].X,
          LMatrix.Rows[1].Y, LMatrix.Rows[1].Z, LMatrix.Rows[2].X, LMatrix.Rows[2].Y, LMatrix.Rows[2].Z)
      else
      begin
        LYaw := DegToRad(LEntity.Epairs.GetFloat('angle', '0'));
        LParms.Axis := TGeoMat3.Make(Cos(LYaw), Sin(LYaw), 0, -Sin(LYaw), Cos(LYaw), 0, 0, 0, 1);
      end;
      LVector := LEntity.Epairs.GetVector('_color', '1 1 1');
      LParms.ShaderParms[0] := LVector.X;
      LParms.ShaderParms[1] := LVector.Y;
      LParms.ShaderParms[2] := LVector.Z;
      LParms.ShaderParms[3] := LEntity.Epairs.GetFloat('shaderParm3', '1');
      LParms.ShaderParms[4] := LEntity.Epairs.GetFloat('shaderParm4', '0');
      LParms.ShaderParms[5] := LEntity.Epairs.GetFloat('shaderParm5', '0');
      LParms.ShaderParms[6] := LEntity.Epairs.GetFloat('shaderParm6', '0');
      LParms.ShaderParms[7] := LEntity.Epairs.GetFloat('shaderParm7', '0');
      LParms.NoShadows := LEntity.Epairs.GetBool('noshadows', '0');
      LParms.Parallel := LEntity.Epairs.GetBool('parallel', '0');
      // FindMaterial( texture, false ): a material that is not declared is no material (the default light then)
      LParms.Shader := LEntity.Epairs.GetString('texture', 'lights/squarelight1');
      if not Assigned(FDecls.FindType(DECL_MATERIAL, LParms.Shader, False)) then
      begin
        LParms.Shader := '';
        if ACount then
          Inc(FNumMissingShaders);
      end;
      // see if an optimized shadow volume exists (idLight::Spawn)
      LName := LEntity.Epairs.GetString('name');
      if LName <> '' then
        LParms.PrelightModel := AScenes.FindProcModel('_prelight_' + LName);
      if Assigned(LParms.PrelightModel) and ACount then
        Inc(FNumPrelights);
      AWorld.Defs.AddLightDef(LParms);
      if ACount then
        Inc(FNumLights);
    end;
  finally
    LMap.Free;
  end;
end;

class function TTestD3RenderMarsCityFrontend.Load: Boolean;
var
  LMapText: AnsiString;
  LBaseFolder: string;
  LZip: TZipFile;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LSettings: TGameFsSettings;
begin
  if FTried then
    Exit(Assigned(FWorld));
  FTried := True;
  LBaseFolder := TTestD3RenderMarsCity.Base;
  if LBaseFolder = '' then
    Exit(False);

  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LBaseFolder, SPak), zmRead);
    FProcText := ReadEntry(LZip, SProc);
    LFilesObject.SetFile(SProc, FProcText);
    LMapText := ReadEntry(LZip, SMapFile);
    FMapText := LMapText;
    FFiles := LFiles;
  finally
    LZip.Free;
  end;

  // the materials of all the PK4 files (the save path is a folder of the test, removed at the end)
  FSaveFolder := TPath.Combine(TPath.GetTempPath, 'dd_d3render_' + IntToStr(GetCurrentProcessId));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := ExtractFileDir(ExcludeTrailingPathDelimiter(LBaseFolder));
  LSettings.SavePath := FSaveFolder;
  FDecls := TDeclFactory.CreateStandardManagerOnDisk(LSettings);

  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3RenderFactory.CreateDeclMaterials(FDecls));
  Assert.IsTrue(FWorld.InitFromMap(SMapName));
  Assert.IsTrue(Supports(FWorld, ID3RenderScenes, FScenes));
  AddLights(LMapText, FWorld, FScenes, True);
  // the same world with the triangles of the surfaces: light triangles and shadow volumes
  FGeometryWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3RenderFactory.CreateDeclMaterials(FDecls),
    TD3RenderModelFactory.CreateSurfaceCleanup(nil));
  Assert.IsTrue(FGeometryWorld.InitFromMap(SMapName));
  Assert.IsTrue(Supports(FGeometryWorld, ID3RenderScenes, FGeometryScenes));
  AddLights(LMapText, FGeometryWorld, FGeometryScenes, False);

  // the first info_player_start of the map
  FStart := TTestD3RenderMarsCity.PlayerStart(LMapText);
  System.Writeln(Format('mars_city1 frontend: %d point lights (%d with a prelight model), %d projected lights ' +
    'left out, %d lights without a declared material, %d entities with a model of the .proc',
    [FNumLights, FNumPrelights, FNumProjected, FNumMissingShaders, FNumInlineModels]));
  Result := True;
end;

procedure TTestD3RenderMarsCityFrontend.SetupFixture;
begin
  FTried := False;
  FWorld := nil;
  FScenes := nil;
  FGeometryWorld := nil;
  FGeometryScenes := nil;
  FDecls := nil;
  FNumLights := 0;
  FNumProjected := 0;
  FNumPrelights := 0;
  FNumInlineModels := 0;
  FNumMissingShaders := 0;
end;

procedure TTestD3RenderMarsCityFrontend.TearDownFixture;
begin
  FGeometryScenes := nil;
  FGeometryWorld := nil;
  FScenes := nil;
  FWorld := nil;
  FDecls := nil;
  FFiles := nil;
  FMapText := '';
  FProcText := '';
  if (FSaveFolder <> '') and TDirectory.Exists(FSaveFolder) then
    TDirectory.Delete(FSaveFolder, True);
end;

function TTestD3RenderMarsCityFrontend.View(const AYaw: Single): TD3RenderView;
var
  LEye: TGeoVec3;
begin
  LEye := FStart;
  LEye.Z := LEye.Z + EYE_HEIGHT;
  Result := TD3RenderSample.View(LEye, AYaw);
end;

function TTestD3RenderMarsCityFrontend.WidestScene(out AYaw: Single): TD3SceneResult;
var
  LStep: Integer;
  LScene: TD3SceneResult;
begin
  // the one of eight directions that draws the most surfaces (the first on a tie)
  AYaw := 0;
  Result := Default(TD3SceneResult);
  for LStep := 0 to 7 do
  begin
    LScene := FScenes.RenderScene(View(LStep * 45));
    if (LStep = 0) or (Length(LScene.DrawSurfs) > Length(Result.DrawSurfs)) then
    begin
      Result := LScene;
      AYaw := LStep * 45;
    end;
  end;
end;

procedure TTestD3RenderMarsCityFrontend.Print(const ALabel: string; const AScene: TD3SceneResult);
var
  LLight: TD3SceneLight;
begin
  System.Writeln(Format('mars_city1 frontend %s: %d areas, %d view entities (%d drawn, %d only for shadows), ' +
    '%d ambient surfaces, %d lights, %d interactions in the world',
    [ALabel, Length(AScene.View.Areas), Length(AScene.ViewEntities), AScene.NumVisibleEntities,
    AScene.NumShadowEntities, Length(AScene.DrawSurfs), Length(AScene.ViewLights), FScenes.NumInteractions]));
  for LLight in AScene.ViewLights do
    System.Writeln(Format('  light %d: lit %d global, %d local, %d translucent; shadows %d global, %d local',
      [LLight.Handle, Length(LLight.GlobalInteractions), Length(LLight.LocalInteractions),
      Length(LLight.TranslucentInteractions), Length(LLight.GlobalShadows), Length(LLight.LocalShadows)]));
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeDisegnareLaVistaDellaPartenza;
var
  LScene: TD3SceneResult;
  LYaw: Single;
  LIndex: Integer;
  LSurface: TD3DrawSurf;
  LDef: TD3ViewDef;
  LLight: TD3SceneLight;
  LDrawn, LFound: Boolean;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LScene := WidestScene(LYaw);
  Print(Format('yaw %.0f', [LYaw], TFormatSettings.Invariant), LScene);
  Assert.IsTrue(Length(LScene.DrawSurfs) > 0);
  // sorted by sort
  for LIndex := 1 to High(LScene.DrawSurfs) do
    Assert.IsTrue(LScene.DrawSurfs[LIndex - 1].Sort <= LScene.DrawSurfs[LIndex].Sort);
  // every ambient surface belongs to an entity of the view with a scissor
  for LSurface in LScene.DrawSurfs do
  begin
    LDrawn := False;
    for LDef in LScene.ViewEntities do
      if (LDef.Handle = LSurface.EntityHandle) and not LDef.ScissorRect.IsEmpty then
        LDrawn := True;
    Assert.IsTrue(LDrawn, Format('surface of entity %d', [LSurface.EntityHandle]));
  end;
  // every light of the frontend was found by the portal flow
  for LLight in LScene.ViewLights do
  begin
    LFound := False;
    for LDef in LScene.View.Lights do
      if LDef.Handle = LLight.Handle then
        LFound := True;
    Assert.IsTrue(LFound, Format('light %d', [LLight.Handle]));
    // a light without lit surfaces has no shadow
    if Length(LLight.GlobalInteractions) + Length(LLight.LocalInteractions) +
      Length(LLight.TranslucentInteractions) = 0 then
      Assert.AreEqual(0, Integer(Length(LLight.GlobalShadows) + Length(LLight.LocalShadows)));
  end;
  // an entity is drawn, kept for its shadows, or has no surface to draw
  Assert.IsTrue(LScene.NumVisibleEntities + LScene.NumShadowEntities <= Length(LScene.ViewEntities));
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeTogliereSuperficiChiudendoUnPortale;
var
  LBase, LClosed: TD3SceneResult;
  LYaw: Single;
  LHandle, LFound: Integer;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LBase := WidestScene(LYaw);
  LFound := 0;
  for LHandle := 1 to FWorld.Portals.NumPortals do
  begin
    FWorld.Portals.SetPortalState(LHandle, D3_PS_BLOCK_VIEW);
    LClosed := FScenes.RenderScene(View(LYaw));
    FWorld.Portals.SetPortalState(LHandle, D3_PS_BLOCK_NONE);
    if Length(LClosed.View.Areas) < Length(LBase.View.Areas) then
    begin
      LFound := LHandle;
      Break;
    end;
  end;
  Assert.IsTrue(LFound > 0, 'no portal takes a room out of the view');
  Print(Format('portal %d closed', [LFound]), LClosed);
  Assert.IsTrue(Length(LClosed.DrawSurfs) < Length(LBase.DrawSurfs));
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeFareOmbreDeiModelliCheNonSonoAree;
var
  LScene: TD3SceneResult;
  LStep, LShadows, LInside, LDrawn: Integer;
  LLight: TD3SceneLight;
  LShadow: TD3DrawSurf;
  LRect: TD3ScreenRect;
  LDef: TD3ViewDef;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  Assert.IsTrue(FNumInlineModels > 0);
  // the shadows of the entities that are not areas take the path of the dynamic models: the frustum of the
  // interaction, the areas it floods and its scissor
  LShadows := 0;
  LInside := 0;
  LDrawn := 0;
  for LStep := 0 to 7 do
  begin
    LScene := FScenes.RenderScene(View(LStep * 45));
    for LDef in LScene.ViewEntities do
      if (LDef.Handle >= FWorld.Areas.NumAreas) and not LDef.ScissorRect.IsEmpty then
        Inc(LDrawn);
    for LLight in LScene.ViewLights do
      for LShadow in LLight.GlobalShadows + LLight.LocalShadows do
      begin
        if (LShadow.EntityHandle < FWorld.Areas.NumAreas) or LShadow.ScissorRect.IsEmpty then
          Continue;
        Inc(LShadows);
        // the scissor of a shadow is inside the scissor of its light
        LRect := LShadow.ScissorRect;
        LRect.Intersect(LLight.ScissorRect);
        if LRect.Equals(LShadow.ScissorRect) then
          Inc(LInside);
      end;
  end;
  System.Writeln(Format('mars_city1 frontend, 8 directions: %d drawn entities that are not areas, %d shadows of ' +
    'them with a scissor (%d inside the scissor of their light)', [LDrawn, LShadows, LInside]));
  Assert.IsTrue(LDrawn > 0);
  Assert.IsTrue(LShadows > 0);
  Assert.AreEqual(LShadows, LInside);
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeDareLoStessoOrdineDiDisegnoOgniVolta;
var
  LFirst, LSecond: TD3SceneResult;
  LYaw: Single;
  LIndex, LLight: Integer;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LFirst := WidestScene(LYaw);
  LSecond := FScenes.RenderScene(View(LYaw));
  Assert.AreEqual(Integer(Length(LFirst.DrawSurfs)), Integer(Length(LSecond.DrawSurfs)));
  for LIndex := 0 to High(LFirst.DrawSurfs) do
  begin
    Assert.AreEqual(LFirst.DrawSurfs[LIndex].EntityHandle, LSecond.DrawSurfs[LIndex].EntityHandle);
    Assert.AreEqual(LFirst.DrawSurfs[LIndex].SurfaceIndex, LSecond.DrawSurfs[LIndex].SurfaceIndex);
    Assert.AreEqual(string(LFirst.DrawSurfs[LIndex].MaterialName), string(LSecond.DrawSurfs[LIndex].MaterialName));
  end;
  Assert.AreEqual(Integer(Length(LFirst.ViewLights)), Integer(Length(LSecond.ViewLights)));
  for LLight := 0 to High(LFirst.ViewLights) do
  begin
    Assert.AreEqual(LFirst.ViewLights[LLight].Handle, LSecond.ViewLights[LLight].Handle);
    Assert.AreEqual(Integer(Length(LFirst.ViewLights[LLight].GlobalInteractions)),
      Integer(Length(LSecond.ViewLights[LLight].GlobalInteractions)));
    Assert.AreEqual(Integer(Length(LFirst.ViewLights[LLight].GlobalShadows)),
      Integer(Length(LSecond.ViewLights[LLight].GlobalShadows)));
  end;
end;

function VolumeClosedByPosition(const ASurface: TD3DrawSurf): Boolean;
var
  LRemap, LIndexes, LSilIndexes: TArray<Integer>;
  LEdges: TDictionary<Int64, Integer>;
  LIndex, LTriangle, LCorner, LFrom, LTo, LCount, LReverse: Integer;
  LKey: Int64;

  function Canonical(const AIndex: Integer): Integer;
  begin
    if ASurface.ShadowVolume.UsesAmbientVertexes then
      Result := LRemap[AIndex shr 1] * 2 + (AIndex and 1)
    else
      Result := AIndex;
  end;

begin
  // the vertexes at the same place are one (the silhouette remap of the surface), then every directed edge of the
  // volume must have its reverse as many times
  SetLength(LRemap, ASurface.Ambient.NumVerts);
  for LIndex := 0 to High(LRemap) do
    LRemap[LIndex] := LIndex;
  LIndexes := ASurface.Ambient.Indexes;
  LSilIndexes := ASurface.Ambient.SilIndexes;
  for LIndex := 0 to High(LIndexes) do
    LRemap[LIndexes[LIndex]] := LSilIndexes[LIndex];
  LEdges := TDictionary<Int64, Integer>.Create;
  try
    for LTriangle := 0 to Length(ASurface.ShadowVolume.Indexes) div 3 - 1 do
      for LCorner := 0 to 2 do
      begin
        LFrom := Canonical(ASurface.ShadowVolume.Indexes[LTriangle * 3 + LCorner]);
        LTo := Canonical(ASurface.ShadowVolume.Indexes[LTriangle * 3 + (LCorner + 1) mod 3]);
        LKey := Int64(LFrom) shl 32 or LTo;
        if LEdges.TryGetValue(LKey, LCount) then
          LEdges[LKey] := LCount + 1
        else
          LEdges.Add(LKey, 1);
      end;
    for LKey in LEdges.Keys do
    begin
      LFrom := LKey shr 32;
      LTo := LKey and $FFFFFFFF;
      if not LEdges.TryGetValue(Int64(LTo) shl 32 or LFrom, LReverse) or (LReverse <> LEdges[LKey]) then
        Exit(False);
    end;
    Result := True;
  finally
    LEdges.Free;
  end;
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeFareLaGeometriaDiLuciEOmbre;
var
  LStep, LIndex, LLimit: Integer;
  LPlain, LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LSurface: TD3DrawSurf;
  LPlainLit, LLit, LPlainShadows, LShadows, LTurbo, LStatic, LPrelight, LClosed, LLightIndexes: Integer;
  LAmbientIndexes, LVolumeIndexes: Int64;
  LWide: Integer;
  LModel: ID3RenderModel;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LPlainLit := 0;
  LLit := 0;
  LPlainShadows := 0;
  LShadows := 0;
  LTurbo := 0;
  LStatic := 0;
  LPrelight := 0;
  LClosed := 0;
  LLightIndexes := 0;
  LAmbientIndexes := 0;
  LVolumeIndexes := 0;
  for LStep := 0 to 7 do
  begin
    LPlain := FScenes.RenderScene(View(LStep * 45));
    LScene := FGeometryScenes.RenderScene(View(LStep * 45));
    // the ambient surfaces do not depend on the geometry of the lights
    Assert.AreEqual(Integer(Length(LPlain.DrawSurfs)), Integer(Length(LScene.DrawSurfs)));
    for LLight in LPlain.ViewLights do
    begin
      Inc(LPlainLit, Length(LLight.GlobalInteractions) + Length(LLight.LocalInteractions) +
        Length(LLight.TranslucentInteractions));
      Inc(LPlainShadows, Length(LLight.GlobalShadows) + Length(LLight.LocalShadows));
    end;
    for LLight in LScene.ViewLights do
    begin
      for LSurface in LLight.GlobalInteractions + LLight.LocalInteractions + LLight.TranslucentInteractions do
      begin
        Inc(LLit);
        // a subset of the triangles of its surface
        Assert.IsTrue(LSurface.HasGeometry, 'light surface without triangles');
        Assert.IsTrue((Length(LSurface.LightTris.Indexes) > 0) and (Length(LSurface.LightTris.Indexes) mod 3 = 0));
        Assert.IsTrue(Length(LSurface.LightTris.Indexes) <= LSurface.Ambient.NumIndexes);
        for LIndex in LSurface.LightTris.Indexes do
          Assert.IsTrue((LIndex >= 0) and (LIndex < LSurface.Ambient.NumVerts));
        Inc(LLightIndexes, Length(LSurface.LightTris.Indexes));
        Inc(LAmbientIndexes, LSurface.Ambient.NumIndexes);
      end;
      for LSurface in LLight.GlobalShadows + LLight.LocalShadows do
      begin
        Inc(LShadows);
        Assert.IsTrue(LSurface.HasGeometry, 'shadow without a volume');
        Assert.IsTrue((Length(LSurface.ShadowVolume.Indexes) > 0) and
          (Length(LSurface.ShadowVolume.Indexes) mod 3 = 0));
        Assert.IsTrue(LSurface.ShadowVolume.NumShadowIndexesNoCaps <=
          LSurface.ShadowVolume.NumShadowIndexesNoFrontCaps);
        Assert.IsTrue(LSurface.ShadowVolume.NumShadowIndexesNoFrontCaps <= Length(LSurface.ShadowVolume.Indexes));
        Inc(LVolumeIndexes, Length(LSurface.ShadowVolume.Indexes));
        if LSurface.EntityHandle = D3_WORLD_SPACE then
        begin
          Inc(LPrelight);
          LLimit := LSurface.ShadowVolume.NumVerts;
        end
        else if LSurface.ShadowVolume.UsesAmbientVertexes then
        begin
          Inc(LTurbo);
          LLimit := LSurface.Ambient.NumVerts * 2;
          if VolumeClosedByPosition(LSurface) then
            Inc(LClosed);
        end
        else
        begin
          Inc(LStatic);
          LLimit := LSurface.ShadowVolume.NumVerts;
        end;
        for LIndex in LSurface.ShadowVolume.Indexes do
          Assert.IsTrue((LIndex >= 0) and (LIndex < LLimit), Format('index %d of %d', [LIndex, LLimit]));
      end;
    end;
  end;
  // the models of the areas wide enough for the static (clipped) shadow path
  LWide := 0;
  for LIndex := 0 to FGeometryWorld.Areas.NumAreas - 1 do
  begin
    LModel := FGeometryScenes.FindProcModel(AnsiString(Format('_area%d', [LIndex])));
    if Assigned(LModel) and (LModel.Bounds.Maxs.X - LModel.Bounds.Mins.X > 3000) then
      Inc(LWide);
  end;
  System.Writeln(Format('mars_city1: %d area models of %d wider than 3000 units (static shadow path)',
    [LWide, FGeometryWorld.Areas.NumAreas]));
  System.Writeln(Format('mars_city1 frontend with geometry, 8 directions: %d light surfaces (%d without geometry), ' +
    '%d of %d indexes of their surfaces lit; %d shadows (%d without geometry): %d turbo (%d closed by position), ' +
    '%d static, %d prelight, %d indexes; interactions in the world %d (without geometry %d)',
    [LLit, LPlainLit, LLightIndexes, LAmbientIndexes, LShadows, LPlainShadows, LTurbo, LClosed, LStatic, LPrelight,
    LVolumeIndexes, FGeometryScenes.NumInteractions, FScenes.NumInteractions]));
  Assert.IsTrue(LLit > 0);
  Assert.IsTrue(LLit <= LPlainLit);
  Assert.IsTrue(LShadows <= LPlainShadows);
  Assert.IsTrue(LTurbo > 0);
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeMettereDecalcomanieEDecidereGuiESottoviste;
const
  SDecalMaterial = 'textures/decals/ballburn01';
  DECAL_ANGLE = 1.0;
var
  LDecals: ID3RenderDecals;
  LEye: TGeoVec3;
  LStep, LHandle, LHit, LBlocks, LTriangles, LDuplicates, LWorldIndexes, LDrawn, LGuis, LSubviews: Integer;
  LPlainGuis, LSubviewScenes: Integer;
  LStats: TD3DecalStats;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LGui: TD3GuiSurface;
  LRequest: TD3SubviewRequest;
  LWorldCounts: TDictionary<Integer, Integer>;
  LPair: TPair<Integer, Integer>;
  LKinds: array[TD3SubviewKind] of Integer;
  LKind: TD3SubviewKind;

  // idGameLocal::ProjectDecal (TD3DecalWinding of IdTech4\D3Game) on the world, or on one entity (AHandle >= 0)
  procedure GameDecal(const AHandle: Integer; const AOrigin, ADir: TGeoVec3; const ADepth: Single;
    const AParallel: Boolean; const ASize: Single);
  var
    LProjection: TD3DecalProjection;
  begin
    // a fixed angle: the game draws one when none is given
    LProjection := TD3DecalWinding.Decal(AOrigin, ADir, ADepth, AParallel, ASize, DECAL_ANGLE);
    if AHandle < 0 then
      LDecals.ProjectDecalOntoWorld(LProjection.Winding, LProjection.ProjectionOrigin, AParallel,
        LProjection.FadeDepth, SDecalMaterial, 0)
    else
      LDecals.ProjectDecal(AHandle, LProjection.Winding, LProjection.ProjectionOrigin, AParallel,
        LProjection.FadeDepth, SDecalMaterial, 0);
  end;

  procedure ProjectBoth(const AHandle: Integer);
  begin
    // the decal of a func_fx at the feet: along the gravity, depth 8, an fx size of 32
    GameDecal(AHandle, FStart, TGeoVec3.Make(0, 0, -1), 8, True, 32);
    // a projectile hitting at 512 units along +y at the height of the eye: along -normal, depth 8, size 64, not
    // parallel (from the hit point)
    GameDecal(AHandle, TGeoVec3.Make(LEye.X, LEye.Y + 512, LEye.Z), TGeoVec3.Make(0, 1, 0), 8, False, 64);
    // the splat of a moveable that lands (Moveable.cpp: along the gravity, 128 deep, 96 wide) and a wide one of
    // 1024 under the feet, enough to reach the areas around the start (an entity in two of them gets the decal
    // twice)
    GameDecal(AHandle, FStart, TGeoVec3.Make(0, 0, -1066), 128, True, 96);
    GameDecal(AHandle, FStart, TGeoVec3.Make(0, 0, -1), 24, True, 1024);
  end;

begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  Assert.IsTrue(Supports(FGeometryWorld, ID3RenderDecals, LDecals));
  LEye := FStart;
  LEye.Z := LEye.Z + EYE_HEIGHT;
  LWorldCounts := TDictionary<Integer, Integer>.Create;
  try
    ProjectBoth(-1);
    LHit := 0;
    LBlocks := 0;
    LTriangles := 0;
    for LHandle := 0 to FGeometryWorld.Defs.NumEntityDefs - 1 do
    begin
      LStats := LDecals.DecalStats(LHandle);
      if LStats.Indexes > 0 then
      begin
        Inc(LHit);
        LWorldCounts.Add(LHandle, LStats.Indexes);
      end;
      Inc(LBlocks, LStats.Blocks);
      Inc(LTriangles, LStats.Indexes div 3);
      Assert.AreEqual(0, LStats.Indexes mod 3);
    end;

    // the decals are drawn after the surfaces of their entities, in the views that see them
    LDrawn := 0;
    for LStep := 0 to 7 do
    begin
      LScene := FGeometryScenes.RenderScene(View(LStep * 45));
      for LSurface in LScene.DrawSurfs do
        if LSurface.IsDecal then
        begin
          Inc(LDrawn);
          Assert.IsTrue(LWorldCounts.ContainsKey(LSurface.EntityHandle));
        end;
    end;

    // an entity in two of the areas of the projection gets it twice: compare with one ProjectDecal per entity
    LDuplicates := 0;
    for LPair in LWorldCounts do
    begin
      LWorldIndexes := LPair.Value;
      Assert.IsTrue(LWorldIndexes > 0);
      LDecals.RemoveDecals(LPair.Key);
    end;
    for LHandle := 0 to FGeometryWorld.Defs.NumEntityDefs - 1 do
      LDecals.RemoveDecals(LHandle);
    System.Writeln(Format('mars_city1 decals: %d entities hit, %d blocks, %d triangles, %d decal surfaces drawn in ' +
      'the 8 views', [LHit, LBlocks, LTriangles, LDrawn]));
    for LPair in LWorldCounts do
    begin
      ProjectBoth(LPair.Key);
      if LDecals.DecalStats(LPair.Key).Indexes < LPair.Value then
        Inc(LDuplicates);
      Assert.IsTrue(LDecals.DecalStats(LPair.Key).Indexes <= LPair.Value);
      LDecals.RemoveDecals(LPair.Key);
    end;
    System.Writeln(Format('mars_city1 decals: %d entities with more triangles from ProjectDecalOntoWorld than from ' +
      'ProjectDecal (in two areas of the projection)', [LDuplicates]));
  finally
    LWorldCounts.Free;
  end;

  // the guis on the surfaces and the subviews of the eight views
  LGuis := 0;
  LPlainGuis := 0;
  LSubviews := 0;
  LSubviewScenes := 0;
  for LKind := Low(TD3SubviewKind) to High(TD3SubviewKind) do
    LKinds[LKind] := 0;
  for LStep := 0 to 7 do
  begin
    LScene := FGeometryScenes.RenderScene(View(LStep * 45));
    for LGui in LScene.GuiSurfaces do
    begin
      Inc(LGuis);
      Assert.IsFalse(LGui.NdcBounds.IsCleared);
    end;
    for LRequest in LScene.Subviews do
    begin
      Inc(LSubviews);
      Inc(LKinds[LRequest.Kind]);
      Assert.IsFalse(LRequest.ScissorRect.IsEmpty);
    end;
    Inc(LSubviewScenes, Length(LScene.SubviewScenes));
    Inc(LPlainGuis, Length(FScenes.RenderScene(View(LStep * 45)).GuiSurfaces));
  end;
  System.Writeln(Format('mars_city1 guis and subviews, 8 directions: %d gui surfaces (%d without geometry), ' +
    '%d subviews: %d remote, %d mirror stages, %d xray, %d mirror surfaces; %d views made for them',
    [LGuis, LPlainGuis, LSubviews, LKinds[TD3SubviewKind.RemoteRender], LKinds[TD3SubviewKind.MirrorRender],
    LKinds[TD3SubviewKind.XRayRender], LKinds[TD3SubviewKind.MirrorSurface], LSubviewScenes]));
  Assert.IsTrue(LGuis <= LPlainGuis);
end;

function FloatText(const AValue: Single): string;
begin
  // nine significant digits give the same float back
  Result := FloatToStrF(AValue, ffGeneral, 9, 0, TFormatSettings.Invariant);
end;

function VecText(const AKey: string; const AVector: TGeoVec3): string;
begin
  Result := AKey + ' ' + FloatText(AVector.X) + ' ' + FloatText(AVector.Y) + ' ' + FloatText(AVector.Z);
end;

procedure TTestD3RenderMarsCityFrontend.ExportFlowScenario(const AFolder: string);
var
  LLines: TStringList;
  LMaterials: ID3RenderMaterials;
  LMaterial: ID3RenderMaterial;
  LParms: TD3RenderLightParms;
  LHandle, LRow: Integer;
  LShader: AnsiString;
  LAxis, LProcFile: string;
  LProcBytes: TBytes;
  LCasts: Boolean;
begin
  // the .proc and the lights of the world as a scenario of Build-Harness-Light.ps1 (outside the repository)
  TDirectory.CreateDirectory(AFolder);
  LProcFile := TPath.Combine(AFolder, 'mars_city1.proc');
  SetLength(LProcBytes, Length(FProcText));
  if Length(FProcText) > 0 then
    Move(FProcText[1], LProcBytes[0], Length(FProcText));
  TFile.WriteAllBytes(LProcFile, LProcBytes);
  LMaterials := TD3RenderFactory.CreateDeclMaterials(FDecls);
  LLines := TStringList.Create;
  try
    LLines.Add('# the point lights of mars_city1 as DelphiDoom.Tests.D3Render puts them in the world ' +
      '(not in the repository)');
    LLines.Add('proc ' + LProcFile);
    LHandle := 0;
    while FWorld.Defs.GetRenderLight(LHandle, LParms) do
    begin
      LLines.Add('light');
      LLines.Add('point ' + IntToStr(Ord(LParms.PointLight)));
      LLines.Add('parallel ' + IntToStr(Ord(LParms.Parallel)));
      LLines.Add(VecText('origin', LParms.Origin));
      LAxis := 'axis';
      for LRow := 0 to 2 do
        LAxis := LAxis + ' ' + FloatText(LParms.Axis.Rows[LRow].X) + ' ' + FloatText(LParms.Axis.Rows[LRow].Y) + ' ' +
          FloatText(LParms.Axis.Rows[LRow].Z);
      LLines.Add(LAxis);
      LLines.Add(VecText('radius', LParms.LightRadius));
      LLines.Add(VecText('center', LParms.LightCenter));
      if Assigned(LParms.PrelightModel) then
        LLines.Add('prelight 1')
      else
        LLines.Add('prelight 0');
      LShader := LParms.Shader;
      if LShader = '' then
        LShader := D3_DEFAULT_POINT_LIGHT;
      LMaterial := LMaterials.FindMaterial(LShader);
      LCasts := True;
      if Assigned(LMaterial) then
        LCasts := LMaterial.Info.LightCastsShadows;
      LLines.Add('casts ' + IntToStr(Ord(LCasts)));
      Inc(LHandle);
    end;
    LLines.SaveToFile(TPath.Combine(AFolder, 'mars_city1.new'));
  finally
    LLines.Free;
  end;
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeFarFluireLeLuciConIlPrelightAttraversoIPortali;
var
  LPushWorld: ID3RenderWorld;
  LPushScenes: ID3RenderScenes;
  LSettings: ID3RenderSettings;
  LParms: TD3RenderLightParms;
  LFlow, LPush: TArray<Integer>;
  LDistinct: TList<Integer>;
  LHandle, LArea, LFlowLights, LFlowRefs, LPushRefs, LFlowDistinct, LPushDistinct: Integer;
  LFewer, LMore, LSame, LDuplicates, LEmpty, LNotSubset: Integer;
  LFolder, LScenario, LNewScenario, LGoldenFile: string;
  LGolden, LActual: TStringList;
  LSubset: Boolean;

  function DistinctCount(const AAreas: TArray<Integer>): Integer;
  var
    LValue: Integer;
  begin
    LDistinct.Clear;
    for LValue in AAreas do
      if not LDistinct.Contains(LValue) then
        LDistinct.Add(LValue);
    Result := LDistinct.Count;
  end;

begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  // the same lights with r_useLightPortalFlow 0: every light pushed down the tree (the fifth slice)
  LPushWorld := TD3RenderFactory.CreateWorld(FFiles, nil, TD3RenderFactory.CreateDeclMaterials(FDecls));
  Assert.IsTrue(Supports(LPushWorld, ID3RenderSettings, LSettings));
  LSettings.SetUseLightPortalFlow(False);
  Assert.IsTrue(LPushWorld.InitFromMap(SMapName));
  Assert.IsTrue(Supports(LPushWorld, ID3RenderScenes, LPushScenes));
  AddLights(FMapText, LPushWorld, LPushScenes, False);

  LDistinct := TList<Integer>.Create;
  try
    LFlowLights := 0;
    LFlowRefs := 0;
    LPushRefs := 0;
    LFlowDistinct := 0;
    LPushDistinct := 0;
    LFewer := 0;
    LMore := 0;
    LSame := 0;
    LDuplicates := 0;
    LEmpty := 0;
    LNotSubset := 0;
    LHandle := 0;
    while FWorld.Defs.GetRenderLight(LHandle, LParms) do
    begin
      LFlow := FWorld.Defs.LightAreas(LHandle);
      LPush := LPushWorld.Defs.LightAreas(LHandle);
      Inc(LFlowRefs, Length(LFlow));
      Inc(LPushRefs, Length(LPush));
      if Assigned(LParms.PrelightModel) then
      begin
        Inc(LFlowLights);
        Inc(LFlowDistinct, DistinctCount(LFlow));
        if LDistinct.Count < Length(LFlow) then
          Inc(LDuplicates);
        if LDistinct.Count = 0 then
          Inc(LEmpty);
        Inc(LPushDistinct, DistinctCount(LPush));
        if DistinctCount(LFlow) < DistinctCount(LPush) then
          Inc(LFewer)
        else if DistinctCount(LFlow) > DistinctCount(LPush) then
          Inc(LMore)
        else
          Inc(LSame);
        DistinctCount(LPush);
        LSubset := True;
        for LArea in LFlow do
          if not LDistinct.Contains(LArea) then
            LSubset := False;
        if not LSubset then
          Inc(LNotSubset);
      end
      else
        // the other lights are pushed down the tree in both worlds
        Assert.AreEqual(Length(LPush), Length(LFlow), Format('light %d', [LHandle]));
      Inc(LHandle);
    end;
  finally
    LDistinct.Free;
  end;
  System.Writeln(Format('mars_city1 light flow: %d lights, %d with a prelight model; references %d with the flow, ' +
    '%d pushed down the tree; prelight lights: %d distinct areas with the flow, %d pushed; %d with fewer areas, ' +
    '%d with more, %d the same, %d with an area referenced twice, %d without areas, %d with an area the push has not',
    [LHandle, LFlowLights, LFlowRefs, LPushRefs, LFlowDistinct, LPushDistinct, LFewer, LMore, LSame, LDuplicates,
    LEmpty, LNotSubset]));
  Assert.IsTrue(LFlowLights > 0);

  // the oracle, only on request (the scenario holds the commercial .proc): the scenario for Build-Harness-Light.ps1
  // (-External, the same folder) and, once the harness wrote it, its golden
  LFolder := GetEnvironmentVariable(SFlowFolderVariable);
  if LFolder = '' then
  begin
    System.Writeln('mars_city1 light flow: no comparison with the C++ (set ' + SFlowFolderVariable + ')');
    Exit;
  end;
  LScenario := TPath.Combine(LFolder, 'mars_city1.scn');
  LNewScenario := TPath.Combine(LFolder, 'mars_city1.new');
  LGoldenFile := TPath.Combine(LFolder, 'mars_city1.golden.txt');
  ExportFlowScenario(LFolder);
  if not TFile.Exists(LScenario) or (TFile.ReadAllText(LScenario) <> TFile.ReadAllText(LNewScenario)) then
  begin
    TFile.Copy(LNewScenario, LScenario, True);
    if TFile.Exists(LGoldenFile) then
      TFile.Delete(LGoldenFile);
  end;
  TFile.Delete(LNewScenario);
  if not TFile.Exists(LGoldenFile) then
  begin
    System.Writeln('mars_city1 light flow: no golden of the C++ yet; run Tools\Verifica\255\Build-Harness-Light.ps1 ' +
      '(it reads ' + LScenario + ')');
    Exit;
  end;
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(LGoldenFile);
    TTestD3RenderLightFlowParity.RunScenario(LScenario, LActual);
    TTestD3RenderLightFlowParity.CompareLines(LGolden, LActual);
    System.Writeln(Format('mars_city1 light flow: %d lines equal to the C++', [LGolden.Count]));
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

procedure TTestD3RenderMarsCityFrontend.DovrebbeScrivereUnaVistaConOmbrePerIlBackend;
var
  LFolder: string;
  LStep, LBestStep, LCount, LBestCount: Integer;
  LScene, LBest: TD3SceneResult;
  LLight: TD3SceneLight;
  LWriter: TTestD3RenderShadowScenarioWriter;
begin
  // only on request (the scenario holds commercial vertices): the view of the start with the most shadow volumes, for
  // Tools\Verifica\255\Build-Harness-StencilShadow.ps1 -External and TTestD3BackendMarsCityShadows (Tests.D3Backend)
  LFolder := GetEnvironmentVariable(SShadowFolderVariable);
  if LFolder = '' then
  begin
    Assert.Pass(SShadowFolderVariable + ' not set: the shadow scenario of mars_city1 is not written');
    Exit;
  end;
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LBestStep := 0;
  LBestCount := -1;
  LBest := Default(TD3SceneResult);
  for LStep := 0 to 7 do
  begin
    LScene := FGeometryScenes.RenderScene(View(LStep * 45));
    LCount := 0;
    for LLight in LScene.ViewLights do
      Inc(LCount, Length(LLight.GlobalShadows) + Length(LLight.LocalShadows));
    if LCount > LBestCount then
    begin
      LBestCount := LCount;
      LBestStep := LStep;
      LBest := LScene;
    end;
  end;
  LWriter := TTestD3RenderShadowScenarioWriter.Create(FGeometryWorld.Defs);
  try
    LWriter.AddView(View(LBestStep * 45), LBest);
    ForceDirectories(LFolder);
    LWriter.SaveToFile(TPath.Combine(LFolder, 'mars_city1.scn'), Format('mars_city1: the view of info_player_start ' +
      'at %d degrees written by TTestD3RenderMarsCityFrontend (commercial data: never in the repository)',
      [LBestStep * 45]));
    System.Writeln(Format('mars_city1 shadows: the view at %d degrees, %d lights; %s', [LBestStep * 45,
      Length(LBest.ViewLights), LWriter.Summary]));
    Assert.IsTrue(LWriter.Shadows > 0, 'nessuna ombra nella vista');
  finally
    LWriter.Free;
  end;
end;

end.
