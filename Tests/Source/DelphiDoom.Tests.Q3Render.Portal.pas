{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - TQ3PortalView without  }
{  a world: the math of the mirror, the plane of a poly, the portal entity and  }
{  the cases that give no view (values worked out by hand on tr_main.c)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Portal;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Collision.Q3.Types, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.View.Portal;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3PortalView = class
  strict private
    FShaders: IQ3ShaderTable;
    FPortal: TQ3PortalView;
    FPolys: TArray<TQ3ScenePoly>;
    FView: TQ3FrontViewParms;
    FRefDef: TQ3RefDef;
    procedure MakePortal(const ASettings: TQ3RenderSettings);
    function PolySurface: TQ3DrawSurf;
    function MirrorEntity(const AOrigin: TQ3Vec3): TQ3RefEntity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlPianoDiUnPoligonoDovrebbeVenireDaiPrimiTrePunti;
    [Test]
    procedure UnaSuperficieSenzaPianoDovrebbeDareLAsseX;
    [Test]
    procedure LoSpecchioDovrebbeRiflettereIlPuntoSulPiano;
    [Test]
    procedure SenzaEntitaVicinaNonDovrebbeEsserciUnaVista;
    [Test]
    procedure UnEntitaConLeDueOriginiUgualiDovrebbeEssereUnoSpecchio;
    [Test]
    procedure UnaVistaGiaNelPortaleNonDovrebbeDarneUnAltra;
    [Test]
    procedure ConRNoPortalsNonDovrebbeEsserciUnaVista;
    [Test]
    procedure UnPoligonoNonHaPuntiEDovrebbeEssereFuoriSchermo;
    [Test]
    procedure IlPianoDiTaglioDovrebbeEssereNelleCoordinateDellOcchio;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Q3Shader.Types, DelphiDoom.Q3Render.View.Setup;

type
  /// <summary>Every shader is the portal shader with a range of 256 (sorted index 1)</summary>
  TPortalOnlyShaders = class(TInterfacedObject, IQ3ShaderTable)
  public
    function FindShader(const AName: AnsiString; ALightmapIndex: Integer; AMipRawImage: Boolean = True): Integer;
    function GetEntry(AIndex: Integer): TQ3ShaderEntry;
    function SortedIndexOf(AIndex: Integer): Integer;
    function GetSortedEntry(ASortedIndex: Integer): TQ3ShaderEntry;
    function GetSortedShader(ASortedIndex: Integer): Integer;
    function Count: Integer;
    procedure SetLightmapCount(ACount: Integer);
    function GetLightmapCount: Integer;
  end;

function TPortalOnlyShaders.FindShader(const AName: AnsiString; ALightmapIndex: Integer;
  AMipRawImage: Boolean): Integer;
begin
  Result := 1;
end;

function TPortalOnlyShaders.GetEntry(AIndex: Integer): TQ3ShaderEntry;
begin
  Result := Default(TQ3ShaderEntry);
  Result.Data.Sort := SS_PORTAL;
  Result.Data.PortalRange := 256;
  Result.SortedIndex := 1;
end;

function TPortalOnlyShaders.SortedIndexOf(AIndex: Integer): Integer;
begin
  Result := 1;
end;

function TPortalOnlyShaders.GetSortedEntry(ASortedIndex: Integer): TQ3ShaderEntry;
begin
  Result := GetEntry(1);
end;

function TPortalOnlyShaders.GetSortedShader(ASortedIndex: Integer): Integer;
begin
  Result := 1;
end;

function TPortalOnlyShaders.Count: Integer;
begin
  Result := 2;
end;

procedure TPortalOnlyShaders.SetLightmapCount(ACount: Integer);
begin
end;

function TPortalOnlyShaders.GetLightmapCount: Integer;
begin
  Result := 0;
end;

function Vec(AX, AY, AZ: Single): TQ3Vec3;
begin
  Result[0] := AX;
  Result[1] := AY;
  Result[2] := AZ;
end;

procedure TTestQ3PortalView.Setup;
var
  LIndex: Integer;
begin
  FShaders := TPortalOnlyShaders.Create;
  MakePortal(TQ3RenderSettings.Defaults);
  // a square in the plane x = 100, its normal towards -x (the order of PlaneFromPoints: (c - a) x (b - a))
  SetLength(FPolys, 1);
  SetLength(FPolys[0].Verts, 4);
  FPolys[0].Verts[0].Xyz := Vec(100, -50, -50);
  FPolys[0].Verts[1].Xyz := Vec(100, 50, -50);
  FPolys[0].Verts[2].Xyz := Vec(100, 50, 50);
  FPolys[0].Verts[3].Xyz := Vec(100, -50, 50);
  // a viewer in the origin looking down +x
  FView := Default(TQ3FrontViewParms);
  FView.Orientation.Axis[0] := Vec(1, 0, 0);
  FView.Orientation.Axis[1] := Vec(0, 1, 0);
  FView.Orientation.Axis[2] := Vec(0, 0, 1);
  FView.ViewportWidth := 640;
  FView.ViewportHeight := 480;
  FView.FovX := 90;
  FView.FovY := 73.739795;
  FRefDef := Default(TQ3RefDef);
  FRefDef.FovX := FView.FovX;
  FRefDef.FovY := FView.FovY;
  for LIndex := 0 to 2 do
    FRefDef.ViewAxis[LIndex] := FView.Orientation.Axis[LIndex];
end;

procedure TTestQ3PortalView.TearDown;
begin
  FreeAndNil(FPortal);
  FShaders := nil;
end;

procedure TTestQ3PortalView.MakePortal(const ASettings: TQ3RenderSettings);
begin
  FreeAndNil(FPortal);
  FPortal := TQ3PortalView.Create(nil, FShaders, ASettings);
end;

function TTestQ3PortalView.PolySurface: TQ3DrawSurf;
begin
  Result := Default(TQ3DrawSurf);
  Result.Surface.Kind := skPoly;
  Result.Surface.Index := 0;
  // sorted index 1, the world entity
  Result.Sort := (Cardinal(1) shl Q3_QSORT_SHADERNUM_SHIFT) or (Cardinal(Q3_ENTITYNUM_WORLD) shl
    Q3_QSORT_ENTITYNUM_SHIFT);
end;

function TTestQ3PortalView.MirrorEntity(const AOrigin: TQ3Vec3): TQ3RefEntity;
begin
  Result := Default(TQ3RefEntity);
  Result.ReType := RT_PORTALSURFACE;
  Result.Origin := AOrigin;
  Result.OldOrigin := AOrigin;
end;

procedure TTestQ3PortalView.IlPianoDiUnPoligonoDovrebbeVenireDaiPrimiTrePunti;
var
  LPlane: TQ3Plane;
begin
  LPlane := FPortal.PlaneForSurface(PolySurface.Surface, FPolys);
  Assert.AreEqual(Single(-1), LPlane.Normal[0]);
  Assert.AreEqual(Single(0), LPlane.Normal[1]);
  Assert.AreEqual(Single(0), LPlane.Normal[2]);
  Assert.AreEqual(Single(-100), LPlane.Dist);
end;

procedure TTestQ3PortalView.UnaSuperficieSenzaPianoDovrebbeDareLAsseX;
var
  LSurface: TQ3SurfaceRef;
  LPlane: TQ3Plane;
begin
  LSurface := Default(TQ3SurfaceRef);
  LSurface.Kind := skMd3;
  LPlane := FPortal.PlaneForSurface(LSurface, FPolys);
  Assert.AreEqual(Single(1), LPlane.Normal[0]);
  Assert.AreEqual(Single(0), LPlane.Dist);
end;

procedure TTestQ3PortalView.LoSpecchioDovrebbeRiflettereIlPuntoSulPiano;
var
  LSurface, LCamera: TQ3PortalOrientation;
  LMirrored: TQ3Vec3;
begin
  // the plane x = 100 seen as a mirror: the surface axis 0 is +x, the camera axis 0 is -x
  LSurface := Default(TQ3PortalOrientation);
  LSurface.Origin := Vec(100, 0, 0);
  LSurface.Axis[0] := Vec(1, 0, 0);
  LSurface.Axis[1] := Vec(0, 1, 0);
  LSurface.Axis[2] := Vec(0, 0, 1);
  LCamera := LSurface;
  LCamera.Axis[0] := Vec(-1, 0, 0);
  LMirrored := TQ3PortalView.MirrorPoint(Vec(40, 5, -7), LSurface, LCamera);
  Assert.AreEqual(Single(160), LMirrored[0]);
  Assert.AreEqual(Single(5), LMirrored[1]);
  Assert.AreEqual(Single(-7), LMirrored[2]);
  LMirrored := TQ3PortalView.MirrorVector(Vec(1, 0, 0), LSurface, LCamera);
  Assert.AreEqual(Single(-1), LMirrored[0]);
  Assert.AreEqual(Single(0), LMirrored[1]);
end;

procedure TTestQ3PortalView.SenzaEntitaVicinaNonDovrebbeEsserciUnaVista;
var
  LSurface, LCamera: TQ3PortalOrientation;
  LPvs: TQ3Vec3;
  LMirror: Boolean;
begin
  // 65 units from the plane: farther than the 64 of the C
  Assert.IsFalse(FPortal.GetPortalOrientations(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(35, 0, 0))], FPolys, LSurface, LCamera, LPvs, LMirror));
  Assert.IsFalse(FPortal.IsMirror(PolySurface, Q3_ENTITYNUM_WORLD, FView, [MirrorEntity(Vec(35, 0, 0))], FPolys));
