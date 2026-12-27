{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the decals, overlays, guis and subviews of the world   }
{                                                                              }
{  The four rooms of TD3RenderSample with a wall that has its triangles: a     }
{  decal projected on the world and on one entity, its draw surface, its      }
{  fading, its life across UpdateEntityDef, an overlay on a model made per     }
{  entity, the gui of a surface and the subview of a mirror. The expected      }
{  values are derived by hand from the source (RenderWorld.cpp, tr_light.cpp,  }
{  tr_subview.cpp, tr_lightrun.cpp).                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.Decals;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Render.Decals.Intf,
  DelphiDoom.Tests.D3Render.FakeMaterials;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderDecals = class
  strict private
    FMaterialsObject: TD3FakeMaterials;
    FMaterials: IInterface;
    FWorld: ID3RenderWorld;
    FScenes: ID3RenderScenes;
    FDecals: ID3RenderDecals;
    function Render(const ATime: Integer): TD3SceneResult;
    function AddWall(const AMaterial: AnsiString; const AX: Single): Integer;
    procedure ProjectOnWall(const AX: Single);
    class function CountDecals(const AScene: TD3SceneResult; const AHandle: Integer): Integer; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeMettereLaDecalcomaniaSulMuroEDisegnarlaDopoLeSueSuperfici;
    [Test]
    procedure DovrebbeTogliereLaDecalcomaniaSvanitaQuandoLaVistaPassaDallArea;
    [Test]
    procedure DovrebbeTenereLeDecalcomanieSeIlModelloNonCambia;
    [Test]
    procedure DovrebbeProiettareDueVolteSuUnEntitaInDueAree;
    [Test]
    procedure DovrebbeIgnorareIModelliDinamiciEMettereLOverlay;
    [Test]
    procedure DovrebbeDecidereLaGuiDellEntitaEQuellaGlobale;
    [Test]
    procedure DovrebbeDecidereLoSpecchioConLOcchioRiflesso;
    [Test]
    procedure DovrebbeNonFareLoSpecchioGiratoDallaParteOpposta;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.SurfaceModel, DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.D3Render.DrawPass.Types, DelphiDoom.D3Render.DrawViewPlan, DelphiDoom.Tests.D3Render.Sample;

const
  SWall = 'textures/wall';
  SDecal = 'textures/decal';
  SBlood = 'textures/blood';
  SScreen = 'textures/screen';
  SGlobalScreen = 'textures/global';
  SMirror = 'textures/mirror';

type
  /// <summary>A model made for each entity (as an MD5): the snapshot is the wall</summary>
  TCachedWall = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel)
  strict private
    FSnapshot: ID3RenderModel;
  public
    constructor Create(const ASnapshot: ID3RenderModel);
    function Name: AnsiString;
    function Bounds: TGeoBounds;
    function IsStaticWorldModel: Boolean;
    function NeedsPortalSky: Boolean;
    function DynamicKind: TD3DynamicModelKind;
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
  end;

