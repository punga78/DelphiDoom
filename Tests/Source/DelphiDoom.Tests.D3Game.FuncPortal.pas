{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idFuncPortal on a map with   }
{  two areas and a portal                                                      }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idFuncPortal): no C++     }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FuncPortal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.FuncPortal, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFuncPortal = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys, AOrigin: AnsiString);
    function Portal: TD3FuncPortal;
    procedure Activate;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>With <c>start_on</c> the portal touched by the bounds grown by 32 is closed at the spawn</summary>
    [Test]
    procedure DovrebbeChiudereIlPortaleAllaNascitaConStartOn;
    /// <summary>Without <c>start_on</c> the portal is open</summary>
    [Test]
    procedure DovrebbeLasciareApertoIlPortaleSenzaStartOn;
    /// <summary>Each <c>activate</c> switches the portal</summary>
    [Test]
    procedure DovrebbeCambiareIlPortaleAOgniAttivazione;
    /// <summary>Far from every portal the handle is 0 and <c>activate</c> does nothing</summary>
    [Test]
    procedure NonDovrebbeFareNullaLontanoDaiPortali;
    /// <summary>The bounds grown by 32 find a portal 30 units away</summary>
    [Test]
    procedure DovrebbeTrovareIlPortaleEntro32Unita;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Entity;

const
  SMapName = 'maps/fp';
  // two areas split by the plane x = 0 and a portal on it (as the tests of the doors)
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;
  SPortalName = 'fp1';

procedure TTestD3GameFuncPortal.Setup;
begin
  FRig := TD3MapRig.Create(nil, True);
end;

procedure TTestD3GameFuncPortal.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameFuncPortal.Load(const AKeys, AOrigin: AnsiString);
var
  LMap: AnsiString;
begin
  // the map of the rig without its door (the door would close the portal too)
  LMap := TD3MapRig.MapText(False);
  LMap := Copy(LMap, 1, Pos(AnsiString('// entity 1'), LMap) - 1) +
    '{'#10'"classname" "func_portal"'#10'"name" "' + SPortalName + '"'#10'"origin" "' + AOrigin + '"'#10 +
    '"size" "4 4 4"'#10 + AKeys + '}'#10;
  FRig.Scripts.Files.SetFile(SMapName + '.map', LMap);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.proc', SProc);
  FRig.Runner.LoadMap(SMapName + '.map');
end;

function TTestD3GameFuncPortal.Portal: TD3FuncPortal;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SPortalName) is TD3FuncPortal, SPortalName);
  Result := TD3FuncPortal(FRig.Game.FindEntity(SPortalName));
end;

procedure TTestD3GameFuncPortal.Activate;
begin
  Assert.IsTrue(Portal.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
end;

procedure TTestD3GameFuncPortal.DovrebbeChiudereIlPortaleAllaNascitaConStartOn;
begin
  Load('"start_on" "1"'#10, '0 0 10');
  Assert.AreEqual(1, Portal.Portal);
  Assert.IsTrue(Portal.State);
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GameFuncPortal.DovrebbeLasciareApertoIlPortaleSenzaStartOn;
begin
  Load('', '0 0 10');
  Assert.AreEqual(1, Portal.Portal);
  Assert.IsFalse(Portal.State);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GameFuncPortal.DovrebbeCambiareIlPortaleAOgniAttivazione;
begin
  Load('', '0 0 10');
  Activate;
  Assert.IsTrue(Portal.State);
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
  Activate;
  Assert.IsFalse(Portal.State);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GameFuncPortal.NonDovrebbeFareNullaLontanoDaiPortali;
begin
  Load('"start_on" "1"'#10, '-300 0 10');
  Assert.AreEqual(0, Portal.Portal);
  Assert.IsFalse(Portal.State, 'the state is read only for a portal');
  Activate;
  Assert.IsFalse(Portal.State);
  Assert.AreEqual(D3_PS_BLOCK_NONE, FRig.RenderWorld.Portals.GetPortalState(1));
end;

procedure TTestD3GameFuncPortal.DovrebbeTrovareIlPortaleEntro32Unita;
begin
  // the box goes from x 28 to 32: grown by 32 it reaches x = 0
  Load('"start_on" "1"'#10, '30 0 10');
  Assert.AreEqual(1, Portal.Portal);
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
end;

end.
