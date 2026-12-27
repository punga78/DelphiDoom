{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the trace against the gui surfaces of an entity        }
{                                                                              }
{  A quad with its texture coordinates in an entity definition of a fake list  }
{  of definitions. The expected values are derived by hand from the source     }
{  (RenderWorld.cpp GuiTrace, tr_trace.cpp R_LocalTrace, tr_guisurf.cpp        }
{  R_SurfaceToTextureAxis): the point of the gui is the texture coordinate of  }
{  the point hit.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.GuiTrace;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiTrace.Intf,
  DelphiDoom.Tests.D3Render.FakeMaterials;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderGuiTrace = class
  strict private
    FMaterialsObject: TD3FakeMaterials;
    FMaterials: IInterface;
    FDefs: IInterface;
    FLines: TArray<string>;
    FTrace: ID3RenderGuiTrace;
    function AddScreen(const AMaterial: AnsiString; const AOrigin: TIdVec3): Integer;
    function TraceAt(const AHandle: Integer; const AOriginX: Single): TD3GuiPoint;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLeCoordinateDellaGuiNelPuntoColpito;
    [Test]
    procedure DovrebbePortareIlRaggioNelloSpazioDelModello;
    [Test]
    procedure DovrebbeMancareSeIlRaggioPassaAccanto;
    [Test]
    procedure DovrebbeMancareSeIlRaggioArrivaDaDietro;
    [Test]
    procedure DovrebbeIgnorareLeSuperficiSenzaGui;
    [Test]
    procedure DovrebbeDareLaGuiZeroPerUnaGuiGlobale;
    [Test]
    procedure DovrebbeIgnorareIModelliDinamiciEIRichiami;
    [Test]
    procedure DovrebbeStampareUnHandleFuoriDalleDefinizioni;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNulle;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.DynamicModel.Intf,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.TexturedTriSurface, DelphiDoom.D3Render.SurfaceModel,
  DelphiDoom.D3Render.GuiTrace;

const
  SScreen = 'textures/screen';
  SScreen2 = 'textures/screen2';
  SGlobalScreen = 'textures/global';
  SWall = 'textures/wall';
  // the quad is the plane x = 100 (of the model), y 40 .. 88, z 8 .. 56
  QUAD_X = 100;
  TOLERANCE = 1e-5;

type
  /// <summary>The entity definitions of the tests, by handle (only what GuiTrace reads)</summary>
  TFakeDefs = class(TInterfacedObject, ID3RenderDefs)
  strict private
    FParms: TList<TD3RenderEntityParms>;
  public
    constructor Create;
    destructor Destroy; override;
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    procedure FreeEntityDef(const AHandle: Integer);
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    function NumEntityDefs: Integer;
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    procedure FreeLightDef(const AHandle: Integer);
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    function LightArea(const AHandle: Integer): Integer;
    function NumLightDefs: Integer;
  end;

  /// <summary>A model made for each entity (an MD5): GuiTrace does not trace it</summary>
  TCachedModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel)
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

  /// <summary>The lines printed</summary>
  TFakeLog = class(TInterfacedObject, IIdLibLog)
  public
    Lines: TList<string>;
    constructor Create;
    destructor Destroy; override;
    procedure Printf(const AMessage: string);
    procedure Warning(const AMessage: string);
  end;

