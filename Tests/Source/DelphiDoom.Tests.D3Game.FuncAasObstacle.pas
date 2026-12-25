{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idFuncAASObstacle            }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idFuncAASObstacle): no    }
{  C++ parity. The rig has no AAS: the tests read the state of the entity.     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FuncAasObstacle;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.FuncAasObstacle, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFuncAasObstacle = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Obstacle: TD3FuncAasObstacle;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary><c>start_on</c> switches the areas off from the spawn</summary>
    [Test]
    [TestCase('ConStartOn', '1,True')]
    [TestCase('SenzaStartOn', '0,False')]
    procedure DovrebbeLeggereLoStatoAllaNascita(const AStartOn: Integer; const AExpected: Boolean);
    /// <summary>Each <c>activate</c> switches the state (state ^= 1)</summary>
    [Test]
    procedure DovrebbeCambiareStatoAOgniAttivazione;
  end;

implementation

const
  SMapName = 'maps/aas';
  SObstacleName = 'obstacle1';

procedure TTestD3GameFuncAasObstacle.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameFuncAasObstacle.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameFuncAasObstacle.Load(const AKeys: AnsiString);
begin
  FRig.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_aas_obstacle"'#10'"name" "' + SObstacleName + '"'#10'"origin" "200 0 32"'#10 +
    '"size" "32 32 32"'#10 + AKeys + '}'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Runner.LoadMap(SMapName + '.map');
end;

function TTestD3GameFuncAasObstacle.Obstacle: TD3FuncAasObstacle;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SObstacleName) is TD3FuncAasObstacle, SObstacleName);
  Result := TD3FuncAasObstacle(FRig.Game.FindEntity(SObstacleName));
end;

procedure TTestD3GameFuncAasObstacle.DovrebbeLeggereLoStatoAllaNascita(const AStartOn: Integer;
  const AExpected: Boolean);
begin
  Load(AnsiString(Format('"start_on" "%d"'#10, [AStartOn])));
  Assert.AreEqual(AExpected, Obstacle.State);
end;

procedure TTestD3GameFuncAasObstacle.DovrebbeCambiareStatoAOgniAttivazione;
begin
  Load('');
  Assert.IsTrue(Obstacle.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsTrue(Obstacle.State);
  Assert.IsTrue(Obstacle.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsFalse(Obstacle.State);
end;

end.