// a quad at x facing -x (toward the eye), y 40 .. 88, z 8 .. 56, with its triangles
function WallModel(const AMaterial: AnsiString; const AX: Single): ID3RenderModel;
var
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
  LTri: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TIdVec3.Create(AX, 40, 8), TIdVec3.Create(AX, 40, 56), TIdVec3.Create(AX, 88, 8),
    TIdVec3.Create(AX, 88, 56)];
  LIndexes := [0, 2, 1, 2, 3, 1];
  LTri := TD3TriSurface.Create(LVerts, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := AMaterial;
  LSurface.Bounds := LTri.Bounds;
  LSurface.NumIndexes := 6;
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create('wall', [LSurface], [LTri]);
end;

// two quads like WallModel at x = 120 and x = 136 in one surface
function TwoWallsModel: ID3RenderModel;
var
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
  LTri: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TIdVec3.Create(120, 40, 8), TIdVec3.Create(120, 40, 56), TIdVec3.Create(120, 88, 8),
    TIdVec3.Create(120, 88, 56), TIdVec3.Create(136, 40, 8), TIdVec3.Create(136, 40, 56), TIdVec3.Create(136, 88, 8),
    TIdVec3.Create(136, 88, 56)];
  LIndexes := [0, 2, 1, 2, 3, 1, 4, 6, 5, 6, 7, 5];
  LTri := TD3TriSurface.Create(LVerts, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := SWall;
  LSurface.Bounds := LTri.Bounds;
  LSurface.NumIndexes := 12;
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create('walls', [LSurface], [LTri]);
end;

{ TCachedWall }

constructor TCachedWall.Create(const ASnapshot: ID3RenderModel);
begin
  inherited Create;
  FSnapshot := ASnapshot;
end;

function TCachedWall.Name: AnsiString;
begin
  Result := 'cached';
end;

function TCachedWall.Bounds: TGeoBounds;
begin
  Result := FSnapshot.Bounds;
end;

function TCachedWall.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TCachedWall.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TCachedWall.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.CachedModel;
end;

function TCachedWall.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  Result := FSnapshot;
end;

{ TTestD3RenderDecals }

procedure TTestD3RenderDecals.Setup;
var
  LFiles: IIdLibFileSystem;
  LInfo: TD3MaterialInfo;
begin
  FMaterialsObject := TD3FakeMaterials.Create;
  FMaterials := FMaterialsObject as ID3RenderMaterials;
  LInfo := TD3FakeMaterials.Info(SScreen, 0, TD3MaterialCoverage.Opaque);
  LInfo.EntityGui := 1;
  FMaterialsObject.SetMaterial(LInfo);
  LInfo := TD3FakeMaterials.Info(SGlobalScreen, 0, TD3MaterialCoverage.Opaque);
  LInfo.HasGlobalGui := True;
  LInfo.GlobalGuiName := 'guis/global.gui';
  FMaterialsObject.SetMaterial(LInfo);
  LInfo := TD3FakeMaterials.Info(SMirror, D3_SS_SUBVIEW, TD3MaterialCoverage.Opaque);
  LInfo.HasSubview := True;
  FMaterialsObject.SetMaterial(LInfo);
  LFiles := TD3RenderSample.Files;
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil, FMaterialsObject as ID3RenderMaterials);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(FWorld, ID3RenderScenes, FScenes));
  Assert.IsTrue(Supports(FWorld, ID3RenderDecals, FDecals));
end;

procedure TTestD3RenderDecals.TearDown;
begin
  FDecals := nil;
  FScenes := nil;
  FWorld := nil;
  FMaterials := nil;
  FMaterialsObject := nil;
end;

function TTestD3RenderDecals.Render(const ATime: Integer): TD3SceneResult;
var
  LView: TD3RenderView;
begin
  // low over the floor of area 0, looking along +x
  LView := TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0);
  LView.Time := ATime;
  Result := FScenes.RenderScene(LView);
end;

function TTestD3RenderDecals.AddWall(const AMaterial: AnsiString; const AX: Single): Integer;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := WallModel(AMaterial, AX);
  LParms.Axis := TGeoMat3.Identity;
  Result := FWorld.Defs.AddEntityDef(LParms);
end;

procedure TTestD3RenderDecals.ProjectOnWall(const AX: Single);
begin
  // a square of 16 behind the wall (its plane faces -x), from 20 units in front of the wall, parallel
  FDecals.ProjectDecalOntoWorld([TGeoTexturedPoint.Make(TIdVec3.Create(AX + 12, 56, 24), 0, 0),
    TGeoTexturedPoint.Make(TIdVec3.Create(AX + 12, 72, 24), 1, 0),
    TGeoTexturedPoint.Make(TIdVec3.Create(AX + 12, 72, 40), 1, 1),
    TGeoTexturedPoint.Make(TIdVec3.Create(AX + 12, 56, 40), 0, 1)], TIdVec3.Create(AX - 20, 64, 32), True, 4, SDecal,
    0);
end;

class function TTestD3RenderDecals.CountDecals(const AScene: TD3SceneResult; const AHandle: Integer): Integer;
var
  LSurface: TD3DrawSurf;
