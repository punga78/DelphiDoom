{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the cinematic in the frame of  }
{  the client (SCR_RunCinematic, SCR_DrawScreenField in CA_CINEMATIC), with a  }
{  cinematic, a ui and frames that record                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CinematicDriver;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientState, DelphiDoom.Quake3.ClientGameDriver,
  DelphiDoom.Quake3.Cinematic.Intf, DelphiDoom.Tests.Quake3.ClientUiFake;

type
  /// <summary>A cinematic that plays for as many runs as the test says and writes down what it is asked</summary>
  TQ3FakeCinematicScreen = class(TInterfacedObject, IQ3CinematicScreen)
  strict private
    FCalls: TStrings;
  public
    /// <summary>How many more runs it plays; at 0 it is over</summary>
    RunsLeft: Integer;
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    function IsPlaying: Boolean;
    /// <inheritdoc/>
    procedure Run;
    /// <inheritdoc/>
    procedure Draw;
    /// <inheritdoc/>
    procedure Stop;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3CinematicDriver = class
  strict private
    FConsole: TQ3Console;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FCalls: TStringList;
    FUi: TQ3FakeClientUi;
    FCinematic: TQ3FakeCinematicScreen;
    FDriver: TQ3ClientGameDriver;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlFilmatoDovrebbeEssereDisegnatoAlPostoDelMenuPrincipale;
    [Test]
    procedure AllaFineDelFilmatoDovrebbeTornareIlMenuPrincipale;
    [Test]
    procedure UnMenuCheCopreNonDovrebbeDisegnareIlFilmato;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.LocalGame.Intf, DelphiDoom.Tests.Quake3.ClientGameDriver;

{ TQ3FakeCinematicScreen }

constructor TQ3FakeCinematicScreen.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TQ3FakeCinematicScreen.IsPlaying: Boolean;
begin
  Result := RunsLeft > 0;
end;

procedure TQ3FakeCinematicScreen.Run;
begin
  FCalls.Add('cin run');
  Dec(RunsLeft);
end;

procedure TQ3FakeCinematicScreen.Draw;
begin
  FCalls.Add('cin draw');
end;

procedure TQ3FakeCinematicScreen.Stop;
begin
  FCalls.Add('cin stop');
  RunsLeft := 0;
end;

{ TTestQ3CinematicDriver }

procedure TTestQ3CinematicDriver.Setup;
var
  LGame: TQ3FakeLocalGame;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FState := TQ3ClientState.Create(FConsole.Arguments);
  FStateKeeper := FState;
  FCalls := TStringList.Create;
  FUi := TQ3FakeClientUi.Create(FCalls);
  FUi.Running := True;
  LGame := TQ3FakeLocalGame.Create;
  LGame.Place := TQ3Situation.Disconnected;
  FDriver := TQ3ClientGameDriver.Create(FState, TQ3FakeClientGame.Create(FCalls), TQ3FakeRenderFrames.Create(FCalls),
    TQ3FakeConsoleOverlay.Create(FCalls), nil, nil, FUi, LGame);
  FCinematic := TQ3FakeCinematicScreen.Create(FCalls);
  FDriver.Cinematic := FCinematic;
end;

procedure TTestQ3CinematicDriver.TearDown;
begin
  FDriver.Free;
  FStateKeeper := nil;
  FConsole.Free;
  FCalls.Free;
end;

function TTestQ3CinematicDriver.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3CinematicDriver.IlFilmatoDovrebbeEssereDisegnatoAlPostoDelMenuPrincipale;
begin
  FCinematic.RunsLeft := 3;
  FDriver.Update(0);
  FDriver.Update(0);
  // CA_CINEMATIC: no main menu is forced up, the cinematic and the console are drawn in a frame of the renderer
  Assert.AreEqual('cin run,begin,cin draw,console,end -1,cin run,begin,cin draw,console,end -1', Calls);
end;

procedure TTestQ3CinematicDriver.AllaFineDelFilmatoDovrebbeTornareIlMenuPrincipale;
begin
  FCinematic.RunsLeft := 1;
  FDriver.Update(0);
  // the run that reaches the end gives the screen back: CA_DISCONNECTED brings the main menu up
  Assert.AreEqual('cin run,menu 1,begin,refresh,console,end -1', Calls);
  FCalls.Clear;
  FDriver.Update(0);
  Assert.IsFalse(Calls.Contains('cin'), 'nothing more of the cinematic');
end;

procedure TTestQ3CinematicDriver.UnMenuCheCopreNonDovrebbeDisegnareIlFilmato;
begin
  FCinematic.RunsLeft := 3;
  FUi.Active := True;
  FUi.Fullscreen := True;
  FDriver.Update(0);
  Assert.AreEqual('cin run,begin,refresh,console,end -1', Calls);
end;

end.