// a quad at x facing -x (toward the eye), y 40 .. 88, z 8 .. 56; s grows with y, t grows downward (z 56 is t 0)
function ScreenModel(const AMaterial: AnsiString): ID3RenderModel;
var
  LVerts: TArray<TIdVec3>;
  LCoordinates: TArray<TIdVec2>;
  LIndexes: TArray<Integer>;
  LTri: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TIdVec3.Create(QUAD_X, 40, 8), TIdVec3.Create(QUAD_X, 40, 56), TIdVec3.Create(QUAD_X, 88, 8),
    TIdVec3.Create(QUAD_X, 88, 56)];
  LCoordinates := [TIdVec2.Create(0, 1), TIdVec2.Create(0, 0), TIdVec2.Create(1, 1), TIdVec2.Create(1, 0)];
  LIndexes := [0, 2, 1, 2, 3, 1];
  LTri := TD3TexturedTriSurface.Create(LVerts, LCoordinates, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := AMaterial;
  LSurface.Bounds := LTri.Bounds;
  LSurface.NumIndexes := 6;
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create('screen', [LSurface], [LTri]);
end;

{ TFakeDefs }

constructor TFakeDefs.Create;
begin
  inherited Create;
  FParms := TList<TD3RenderEntityParms>.Create;
end;

destructor TFakeDefs.Destroy;
begin
  FParms.Free;
  inherited Destroy;
end;

function TFakeDefs.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := FParms.Add(AParms);
end;

procedure TFakeDefs.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  FParms[AHandle] := AParms;
end;

procedure TFakeDefs.FreeEntityDef(const AHandle: Integer);
begin
  FParms[AHandle] := Default(TD3RenderEntityParms);
end;

function TFakeDefs.GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  AParms := Default(TD3RenderEntityParms);
  Result := (AHandle >= 0) and (AHandle < FParms.Count);
  if Result then
    AParms := FParms[AHandle];
end;

function TFakeDefs.EntityAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TFakeDefs.NumEntityDefs: Integer;
begin
  Result := FParms.Count;
end;

function TFakeDefs.AddLightDef(const AParms: TD3RenderLightParms): Integer;
begin
  Result := -1;
end;

procedure TFakeDefs.UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
end;

procedure TFakeDefs.FreeLightDef(const AHandle: Integer);
begin
end;

function TFakeDefs.GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  AParms := Default(TD3RenderLightParms);
  Result := False;
end;

function TFakeDefs.LightAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TFakeDefs.LightArea(const AHandle: Integer): Integer;
begin
  Result := -1;
end;

function TFakeDefs.NumLightDefs: Integer;
begin
  Result := 0;
end;

{ TCachedModel }

constructor TCachedModel.Create(const ASnapshot: ID3RenderModel);
begin
  inherited Create;
  FSnapshot := ASnapshot;
end;

function TCachedModel.Name: AnsiString;
begin
  Result := 'cached';
end;

function TCachedModel.Bounds: TGeoBounds;
begin
  Result := FSnapshot.Bounds;
end;

function TCachedModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TCachedModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TCachedModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.CachedModel;
end;

function TCachedModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  Result := FSnapshot;
end;

{ TFakeLog }

constructor TFakeLog.Create;
begin
  inherited Create;
  Lines := TList<string>.Create;
end;

destructor TFakeLog.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TFakeLog.Printf(const AMessage: string);
begin
  Lines.Add(AMessage);
end;

procedure TFakeLog.Warning(const AMessage: string);
begin
  Lines.Add('WARNING ' + AMessage);
end;

{ TTestD3RenderGuiTrace }

procedure TTestD3RenderGuiTrace.Setup;
var
  LInfo: TD3MaterialInfo;
begin
  FMaterialsObject := TD3FakeMaterials.Create;
  FMaterials := FMaterialsObject as ID3RenderMaterials;
  LInfo := TD3FakeMaterials.Info(SScreen, 0, TD3MaterialCoverage.Opaque);
  LInfo.EntityGui := 1;
  FMaterialsObject.SetMaterial(LInfo);
  LInfo := TD3FakeMaterials.Info(SScreen2, 0, TD3MaterialCoverage.Opaque);
  LInfo.EntityGui := 2;
  FMaterialsObject.SetMaterial(LInfo);
  LInfo := TD3FakeMaterials.Info(SGlobalScreen, 0, TD3MaterialCoverage.Opaque);
  LInfo.HasGlobalGui := True;
  LInfo.GlobalGuiName := 'guis/global.gui';
  FMaterialsObject.SetMaterial(LInfo);
  FDefs := TFakeDefs.Create as ID3RenderDefs;
  FTrace := TD3RenderGuiTrace.Create(FDefs as ID3RenderDefs, FMaterials as ID3RenderMaterials);
end;

procedure TTestD3RenderGuiTrace.TearDown;
begin
  FTrace := nil;
  FDefs := nil;
  FMaterials := nil;
  FMaterialsObject := nil;
  FLines := nil;
end;

function TTestD3RenderGuiTrace.AddScreen(const AMaterial: AnsiString; const AOrigin: TIdVec3): Integer;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := ScreenModel(AMaterial);
  LParms.Axis := TIdMat3.Identity;
  LParms.Origin := AOrigin;
  Result := (FDefs as ID3RenderDefs).AddEntityDef(LParms);
end;

function TTestD3RenderGuiTrace.TraceAt(const AHandle: Integer; const AOriginX: Single): TD3GuiPoint;
begin
  // along +x through y 52 and z 20 of the quad: s = (52 - 40) / 48, t = (56 - 20) / 48
  Result := FTrace.GuiTrace(AHandle, TIdVec3.Create(AOriginX + QUAD_X - 40, 52, 20),
    TIdVec3.Create(AOriginX + QUAD_X + 40, 52, 20));
end;

procedure TTestD3RenderGuiTrace.DovrebbeDareLeCoordinateDellaGuiNelPuntoColpito;
var
  LPoint: TD3GuiPoint;
begin
  LPoint := TraceAt(AddScreen(SScreen, TIdVec3.Create(0, 0, 0)), 0);
  Assert.IsTrue(LPoint.IsHit);
  Assert.AreEqual(Double(0.25), Double(LPoint.X), TOLERANCE);
  Assert.AreEqual(Double(0.75), Double(LPoint.Y), TOLERANCE);
  Assert.AreEqual(1, LPoint.GuiId);
end;

procedure TTestD3RenderGuiTrace.DovrebbePortareIlRaggioNelloSpazioDelModello;
var
  LHandle: Integer;
  LPoint: TD3GuiPoint;
begin
  // the entity is 30 units along x: the ray of the model space (x 100) misses it, the one 30 units further hits
  LHandle := AddScreen(SScreen2, TIdVec3.Create(30, 0, 0));
  Assert.IsFalse(FTrace.GuiTrace(LHandle, TIdVec3.Create(QUAD_X - 40, 52, 20),
    TIdVec3.Create(QUAD_X + 20, 52, 20)).IsHit);
  LPoint := TraceAt(LHandle, 30);
  Assert.AreEqual(Double(0.25), Double(LPoint.X), TOLERANCE);
  Assert.AreEqual(Double(0.75), Double(LPoint.Y), TOLERANCE);
  Assert.AreEqual(2, LPoint.GuiId);
end;

procedure TTestD3RenderGuiTrace.DovrebbeMancareSeIlRaggioPassaAccanto;
var
  LPoint: TD3GuiPoint;
begin
  LPoint := FTrace.GuiTrace(AddScreen(SScreen, TIdVec3.Create(0, 0, 0)), TIdVec3.Create(QUAD_X - 40, 120, 20),
    TIdVec3.Create(QUAD_X + 40, 120, 20));
  Assert.IsFalse(LPoint.IsHit);
  Assert.AreEqual(Double(-1), Double(LPoint.X));
  Assert.AreEqual(Double(-1), Double(LPoint.Y));
  Assert.AreEqual(0, LPoint.GuiId);
end;

procedure TTestD3RenderGuiTrace.DovrebbeMancareSeIlRaggioArrivaDaDietro;
begin
  // R_LocalTrace only hits a triangle from its front
  Assert.IsFalse(FTrace.GuiTrace(AddScreen(SScreen, TIdVec3.Create(0, 0, 0)), TIdVec3.Create(QUAD_X + 40, 52, 20),
    TIdVec3.Create(QUAD_X - 40, 52, 20)).IsHit);
end;

procedure TTestD3RenderGuiTrace.DovrebbeIgnorareLeSuperficiSenzaGui;
begin
  Assert.IsFalse(TraceAt(AddScreen(SWall, TIdVec3.Create(0, 0, 0)), 0).IsHit);
end;

procedure TTestD3RenderGuiTrace.DovrebbeDareLaGuiZeroPerUnaGuiGlobale;
var
  LPoint: TD3GuiPoint;
begin
  LPoint := TraceAt(AddScreen(SGlobalScreen, TIdVec3.Create(0, 0, 0)), 0);
  Assert.IsTrue(LPoint.IsHit);
  Assert.AreEqual(0, LPoint.GuiId);
end;

procedure TTestD3RenderGuiTrace.DovrebbeIgnorareIModelliDinamiciEIRichiami;
var
  LParms: TD3RenderEntityParms;
  LDefs: ID3RenderDefs;
begin
  LDefs := FDefs as ID3RenderDefs;
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := TCachedModel.Create(ScreenModel(SScreen));
  LParms.Axis := TIdMat3.Identity;
  Assert.IsFalse(TraceAt(LDefs.AddEntityDef(LParms), 0).IsHit);
  LParms.Model := ScreenModel(SScreen);
  LParms.HasCallback := True;
  Assert.IsFalse(TraceAt(LDefs.AddEntityDef(LParms), 0).IsHit);
  LParms.HasCallback := False;
  Assert.IsTrue(TraceAt(LDefs.AddEntityDef(LParms), 0).IsHit);
  LParms.Model := nil;
  Assert.IsFalse(TraceAt(LDefs.AddEntityDef(LParms), 0).IsHit);
end;

procedure TTestD3RenderGuiTrace.DovrebbeStampareUnHandleFuoriDalleDefinizioni;
var
  LLog: TFakeLog;
  LLogRef: IIdLibLog;
  LTrace: ID3RenderGuiTrace;
begin
  LLog := TFakeLog.Create;
  LLogRef := LLog;
  LTrace := TD3RenderGuiTrace.Create(FDefs as ID3RenderDefs, FMaterials as ID3RenderMaterials, LLogRef);
  AddScreen(SScreen, TIdVec3.Create(0, 0, 0));
  Assert.IsFalse(LTrace.GuiTrace(-1, TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0)).IsHit);
  Assert.IsFalse(LTrace.GuiTrace(1, TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0)).IsHit);
  Assert.AreEqual(2, LLog.Lines.Count);
  Assert.AreEqual('idRenderWorld::GuiTrace: invalid handle -1'#10, LLog.Lines[0]);
  Assert.AreEqual('idRenderWorld::GuiTrace: invalid handle 1'#10, LLog.Lines[1]);
end;

procedure TTestD3RenderGuiTrace.DovrebbeRifiutareLeDipendenzeNulle;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3RenderGuiTrace.Create(nil, FMaterials as ID3RenderMaterials).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3RenderGuiTrace.Create(FDefs as ID3RenderDefs, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderGuiTrace);

end.
