{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - when the cgame of the client   }
{  starts and draws, with a client game that records                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ClientGameDriver;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientGame.Intf,
  DelphiDoom.Quake3.ClientGameDriver;

type
  /// <summary>A client game that only writes down what it is asked</summary>
  TQ3FakeClientGame = class(TInterfacedObject, IQ3ClientGame)
  strict private
    FCalls: TStrings;
    FRunning: Boolean;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure Start(AServerMessageNumber: Integer);
    /// <inheritdoc/>
    procedure Draw;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    function IsRunning: Boolean;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3ClientGameDriver = class
  strict private
    FConsole: TQ3Console;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FCalls: TStringList;
    FDriver: TQ3ClientGameDriver;
    procedure GiveGamestate;
    procedure GiveSnapshot(ANumber: Integer);
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaGamestateNonDovrebbeFareNulla;
    [Test]
    procedure IlGamestateDovrebbeAvviareCgameUnaVolta;
    [Test]
    procedure OgniSnapshotNuovoDovrebbeEssereDisegnatoUnaVolta;
    [Test]
    procedure UnNuovoGamestateDovrebbeRiavviareCgame;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.Client.Types;

{ TQ3FakeClientGame }

constructor TQ3FakeClientGame.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeClientGame.Start(AServerMessageNumber: Integer);
begin
  FCalls.Add('start ' + IntToStr(AServerMessageNumber));
  FRunning := True;
end;

procedure TQ3FakeClientGame.Draw;
begin
  FCalls.Add('draw');
end;

procedure TQ3FakeClientGame.Stop;
begin
  FCalls.Add('stop');
  FRunning := False;
end;

function TQ3FakeClientGame.IsRunning: Boolean;
begin
  Result := FRunning;
end;

{ TTestQ3ClientGameDriver }

procedure TTestQ3ClientGameDriver.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FState := TQ3ClientState.Create(FConsole.Arguments);
  FStateKeeper := FState;
  FCalls := TStringList.Create;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls));
end;

procedure TTestQ3ClientGameDriver.TearDown;
begin
  FDriver.Free;
  FStateKeeper := nil;
  FConsole.Free;
  FCalls.Free;
end;

procedure TTestQ3ClientGameDriver.GiveGamestate;
begin
  FState.ClearState;
  FState.GamestateConfigString(0, '\mapname\oa_dm1');
  FState.GamestateEnd(0, 0);
end;

procedure TTestQ3ClientGameDriver.GiveSnapshot(ANumber: Integer);
var
  LSnapshot: TQ3ClientSnapshot;
begin
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := ANumber;
  LSnapshot.ServerTime := ANumber * 50;
  FState.AddSnapshot(LSnapshot, nil);
end;

function TTestQ3ClientGameDriver.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3ClientGameDriver.SenzaGamestateNonDovrebbeFareNulla;
begin
  FDriver.Update(1);
  Assert.AreEqual('', Calls);
end;

procedure TTestQ3ClientGameDriver.IlGamestateDovrebbeAvviareCgameUnaVolta;
begin
  GiveGamestate;
  FDriver.Update(4);
  FDriver.Update(5);
  Assert.AreEqual('start 4', Calls, 'senza snapshot non si disegna');
  Assert.AreEqual<Integer>(1, FDriver.Starts);
end;

procedure TTestQ3ClientGameDriver.OgniSnapshotNuovoDovrebbeEssereDisegnatoUnaVolta;
begin
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  FDriver.Update(5);
  GiveSnapshot(6);
  FDriver.Update(6);
  Assert.AreEqual('start 4,draw,draw', Calls);
  Assert.AreEqual<Integer>(2, FDriver.Draws);
end;

procedure TTestQ3ClientGameDriver.UnNuovoGamestateDovrebbeRiavviareCgame;
begin
  GiveGamestate;
  FDriver.Update(4);
  GiveSnapshot(5);
  FDriver.Update(5);
  GiveGamestate;
  FDriver.Update(8);
  // il numero dello snapshot ricomincia: lo stesso 5 si ridisegna
  GiveSnapshot(5);
  FDriver.Update(9);
  Assert.AreEqual('start 4,draw,start 8,draw', Calls);
  Assert.AreEqual<Integer>(2, FDriver.Starts);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientGameDriver);

end.
