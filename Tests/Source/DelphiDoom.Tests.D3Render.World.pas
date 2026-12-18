{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render library - loading, areas, portals and     }
{  definitions of the render world                                             }
{                                                                              }
{  Expected values worked out by hand from RenderWorld.cpp,                    }
{  RenderWorld_load.cpp and RenderWorld_portals.cpp on the rooms of            }
{  DelphiDoom.Tests.D3Render.Sample.                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.World;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.D3Render.World.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderWorld = class
  strict private
    FLogObject: TIdLibLogRecorder;
    FLog: IIdLibLog;
    FWorld: ID3RenderWorld;
    function SameAreas(const AExpected, AActual: array of Integer): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereAreePortaliEModelliDelleAree;
    [Test]
    procedure DovrebbeTrovareLAreaDiUnPunto;
    [Test]
    procedure DovrebbeDareIlSolidoFuoriDalleAree;
    [Test]
    procedure DovrebbeElencareIPortaliDiUnAreaAlContrario;
    [Test]
    procedure DovrebbeDareIlPortaleDallaParteDellAreaSeconda;
    [Test]
    procedure DovrebbeTrovareIlPortaleDiUnaPorta;
    [Test]
    procedure DovrebbeSepararleAreeConUnPortaleChiuso;
    [Test]
    procedure DovrebbeSepararleSoloPerIlBitChiuso;
    [Test]
    procedure DovrebbeIgnorareIlPortaleZero;
    [Test]
    procedure DovrebbeRifiutareUnPortaleFuoriIntervallo;
    [Test]
    procedure DovrebbeTrovareLeAreeDiUnRiquadro;
    [Test]
    procedure DovrebbeMettereUnEntitaInDueAree;
    [Test]
    procedure DovrebbeTogliereUnEntitaDalleAree;
    [Test]
    procedure DovrebbeRiusareLaManigliaLibera;
    [Test]
    procedure DovrebbeSpostareUnEntitaAggiornata;
    [Test]
    procedure DovrebbeRifiutareUnEntitaSenzaModello;
    [Test]
    procedure DovrebbeAvvisareSeSiLiberaUnaManigliaVuota;
    [Test]
    procedure DovrebbeMettereUnaLuceNelleSueAree;
    [Test]
    procedure DovrebbeTenereLaLuceSeLaFormaNonCambia;
    [Test]
    procedure DovrebbeFareUnMondoDiUnAreaSenzaNome;
    [Test]
    procedure DovrebbeFareUnMondoDiUnAreaSeManca;
    [Test]
    procedure DovrebbeNonAvereAreePrimaDiCaricare;
    [Test]
    procedure DovrebbeRiportareIPortaliApertiAlCaricamento;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Factory, DelphiDoom.Tests.D3Render.Sample;

function Vec(const AX, AY, AZ: Single): TGeoVec3;
begin
  Result := TGeoVec3.Make(AX, AY, AZ);
end;

function Box(const AMins, AMaxs: TGeoVec3): TGeoBounds;
begin
  Result := TGeoBounds.Make(AMins, AMaxs);
end;

function CallbackEntity(const AOrigin: TGeoVec3; const AHalf: Single): TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.HasCallback := True;
  Result.Bounds := Box(Vec(-AHalf, -AHalf, -AHalf), Vec(AHalf, AHalf, AHalf));
  Result.Origin := AOrigin;
  Result.Axis := TGeoMat3.Identity;
end;

function PointLight(const AOrigin: TGeoVec3; const ARadius: Single): TD3RenderLightParms;
begin
  Result := Default(TD3RenderLightParms);
  Result.PointLight := True;
  Result.Origin := AOrigin;
  Result.Axis := TGeoMat3.Identity;
  Result.LightRadius := Vec(ARadius, ARadius, ARadius);
end;

{ TTestD3RenderWorld }

procedure TTestD3RenderWorld.Setup;
begin
  FLogObject := TIdLibLogRecorder.Create;
  FLog := FLogObject;
  FWorld := TD3RenderSample.LoadRooms(FLog);
  FLogObject.Entries.Clear;
end;

procedure TTestD3RenderWorld.TearDown;
begin
  FWorld := nil;
  FLog := nil;
  FLogObject := nil;
end;

function TTestD3RenderWorld.SameAreas(const AExpected, AActual: array of Integer): Boolean;
var
  LIndex: Integer;
begin
  Result := Length(AExpected) = Length(AActual);
  if Result then
    for LIndex := 0 to High(AExpected) do
      if AExpected[LIndex] <> AActual[LIndex] then
        Exit(False);
end;

procedure TTestD3RenderWorld.DovrebbeLeggereAreePortaliEModelliDelleAree;
var
  LArea: Integer;
begin
  Assert.AreEqual(4, FWorld.Areas.NumAreas);
  Assert.AreEqual(3, FWorld.Portals.NumPortals);
  // AddWorldModelEntities: the first handles are the models of the areas, each in its own area
  Assert.AreEqual(4, FWorld.Defs.NumEntityDefs);
  for LArea := 0 to 3 do
    Assert.IsTrue(SameAreas([LArea], FWorld.Defs.EntityAreas(LArea)), 'area ' + IntToStr(LArea));
  Assert.AreEqual(AnsiString('maps/rooms'), FWorld.MapName);
  Assert.IsFalse(FWorld.Areas.CheckAreaForPortalSky(0));
end;

procedure TTestD3RenderWorld.DovrebbeTrovareLAreaDiUnPunto;
begin
  Assert.AreEqual(0, FWorld.Areas.PointInArea(Vec(64, 64, 64)));
  Assert.AreEqual(1, FWorld.Areas.PointInArea(Vec(192, 64, 64)));
  Assert.AreEqual(2, FWorld.Areas.PointInArea(Vec(320, 64, 64)));
  Assert.AreEqual(3, FWorld.Areas.PointInArea(Vec(192, 192, 64)));
  // on the plane the point goes to the back side (d > 0 is the front)
  Assert.AreEqual(0, FWorld.Areas.PointInArea(Vec(128, 64, 64)));
end;

procedure TTestD3RenderWorld.DovrebbeDareIlSolidoFuoriDalleAree;
var
  LWorld: ID3RenderWorld;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
begin
  // a tree with a solid child: node 0 sends x > 0 to area 0 and the rest to solid
  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LFilesObject.SetFile('maps/solid.proc', 'mapProcFile003 model { "_area0" 0 } interAreaPortals { 1 0 } ' +
    'nodes { 1 ( 1 0 0 0 ) -1 0 }');
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.IsTrue(LWorld.InitFromMap('maps/solid'));
  Assert.AreEqual(0, LWorld.Areas.PointInArea(Vec(5, 0, 0)));
  Assert.AreEqual(-1, LWorld.Areas.PointInArea(Vec(-5, 0, 0)));
end;

procedure TTestD3RenderWorld.DovrebbeElencareIPortaliDiUnAreaAlContrario;
begin
  // every portal goes at the head of the list of its areas: area 1 has 3, 2, 1
  Assert.AreEqual(3, FWorld.Areas.NumPortalsInArea(1));
  Assert.AreEqual(3, FWorld.Areas.GetPortal(1, 0).PortalHandle);
  Assert.AreEqual(3, FWorld.Areas.GetPortal(1, 0).Areas[1]);
  Assert.AreEqual(2, FWorld.Areas.GetPortal(1, 1).PortalHandle);
  Assert.AreEqual(2, FWorld.Areas.GetPortal(1, 1).Areas[1]);
  Assert.AreEqual(1, FWorld.Areas.GetPortal(1, 2).PortalHandle);
  Assert.AreEqual(0, FWorld.Areas.GetPortal(1, 2).Areas[1]);
  Assert.AreEqual(1, FWorld.Areas.GetPortal(1, 2).Areas[0]);
  Assert.AreEqual(1, FWorld.Areas.NumPortalsInArea(0));
  Assert.AreEqual(1, FWorld.Areas.NumPortalsInArea(3));
end;

procedure TTestD3RenderWorld.DovrebbeDareIlPortaleDallaParteDellAreaSeconda;
var
  LPortal: TD3ExitPortal;
begin
  // the side of area 1 of portal 1 is the winding read backwards
  LPortal := FWorld.Areas.GetPortal(1, 2);
  Assert.AreEqual(4, Integer(Length(LPortal.Points)));
  Assert.IsTrue(LPortal.Points[0].Compare(Vec(128, 0, 128)));
  Assert.IsTrue(LPortal.Points[3].Compare(Vec(128, 0, 0)));
  LPortal := FWorld.Areas.GetPortal(0, 0);
  Assert.IsTrue(LPortal.Points[0].Compare(Vec(128, 0, 0)));
end;

procedure TTestD3RenderWorld.DovrebbeTrovareIlPortaleDiUnaPorta;
begin
  Assert.AreEqual(2, FWorld.Portals.FindPortal(Box(Vec(250, 40, 0), Vec(262, 80, 100))));
  Assert.AreEqual(3, FWorld.Portals.FindPortal(Box(Vec(160, 120, 0), Vec(200, 136, 100))));
  // none touches a box in the middle of a room; the first of the file wins on the corner they share
  Assert.AreEqual(0, FWorld.Portals.FindPortal(Box(Vec(30, 30, 30), Vec(60, 60, 60))));
  Assert.AreEqual(1, FWorld.Portals.FindPortal(Box(Vec(120, 120, 0), Vec(136, 136, 10))));
end;

procedure TTestD3RenderWorld.DovrebbeSepararleAreeConUnPortaleChiuso;
begin
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 3, D3_PS_BLOCK_VIEW));
  FWorld.Portals.SetPortalState(3, D3_PS_BLOCK_ALL);
  Assert.AreEqual(D3_PS_BLOCK_ALL, FWorld.Portals.GetPortalState(3));
  Assert.IsFalse(FWorld.Portals.AreasAreConnected(0, 3, D3_PS_BLOCK_VIEW));
  Assert.IsFalse(FWorld.Portals.AreasAreConnected(1, 3, D3_PS_BLOCK_AIR));
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 2, D3_PS_BLOCK_VIEW));
  FWorld.Portals.SetPortalState(3, D3_PS_BLOCK_NONE);
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 3, D3_PS_BLOCK_LOCATION));
  Assert.IsFalse(FWorld.Portals.AreasAreConnected(-1, 3, D3_PS_BLOCK_VIEW));
