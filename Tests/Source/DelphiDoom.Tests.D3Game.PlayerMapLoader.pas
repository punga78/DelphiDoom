{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the player spawned after the }
{  map                                                                         }
{                                                                              }
{  The game and the runner are the ones of the map rig. No game data.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerMapLoader;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.Session.Intf, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerMapLoader = class
  strict private
    FRig: TD3MapRig;
    FLoader: ID3MapLoader;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DopoLaMappaDovrebbeNascereIlGiocatore;
    [Test]
    procedure SenzaPuntoDiPartenzaNonDovrebbeRestareNessunaMappa;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.PlayerMapLoader, DelphiDoom.D3Game.Types;

procedure TTestD3GamePlayerMapLoader.Setup;
begin
  FRig := TD3MapRig.Create;
  FLoader := TD3PlayerMapLoader.Create(FRig.Runner, FRig.Game);
end;

procedure TTestD3GamePlayerMapLoader.TearDown;
begin
  FLoader := nil;
  FreeAndNil(FRig);
end;

procedure TTestD3GamePlayerMapLoader.DopoLaMappaDovrebbeNascereIlGiocatore;
begin
  FRig.AddMap('start', TD3MapRig.DoorScript('start'), True);
  FLoader.LoadMap('maps/start');
  Assert.IsTrue(FRig.Runner.Loaded);
  Assert.IsNotNull(FRig.Game.GetLocalPlayer);
  FLoader.UnloadMap;
  Assert.IsFalse(FRig.Runner.Loaded);
end;

procedure TTestD3GamePlayerMapLoader.SenzaPuntoDiPartenzaNonDovrebbeRestareNessunaMappa;
begin
  FRig.AddMap('nostart', TD3MapRig.DoorScript('nostart'));
  Assert.WillRaise(
    procedure
    begin
      FLoader.LoadMap('maps/nostart');
    end, ED3GameException);
  Assert.IsFalse(FRig.Runner.Loaded);
end;

end.