begin
  Result := 0;
  for LSurface in AScene.DrawSurfs do
    if LSurface.IsDecal and (LSurface.EntityHandle = AHandle) then
      Inc(Result);
end;

procedure TTestD3RenderDecals.DovrebbeMettereLaDecalcomaniaSulMuroEDisegnarlaDopoLeSueSuperfici;
var
  LWall, LIndex, LWallAt, LDecalAt: Integer;
  LStats: TD3DecalStats;
  LScene: TD3SceneResult;
begin
  LWall := AddWall(SWall, 100);
  ProjectOnWall(100);
  LStats := FDecals.DecalStats(LWall);
  // the two triangles of the wall clipped to the square, in one block
  Assert.AreEqual(1, LStats.Blocks);
  Assert.IsTrue(LStats.Vertexes >= 6);
  Assert.IsTrue((LStats.Indexes >= 6) and (LStats.Indexes mod 3 = 0));

  LScene := Render(1000);
  Assert.AreEqual(1, CountDecals(LScene, LWall));
  // same sort as the wall, added after it: drawn after it
  LWallAt := -1;
  LDecalAt := -1;
  for LIndex := 0 to High(LScene.DrawSurfs) do
    if LScene.DrawSurfs[LIndex].EntityHandle = LWall then
      if LScene.DrawSurfs[LIndex].IsDecal then
        LDecalAt := LIndex
      else
        LWallAt := LIndex;
  Assert.IsTrue((LWallAt >= 0) and (LDecalAt > LWallAt));
  // the decal of a material without decalInfo starts white (start 1 1 1 1, no depth fade on the wall)
  Assert.AreEqual(255, Integer(LScene.DrawSurfs[LDecalAt].DecalVerts[0].Color[0]));
  Assert.AreEqual(string(SDecal), string(LScene.DrawSurfs[LDecalAt].MaterialName));
end;

procedure TTestD3RenderDecals.DovrebbeTogliereLaDecalcomaniaSvanitaQuandoLaVistaPassaDallArea;
var
  LWall: Integer;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
begin
  LWall := AddWall(SWall, 100);
  ProjectOnWall(100);
  // 10 s of stay and 4 s of fade: at 13 s three quarters are gone (0.25 * 255 = 63.75), at 14001 ms all
  LScene := Render(13000);
  Assert.AreEqual(1, CountDecals(LScene, LWall));
  for LSurface in LScene.DrawSurfs do
    if LSurface.IsDecal then
      Assert.AreEqual(64, Integer(LSurface.DecalVerts[0].Color[0]));
  LScene := Render(14001);
  Assert.AreEqual(0, CountDecals(LScene, LWall));
  Assert.AreEqual(0, FDecals.DecalStats(LWall).Blocks);
end;

procedure TTestD3RenderDecals.DovrebbeTenereLeDecalcomanieSeIlModelloNonCambia;
var
  LWall: Integer;
  LParms: TD3RenderEntityParms;
begin
  LWall := AddWall(SWall, 100);
  ProjectOnWall(100);
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LWall, LParms));
  // the same model somewhere else: the marks move with the entity
  LParms.Origin := TIdVec3.Create(-4, 0, 0);
  FWorld.Defs.UpdateEntityDef(LWall, LParms);
  Assert.IsTrue(FDecals.DecalStats(LWall).Indexes > 0);
  // another model: they go
  LParms.Model := WallModel(SWall, 100);
  FWorld.Defs.UpdateEntityDef(LWall, LParms);
  Assert.AreEqual(0, FDecals.DecalStats(LWall).Blocks);
  // RemoveDecals frees them too
  ProjectOnWall(96);
  Assert.AreEqual(1, FDecals.DecalStats(LWall).Blocks);
  FDecals.RemoveDecals(LWall);
  Assert.AreEqual(0, FDecals.DecalStats(LWall).Blocks);
end;