end;

procedure TTestD3RenderWorld.DovrebbeSepararleSoloPerIlBitChiuso;
begin
  // a location separator closes only the location bit
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_LOCATION);
  Assert.IsFalse(FWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_LOCATION));
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_VIEW));
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_AIR));
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(1, 3, D3_PS_BLOCK_LOCATION));
  Assert.WillRaise(
    procedure
    begin
      FWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_ALL);
    end, ED3RenderException);
end;

procedure TTestD3RenderWorld.DovrebbeIgnorareIlPortaleZero;
begin
  FWorld.Portals.SetPortalState(0, D3_PS_BLOCK_ALL);
  Assert.AreEqual(0, FWorld.Portals.GetPortalState(0));
  Assert.IsTrue(FWorld.Portals.AreasAreConnected(0, 3, D3_PS_BLOCK_VIEW));
end;

procedure TTestD3RenderWorld.DovrebbeRifiutareUnPortaleFuoriIntervallo;
begin
  Assert.WillRaise(
    procedure
    begin
      FWorld.Portals.SetPortalState(4, D3_PS_BLOCK_ALL);
    end, ED3RenderException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.Portals.GetPortalState(-1);
    end, ED3RenderException);
end;

procedure TTestD3RenderWorld.DovrebbeTrovareLeAreeDiUnRiquadro;
var
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  LCount := FWorld.Areas.BoundsInAreas(Box(Vec(100, 100, 10), Vec(150, 150, 20)), LAreas, 8);
  // the back side of a crossed node first
  Assert.AreEqual(3, LCount);
  Assert.IsTrue(SameAreas([0, 1, 3], Copy(LAreas, 0, LCount)));
  LCount := FWorld.Areas.BoundsInAreas(Box(Vec(100, 100, 10), Vec(150, 150, 20)), LAreas, 1);
  Assert.AreEqual(1, LCount);
