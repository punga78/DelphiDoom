{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the guis drawn by the Doom 3 renderer                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.GuiModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Gui.Material.Intf, DelphiDoom.D3Render.GuiModel,
  DelphiDoom.Tests.D3Render.GuiFakes;

type
  /// <summary>
  ///   The gui model, the renderer seen by a gui, the texture space of a gui surface and R_RenderGuiSurf with fake
  ///   materials and guis (expected values made by hand; the parity with the C++ is TTestD3RenderGuiModelParity)
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderGuiModel = class
  strict private
    FMaterials: TD3FakeGuiMaterials;
    FMaterialsRef: IGuiMaterialLookup;
    FModel: TD3GuiModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeIniziareConUnaSuperficieBiancaVuotaDelMaterialeDiDefault;
    [Test]
    procedure DovrebbeIgnorareUnDisegnoSenzaMateriale;
    [Test]
    procedure DovrebbeTenereLaSuperficieSeIlColoreNonCambia;
    [Test]
    procedure DovrebbeCambiareIlColoreDellaSuperficieVuotaSenzaAprirneUnaNuova;
    [Test]
    procedure DovrebbePassareDalWindingAncheUnQuadDentroLoSchermo;
    [Test]
    procedure DovrebbeScartareUnRettangoloTuttoFuori;
    [Test]
    procedure DovrebbeEmettereSoloLeSuperficiConVertici;
    [Test]
    procedure IlDeviceContextDovrebbeRifiutareLeChiamateDiQuake3;
    [Test]
    procedure DovrebbeRifiutareUnModelloNil;
    [Test]
    procedure IlProdottoDovrebbeEssereGiustoAncheSeIlRisultatoEUnFattore;
    [Test]
    procedure GliAssiDovrebberoMandareLaSuperficieInZeroUno;
    [Test]
    procedure DovrebbeRifiutareUnIndiceFuoriDaiVertici;
    [Test]
    procedure IlRendererDovrebbeContareEFermarsiAlQuartoLivello;
    [Test]
    procedure LaSuperficieConCoordinateDovrebbeRifiutareNumeriDiversi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Models.Static.Types, DelphiDoom.Gui.Types, DelphiDoom.Gui.DeviceContext.Intf,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiModel.Types, DelphiDoom.D3Render.GuiModelDeviceContext,
  DelphiDoom.D3Render.MatrixProduct, DelphiDoom.D3Render.GuiSurfaceAxis, DelphiDoom.D3Render.GuiSurfaceRenderer,
  DelphiDoom.D3Render.RenderGui.Intf, DelphiDoom.D3Render.TexturedTriSurface, DelphiDoom.D3Render.Geometry.Types;

function Quad(const AX, AY, AW, AH: Single): TGuiQuad;
begin
  Result[0].Xyz := TIdVec3.Create(AX, AY, 0);
  Result[0].S := 0;
  Result[0].T := 0;
  Result[1].Xyz := TIdVec3.Create(AX + AW, AY, 0);
  Result[1].S := 1;
  Result[1].T := 0;
  Result[2].Xyz := TIdVec3.Create(AX + AW, AY + AH, 0);
  Result[2].S := 1;
  Result[2].T := 1;
  Result[3].Xyz := TIdVec3.Create(AX, AY + AH, 0);
  Result[3].S := 0;
  Result[3].T := 1;
end;

function Vert(const AX, AY, AZ, ASCoord, ATCoord: Single): TStaticDrawVert;
begin
  Result.Clear;
  Result.Xyz := TIdVec3.Create(AX, AY, AZ);
  Result.St := TIdVec2.Create(ASCoord, ATCoord);
end;

function Identity: TD3Matrix4;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result[0] := 1;
  Result[5] := 1;
  Result[10] := 1;
  Result[15] := 1;
end;

{ TTestD3RenderGuiModel }

procedure TTestD3RenderGuiModel.Setup;
begin
  FMaterials := TD3FakeGuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial('_default'));
end;

procedure TTestD3RenderGuiModel.TearDown;
begin
  FreeAndNil(FModel);
  FMaterialsRef := nil;
end;

