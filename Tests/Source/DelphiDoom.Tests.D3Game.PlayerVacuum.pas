{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the air outside a base       }
{                                                                              }
{  Expected values worked out by hand from Player.cpp (idPlayer::UpdateAir,    }
{  Give): no C++ parity.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerVacuum;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A player in the area of the info_vacuum of a map</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerVacuum = class
  strict private
    FRig: TD3MapRig;
    FLoader: ID3MapLoader;
    procedure Load(const AVacuumOrigin: AnsiString);
    function Player: TD3Player;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePerdereAriaNelVuoto;
    [Test]
    procedure DovrebbeSeguireIlPortaleVersoIlVuoto;
    [Test]
    procedure DovrebbeEssereFeritoSenzaAria;
    [Test]
    procedure GiveDovrebbeDareAria;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Game.PlayerMapLoader;

const
  DEFAULT_TICS = 1800;
  SMapName = 'maps/vacuum';
  SNoScript = 'void main() {}'#10;
  // two areas split by the plane x = 0 and a portal on it; the player starts at x = 100
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;

{ TTestD3GamePlayerVacuum }

procedure TTestD3GamePlayerVacuum.Load(const AVacuumOrigin: AnsiString);
begin
  FRig := TD3MapRig.Create(nil, True);
  FRig.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "info_vacuum"'#10'"name" "v"'#10'"origin" "' + AVacuumOrigin + '"'#10'}'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.script', SNoScript);
  FRig.Scripts.Files.SetFile(SMapName + '.proc', SProc);
  FLoader := TD3PlayerMapLoader.Create(FRig.Runner, FRig.Game);
  FLoader.LoadMap(SMapName);
end;

procedure TTestD3GamePlayerVacuum.TearDown;
begin
  if Assigned(FLoader) then
    FLoader.UnloadMap;
  FLoader := nil;
  FreeAndNil(FRig);
end;

function TTestD3GamePlayerVacuum.Player: TD3Player;
begin
  Result := FRig.Game.GetLocalPlayer as TD3Player;
end;

procedure TTestD3GamePlayerVacuum.DovrebbePerdereAriaNelVuoto;
begin
  Load('100 0 50');
  FRig.Frames(10);
  Assert.IsTrue(Player.Air.Airless);
  Assert.AreEqual(DEFAULT_TICS - 10, Player.Air.Tics);
end;

procedure TTestD3GamePlayerVacuum.DovrebbeSeguireIlPortaleVersoIlVuoto;
begin
  Load('-100 0 50');
  // the door of the rig has opened (and the portal with it) for the player next to it
  FRig.Frames(10);
  FRig.Game.SetPortalState(1, D3_PS_BLOCK_AIR);
  FRig.Frames(20);
  Assert.IsFalse(Player.Air.Airless, 'a closed airlock');
  Assert.AreEqual(DEFAULT_TICS, Player.Air.Tics);
  FRig.Game.SetPortalState(1, D3_PS_BLOCK_NONE);
  FRig.Frames(1);
  Assert.IsTrue(Player.Air.Airless);
  Assert.AreEqual(DEFAULT_TICS - 1, Player.Air.Tics);
end;

procedure TTestD3GamePlayerVacuum.DovrebbeEssereFeritoSenzaAria;
var
  LHealth, LDamage: Integer;
begin
  Load('100 0 50');
  FRig.Frames(DEFAULT_TICS);
  LHealth := Player.Health;
  Assert.AreEqual(0, Player.Air.Tics);
  // damage_noair of the rig, scaled by the skill, every 2 seconds (the frames are of 16 ms)
  FRig.Frames(1);
  LDamage := LHealth - Player.Health;
  Assert.IsTrue(LDamage > 0, 'the first damage');
  FRig.Frames(125);
  Assert.AreEqual(LHealth - LDamage, Player.Health);
  FRig.Frames(1);
  Assert.AreEqual(LHealth - 2 * LDamage, Player.Health);
end;

procedure TTestD3GamePlayerVacuum.GiveDovrebbeDareAria;
begin
  Load('100 0 50');
  FRig.Frames(1000);
  Assert.IsTrue(Player.Give('air', '50'));
  Assert.AreEqual(DEFAULT_TICS - 1000 + DEFAULT_TICS div 2, Player.Air.Tics);
  Assert.IsTrue(Player.Give('air', '50'));
  Assert.IsFalse(Player.Give('air', '50'), 'full');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerVacuum);

end.