end;

procedure TTestD3RenderWorld.DovrebbeMettereUnEntitaInDueAree;
var
  LHandle: Integer;
begin
  LHandle := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(128, 64, 64), 16));
  Assert.AreEqual(4, LHandle);
  // the front side of node 0 first (area 1), then the back (area 0)
  Assert.IsTrue(SameAreas([1, 0], FWorld.Defs.EntityAreas(LHandle)));
end;

procedure TTestD3RenderWorld.DovrebbeTogliereUnEntitaDalleAree;
var
  LHandle: Integer;
  LParms: TD3RenderEntityParms;
begin
  LHandle := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(192, 64, 64), 8));
  Assert.IsTrue(FWorld.Defs.GetRenderEntity(LHandle, LParms));
  FWorld.Defs.FreeEntityDef(LHandle);
  Assert.AreEqual(0, Integer(Length(FWorld.Defs.EntityAreas(LHandle))));
  Assert.IsFalse(FWorld.Defs.GetRenderEntity(LHandle, LParms));
  // the model of the area is still in it
  Assert.IsTrue(SameAreas([1], FWorld.Defs.EntityAreas(1)));
end;

procedure TTestD3RenderWorld.DovrebbeRiusareLaManigliaLibera;
var
  LFirst, LSecond, LThird: Integer;
