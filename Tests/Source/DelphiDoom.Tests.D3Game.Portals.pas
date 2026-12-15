{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the render world of the map  }
{  and the area portals of the doors                                           }
{                                                                              }
{  Expected values worked out by hand from Mover.cpp (idDoor::Spawn,           }
{  Event_OpenPortal, Event_ClosePortal, idMover_Binary::Event_Reached_         }
{  BinaryMover) and Session.cpp (the render world before the game): no C++     }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Portals;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePortals = class
  strict private
    FRig: TD3MapRig;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareIlMondoDiRenderingConLaMappa;
    [Test]
    procedure DovrebbeChiudereIlPortaleDellaPortaAllaNascita;
    [Test]
    procedure DovrebbeAprireIlPortaleQuandoLaPortaSiApre;
    [Test]
    procedure DovrebbeRichiudereIlPortaleQuandoLaPortaArrivaChiusa;
    [Test]
    procedure DovrebbeFareUnaSolaAreaSenzaProc;
    [Test]
    procedure DovrebbeDareAOgniStanzaIlSuoLuogoConUnSeparatore;
    [Test]
    procedure DovrebbeAvvisareDiDueLuoghiNelleStesseAreeCollegate;
    [Test]
    procedure DovrebbeAvvisareDiUnSeparatoreLontanoDaiPortali;
  strict private
    procedure LoadLocations(const ASeparator: AnsiString);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.MoverBinary,
  DelphiDoom.D3Game.Door;

const
  // enough frames of 16 ms for the door to travel its way
  DOOR_FRAMES = 200;
  // two areas split by the plane x = 0 and a portal on it where the door of the rig stands
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;
  SWaitScript = 'void main() { }'#10;
  SLocations = '// entity 1'#10 + '{'#10 + '"classname" "info_location"'#10 + '"name" "loc_a"'#10 +
    '"origin" "-50 0 10"'#10 + '}'#10 + '// entity 2'#10 + '{'#10 + '"classname" "info_location"'#10 +
    '"name" "loc_b"'#10 + '"origin" "50 0 10"'#10 + '}'#10;
  SSeparator = '// entity 3'#10 + '{'#10 + '"classname" "info_locationseparator"'#10 + '"name" "sep"'#10 +
    '"origin" "%s"'#10 + '}'#10;

{ TTestD3GamePortals }

procedure TTestD3GamePortals.Setup;
begin
  FRig := TD3MapRig.Create(nil, True);
  FRig.AddMap('a', TD3MapRig.DoorScript('A'));
  FRig.AddMap('idle', SWaitScript);
  FRig.AddMap('noproc', SWaitScript);
  FRig.Scripts.Files.SetFile('maps/a.proc', SProc);
  FRig.Scripts.Files.SetFile('maps/idle.proc', SProc);
end;

procedure TTestD3GamePortals.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GamePortals.DovrebbeCaricareIlMondoDiRenderingConLaMappa;
begin
  FRig.Runner.LoadMap('maps/idle.map');
  Assert.AreEqual(AnsiString('maps/idle'), FRig.RenderWorld.MapName);
  Assert.AreEqual(2, FRig.RenderWorld.Areas.NumAreas);
  Assert.AreEqual(1, FRig.RenderWorld.Areas.PointInArea(TGeoVec3.Make(10, 0, 0)));
  Assert.AreEqual(0, FRig.RenderWorld.Areas.PointInArea(TGeoVec3.Make(-10, 0, 0)));
end;

procedure TTestD3GamePortals.DovrebbeChiudereIlPortaleDellaPortaAllaNascita;
var
  LDoor: TD3MoverBinary;
begin
  FRig.Runner.LoadMap('maps/idle.map');
  LDoor := TD3MoverBinary(FRig.Game.FindEntity('door1'));
  Assert.IsNotNull(LDoor);
  Assert.AreEqual(1, LDoor.AreaPortal);
  // a door that does not start open closes its portal at spawn
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
  Assert.IsFalse(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_VIEW));
