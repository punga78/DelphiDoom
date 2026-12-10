{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idWorldspawn: the cvars of   }
{  the map, the script of the level with its main, the call keys and the       }
{  removal of the world                                                        }
{                                                                              }
{  There is no C++ parity: the tests follow game\WorldSpawn.cpp by hand.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Worldspawn;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.WorldRig, DelphiDoom.Tests.D3Game.FakeLevelScripts, DelphiDoom.Tests.D3Game.FakeWorldCVars;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWorldspawn = class
  strict private
    FRig: TD3WorldRig;
    FScripts: TD3FakeLevelScripts;
    FScriptsRef: ID3LevelScripts;
    FCVars: TD3FakeWorldCVars;
    FCVarsRef: ID3WorldCVars;
    function SpawnWorld(const AKeysAndValues: array of AnsiString): TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlMondoDovrebbeDiventareLEntitaMondoEScrivereLaGravitaPredefinita;
    [Test]
    procedure LeChiaviDellaMappaDovrebberoCambiareGravitaEStamina;
    [Test]
    procedure LoScriptDellaMappaDovrebbeAvereLEstensioneScriptEAvviareIlMain;
    [Test]
    procedure SenzaScriptNonDovrebbeAvviareIlMain;
    [Test]
    procedure UnoScriptSenzaMainNonDovrebbeEssereUnErrore;
    [Test]
    procedure LeChiaviCallDovrebberoAvviareLeFunzioniDopoIlMain;
    [Test]
    procedure UnaChiaveCallSenzaFunzioneDovrebbeDareErrore;
    [Test]
    procedure RimuovereIlMondoDovrebbeDareErrore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types;

{ TTestD3GameWorldspawn }

procedure TTestD3GameWorldspawn.Setup;
begin
  FScripts := TD3FakeLevelScripts.Create;
  FScriptsRef := FScripts;
  FCVars := TD3FakeWorldCVars.Create;
  FCVarsRef := FCVars;
  FRig := TD3WorldRig.Create(nil, FScriptsRef, FCVarsRef);
  FRig.World.AddDef('worldspawn', ['spawnclass', 'idWorldspawn']);
  FRig.Game.MapName := 'maps/game/prova';
end;

procedure TTestD3GameWorldspawn.TearDown;
begin
  FreeAndNil(FRig);
  FScriptsRef := nil;
  FCVarsRef := nil;
end;

function TTestD3GameWorldspawn.SpawnWorld(const AKeysAndValues: array of AnsiString): TD3Entity;
var
  LPairs: TArray<AnsiString>;
  LIndex: Integer;
begin
  SetLength(LPairs, Length(AKeysAndValues) + 2);
  LPairs[0] := 'classname';
  LPairs[1] := 'worldspawn';
  for LIndex := 0 to High(AKeysAndValues) do
    LPairs[LIndex + 2] := AKeysAndValues[LIndex];
  Result := FRig.Spawn(LPairs);
end;

procedure TTestD3GameWorldspawn.IlMondoDovrebbeDiventareLEntitaMondoEScrivereLaGravitaPredefinita;
var
  LWorld: TD3Entity;
begin
  LWorld := SpawnWorld([]);
  Assert.IsTrue(FRig.Game.GetWorldEntity = LWorld);
  Assert.AreEqual(1066.0, Double(FCVars.Gravity), 0.001);
  Assert.AreEqual(-1.0, Double(FCVars.Stamina), 0.001, 'la stamina non si tocca');
end;

procedure TTestD3GameWorldspawn.LeChiaviDellaMappaDovrebberoCambiareGravitaEStamina;
begin
  SpawnWorld(['gravity', '400', 'no_stamina', '1']);
  Assert.AreEqual(400.0, Double(FCVars.Gravity), 0.001);
  Assert.AreEqual(0.0, Double(FCVars.Stamina), 0.001);
end;

procedure TTestD3GameWorldspawn.LoScriptDellaMappaDovrebbeAvereLEstensioneScriptEAvviareIlMain;
begin
  FScripts.Exists := True;
  FRig.World.AddFunction('main');
  SpawnWorld([]);
  Assert.AreEqual(1, FScripts.Asked.Count);
  Assert.AreEqual('maps/game/prova.script', FScripts.Asked[0]);
  Assert.IsTrue(FRig.World.Trace.IndexOf('CALL idThread main') >= 0);
end;

procedure TTestD3GameWorldspawn.SenzaScriptNonDovrebbeAvviareIlMain;
begin
  FRig.World.AddFunction('main');
  SpawnWorld([]);
  Assert.AreEqual(-1, FRig.World.Trace.IndexOf('CALL idThread main'));
end;

procedure TTestD3GameWorldspawn.UnoScriptSenzaMainNonDovrebbeEssereUnErrore;
var
  LWorld: TD3Entity;
begin
  FScripts.Exists := True;
  LWorld := SpawnWorld([]);
  Assert.IsNotNull(LWorld);
end;

procedure TTestD3GameWorldspawn.LeChiaviCallDovrebberoAvviareLeFunzioniDopoIlMain;
var
  LMain: Integer;
begin
  FScripts.Exists := True;
  FRig.World.AddFunction('main');
  FRig.World.AddFunction('luci');
  FRig.World.AddFunction('porte');
  SpawnWorld(['call', 'luci', 'call2', 'porte']);
  LMain := FRig.World.Trace.IndexOf('CALL idThread main');
  Assert.IsTrue(LMain >= 0);
  Assert.IsTrue(FRig.World.Trace.IndexOf('CALL idThread luci') > LMain);
  Assert.IsTrue(FRig.World.Trace.IndexOf('CALL idThread porte') > FRig.World.Trace.IndexOf('CALL idThread luci'));
end;

procedure TTestD3GameWorldspawn.UnaChiaveCallSenzaFunzioneDovrebbeDareErrore;
begin
  Assert.WillRaise(
    procedure
    begin
      SpawnWorld(['call', 'assente']);
    end, ED3GameException);
end;

procedure TTestD3GameWorldspawn.RimuovereIlMondoDovrebbeDareErrore;
var
  LWorld: TD3Entity;
begin
  LWorld := SpawnWorld([]);
  Assert.WillRaise(
    procedure
    begin
      LWorld.ProcessEvent(FRig.Classes.EventRemove);
    end, ED3GameException);
  Assert.WillRaise(
    procedure
    begin
      LWorld.ProcessEvent(FRig.Classes.EventSafeRemove);
    end, ED3GameException);
  Assert.IsTrue(FRig.Game.GetWorldEntity = LWorld, 'il mondo resta');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWorldspawn);

end.