begin
  LFirst := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(64, 64, 64), 8));
  LSecond := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(64, 64, 64), 8));
  FWorld.Defs.FreeEntityDef(LFirst);
  LThird := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(320, 64, 64), 8));
  Assert.AreEqual(LFirst, LThird);
  Assert.AreEqual(LFirst + 1, LSecond);
  Assert.IsTrue(SameAreas([2], FWorld.Defs.EntityAreas(LThird)));
end;

procedure TTestD3RenderWorld.DovrebbeSpostareUnEntitaAggiornata;
var
  LHandle: Integer;
begin
  LHandle := FWorld.Defs.AddEntityDef(CallbackEntity(Vec(64, 64, 64), 8));
  FWorld.Defs.UpdateEntityDef(LHandle, CallbackEntity(Vec(192, 192, 64), 8));
  Assert.IsTrue(SameAreas([3], FWorld.Defs.EntityAreas(LHandle)));
  // the same parameters change nothing
  FWorld.Defs.UpdateEntityDef(LHandle, CallbackEntity(Vec(192, 192, 64), 8));
  Assert.IsTrue(SameAreas([3], FWorld.Defs.EntityAreas(LHandle)));
  // a new handle far away grows the list
  FWorld.Defs.UpdateEntityDef(20, CallbackEntity(Vec(320, 64, 64), 8));
  Assert.AreEqual(21, FWorld.Defs.NumEntityDefs);
end;

procedure TTestD3RenderWorld.DovrebbeRifiutareUnEntitaSenzaModello;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := CallbackEntity(Vec(64, 64, 64), 8);
  LParms.HasCallback := False;
  Assert.WillRaise(
    procedure
    begin
      FWorld.Defs.AddEntityDef(LParms);
    end, ED3RenderException);
  Assert.WillRaise(
    procedure
    begin
      FWorld.Defs.UpdateEntityDef(D3_LUDICROUS_INDEX + 1, CallbackEntity(Vec(64, 64, 64), 8));
    end, ED3RenderException);