procedure TTestD3RenderDecals.DovrebbeProiettareDueVolteSuUnEntitaInDueAree;
var
  LParms: TD3RenderEntityParms;
  LHandle, LSingle: Integer;
  LWinding: TArray<TGeoTexturedPoint>;
begin
  // two walls in one model, at x = 120 and x = 136: the bounds cross the portal at x = 128
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TwoWallsModel;
  LParms.Axis := TGeoMat3.Identity;
  LHandle := FWorld.Defs.AddEntityDef(LParms);
  Assert.AreEqual(2, Integer(Length(FWorld.Defs.EntityAreas(LHandle))));
  LWinding := [TGeoTexturedPoint.Make(TIdVec3.Create(140, 56, 24), 0, 0),
    TGeoTexturedPoint.Make(TIdVec3.Create(140, 72, 24), 1, 0),
    TGeoTexturedPoint.Make(TIdVec3.Create(140, 72, 40), 1, 1),
    TGeoTexturedPoint.Make(TIdVec3.Create(140, 56, 40), 0, 1)];
  FDecals.ProjectDecal(LHandle, LWinding, TIdVec3.Create(108, 64, 32), True, 4, SDecal, 0);
  LSingle := FDecals.DecalStats(LHandle).Indexes;
  Assert.IsTrue(LSingle > 0);
  FDecals.RemoveDecals(LHandle);
  // the projection touches areas 0 and 1 and the entity is in both: it gets the decal twice, as in the original
  // (ProjectDecalOntoWorld does not remember the entities it has done)
  FDecals.ProjectDecalOntoWorld(LWinding, TIdVec3.Create(108, 64, 32), True, 4, SDecal, 0);
  Assert.AreEqual(2 * LSingle, FDecals.DecalStats(LHandle).Indexes);
end;

procedure TTestD3RenderDecals.DovrebbeIgnorareIModelliDinamiciEMettereLOverlay;
var
  LHandle, LIndex, LFound: Integer;
  LParms: TD3RenderEntityParms;
  LAxes: TD3OverlayAxes;
  LScene: TD3SceneResult;
begin
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TCachedWall.Create(WallModel(SWall, 100));
  LParms.Axis := TGeoMat3.Identity;
  LHandle := FWorld.Defs.AddEntityDef(LParms);
  // a decal ignores the models made per entity
  ProjectOnWall(100);
  Assert.AreEqual(0, FDecals.DecalStats(LHandle).Blocks);

  // s = (y - 40) / 48, t = (z - 8) / 48: the whole wall
  LAxes[0] := TGeoPlane.Make(0, 1 / 48, 0, -40 / 48);
  LAxes[1] := TGeoPlane.Make(0, 0, 1 / 48, -8 / 48);
  FDecals.ProjectOverlay(LHandle, LAxes, SBlood);
  Assert.AreEqual(1, FDecals.DecalStats(LHandle).OverlaySurfaces);

  // the snapshot made before the overlay is kept until the entity changes, as in the original
  LScene := Render(0);
  LFound := 0;
  for LIndex := 0 to High(LScene.DrawSurfs) do
    if string(LScene.DrawSurfs[LIndex].MaterialName) = SBlood then
      Inc(LFound);
  Assert.AreEqual(0, LFound);
  LParms.ForceUpdate := True;
  FWorld.Defs.UpdateEntityDef(LHandle, LParms);
  LScene := Render(0);
  for LIndex := 0 to High(LScene.DrawSurfs) do
    if (string(LScene.DrawSurfs[LIndex].MaterialName) = SBlood) and (LScene.DrawSurfs[LIndex].EntityHandle = LHandle) then
    begin
      Inc(LFound);
      // the overlay surface comes after the one surface of the snapshot
      Assert.AreEqual(1, LScene.DrawSurfs[LIndex].SurfaceIndex);
    end;
  Assert.AreEqual(1, LFound);
end;

procedure TTestD3RenderDecals.DovrebbeDecidereLaGuiDellEntitaEQuellaGlobale;
var
  LScreen, LGlobal, LWithout: Integer;
  LParms: TD3RenderEntityParms;
  LScene: TD3SceneResult;
  LGui: TD3GuiSurface;
  LFound: Integer;