procedure TTestD3RenderGuiModel.DovrebbeIniziareConUnaSuperficieBiancaVuotaDelMaterialeDiDefault;
begin
  Assert.AreEqual(1, FModel.NumSurfaces);
  Assert.AreEqual('_default', string(FModel.Surfaces[0].Material.GetName));
  Assert.AreEqual(Single(1), FModel.Surfaces[0].Color[0]);
  Assert.AreEqual(Single(1), FModel.Surfaces[0].Color[3]);
  Assert.AreEqual(0, FModel.Surfaces[0].NumVerts);
  Assert.AreEqual(0, FModel.NumVerts);
end;

procedure TTestD3RenderGuiModel.DovrebbeIgnorareUnDisegnoSenzaMateriale;
begin
  FModel.DrawStretchPic(10, 10, 20, 20, 0, 0, 1, 1, nil);
  FModel.DrawStretchTri(TIdVec2.Create(0, 0), TIdVec2.Create(1, 0), TIdVec2.Create(0, 1), TIdVec2.Create(0, 0),
    TIdVec2.Create(1, 0), TIdVec2.Create(0, 1), nil);
  Assert.AreEqual(0, FModel.NumVerts);
  Assert.AreEqual('_default', string(FModel.Surfaces[0].Material.GetName), 'the material is not changed either');
end;

procedure TTestD3RenderGuiModel.DovrebbeTenereLaSuperficieSeIlColoreNonCambia;
var
  LWhite: IGuiMaterial;
begin
  LWhite := FMaterials.FindMaterial('white');
  FModel.DrawStretchPic(10, 10, 20, 20, 0, 0, 1, 1, LWhite);
  FModel.SetColor(1, 1, 1, 1);
  FModel.DrawStretchPic(40, 10, 20, 20, 0, 0, 1, 1, LWhite);
  Assert.AreEqual(1, FModel.NumSurfaces);
  Assert.AreEqual(8, FModel.Surfaces[0].NumVerts);
  Assert.AreEqual(12, FModel.Surfaces[0].NumIndexes);
  // the indexes count from the first vertex of the surface: the second quad starts at 4
  Assert.AreEqual(7, FModel.Indexes[6]);
end;