end;

procedure TTestD3RenderWorld.DovrebbeAvvisareSeSiLiberaUnaManigliaVuota;
begin
  FWorld.Defs.FreeEntityDef(99);
  FWorld.Defs.FreeLightDef(0);
  Assert.AreEqual(2, FLogObject.Entries.Count);
end;

procedure TTestD3RenderWorld.DovrebbeMettereUnaLuceNelleSueAree;
var
  LLight: Integer;
begin
  LLight := FWorld.Defs.AddLightDef(PointLight(Vec(192, 64, 64), 32));
  Assert.AreEqual(0, LLight);
  Assert.AreEqual(1, FWorld.Defs.LightArea(LLight));
  Assert.IsTrue(SameAreas([1], FWorld.Defs.LightAreas(LLight)));
  // a big light reaches the four rooms
  FWorld.Defs.UpdateLightDef(LLight, PointLight(Vec(192, 100, 64), 100));
  Assert.AreEqual(4, Integer(Length(FWorld.Defs.LightAreas(LLight))));
  FWorld.Defs.FreeLightDef(LLight);
  Assert.AreEqual(-1, FWorld.Defs.LightArea(LLight));
end;

procedure TTestD3RenderWorld.DovrebbeTenereLaLuceSeLaFormaNonCambia;
var
  LLight: Integer;
  LParms: TD3RenderLightParms;
begin
  LParms := PointLight(Vec(64, 64, 64), 16);
  LLight := FWorld.Defs.AddLightDef(LParms);
  LParms.ShaderParms[0] := 0.5;
  FWorld.Defs.UpdateLightDef(LLight, LParms);
  Assert.IsTrue(FWorld.Defs.GetRenderLight(LLight, LParms));
  Assert.AreEqual(0.5, Double(LParms.ShaderParms[0]), 0);
  Assert.IsTrue(SameAreas([0], FWorld.Defs.LightAreas(LLight)));
end;

procedure TTestD3RenderWorld.DovrebbeFareUnMondoDiUnAreaSenzaNome;
begin
  Assert.IsTrue(FWorld.InitFromMap(''));
  Assert.AreEqual(1, FWorld.Areas.NumAreas);
  Assert.AreEqual(0, FWorld.Portals.NumPortals);
  Assert.AreEqual(0, FWorld.Areas.PointInArea(Vec(-5000, 123, 9)));
  // the definitions of the map are gone and there is no model of the area
  Assert.AreEqual(0, FWorld.Defs.NumEntityDefs);
  Assert.AreEqual(AnsiString(''), FWorld.MapName);
end;

procedure TTestD3RenderWorld.DovrebbeFareUnMondoDiUnAreaSeManca;
begin
  Assert.IsFalse(FWorld.InitFromMap('maps/missing'));
  Assert.AreEqual(1, FWorld.Areas.NumAreas);
  Assert.AreEqual(0, FWorld.Areas.PointInArea(Vec(64, 64, 64)));
  Assert.AreEqual(1, FLogObject.Entries.Count);
  Assert.Contains(FLogObject.Entries[0], 'maps/missing.proc not found');
end;

procedure TTestD3RenderWorld.DovrebbeNonAvereAreePrimaDiCaricare;
var
  LWorld: ID3RenderWorld;
  LFiles: IIdLibFileSystem;
begin
  LFiles := TIdLibMemoryFileSystem.Create;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.AreEqual(0, LWorld.Areas.NumAreas);
  Assert.AreEqual(-1, LWorld.Areas.PointInArea(Vec(0, 0, 0)));
end;

procedure TTestD3RenderWorld.DovrebbeRiportareIPortaliApertiAlCaricamento;
begin
  FWorld.Portals.SetPortalState(2, D3_PS_BLOCK_VIEW);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.AreEqual(0, FWorld.Portals.GetPortalState(2));
  Assert.AreEqual(4, FWorld.Defs.NumEntityDefs);
end;

end.
