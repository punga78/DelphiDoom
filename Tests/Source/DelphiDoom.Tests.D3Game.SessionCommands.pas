{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTarget_EndLevel,           }
{  idTarget_SessionCommand and what the session does with their command        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SessionCommands;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Session, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSessionCommands = class
  strict private
    FRig: TD3MapRig;
    FState: TD3CommonState;
    FSession: TD3Session;
    FSessionRef: IInterface;
    procedure AddMapWithTarget(const AName, AClassname, AKeys: AnsiString);
    procedure Activate;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('mappa', 'map game/mars_city2,1,maps/game/mars_city2')]
    [TestCase('devmap con estensione', 'DevMap b.map,1,maps/b')]
    [TestCase('mappa senza nome', 'map,0,-')]
    [TestCase('morto', 'died,2,-')]
    [TestCase('scollega', 'disconnect,2,-')]
    [TestCase('sconosciuto', 'endofDemo,0,-')]
    procedure DovrebbeLeggereIlComando(const ACommand: string; const AAction: Integer; const AMapName: string);
    [Test]
    procedure DovrebbeChiedereLaMappaSuccessiva;
    [Test]
    procedure DovrebbeChiedereIlDevmap;
    [Test]
    procedure DovrebbeStampareSeMancaLaMappaSuccessiva;
    [Test]
    procedure DovrebbeScollegareAllaFineDelGiocoEAbilitareIncubo;
    [Test]
    procedure DovrebbeDareIlComandoDellaChiave;
    [Test]
    procedure DovrebbeCaricareLaMappaChiestaDalGioco;
    [Test]
    procedure DovrebbeFermarsiQuandoIlGiocoScollega;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.SessionCommand, DelphiDoom.D3Game.Entity;

procedure TTestD3GameSessionCommands.Setup;
begin
  FRig := TD3MapRig.Create;
  FState := TD3CommonState.Create;
  FSession := TD3Session.Create(FState, FRig.Runner, FRig.Runner, FRig.Runner);
  FSessionRef := FSession as IInterface;
end;

procedure TTestD3GameSessionCommands.TearDown;
begin
  FSession.Stop;
  FSessionRef := nil;
  FreeAndNil(FState);
  FreeAndNil(FRig);
end;

procedure TTestD3GameSessionCommands.AddMapWithTarget(const AName, AClassname, AKeys: AnsiString);
begin
  FRig.AddMap(AName, 'void main() {}'#10);
  FRig.Scripts.Files.SetFile('maps/' + AName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "' + AClassname + '"'#10'"name" "ender"'#10 + AKeys + '}'#10);
end;

procedure TTestD3GameSessionCommands.Activate;
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Game.FindEntity('ender');
  Assert.IsTrue(Assigned(LEntity));
  LEntity.ProcessEntityEvent(FRig.Game.GetEvents.Activate, LEntity);
end;

procedure TTestD3GameSessionCommands.DovrebbeLeggereIlComando(const ACommand: string; const AAction: Integer;
  const AMapName: string);
var
  LCommand: TD3SessionCommand;
begin
  LCommand := TD3SessionCommand.Parse(AnsiString(ACommand));
  Assert.AreEqual(AAction, Integer(Ord(LCommand.Action)));
  // '-' stands for no map
  if AMapName = '-' then
    Assert.AreEqual('', string(LCommand.MapName))
  else
    Assert.AreEqual(AMapName, string(LCommand.MapName));
end;

procedure TTestD3GameSessionCommands.DovrebbeChiedereLaMappaSuccessiva;
begin
  AddMapWithTarget('a', 'target_endlevel', '"nextMap" "b"'#10);
  FSession.Map('maps/a');
  Assert.AreEqual('', string(FRig.Game.SessionCommand));
  Activate;
  Assert.AreEqual('map b', string(FRig.Runner.GetSessionCommand));
end;

procedure TTestD3GameSessionCommands.DovrebbeChiedereIlDevmap;
begin
  AddMapWithTarget('a', 'target_endlevel', '"nextMap" "b"'#10'"devmap" "1"'#10);
  FSession.Map('maps/a');
  Activate;
  Assert.AreEqual('devmap b', string(FRig.Game.SessionCommand));
end;

procedure TTestD3GameSessionCommands.DovrebbeStampareSeMancaLaMappaSuccessiva;
begin
  AddMapWithTarget('a', 'target_endlevel', '');
  FSession.Map('maps/a');
  Activate;
  Assert.AreEqual('', string(FRig.Game.SessionCommand));
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('no nextMap key'), FRig.Scripts.Log.Entries.Text);
end;

procedure TTestD3GameSessionCommands.DovrebbeScollegareAllaFineDelGiocoEAbilitareIncubo;
begin
  AddMapWithTarget('a', 'target_endlevel', '"endOfGame" "1"'#10'"nextMap" "b"'#10);
  FSession.Map('maps/a');
  Activate;
  Assert.AreEqual('disconnect', string(FRig.Game.SessionCommand));
  Assert.IsTrue(FRig.Nightmare.Value);
end;

procedure TTestD3GameSessionCommands.DovrebbeDareIlComandoDellaChiave;
begin
  AddMapWithTarget('a', 'target_sessioncommand', '"command" "game_startmenu"'#10);
  FSession.Map('maps/a');
  Activate;
  FSession.Frame;
  // an unknown command does nothing: the map goes on
  Assert.AreEqual('game_startmenu', string(FSession.GameCommand));
  Assert.AreEqual('maps/a', string(FSession.MapName));
  Assert.IsTrue(FRig.Runner.Loaded);
end;

procedure TTestD3GameSessionCommands.DovrebbeCaricareLaMappaChiestaDalGioco;
begin
  FRig.AddMap('b', 'void main() {}'#10);
  AddMapWithTarget('a', 'target_endlevel', '"nextMap" "b"'#10);
  FSession.Map('maps/a');
  Activate;
  FSession.Frame;
  Assert.AreEqual('maps/b', string(FSession.MapName));
  Assert.IsTrue(FRig.Runner.Loaded);
  // the new map starts with no command
  Assert.AreEqual('', string(FRig.Game.SessionCommand));
  Assert.AreEqual('map b', string(FSession.GameCommand));
end;

procedure TTestD3GameSessionCommands.DovrebbeFermarsiQuandoIlGiocoScollega;
begin
  AddMapWithTarget('a', 'target_sessioncommand', '"command" "disconnect"'#10);
  FSession.Map('maps/a');
  Activate;
  FSession.Frame;
  Assert.IsTrue(FSession.Status = TD3SessionState.ssIdle);
  Assert.IsFalse(FRig.Runner.Loaded);
  Assert.AreEqual(1, FSession.GameFrames);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSessionCommands);

end.