procedure TTestD3RenderGuiModel.DovrebbeCambiareIlColoreDellaSuperficieVuotaSenzaAprirneUnaNuova;
begin
  FModel.SetColor(0.5, 0.25, 0, 1);
  Assert.AreEqual(1, FModel.NumSurfaces);
  Assert.AreEqual(Single(0.25), FModel.Surfaces[0].Color[1]);
  FModel.DrawStretchPic(10, 10, 20, 20, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
  FModel.SetColor(1, 1, 1, 1);
  Assert.AreEqual(2, FModel.NumSurfaces, 'a color after vertexes starts a surface');
  Assert.AreEqual('white', string(FModel.Surfaces[1].Material.GetName), 'with the material of the one before');
end;

procedure TTestD3RenderGuiModel.DovrebbePassareDalWindingAncheUnQuadDentroLoSchermo;
var
  LDevice: IGuiDeviceContext;
begin
  LDevice := TD3GuiModelDeviceContext.Create(FModel);
  LDevice.DrawStretchPic(Quad(10, 10, 100, 50), FMaterials.FindMaterial('white'), True);
  // two triangles of three new vertexes each (the original never shares them when it clips)
  Assert.AreEqual(6, FModel.NumVerts);
  Assert.AreEqual(6, FModel.NumIndexes);
  LDevice.DrawStretchPic(Quad(10, 10, 100, 50), FMaterials.FindMaterial('white'), False);
  Assert.AreEqual(10, FModel.NumVerts, 'without clipping the four vertexes are copied');
  // a quad half off the left edge: the part left of x = 0 goes away
  LDevice.DrawStretchPic(Quad(-50, 100, 100, 50), FMaterials.FindMaterial('white'), True);
  Assert.AreEqual(Single(0), FModel.Verts[10].Xyz.X);
  Assert.AreEqual(3, (LDevice as TD3GuiModelDeviceContext).DrawCalls, 'every quad drawn is counted');
end;

procedure TTestD3RenderGuiModel.DovrebbeScartareUnRettangoloTuttoFuori;
begin
  FModel.DrawStretchPic(-50, 10, 40, 40, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
  FModel.DrawStretchPic(10, 10, 0, 10, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
  Assert.AreEqual(0, FModel.NumVerts);
  // the material changes only when something is drawn
  Assert.AreEqual('_default', string(FModel.Surfaces[0].Material.GetName));
  FModel.DrawStretchPic(-10, 0, 20, 10, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
  Assert.AreEqual(Single(0.5), FModel.Verts[0].St.X, 'the texture follows the clipped edge');
end;

procedure TTestD3RenderGuiModel.DovrebbeEmettereSoloLeSuperficiConVertici;
var
  LEmitted: TArray<TD3GuiEmittedSurface>;
begin
  FModel.SetColor(0, 0, 0, 1);
  FModel.DrawStretchPic(10, 10, 20, 20, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
  FModel.SetColor(1, 0, 0, 1);
  FModel.DrawStretchPic(10, 10, 20, 20, 0, 0, 1, 1, FMaterials.FindMaterial('font'));
  FModel.SetColor(0, 1, 0, 1);
  Assert.AreEqual(3, FModel.NumSurfaces);
  LEmitted := FModel.EmitToView(Identity, Identity, True);
  Assert.AreEqual(2, Integer(Length(LEmitted)));
  Assert.AreEqual('font', string(LEmitted[1].Material.GetName));
  Assert.AreEqual(Single(1), LEmitted[1].ShaderParms[0]);
  Assert.AreEqual(4, Integer(Length(LEmitted[1].Verts)));
  Assert.AreEqual(3, LEmitted[1].Indexes[0], 'the indexes of a surface start from its own first vertex');
  Assert.IsTrue(LEmitted[1].WeaponDepthHack);
end;

procedure TTestD3RenderGuiModel.IlDeviceContextDovrebbeRifiutareLeChiamateDiQuake3;
var
  LDevice: IGuiDeviceContext;
  LColor: TGuiColor;
begin
  LDevice := TD3GuiModelDeviceContext.Create(FModel);
  FillChar(LColor, SizeOf(LColor), 0);
  Assert.WillRaise(
    procedure
    begin
      LDevice.SetColor(LColor);
    end, ED3RenderException);
  Assert.WillRaise(
    procedure
    begin
      LDevice.TextWidth('abc', 1, 0);
    end, ED3RenderException);
  LDevice.SetColor(TIdVec4.Create(0.5, 0.5, 0.5, 1));
  Assert.AreEqual(Single(0.5), FModel.Surfaces[0].Color[0], 'the color of Doom 3 goes to the model');
end;

procedure TTestD3RenderGuiModel.DovrebbeRifiutareUnModelloNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GuiModelDeviceContext.Create(nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3GuiSurfaceRenderer.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3RenderGuiModel.IlProdottoDovrebbeEssereGiustoAncheSeIlRisultatoEUnFattore;
var
  LMatrix, LTranslation: TD3Matrix4;
begin
  LMatrix := Identity;
  LMatrix[0] := 2;
  LTranslation := Identity;
  LTranslation[12] := 10;
  LMatrix := TD3MatrixProduct.Multiply(LMatrix, LTranslation);
  Assert.AreEqual(Single(2), LMatrix[0]);
  Assert.AreEqual(Single(10), LMatrix[12]);
  Assert.AreEqual(Single(1), LMatrix[15]);
end;

procedure TTestD3RenderGuiModel.GliAssiDovrebberoMandareLaSuperficieInZeroUno;
var
  LVerts: TArray<TStaticDrawVert>;
  LOrigin: TGeoVec3;
  LAxis: TD3GuiTextureAxis;
begin
  // a wall in the plane x = 100, 64 wide and 48 high, with st from 0 to 1
  LVerts := [Vert(100, -32, 64, 0, 0), Vert(100, 32, 64, 1, 0), Vert(100, 32, 16, 1, 1), Vert(100, -32, 16, 0, 1)];
  LOrigin := TGeoVec3.Make(0, 0, 0);
  TD3GuiSurfaceAxis.SurfaceToTextureAxis(LVerts, [0, 1, 2, 0, 2, 3], LOrigin, LAxis);
  Assert.AreEqual(Single(100), LOrigin.X);
  Assert.AreEqual(Single(-32), LOrigin.Y);
  Assert.AreEqual(Single(64), LOrigin.Z);
  Assert.AreEqual(Single(64), LAxis[0].Y, 'S goes along y');
  Assert.AreEqual(Single(-48), LAxis[1].Z, 'T goes down z');
  // a first triangle with no area in texture space gives zero axes and keeps the origin
  LVerts := [Vert(0, 0, 0, 0.5, 0.5), Vert(10, 0, 0, 0.5, 0.5), Vert(0, 10, 0, 1, 1)];
  LOrigin := TGeoVec3.Make(7, 7, 7);
  TD3GuiSurfaceAxis.SurfaceToTextureAxis(LVerts, [0, 1, 2], LOrigin, LAxis);
  Assert.AreEqual(Single(0), LAxis[0].X);
  Assert.AreEqual(Single(0), LAxis[2].Z);
  Assert.AreEqual(Single(7), LOrigin.X);
end;

procedure TTestD3RenderGuiModel.DovrebbeRifiutareUnIndiceFuoriDaiVertici;
var
  LVerts: TArray<TStaticDrawVert>;
begin
  LVerts := [Vert(0, 0, 0, 0, 0), Vert(10, 0, 0, 1, 0)];
  Assert.WillRaise(
    procedure
    var
      LOrigin: TGeoVec3;
      LAxis: TD3GuiTextureAxis;
    begin
      LOrigin := TGeoVec3.Make(0, 0, 0);
      TD3GuiSurfaceAxis.SurfaceToTextureAxis(LVerts, [0, 1, 2], LOrigin, LAxis);
    end, ED3RenderException);
end;

procedure TTestD3RenderGuiModel.IlRendererDovrebbeContareEFermarsiAlQuartoLivello;
var
  LRenderer: TD3GuiSurfaceRenderer;
  LGui: TD3FakeRenderGui;
  LGuiRef: ID3RenderGui;
  LVerts: TArray<TStaticDrawVert>;
  LEmitted: TArray<TD3GuiEmittedSurface>;
begin
  LVerts := [Vert(0, 0, 0, 0, 0), Vert(10, 0, 0, 1, 0), Vert(0, 10, 0, 0, 1)];
  LGui := TD3FakeRenderGui.Create(
    procedure(ATime: Integer)
    begin
      FModel.DrawStretchPic(0, 0, 640, 480, 0, 0, 1, 1, FMaterials.FindMaterial('white'));
    end);
  LGuiRef := LGui;
  LRenderer := TD3GuiSurfaceRenderer.Create(FModel);
  try
    LEmitted := LRenderer.Render(LGuiRef, LVerts, [0, 1, 2], Identity, Identity, False, 1234);
    Assert.AreEqual(1, Integer(Length(LEmitted)));
    Assert.AreEqual(1, LRenderer.GuiSurfaces);
    Assert.AreEqual(0, LRenderer.RecursionLevel);
    Assert.AreEqual(1234, LGui.Times[0], 'the gui is drawn at the time of the view');
    Assert.AreEqual(0, FModel.NumVerts, 'the model is cleared after the gui');
    LRenderer.RecursionLevel := D3_MAX_GUI_RECURSION;
    Assert.AreEqual(0, Integer(Length(LRenderer.Render(LGuiRef, LVerts, [0, 1, 2], Identity, Identity, False, 1))));
    LRenderer.RecursionLevel := 0;
    LRenderer.SkipGuiShaders := True;
    Assert.AreEqual(0, Integer(Length(LRenderer.Render(LGuiRef, LVerts, [0, 1, 2], Identity, Identity, False, 1))));
    Assert.AreEqual(1, LRenderer.GuiSurfaces, 'nothing drawn is not counted');
    Assert.AreEqual(1, LGui.Times.Count);
  finally
    LRenderer.Free;
  end;
end;

procedure TTestD3RenderGuiModel.LaSuperficieConCoordinateDovrebbeRifiutareNumeriDiversi;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3TexturedTriSurface.Create([TGeoVec3.Make(0, 0, 0)], [], [], [], [], False).Free;
    end, EArgumentException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderGuiModel);

end.
