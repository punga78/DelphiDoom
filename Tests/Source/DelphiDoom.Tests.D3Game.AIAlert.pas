{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the alert of the AIs         }
{  (gameLocal.AlertAI and GetAlertEntity) on the game of the world rig         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIAlert;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.WorldRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIAlert = class
  strict private
    FRig: TD3WorldRig;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The player is an actor: heard in this frame and in the next, not after</summary>
    [Test]
    procedure IlGiocatoreDovrebbeEssereSentitoFinoAlFotogrammaDopo;
    /// <summary>An entity that is not an actor, or nil, makes no noise and keeps the last one</summary>
    [Test]
    procedure UnaEntitaCheNonEUnAttoreNonDovrebbeFareRumore;
    /// <summary>A new map forgets the noise (InitFromNewMap)</summary>
    [Test]
    procedure UnaMappaNuovaDovrebbeDimenticareIlRumore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AIAlert.Intf;

procedure TTestD3GameAIAlert.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('player_doommarine', ['spawnclass', 'idPlayer', 'health', '100']);
  FRig.World.AddDef('info_player_start', ['spawnclass', 'idRecorder']);
end;

procedure TTestD3GameAIAlert.TearDown;
begin
  FRig.Free;
end;

procedure TTestD3GameAIAlert.IlGiocatoreDovrebbeEssereSentitoFinoAlFotogrammaDopo;
var
  LAlerts: ID3AIAlerts;
  LPlayer: TD3Entity;
begin
  FRig.Spawn(['classname', 'info_player_start', 'name', 'start1']);
  LPlayer := FRig.Game.SpawnPlayer(0);
  Assert.IsTrue(Supports(FRig.Game, ID3AIAlerts, LAlerts));
  Assert.IsNull(LAlerts.GetAlertEntity, 'nothing heard yet');
  LAlerts.AlertAI(LPlayer);
  Assert.AreSame(LPlayer, LAlerts.GetAlertEntity, 'this frame');
  FRig.Frame;
  Assert.AreSame(LPlayer, LAlerts.GetAlertEntity, 'the next frame (time + msec)');
  FRig.Frame;
  Assert.IsNull(LAlerts.GetAlertEntity, 'two frames later');
end;

procedure TTestD3GameAIAlert.UnaEntitaCheNonEUnAttoreNonDovrebbeFareRumore;
var
  LAlerts: ID3AIAlerts;
  LPlayer, LOther: TD3Entity;
begin
  FRig.Spawn(['classname', 'info_player_start', 'name', 'start1']);
  LPlayer := FRig.Game.SpawnPlayer(0);
  LOther := FRig.Spawn(['classname', 'info_player_start', 'name', 'other']);
  Assert.IsTrue(Supports(FRig.Game, ID3AIAlerts, LAlerts));
  LAlerts.AlertAI(LOther);
  Assert.IsNull(LAlerts.GetAlertEntity, 'not an actor');
  LAlerts.AlertAI(LPlayer);
  LAlerts.AlertAI(LOther);
  LAlerts.AlertAI(nil);
  Assert.AreSame(LPlayer, LAlerts.GetAlertEntity, 'the actor of before');
end;

procedure TTestD3GameAIAlert.UnaMappaNuovaDovrebbeDimenticareIlRumore;
var
  LAlerts: ID3AIAlerts;
  LPlayer: TD3Entity;
begin
  FRig.Spawn(['classname', 'info_player_start', 'name', 'start1']);
  LPlayer := FRig.Game.SpawnPlayer(0);
  Assert.IsTrue(Supports(FRig.Game, ID3AIAlerts, LAlerts));
  LAlerts.AlertAI(LPlayer);
  FRig.Game.NewMap;
  Assert.IsNull(LAlerts.GetAlertEntity);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIAlert);

end.
