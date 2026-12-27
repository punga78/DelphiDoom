{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the views of the subviews of the render world          }
{                                                                              }
{  The four rooms of TD3RenderSample with walls that are mirrors, remote       }
{  cameras or xray screens: the view of every subview made in the same frame   }
{  (R_RenderView of the subview, recursively), the superView chain that stops  }
{  two facing mirrors, a stage rendered once per frame and its crop, the       }
{  remote camera of an entity and the entities of an xray view. The expected   }
{  values are derived by hand from the source (tr_subview.cpp, tr_main.cpp,    }
{  tr_light.cpp, RenderSystem.cpp).                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.Subviews;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.Tests.D3Render.FakeMaterials;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderSubviews = class
  strict private
    FMaterialsObject: TD3FakeMaterials;
    FMaterials: IInterface;
    FWorld: ID3RenderWorld;
    FScenes: ID3RenderScenes;
    function Render: TD3SceneResult;
    function AddWall(const AMaterial: AnsiString; const AX: Single; const AFacingPlusX: Boolean): Integer;
    procedure AddStageMaterial(const AName: AnsiString; const AKind: TD3SubviewKind);
    class function CountEntity(const AScene: TD3SceneResult; const AHandle: Integer): Integer; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFareLaVistaDelloSpecchioNelloStessoFotogramma;
    [Test]
    procedure DovrebbeFermareGliSpecchiAffacciatiConLaCatenaDelleViste;
    [Test]
    procedure DovrebbeRifareLoStadioNellaVistaFigliaMaNonDueVolteNellaStessaVista;
    [Test]
    procedure DovrebbeRitagliareLaVistaDelloStadioAllaSuaImmagine;
    [Test]
    procedure DovrebbeVedereDallaCameraRemotaSoloSeLEntitaNeHaUna;
    [Test]
    procedure DovrebbeMostrareLeEntitaXraySoloNellaVistaXray;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.TriSurface,
  DelphiDoom.D3Render.SurfaceModel, DelphiDoom.D3Render.DrawPass.Types, DelphiDoom.D3Render.DrawViewPlan,
  DelphiDoom.Tests.D3Render.Sample;

const
  SWall = 'textures/wall';
  SMirror = 'textures/mirror';
  SMirrorStage = 'textures/mirrorstage';
  SRemote = 'textures/camera';
  SXray = 'textures/xray';
  STAGE_SIZE = 256;

// a quad at x, y 40 .. 88, z 8 .. 56, with its triangles, facing -x or +x
function WallModel(const AMaterial: AnsiString; const AX: Single; const AFacingPlusX: Boolean): ID3RenderModel;
var
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
  LTri: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TIdVec3.Create(AX, 40, 8), TIdVec3.Create(AX, 40, 56), TIdVec3.Create(AX, 88, 8),
    TIdVec3.Create(AX, 88, 56)];
  if AFacingPlusX then
    LIndexes := [0, 1, 2, 2, 1, 3]
  else
    LIndexes := [0, 2, 1, 2, 3, 1];
  LTri := TD3TriSurface.Create(LVerts, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := AMaterial;
  LSurface.Bounds := LTri.Bounds;
  LSurface.NumIndexes := 6;
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create('wall', [LSurface], [LTri]);
end;

{ TTestD3RenderSubviews }

procedure TTestD3RenderSubviews.Setup;
var
  LFiles: IIdLibFileSystem;
  LInfo: TD3MaterialInfo;
begin
  FMaterialsObject := TD3FakeMaterials.Create;
  FMaterials := FMaterialsObject as ID3RenderMaterials;
  LInfo := TD3FakeMaterials.Info(SMirror, D3_SS_SUBVIEW, TD3MaterialCoverage.Opaque);
  LInfo.HasSubview := True;
  FMaterialsObject.SetMaterial(LInfo);
  AddStageMaterial(SMirrorStage, TD3SubviewKind.MirrorRender);
  AddStageMaterial(SRemote, TD3SubviewKind.RemoteRender);
  AddStageMaterial(SXray, TD3SubviewKind.XRayRender);
  LFiles := TD3RenderSample.Files;
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil, FMaterialsObject as ID3RenderMaterials);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(FWorld, ID3RenderScenes, FScenes));
end;