end;

procedure TTestQ3PortalView.UnEntitaConLeDueOriginiUgualiDovrebbeEssereUnoSpecchio;
var
  LSurface, LCamera: TQ3PortalOrientation;
  LPvs: TQ3Vec3;
  LMirror: Boolean;
begin
  Assert.IsTrue(FPortal.GetPortalOrientations(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(104, 0, 0))], FPolys, LSurface, LCamera, LPvs, LMirror));
  Assert.IsTrue(LMirror);
  // the origin of the surface is normal * dist: (-1, 0, 0) * -100
  Assert.AreEqual(Single(100), LSurface.Origin[0]);
  Assert.AreEqual(Single(1), LCamera.Axis[0][0]);
  Assert.AreEqual(Single(104), LPvs[0]);
  Assert.IsTrue(FPortal.IsMirror(PolySurface, Q3_ENTITYNUM_WORLD, FView, [MirrorEntity(Vec(104, 0, 0))], FPolys));
end;

procedure TTestQ3PortalView.UnaVistaGiaNelPortaleNonDovrebbeDarneUnAltra;
var
  LNewView: TQ3FrontViewParms;
begin
  FView.IsPortal := True;
  Assert.IsFalse(FPortal.MirrorViewBySurface(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(104, 0, 0))], FPolys, LNewView));
  Assert.AreEqual(1, FPortal.Stats.Recursive);