begin
  LScreen := AddWall(SScreen, 100);
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LScreen, LParms));
  LParms.Guis[0] := 'guis/screen.gui';
  FWorld.Defs.UpdateEntityDef(LScreen, LParms);
  LGlobal := AddWall(SGlobalScreen, 110);
  // a guisurf entity material on an entity without a gui and without a global gui: nothing
  LWithout := AddWall(SScreen, 120);
  LScene := Render(0);
  LFound := 0;
  for LGui in LScene.GuiSurfaces do
  begin
    Assert.AreNotEqual(LWithout, LGui.EntityHandle);
    Assert.IsFalse(LGui.NdcBounds.IsCleared);
    if LGui.EntityHandle = LScreen then
    begin
      Assert.AreEqual(1, LGui.EntityGui);
      Assert.AreEqual('guis/screen.gui', string(LGui.GuiName));
      Inc(LFound);
    end
    else if LGui.EntityHandle = LGlobal then
    begin
      Assert.AreEqual(0, LGui.EntityGui);
      Assert.AreEqual('guis/global.gui', string(LGui.GuiName));
      Inc(LFound);
    end;
  end;
  Assert.AreEqual(2, LFound);
end;

procedure TTestD3RenderDecals.DovrebbeDecidereLoSpecchioConLOcchioRiflesso;
var
  LPasses: TArray<TD3DrawPass>;
  LMirror: Integer;
  LScene: TD3SceneResult;
  LRequest: TD3SubviewRequest;
begin
  LMirror := AddWall(SMirror, 100);
  LScene := Render(0);
  Assert.AreEqual(1, Integer(Length(LScene.Subviews)));
  LRequest := LScene.Subviews[0];
  Assert.AreEqual(LMirror, LRequest.EntityHandle);
  Assert.IsTrue(LRequest.Kind = TD3SubviewKind.MirrorSurface);
  Assert.IsTrue(LRequest.IsMirror and LRequest.HasView);
  Assert.IsFalse(LRequest.ScissorRect.IsEmpty);
  // the eye (64, 64, 32) mirrored by the plane x = 100: (136, 64, 32), looking along -x
  Assert.AreEqual(136, LRequest.ViewOrigin.X, 0.001);
  Assert.AreEqual(64, LRequest.ViewOrigin.Y, 0.001);
  Assert.AreEqual(32, LRequest.ViewOrigin.Z, 0.001);
  Assert.AreEqual(-1, LRequest.ViewAxis.Rows[0].X, 0.001);
  // the flow starts 16 units in front of the centre of the mirror
  Assert.AreEqual(84, LRequest.InitialViewAreaOrigin.X, 0.001);
  // the clip plane: -x + 100
  Assert.AreEqual(-1, LRequest.ClipPlane.A, 0.001);
  Assert.AreEqual(100, LRequest.ClipPlane.D, 0.001);
  // the draw command of the subview comes before the passes of the view
  LPasses := TD3DrawViewPlan.Plan(LScene);
  Assert.IsTrue(LPasses[0].Kind = TD3DrawPassKind.SubviewView);
  Assert.AreEqual(0, LPasses[0].SubviewIndex);
  Assert.IsTrue(LPasses[1].Kind <> TD3DrawPassKind.SubviewView);
end;

procedure TTestD3RenderDecals.DovrebbeNonFareLoSpecchioGiratoDallaParteOpposta;
var
  LParms: TD3RenderEntityParms;
  LMirror: Integer;
begin
  LMirror := AddWall(SMirror, 100);
  // turned half round about z through x = 100: the mirror faces +x, away from the eye
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LMirror, LParms));
  LParms.Axis := TGeoMat3.Make(-1, 0, 0, 0, -1, 0, 0, 0, 1);
  LParms.Origin := TIdVec3.Create(200, 128, 0);
  FWorld.Defs.UpdateEntityDef(LMirror, LParms);
  Assert.AreEqual(0, Integer(Length(Render(0).Subviews)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderDecals);

end.