procedure TTestD3RenderSubviews.TearDown;
begin
  FScenes := nil;
  FWorld := nil;
  FMaterials := nil;
  FMaterialsObject := nil;
end;

procedure TTestD3RenderSubviews.AddStageMaterial(const AName: AnsiString; const AKind: TD3SubviewKind);
var
  LInfo: TD3MaterialInfo;
begin
  // an opaque material with one stage that renders a view into an image of 256 by 256
  LInfo := TD3FakeMaterials.Info(AName, 2, TD3MaterialCoverage.Opaque);
  LInfo.HasSubview := True;
  LInfo.SubviewStages := [TD3SubviewStage.Make(AKind, 0, STAGE_SIZE, STAGE_SIZE)];
  FMaterialsObject.SetMaterial(LInfo);
end;

function TTestD3RenderSubviews.Render: TD3SceneResult;
begin
  // low over the floor of area 0, looking along +x
  Result := FScenes.RenderScene(TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0));
end;

function TTestD3RenderSubviews.AddWall(const AMaterial: AnsiString; const AX: Single;
  const AFacingPlusX: Boolean): Integer;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := WallModel(AMaterial, AX, AFacingPlusX);
  LParms.Axis := TIdMat3.Identity;
  Result := FWorld.Defs.AddEntityDef(LParms);
end;

class function TTestD3RenderSubviews.CountEntity(const AScene: TD3SceneResult; const AHandle: Integer): Integer;
var
  LSurface: TD3DrawSurf;
begin
  Result := 0;
  for LSurface in AScene.DrawSurfs do
    if LSurface.EntityHandle = AHandle then
      Inc(Result);
end;

procedure TTestD3RenderSubviews.DovrebbeFareLaVistaDelloSpecchioNelloStessoFotogramma;
var
  LScene, LMirrored: TD3SceneResult;
  LPasses: TArray<TD3DrawPass>;
begin
  AddWall(SMirror, 100, False);
  LScene := Render;
  Assert.IsFalse(LScene.RenderView.IsSubview);
  Assert.IsFalse(LScene.RenderView.IsMirror, 'assi destrorsi: nessuno specchio');
  Assert.AreEqual(1, Integer(Length(LScene.Subviews)));
  Assert.AreEqual(0, LScene.Subviews[0].SceneIndex);
  Assert.AreEqual(1, Integer(Length(LScene.SubviewScenes)));
  LMirrored := LScene.SubviewScenes[0];
  // the view of the mirror: the mirrored eye, viewID 0, the clip plane, the scissor of the surface
  Assert.IsTrue(LMirrored.RenderView.IsSubview);
  Assert.IsTrue(LMirrored.RenderView.IsMirror);
  Assert.IsTrue(LMirrored.RenderView.HasClipPlane);
  Assert.AreEqual(Double(100), Double(LMirrored.RenderView.ClipPlane.D), 0.001);
  Assert.AreEqual(0, LMirrored.RenderView.ViewId);
  Assert.AreEqual(Double(136), Double(LMirrored.RenderView.ViewOrigin.X), 0.001);
  Assert.IsTrue(LMirrored.RenderView.HasScissor);
  Assert.AreEqual(Integer(LScene.Subviews[0].ScissorRect.X1), Integer(LMirrored.RenderView.Scissor.X1));
  Assert.AreEqual(Integer(LScene.Subviews[0].ScissorRect.X2), Integer(LMirrored.RenderView.Scissor.X2));
  // the same viewport as the view
  Assert.AreEqual(639, Integer(LMirrored.RenderView.Viewport.X2));
  // the flow starts in area 0, 16 units in front of the mirror: the floor of area 0 is drawn in the mirror
  Assert.AreEqual(0, LMirrored.View.AreaNum);
  Assert.IsTrue(Length(LMirrored.View.Areas) >= 1);
  Assert.IsTrue(Length(LMirrored.DrawSurfs) >= 1);
  // the back of the mirror is culled in its own view: no deeper view
  Assert.AreEqual(0, Integer(Length(LMirrored.SubviewScenes)));
  // the draw command of the subview comes first
  LPasses := TD3DrawViewPlan.Plan(LScene);
  Assert.IsTrue(LPasses[0].Kind = TD3DrawPassKind.SubviewView);
