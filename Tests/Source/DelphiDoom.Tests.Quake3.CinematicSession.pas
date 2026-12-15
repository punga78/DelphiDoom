{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the "cinematic" command and    }
{  the cinematic that takes the screen of the client, with cinematics that     }
{  record (values worked out by hand on cl_cin.c)                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CinematicSession;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Quake3.Cinematic.Session;

type
  /// <summary>Cinematics that write down what they are asked and answer what the test says</summary>
  TQ3FakeHostCinematics = class(TInterfacedObject, IQ3HostCinematics)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The answer of Play</summary>
    Handle: Integer;
    /// <summary>The answer of Run</summary>
    Status: Integer;
    /// <summary>Draw raises this exception class when set</summary>
    DrawFailure: ExceptClass;
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    function Play(const AName: AnsiString; AX, AY, AWidth, AHeight, ASystemBits: Integer): Integer;
    /// <inheritdoc/>
    function Stop(AHandle: Integer): Integer;
    /// <inheritdoc/>
    function Run(AHandle: Integer): Integer;
    /// <inheritdoc/>
    procedure Draw(AHandle: Integer);
    /// <inheritdoc/>
    procedure SetExtents(AHandle, AX, AY, AWidth, AHeight: Integer);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3CinematicSession = class
  strict private
    FConsole: TQ3Console;
    FCalls: TStringList;
    FCinematics: TQ3FakeHostCinematics;
    FSession: TQ3CinematicSession;
    FSessionKeeper: IInterface;
    procedure Command(const ALine: AnsiString);
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure CinematicDovrebbeFermareISuoniChiudereMenuEConsoleEPrendereLoSchermo;
    [Test]
    [TestCase('fermo con 1', 'idlogo.RoQ,1,5')]
    [TestCase('ciclo con 2', 'idlogo.RoQ,2,3')]
    [TestCase('demoEnd si ferma da solo', 'demoEnd.RoQ,,5')]
    [TestCase('end si ferma da solo', 'END.roq,,5')]
    [TestCase('senza secondo argomento', 'tier1.RoQ,,1')]
    procedure IlSecondoArgomentoDovrebbeDecidereFermoOCiclo(const AName, AMode: string; ABits: Integer);
    [Test]
    procedure UnFileCheNonCeNonDovrebbeChiudereIlMenu;
    [Test]
    procedure LaFineDelFileDovrebbeRidareLoSchermoEDareNextmap;
    [Test]
    procedure UnFilmatoFermoInFondoDovrebbeTenereLoSchermo;
    [Test]
    procedure StopDovrebbeFermareSuoniEFilmatoEDareNextmap;
    [Test]
    procedure SenzaNextmapNonDovrebbeAggiungereNulla;
    [Test]
    procedure UnErroreDelDisegnoDovrebbeEssereStampatoEFermareIlFilmato;
    [Test]
    procedure UnSecondoCinematicDovrebbeFermareIlPrimo;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Render.Types,
  DelphiDoom.Tests.Quake3.CommandForwarder;

{ TQ3FakeHostCinematics }

constructor TQ3FakeHostCinematics.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
  Status := Q3_FMV_PLAY;
end;

function TQ3FakeHostCinematics.Play(const AName: AnsiString; AX, AY, AWidth, AHeight, ASystemBits: Integer): Integer;
begin
  FCalls.Add(Format('play %s %d %d %d %d %d', [string(AName), AX, AY, AWidth, AHeight, ASystemBits]));
  Result := Handle;
end;

function TQ3FakeHostCinematics.Stop(AHandle: Integer): Integer;
begin
  FCalls.Add('stop ' + IntToStr(AHandle));
  Result := Q3_FMV_EOF;
end;

function TQ3FakeHostCinematics.Run(AHandle: Integer): Integer;
begin
  FCalls.Add('run ' + IntToStr(AHandle));
  Result := Status;
end;

procedure TQ3FakeHostCinematics.Draw(AHandle: Integer);
begin
  FCalls.Add('draw ' + IntToStr(AHandle));
  if Assigned(DrawFailure) then
    raise DrawFailure.Create('Draw_StretchRaw: size not a power of 2: 6 by 4');
end;

procedure TQ3FakeHostCinematics.SetExtents(AHandle, AX, AY, AWidth, AHeight: Integer);
begin
  FCalls.Add('extents');
end;

{ TTestQ3CinematicSession }

procedure TTestQ3CinematicSession.Setup;
var
  LSettings: TQ3CinematicSessionSettings;
  LCalls: TStringList;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FCalls := TStringList.Create;
  LCalls := FCalls;
  FCinematics := TQ3FakeHostCinematics.Create(FCalls);
  FCinematics.Handle := 2;
  LSettings := Default(TQ3CinematicSessionSettings);
  LSettings.Cinematics := FCinematics;
  LSettings.Arguments := FConsole.Arguments;
  LSettings.CVars := FConsole.CVars;
  LSettings.Buffer := FConsole.Buffer;
  LSettings.Print := TQ3FakeForwardPrint.Create(FCalls);
  LSettings.CloseMenu :=
    procedure
    begin
      LCalls.Add('menu off');
    end;
  LSettings.CloseConsole :=
    procedure
    begin
      LCalls.Add('console off');
    end;
  LSettings.StopSounds :=
    procedure
    begin
      LCalls.Add('sounds off');
    end;
  FSession := TQ3CinematicSession.Create(LSettings);
  FSessionKeeper := FSession;
  FSession.Register(FConsole.Commands);
end;

procedure TTestQ3CinematicSession.TearDown;
begin
  FSessionKeeper := nil;
  FConsole.Free;
  FCalls.Free;
end;

procedure TTestQ3CinematicSession.Command(const ALine: AnsiString);
begin
  FConsole.Commands.ExecuteString(ALine);
end;

function TTestQ3CinematicSession.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3CinematicSession.CinematicDovrebbeFermareISuoniChiudereMenuEConsoleEPrendereLoSchermo;
begin
  Command('cinematic idlogo.RoQ');
  // CL_PlayCinematic_f: S_StopAllSounds, CIN_PlayCinematic( arg, 0, 0, 640, 480, CIN_system ), the menu closes,
  // CA_CINEMATIC, Con_Close
  Assert.AreEqual('sounds off,play idlogo.RoQ 0 0 640 480 1,menu off,console off', Calls);
  Assert.IsTrue(FSession.IsPlaying);
  FCalls.Clear;
  FSession.Run;
  FSession.Draw;
  Assert.AreEqual('run 2,draw 2', Calls);
end;

procedure TTestQ3CinematicSession.IlSecondoArgomentoDovrebbeDecidereFermoOCiclo(const AName, AMode: string;
  ABits: Integer);
begin
  Command(AnsiString('cinematic ' + AName + ' ' + AMode));
  Assert.AreEqual(Format('play %s 0 0 640 480 %d', [AName, ABits]), FCalls[1]);
end;

procedure TTestQ3CinematicSession.UnFileCheNonCeNonDovrebbeChiudereIlMenu;
begin
  FCinematics.Handle := -1;
  Command('cinematic missing.RoQ');
  Assert.AreEqual('sounds off,play missing.RoQ 0 0 640 480 1', Calls);
  Assert.IsFalse(FSession.IsPlaying);
  FCalls.Clear;
  FSession.Run;
  FSession.Draw;
  FSession.Stop;
  Assert.AreEqual('', Calls, 'nothing to run, draw or stop');
end;

procedure TTestQ3CinematicSession.LaFineDelFileDovrebbeRidareLoSchermoEDareNextmap;
begin
  FConsole.CVars.SetValueText('nextmap', 'ui_cinematics 3');
  Command('cinematic idlogo.RoQ');
  FCinematics.Status := Q3_FMV_EOF;
  FSession.Run;
  // RoQShutdown: CA_DISCONNECTED, Cbuf_ExecuteText( EXEC_APPEND, nextmap ), nextmap emptied
  Assert.IsFalse(FSession.IsPlaying);
  Assert.AreEqual('ui_cinematics 3'#10, string(FConsole.Buffer.Pending));
  Assert.AreEqual('', string(FConsole.CVars.VariableString('nextmap')));
  FCalls.Clear;
  FSession.Stop;
  Assert.AreEqual('', Calls, 'the handle is free already');
end;

procedure TTestQ3CinematicSession.UnFilmatoFermoInFondoDovrebbeTenereLoSchermo;
begin
  FConsole.CVars.SetValueText('nextmap', 'ui_cinematics 1');
  Command('cinematic demoEnd.RoQ 1');
  FCinematics.Status := Q3_FMV_IDLE;
  FSession.Run;
  FSession.Run;
  Assert.IsTrue(FSession.IsPlaying, 'held on the last frame until a key');
  Assert.AreEqual('', string(FConsole.Buffer.Pending));
  FSession.Stop;
  Assert.IsFalse(FSession.IsPlaying);
  Assert.AreEqual('ui_cinematics 1'#10, string(FConsole.Buffer.Pending));
end;

procedure TTestQ3CinematicSession.StopDovrebbeFermareSuoniEFilmatoEDareNextmap;
begin
  FConsole.CVars.SetValueText('nextmap', 'ui_cinematics 0');
  Command('cinematic idlogo.RoQ');
  FCalls.Clear;
  FSession.Stop;
  // SCR_StopCinematic: CIN_StopCinematic (RoQShutdown), S_StopAllSounds
  Assert.AreEqual('stop 2,sounds off', Calls);
  Assert.IsFalse(FSession.IsPlaying);
  Assert.AreEqual('ui_cinematics 0'#10, string(FConsole.Buffer.Pending));
end;

procedure TTestQ3CinematicSession.SenzaNextmapNonDovrebbeAggiungereNulla;
begin
  Command('cinematic idlogo.RoQ');
  FSession.Stop;
  Assert.AreEqual('', string(FConsole.Buffer.Pending));
end;

procedure TTestQ3CinematicSession.UnErroreDelDisegnoDovrebbeEssereStampatoEFermareIlFilmato;
begin
  Command('cinematic idlogo.RoQ');
  FCinematics.DrawFailure := EQ3RenderException;
  FCalls.Clear;
  FSession.Draw;
  Assert.AreEqual('draw 2,cinematic: Draw_StretchRaw: size not a power of 2: 6 by 4,stop 2,sounds off', Calls);
  Assert.IsFalse(FSession.IsPlaying);
end;

procedure TTestQ3CinematicSession.UnSecondoCinematicDovrebbeFermareIlPrimo;
begin
  Command('cinematic idlogo.RoQ');
  FCinematics.Handle := 3;
  FCalls.Clear;
  Command('cinematic tier1.RoQ');
  // CL_PlayCinematic_f: "if (cls.state == CA_CINEMATIC) SCR_StopCinematic()"
  Assert.AreEqual('stop 2,sounds off,sounds off,play tier1.RoQ 0 0 640 480 1,menu off,console off', Calls);
  Assert.IsTrue(FSession.IsPlaying);
  FCalls.Clear;
  FSession.Run;
  Assert.AreEqual('run 3', Calls);
end;

end.