end;

procedure TTestQ3PortalView.ConRNoPortalsNonDovrebbeEsserciUnaVista;
var
  LSettings: TQ3RenderSettings;
  LNewView: TQ3FrontViewParms;
begin
  LSettings := TQ3RenderSettings.Defaults;
  LSettings.NoPortals := True;
  MakePortal(LSettings);
  Assert.IsFalse(FPortal.MirrorViewBySurface(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(104, 0, 0))], FPolys, LNewView));
  Assert.AreEqual(1, FPortal.Stats.Disabled);
  LSettings.NoPortals := False;
  LSettings.FastSky := True;
  MakePortal(LSettings);
  Assert.IsFalse(FPortal.MirrorViewBySurface(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(104, 0, 0))], FPolys, LNewView));
  Assert.AreEqual(1, FPortal.Stats.Disabled);
end;

procedure TTestQ3PortalView.UnPoligonoNonHaPuntiEDovrebbeEssereFuoriSchermo;
var
  LNewView: TQ3FrontViewParms;
begin
  // RB_SurfacePolychain is not run here: tess stays empty and the C rejects an empty tess
  Assert.IsTrue(FPortal.SurfIsOffscreen(PolySurface, FView, [MirrorEntity(Vec(104, 0, 0))], FPolys));
  Assert.IsFalse(FPortal.MirrorViewBySurface(PolySurface, Q3_ENTITYNUM_WORLD, FView, FRefDef,
    [MirrorEntity(Vec(104, 0, 0))], FPolys, LNewView));
  Assert.AreEqual(2, FPortal.Stats.NotTessellated);
  Assert.AreEqual(1, FPortal.Stats.Offscreen);
end;

procedure TTestQ3PortalView.IlPianoDiTaglioDovrebbeEssereNelleCoordinateDellOcchio;
var
  LClip: TQ3PortalClipPlane;
begin
  // the plane x = 100 (normal +x) seen by a viewer at x = 30 that looks down +x
  FView.PortalPlane.Normal := Vec(1, 0, 0);
  FView.PortalPlane.Dist := 100;
  FView.Orientation.Origin := Vec(30, 0, 0);
  LClip := TQ3PortalView.ClipPlane(FView);
  Assert.AreEqual(Double(1), LClip[0]);
  Assert.AreEqual(Double(0), LClip[1]);
  Assert.AreEqual(Double(0), LClip[2]);
  Assert.AreEqual(Double(-70), LClip[3]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PortalView);

end.