end;

procedure TTestD3RenderSubviews.DovrebbeFermareGliSpecchiAffacciatiConLaCatenaDelleViste;
var
  LFront, LBack: Integer;
  LScene, LFirst, LSecond: TD3SceneResult;
begin
  LFront := AddWall(SMirror, 100, False);
  LBack := AddWall(SMirror, 20, True);
  LScene := Render;
  // the eye at x = 64 looks along +x: only the mirror at x = 100 is in view
  Assert.AreEqual(1, Integer(Length(LScene.SubviewScenes)));
  Assert.AreEqual(LFront, LScene.Subviews[0].EntityHandle);
  // in it, from x = 136 along -x, the mirror at x = 20 faces the eye
  LFirst := LScene.SubviewScenes[0];
  Assert.AreEqual(1, Integer(Length(LFirst.SubviewScenes)));
  Assert.AreEqual(LBack, LFirst.Subviews[0].EntityHandle);
  // mirrored again: the eye at 2 * 20 - 136 = -96, along +x, not a mirror any more
  LSecond := LFirst.SubviewScenes[0];
  Assert.AreEqual(Double(-96), Double(LSecond.RenderView.ViewOrigin.X), 0.001);
  Assert.IsFalse(LSecond.RenderView.IsMirror);
  // the first mirror faces this eye, but the view is already seen through it: no subview (superView chain)
  Assert.IsTrue(CountEntity(LSecond, LFront) >= 1, 'il primo specchio e'' disegnato');
  Assert.AreEqual(0, Integer(Length(LSecond.Subviews)));
  Assert.AreEqual(0, Integer(Length(LSecond.SubviewScenes)));
end;

procedure TTestD3RenderSubviews.DovrebbeRifareLoStadioNellaVistaFigliaMaNonDueVolteNellaStessaVista;
var
  LScene, LFirst: TD3SceneResult;
begin
  // two walls of the same material with a mirrorRenderMap stage in view, and one behind the eye facing it
  AddWall(SMirrorStage, 100, False);
  AddWall(SMirrorStage, 120, False);
  AddWall(SMirrorStage, 20, True);
  LScene := Render;
  // both walls in view ask for the stage; the first renders it, the second finds it rendered in this frame
  Assert.AreEqual(2, Integer(Length(LScene.Subviews)));
  Assert.AreEqual(0, LScene.Subviews[0].SceneIndex);
  Assert.AreEqual(-1, LScene.Subviews[1].SceneIndex);
  Assert.AreEqual(1, Integer(Length(LScene.SubviewScenes)));
  // inside the view of the stage the third wall asks for it again: dynamicFrameCount is set after the view, so it
  // is rendered once more there
  LFirst := LScene.SubviewScenes[0];
  Assert.IsTrue(Length(LFirst.Subviews) >= 1);
  Assert.AreEqual(1, Integer(Length(LFirst.SubviewScenes)));
end;

procedure TTestD3RenderSubviews.DovrebbeRitagliareLaVistaDelloStadioAllaSuaImmagine;
var
  LScene, LFirst, LSecond: TD3SceneResult;
begin
  AddWall(SMirrorStage, 100, False);
  AddWall(SMirrorStage, 20, True);
  LScene := Render;
  LFirst := LScene.SubviewScenes[0];
  // the crop of an image of 256 by 256 in a window of 640 by 480: 256 by 256 pixels
  Assert.AreEqual(0, Integer(LFirst.RenderView.Viewport.X1));
  Assert.AreEqual(255, Integer(LFirst.RenderView.Viewport.X2));
  Assert.AreEqual(0, Integer(LFirst.RenderView.Viewport.Y1));
  Assert.AreEqual(255, Integer(LFirst.RenderView.Viewport.Y2));
  Assert.IsFalse(LFirst.RenderView.HasScissor);
  Assert.IsTrue(LFirst.RenderView.IsMirror);
  // in that crop the image is 256 * 256 / 640 = 102.4 by 256 * 256 / 480 = 136.5 pixels: rounded down to 64 by 128
  LSecond := LFirst.SubviewScenes[0];
  Assert.AreEqual(63, Integer(LSecond.RenderView.Viewport.X2));
  Assert.AreEqual(127, Integer(LSecond.RenderView.Viewport.Y2));