end;

procedure TTestD3GamePortals.DovrebbeAprireIlPortaleQuandoLaPortaSiApre;
begin
  FRig.Runner.LoadMap('maps/a.map');
  // main opens the door at the first frame: the portal opens as soon as the door starts
  FRig.Frames(2);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
  FRig.Frames(DOOR_FRAMES);
  Assert.IsTrue(FRig.Scripts.Printed.Contains('door A open'), FRig.Scripts.Printed);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
  Assert.IsTrue(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_AIR));
end;

procedure TTestD3GamePortals.DovrebbeRichiudereIlPortaleQuandoLaPortaArrivaChiusa;
var
  LDoor: TD3Door;
begin
  FRig.Runner.LoadMap('maps/a.map');
  FRig.Frames(DOOR_FRAMES);
  LDoor := TD3Door(FRig.Game.FindEntity('door1'));
  LDoor.Close;
  // still open while the door moves back
  FRig.Frames(1);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
  FRig.Frames(DOOR_FRAMES);
  Assert.AreEqual(Ord(msPos1), Ord(LDoor.MoverState));
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GamePortals.DovrebbeFareUnaSolaAreaSenzaProc;
var
  LDoor: TD3MoverBinary;
begin
  FRig.Runner.LoadMap('maps/noproc.map');
  Assert.AreEqual(1, FRig.RenderWorld.Areas.NumAreas);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('maps/noproc.proc not found'));
  LDoor := TD3MoverBinary(FRig.Game.FindEntity('door1'));
  Assert.AreEqual(0, LDoor.AreaPortal);
end;

procedure TTestD3GamePortals.LoadLocations(const ASeparator: AnsiString);
var
  LMap: AnsiString;
begin
  // the map of the rig without its door (a closed door would separate the areas too)
  LMap := TD3MapRig.MapText(False);
  LMap := Copy(LMap, 1, Pos(AnsiString('// entity 1'), LMap) - 1) + SLocations;
  if ASeparator <> '' then
    LMap := LMap + AnsiString(Format(SSeparator, [string(ASeparator)]));
  FRig.Scripts.Files.SetFile('maps/loc.map', LMap);
  FRig.Scripts.Files.SetFile('maps/loc.script', SWaitScript);
  FRig.Scripts.Files.SetFile('maps/loc.proc', SProc);
  FRig.Runner.LoadMap('maps/loc.map');
end;

procedure TTestD3GamePortals.DovrebbeDareAOgniStanzaIlSuoLuogoConUnSeparatore;
var
  LPoint: TIdVec3;
begin
  LoadLocations('0 0 10');
  Assert.AreEqual(D3_PS_BLOCK_LOCATION, FRig.RenderWorld.Portals.GetPortalState(1));
  LPoint.SetValues(-20, 0, 0);
  Assert.AreEqual('loc_a', string(FRig.Game.LocationForPoint(LPoint).GetName));
  LPoint.SetValues(20, 0, 0);
  Assert.AreEqual('loc_b', string(FRig.Game.LocationForPoint(LPoint).GetName));
  Assert.IsFalse(FRig.Scripts.Log.Entries.Text.Contains('overlaps'));
end;

procedure TTestD3GamePortals.DovrebbeAvvisareDiDueLuoghiNelleStesseAreeCollegate;
var
  LPoint: TIdVec3;
begin
  LoadLocations('');
  // the first spreads to the other area, the second overlaps it
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('location entity ''loc_b'' overlaps ''loc_a'''),
    FRig.Scripts.Log.Entries.Text);
  LPoint.SetValues(20, 0, 0);
  Assert.AreEqual('loc_a', string(FRig.Game.LocationForPoint(LPoint).GetName));
end;

procedure TTestD3GamePortals.DovrebbeAvvisareDiUnSeparatoreLontanoDaiPortali;
begin
  LoadLocations('300 0 10');
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('LocationSeparator ''sep'' didn''t contact a portal'),
    FRig.Scripts.Log.Entries.Text);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
end;

end.