{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idVacuumSeparatorEntity and  }
{  idVacuumEntity                                                              }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idVacuumSeparatorEntity:: }
{  Spawn, Event_Activate; idVacuumEntity::Spawn): no C++ parity.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Vacuum;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameVacuum = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AEntities: AnsiString);
    function Separator(const AName: AnsiString): AnsiString;
    function Vacuum(const AName, AOrigin: AnsiString): AnsiString;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeChiudereIlPortaleAAriaEAiLuoghi;
    [Test]
    procedure DovrebbeAprireIlPortaleConActivate;
    [Test]
    procedure DovrebbeAvvisareDiUnSeparatoreLontanoDaiPortali;
    [Test]
    procedure DovrebbeNonFareNienteSenzaMondoDiRendering;
    [Test]
    procedure DovrebbeMettereLArea;
    [Test]
    procedure DovrebbeAvvisareDiUnSecondoVuoto;
    [Test]
    procedure DovrebbeLasciareMenoUnoSenzaVuoto;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.VacuumSeparator;

const
  SMapName = 'vacuum';
  SNoScript = 'void main() {}'#10;
  // two areas split by the plane x = 0 and a portal on it
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;

procedure TTestD3GameVacuum.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameVacuum.Separator(const AName: AnsiString): AnsiString;
begin
  Result := '// entity 3'#10'{'#10'"classname" "func_vacuumSeparator"'#10'"name" "' + AName + '"'#10 +
    '"origin" "0 0 50"'#10'}'#10;
end;

function TTestD3GameVacuum.Vacuum(const AName, AOrigin: AnsiString): AnsiString;
begin
  Result := '// entity 4'#10'{'#10'"classname" "info_vacuum"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin +
    '"'#10'}'#10;
end;

procedure TTestD3GameVacuum.Load(const AEntities: AnsiString);
begin
  FRig := TD3MapRig.Create(nil, True);
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.proc', SProc);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

procedure TTestD3GameVacuum.DovrebbeChiudereIlPortaleAAriaEAiLuoghi;
begin
  Load(Separator('sep'));
  // the door of the rig closed the portal for everything at its spawn; the separator spawns after it
  Assert.AreEqual(D3_PS_BLOCK_AIR or D3_PS_BLOCK_LOCATION, FRig.RenderWorld.Portals.GetPortalState(1));
  Assert.AreEqual(1, TD3VacuumSeparator(FRig.Game.FindEntity('sep')).Portal);
  // the view is not blocked
  Assert.IsTrue(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_VIEW));
  Assert.IsFalse(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_AIR));
  Assert.IsFalse(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_LOCATION));
end;

procedure TTestD3GameVacuum.DovrebbeAprireIlPortaleConActivate;
begin
  Load(Separator('sep'));
  FRig.Game.FindEntity('sep').ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.FindEntity('sep'));
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
  Assert.IsTrue(FRig.RenderWorld.Portals.AreasAreConnected(0, 1, D3_PS_BLOCK_AIR));
end;

procedure TTestD3GameVacuum.DovrebbeAvvisareDiUnSeparatoreLontanoDaiPortali;
begin
  Load('// entity 3'#10'{'#10'"classname" "func_vacuumSeparator"'#10'"name" "far"'#10'"origin" "500 500 500"'#10'}'#10);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('VacuumSeparator ''far'' didn''t contact a portal'),
    FRig.Scripts.Log.Entries.Text);
  Assert.AreEqual(0, TD3VacuumSeparator(FRig.Game.FindEntity('far')).Portal);
  // activating it changes nothing
  FRig.Game.FindEntity('far').ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.FindEntity('far'));
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GameVacuum.DovrebbeNonFareNienteSenzaMondoDiRendering;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + Separator('sep') +
    Vacuum('v', '-100 0 50'));
  FRig.Runner.LoadMap('maps/' + SMapName);
  Assert.AreEqual(0, TD3VacuumSeparator(FRig.Game.FindEntity('sep')).Portal);
  Assert.AreEqual(-1, FRig.Game.GetVacuumAreaNum);
  Assert.IsFalse(FRig.Scripts.Log.Entries.Text.Contains('VacuumSeparator'));
end;

procedure TTestD3GameVacuum.DovrebbeMettereLArea;
begin
  Load(Vacuum('v', '-100 0 50'));
  Assert.AreEqual(0, FRig.Game.GetVacuumAreaNum);
end;

procedure TTestD3GameVacuum.DovrebbeAvvisareDiUnSecondoVuoto;
begin
  Load(Vacuum('v1', '-100 0 50') + Vacuum('v2', '100 0 50'));
  Assert.AreEqual(0, FRig.Game.GetVacuumAreaNum);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('multiple idVacuumEntity in level'),
    FRig.Scripts.Log.Entries.Text);
end;

procedure TTestD3GameVacuum.DovrebbeLasciareMenoUnoSenzaVuoto;
begin
  Load(Separator('sep'));
  Assert.AreEqual(-1, FRig.Game.GetVacuumAreaNum);
end;

end.