end;

procedure TTestD3RenderSubviews.DovrebbeVedereDallaCameraRemotaSoloSeLEntitaNeHaUna;
var
  LCamera, LBlind: Integer;
  LParms: TD3RenderEntityParms;
  LScene, LRemote: TD3SceneResult;
  LIndex: Integer;
begin
  LBlind := AddWall(SRemote, 100, False);
  LScene := Render;
  // no remoteRenderView: no view, and the stage is not marked
  Assert.AreEqual(1, Integer(Length(LScene.Subviews)));
  Assert.IsFalse(LScene.Subviews[0].HasView);
  Assert.AreEqual(0, Integer(Length(LScene.SubviewScenes)));

  LCamera := AddWall(SRemote, 120, False);
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LCamera, LParms));
  LParms.HasRemoteView := True;
  LParms.RemoteView := TD3RenderSample.View(TIdVec3.Create(300, 64, 64), 180);
  LParms.RemoteView.FovX := 120;
  LParms.RemoteView.FovY := 120;
  FWorld.Defs.UpdateEntityDef(LCamera, LParms);
  LScene := Render;
  Assert.AreEqual(1, Integer(Length(LScene.SubviewScenes)));
  for LIndex := 0 to High(LScene.Subviews) do
    if LScene.Subviews[LIndex].EntityHandle = LBlind then
      Assert.AreEqual(-1, LScene.Subviews[LIndex].SceneIndex)
    else
      Assert.AreEqual(0, LScene.Subviews[LIndex].SceneIndex);
  LRemote := LScene.SubviewScenes[0];
  // the eye of the camera, not mirrored, in area 2, the crop of the image
  Assert.AreEqual(Double(300), Double(LRemote.RenderView.ViewOrigin.X), 0.001);
  Assert.AreEqual(Double(120), Double(LRemote.RenderView.FovX), 0.001);
  Assert.IsFalse(LRemote.RenderView.IsMirror);
  Assert.IsFalse(LRemote.RenderView.HasClipPlane);
  Assert.AreEqual(255, Integer(LRemote.RenderView.Viewport.X2));
  Assert.AreEqual(2, LRemote.View.AreaNum);
end;

procedure TTestD3RenderSubviews.DovrebbeMostrareLeEntitaXraySoloNellaVistaXray;
var
  LHidden, LNormal: Integer;
  LParms: TD3RenderEntityParms;
  LScene, LXray: TD3SceneResult;
begin
  AddWall(SXray, 100, False);
  // xrayIndex 2: only in the xray view; xrayIndex 1: only in the normal one
  LHidden := AddWall(SWall, 110, False);
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LHidden, LParms));
  LParms.XrayIndex := 2;
  FWorld.Defs.UpdateEntityDef(LHidden, LParms);
  LNormal := AddWall(SWall, 120, False);
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LNormal, LParms));
  LParms.XrayIndex := 1;
  FWorld.Defs.UpdateEntityDef(LNormal, LParms);

  LScene := Render;
  Assert.AreEqual(0, CountEntity(LScene, LHidden));
  Assert.AreEqual(1, CountEntity(LScene, LNormal));
  Assert.AreEqual(1, Integer(Length(LScene.SubviewScenes)));
  LXray := LScene.SubviewScenes[0];
  Assert.IsTrue(LXray.RenderView.IsXraySubview);
  // a copy of the view: the same eye, not a mirror (its flag xor itself)
  Assert.AreEqual(Double(64), Double(LXray.RenderView.ViewOrigin.X), 0.001);
  Assert.IsFalse(LXray.RenderView.IsMirror);
  Assert.AreEqual(1, CountEntity(LXray, LHidden));
  Assert.AreEqual(0, CountEntity(LXray, LNormal));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderSubviews);

end.
