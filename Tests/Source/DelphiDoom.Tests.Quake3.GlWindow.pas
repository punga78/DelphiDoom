{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - "-glwindow", with a screen, a  }
{  context and GL calls that are fakes (no window and no OpenGL)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.GlWindow;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Q3Render.GlApiFake,
  DelphiDoom.Tests.Q3Render.GlContextFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3GlWindow = class
  strict private
    FFolder: string;
    FOutput: TStringBuilder;
    FServer: TQ3DedicatedServer;
    FApi: TQ3FakeGlApi;
    FContext: TQ3FakeGlContext;
    FScreen: TQ3FakeScreen;
    FScreenKeeper: IQ3Screen;
    FOpened: Integer;
    FEvents: IGameHostEventSink;
    function Opener: TQ3ScreenOpener;
    function CreateServer(const AArguments: array of string; const AOpener: TQ3ScreenOpener): TQ3DedicatedServer;
    procedure PutVideo;
    function MillisecondsOfThreeFrames: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlFrameDovrebbeAndareAlContestoEdEssereMostrato;
    [Test]
    procedure SenzaOpzioneNonDovrebbeAprirsiNessunaFinestra;
    [Test]
    procedure SenzaAperturaDellaFinestraDovrebbeSollevare;
    [Test]
    procedure ConLaFinestraIlGiroDovrebbeSeguireComMaxFps;
    [Test]
    procedure SenzaFinestraIlGiroDovrebbeSeguireSvFps;
    [Test]
    procedure ChiudereLaFinestraDovrebbeFermareIlCiclo;
    [Test]
    procedure UnaFinestraCheNonSiApreDovrebbeUscireConLaRagione;
    [Test]
    procedure EscDovrebbeFermareIlCiclo;
    [Test]
    procedure QuitEDisconnectDellaFinestraDovrebberoFermareIlCiclo;
    [Test]
    procedure UnTastoNumericoDovrebbeEssereEseguitoNellaConsoleDelClient;
    [Test]
    procedure ConLaConsoleApertaITastiNonDovrebberoArrivareAlGiocatore;
    [Test]
    procedure ConLaChatApertaITastiNonDovrebberoArrivareAlGiocatore;
    [Test]
    procedure LAvvioDellaFinestraDovrebbeEseguireIFileDiConfigurazione;
    [Test]
    procedure AllUscitaDovrebbeScrivereQ3ConfigNellaHomepath;
    [Test]
    procedure SenzaCambiamentiNonDovrebbeScrivereQ3Config;
    [Test]
    procedure Q3ConfigDovrebbeEssereRieseguitoPrimaDiAutoexec;
    [Test]
    procedure ConSafeQ3ConfigNonDovrebbeEssereEseguito;
    [Test]
    procedure LaConsoleDelClientDovrebbeAvereIComandiDellaChatAUnGiocatore;
    [Test]
    procedure MapDallaConsoleDelClientDovrebbeArrivareAlServer;
    [Test]
    procedure IComandiDelMenuPrincipaleNonServitiNonDovrebberoFermareIlProgramma;
    [Test]
    procedure UnaModSceltaDovrebbeCambiareIlFileSystemSulPosto;
    [Test]
    procedure IFilmatiDiCgameEUiDovrebberoEssereDisegnatiDalRenderer;
    [Test]
    procedure IlComandoCinematicDovrebbeUsareLaTabellaDiCgameEUi;
    [Test]
    procedure SenzaFinestraCgameNonDovrebbeAvereLaTabellaDeiFilmati;
  end;

implementation

uses
  System.IOUtils, Winapi.Windows, DelphiDoom.GameHost.Types, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory,
  DelphiDoom.Quake3.Application, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Tests.Shared.Files;

resourcestring
  SNoContext = 'no OpenGL here';

const
  // an uncompressed true colour TGA of one pixel: 18 bytes of header and BGR
  ONE_PIXEL_TGA: array[0..20] of Byte = (0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 24, 0, 10, 20, 30);

procedure TTestQ3GlWindow.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3gl_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa'));
  FOutput := TStringBuilder.Create;
  FServer := nil;
  FApi := TQ3FakeGlApi.Create;
  FContext := TQ3FakeGlContext.Create(FApi);
  FScreen := TQ3FakeScreen.Create(FContext);
  FScreenKeeper := FScreen;
  FOpened := 0;
end;

procedure TTestQ3GlWindow.TearDown;
begin
  FServer.Free;
  FScreenKeeper := nil;
  FEvents := nil;
  FOutput.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestQ3GlWindow.Opener: TQ3ScreenOpener;
begin
  Result :=
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      FEvents := AEvents;
      Inc(FOpened);
      Result := FScreenKeeper;
    end;
end;

function TTestQ3GlWindow.CreateServer(const AArguments: array of string;
  const AOpener: TQ3ScreenOpener): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  // q3config.cfg is read and written in a folder of the test, never in the default one of the machine
  LArguments := TArray<string>.Create('-fs_homepath', TPath.Combine(FFolder, 'home'));
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  LClock := TManualClock.Create;
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end, AOpener);
end;

procedure TTestQ3GlWindow.IlFrameDovrebbeAndareAlContestoEdEssereMostrato;
var
  LShader: Integer;
  LData: TBytes;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\gfx'));
  SetLength(LData, Length(ONE_PIXEL_TGA));
  Move(ONE_PIXEL_TGA[0], LData[0], Length(ONE_PIXEL_TGA));
  TFile.WriteAllBytes(TPath.Combine(FFolder, 'baseoa\gfx\test.tga'), LData);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  Assert.AreEqual<Integer>(1, FOpened);
  LShader := FServer.Parts.CgameRendererIntf.RegisterShader('gfx/test');
  FServer.Parts.CgameFrames.BeginFrame;
  FServer.Parts.CgameRendererIntf.DrawStretchPic(0, 0, 16, 16, 0, 0, 1, 1, LShader);
  FServer.Parts.CgameFrames.EndFrame('1');
  Assert.IsTrue(FApi.Count('DrawElements') > 0, FApi.Lines.Text);
  Assert.AreEqual<Integer>(1, FContext.Presents);
  Assert.IsTrue(FServer.Parts.CgameGlCalls.CallCount > 0, 'le chiamate sono ancora contate');
  Assert.IsTrue(FOutput.ToString.Contains('fake OpenGL'), FOutput.ToString);
end;

procedure TTestQ3GlWindow.SenzaOpzioneNonDovrebbeAprirsiNessunaFinestra;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame'], Opener());
  Assert.AreEqual<Integer>(0, FOpened);
  Assert.IsFalse(Assigned(FServer.Parts.Screen));
end;

procedure TTestQ3GlWindow.SenzaAperturaDellaFinestraDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], nil).Free;
    end, EQ3ProgramException);
end;

// the manual clock moves only while the loop waits for its frame
function TTestQ3GlWindow.MillisecondsOfThreeFrames: Integer;
var
  LStart: Integer;
begin
  LStart := FServer.Parts.Clock.Milliseconds;
  Assert.AreEqual<Integer>(3, FServer.Parts.Loop.Run);
  Result := FServer.Parts.Clock.Milliseconds - LStart;
end;

procedure TTestQ3GlWindow.ConLaFinestraIlGiroDovrebbeSeguireComMaxFps;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '3'], Opener());
  // 1000 div 85
  Assert.AreEqual<Integer>(33, MillisecondsOfThreeFrames);
  FreeAndNil(FServer);
  // the "set" line wins over the default of the variable
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '3', '+set', 'com_maxfps', '20'],
    Opener());
  Assert.AreEqual<Integer>(150, MillisecondsOfThreeFrames);
end;

procedure TTestQ3GlWindow.SenzaFinestraIlGiroDovrebbeSeguireSvFps;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-frames', '3'], nil);
  Assert.AreEqual<Integer>(150, MillisecondsOfThreeFrames);
end;

procedure TTestQ3GlWindow.ChiudereLaFinestraDovrebbeFermareIlCiclo;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '5'], Opener());
  FScreen.Open := False;
  Assert.AreEqual<Integer>(1, FServer.Parts.Loop.Run);
  Assert.AreEqual<Integer>(1, FScreen.Pumps);
end;

procedure TTestQ3GlWindow.UnaFinestraCheNonSiApreDovrebbeUscireConLaRagione;
var
  LClock: IClock;
  LCode: Integer;
begin
  LClock := TManualClock.Create;
  LCode := TQ3Application.Run(['-fs_basepath', FFolder, '-cgame', '-glwindow'], TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      raise EQ3ProgramException.Create(SNoContext);
    end);
  Assert.AreEqual<Integer>(Q3_EXIT_FAILURE, LCode);
  Assert.IsTrue(FOutput.ToString.Contains('Fatal: no OpenGL here'), FOutput.ToString);
end;

procedure TTestQ3GlWindow.EscDovrebbeFermareIlCiclo;
var
  LEvent: TGameHostEvent;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '5'], Opener());
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := VK_ESCAPE;
  FEvents.Post(LEvent);
  Assert.AreEqual<Integer>(1, FServer.Parts.Loop.Run);
end;

// the console of the window and the menus: "quit" and "Leave arena"
procedure TTestQ3GlWindow.QuitEDisconnectDellaFinestraDovrebberoFermareIlCiclo;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  FServer.Parts.ClientConsole.Commands.ExecuteString('quit');
  Assert.IsTrue(FServer.Parts.Loop.IsQuitRequested);
  FreeAndNil(FServer);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  FServer.Parts.ClientConsole.Commands.ExecuteString('disconnect');
  Assert.IsTrue(FServer.Parts.Loop.IsQuitRequested);
end;

procedure TTestQ3GlWindow.MapDallaConsoleDelClientDovrebbeArrivareAlServer;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\maps'));
  TFile.WriteAllText(TPath.Combine(FFolder, 'baseoa\maps\q3dm1.bsp'), 'x');
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  FServer.Parts.ClientConsole.Commands.ExecuteString('map q3dm1');
  Assert.AreEqual('map q3dm1'#10, string(FServer.Parts.Console.Buffer.Pending));
end;

// Demos, Cinematics, Mods and the server list of the main menu end in these commands
procedure TTestQ3GlWindow.IComandiDelMenuPrincipaleNonServitiNonDovrebberoFermareIlProgramma;
const
  LINES: array[0..5] of AnsiString = ('demo prova', 'cinematic idlogo.RoQ', 'vid_restart', 'localservers',
    'globalservers 0 68', 'connect 10.0.0.1');
var
  LLine: AnsiString;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  for LLine in LINES do
    FServer.Parts.ClientConsole.Commands.ExecuteString(LLine);
  Assert.IsFalse(FServer.Parts.Loop.IsQuitRequested);
  // "demo" is served: it only takes note, the file is opened on the next pass of the loop
  Assert.IsFalse(FOutput.ToString.Contains('Unknown command "demo"'), FOutput.ToString);
  // "cinematic" and "vid_restart" are served: a file that is not there plays nothing, the same fs_game does not start the
  // program again (the restart in place waits for the loop)
  Assert.IsFalse(FOutput.ToString.Contains('Unknown command "cinematic"'), FOutput.ToString);
  Assert.IsFalse(FOutput.ToString.Contains('Unknown command "vid_restart"'), FOutput.ToString);
  Assert.IsFalse(FServer.Parts.RestartRequested);
  Assert.IsTrue(FOutput.ToString.Contains('Unknown command "connect"'), FOutput.ToString);
end;

// the menu Mods: trap_Cvar_Set( "fs_game", ... ), "vid_restart;". Since 2026-12-19 the file system moves in place
// (FS_Restart in the stage of the loop) instead of starting the program again. The folder of the test has neither
// default.cfg nor vm/ui.qvm (the C would end in ERR_FATAL there): the stage itself is tested on the data of
// OpenArena (Tests.Quake3.NetGameFolder)
procedure TTestQ3GlWindow.UnaModSceltaDovrebbeCambiareIlFileSystemSulPosto;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  FServer.Parts.ClientConsole.CVars.SetValueText('fs_game', 'missionpack');
  FServer.Parts.ClientConsole.Commands.ExecuteString('vid_restart');
  Assert.IsTrue(FServer.Parts.VideoRestart.IsPending);
  Assert.IsFalse(FServer.Parts.Loop.IsQuitRequested);
  Assert.IsFalse(FServer.Parts.RestartRequested);
end;

// no map: the client is not connected, so the line that nobody takes is said to be unknown
procedure TTestQ3GlWindow.UnTastoNumericoDovrebbeEssereEseguitoNellaConsoleDelClient;
var
  LEvent: TGameHostEvent;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '1'], Opener());
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := Ord('3');
  FEvents.Post(LEvent);
  FServer.Parts.Loop.Run;
  Assert.IsTrue(FOutput.ToString.Contains('Unknown command "weapon"'), FOutput.ToString);
end;

procedure TTestQ3GlWindow.ConLaConsoleApertaITastiNonDovrebberoArrivareAlGiocatore;
var
  LChar: Char;

  procedure Press(AKey, AScanCode: Integer; ACharacter: Cardinal);
  var
    LEvent: TGameHostEvent;
  begin
    LEvent := TGameHostEvent.Make(hekKeyDown);
    LEvent.VirtualKey := AKey;
    LEvent.ScanCode := AScanCode;
    LEvent.Character := ACharacter;
    FEvents.Post(LEvent);
  end;

begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '1'], Opener());
  // the key below Esc
  Press(VK_OEM_5, $29, 0);
  Press(Ord('W'), $11, Ord('w'));
  Assert.IsFalse(FServer.Parts.Input.IsHeld(Ord('W')), 'il tasto di movimento e'' della console');
  Press(VK_BACK, 0, 0);
  for LChar in '/pippo' do
    Press(Ord(UpCase(LChar)), 0, Ord(LChar));
  Press(VK_RETURN, 0, 0);
  Assert.AreEqual('pippo'#10, string(FServer.Parts.ClientConsole.Buffer.Pending));
  FServer.Parts.Loop.Run;
  Assert.IsTrue(FOutput.ToString.Contains('Unknown command "pippo"'), FOutput.ToString);
end;

procedure TTestQ3GlWindow.LAvvioDellaFinestraDovrebbeEseguireIFileDiConfigurazione;
var
  LBase: string;
begin
  LBase := TPath.Combine(FFolder, 'baseoa');
  TFile.WriteAllText(TPath.Combine(LBase, 'default.cfg'), 'unbindall'#10'bind w "echo gioco"'#10'bind t messagemode'#10);
  TFile.WriteAllText(TPath.Combine(LBase, 'autoexec.cfg'), 'bind F2 "vote no"'#10'set cg_prova 1'#10);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '+set', 'cg_prova', '5'], Opener());
  Assert.IsTrue(FOutput.ToString.Contains('execing default.cfg'), FOutput.ToString);
  Assert.AreEqual('+forward', string(FServer.Parts.ClientKeys.GetBinding(Ord('w'))));
  Assert.AreEqual('messagemode', string(FServer.Parts.ClientKeys.GetBinding(Ord('t'))));
  Assert.AreEqual('vote no', string(FServer.Parts.ClientKeys.GetBinding(146)));
  // the command line wins over the files (Com_StartupVariable)
  Assert.AreEqual('5', string(FServer.Parts.ClientConsole.CVars.VariableString('cg_prova')));
  Assert.AreEqual('', string(FServer.Parts.ClientConsole.Buffer.Pending));
end;

// "t" of default.cfg, then Con_MessageMode_f, Message_Key and Esc through the chain the factory assembles
procedure TTestQ3GlWindow.ConLaChatApertaITastiNonDovrebberoArrivareAlGiocatore;

  procedure Press(AKey, AScanCode: Integer; ACharacter: Cardinal);
  var
    LEvent: TGameHostEvent;
  begin
    LEvent := TGameHostEvent.Make(hekKeyDown);
    LEvent.VirtualKey := AKey;
    LEvent.ScanCode := AScanCode;
    LEvent.Character := ACharacter;
    FEvents.Post(LEvent);
  end;

begin
  TFile.WriteAllText(TPath.Combine(FFolder, 'baseoa\default.cfg'), 'bind t messagemode'#10);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '1'], Opener());
  Press(Ord('T'), $14, Ord('t'));
  FServer.Parts.Loop.Run;
  Assert.IsTrue(FServer.Parts.ChatLine.IsActive, FOutput.ToString);
  Press(Ord('W'), $11, Ord('w'));
  Assert.IsFalse(FServer.Parts.Input.IsHeld(Ord('W')), 'il tasto di movimento e'' della chat');
  Press(VK_ESCAPE, 1, 27);
  Assert.IsFalse(FServer.Parts.ChatLine.IsActive);
  Assert.IsFalse(FServer.Parts.Input.IsQuitRequested, 'Esc ha chiuso solo la chat');
end;

procedure TTestQ3GlWindow.LaConsoleDelClientDovrebbeAvereIComandiDellaChatAUnGiocatore;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  Assert.AreEqual('1', string(FServer.Parts.ClientConsole.CVars.VariableString('r_gamma')));
  FServer.Parts.ClientConsole.Commands.ExecuteString('cmdlist');
  Assert.IsTrue(FOutput.ToString.Contains('messagemode3'), FOutput.ToString);
  Assert.IsTrue(FOutput.ToString.Contains('messagemode4'), FOutput.ToString);
  // cgame non e' ancora partito: nessun bersaglio e nessun errore
  FServer.Parts.ClientConsole.Commands.ExecuteString('messagemode3');
  FServer.Parts.ClientConsole.Commands.ExecuteString('messagemode4');
  Assert.IsFalse(FServer.Parts.ChatLine.IsActive);
end;

procedure TTestQ3GlWindow.AllUscitaDovrebbeScrivereQ3ConfigNellaHomepath;
var
  LFile: string;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '1'], Opener());
  FServer.Parts.ClientConsole.Commands.ExecuteString('bind x +moveup');
  FServer.Run;
  LFile := TPath.Combine(FFolder, 'home\baseoa\q3config.cfg');
  Assert.IsTrue(TFile.Exists(LFile), FOutput.ToString);
  Assert.IsTrue(TFile.ReadAllText(LFile).Contains('bind x "+moveup"'), TFile.ReadAllText(LFile));
  Assert.IsTrue(TFile.ReadAllText(LFile).Contains('seta sensitivity "5"'), TFile.ReadAllText(LFile));
  Assert.IsFalse(TFile.Exists(TPath.Combine(FFolder, 'baseoa\q3config.cfg')), 'mai nella cartella dei dati');
end;

procedure TTestQ3GlWindow.SenzaCambiamentiNonDovrebbeScrivereQ3Config;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '-frames', '1'], Opener());
  FServer.Run;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FFolder, 'home\baseoa\q3config.cfg')), FOutput.ToString);
end;

procedure TTestQ3GlWindow.Q3ConfigDovrebbeEssereRieseguitoPrimaDiAutoexec;
var
  LHome: string;
begin
  LHome := TPath.Combine(FFolder, 'home\baseoa');
  TDirectory.CreateDirectory(LHome);
  TFile.WriteAllText(TPath.Combine(LHome, 'q3config.cfg'),
    'unbindall'#10'bind w "+back"'#10'bind x "+moveup"'#10'seta sensitivity "8"'#10);
  TFile.WriteAllText(TPath.Combine(FFolder, 'baseoa\autoexec.cfg'), 'bind x +movedown'#10);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  Assert.AreEqual('+back', string(FServer.Parts.ClientKeys.GetBinding(Ord('w'))));
  Assert.AreEqual('+movedown', string(FServer.Parts.ClientKeys.GetBinding(Ord('x'))));
  Assert.AreEqual('8', string(FServer.Parts.ClientConsole.CVars.VariableString('sensitivity')));
end;

procedure TTestQ3GlWindow.ConSafeQ3ConfigNonDovrebbeEssereEseguito;
var
  LHome: string;
begin
  LHome := TPath.Combine(FFolder, 'home\baseoa');
  TDirectory.CreateDirectory(LHome);
  TFile.WriteAllText(TPath.Combine(LHome, 'q3config.cfg'), 'unbindall'#10'bind w "+back"'#10);
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow', '+safe'], Opener());
  Assert.AreEqual('+forward', string(FServer.Parts.ClientKeys.GetBinding(Ord('w'))), FOutput.ToString);
  Assert.AreEqual<Integer>(0, Length(FServer.Parts.StartupLines));
end;

// the RoQ of the Cinematic tests in the video folder of the game
procedure TTestQ3GlWindow.PutVideo;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\video'));
  TFile.Copy(TTestFiles.DataFile('Cinematic', 'basic.roq'), TPath.Combine(FFolder, 'baseoa\video\basic.roq'));
end;

// trap_CIN_PlayCinematic, trap_CIN_RunCinematic and trap_CIN_DrawCinematic of cgame and ui go to the RoQ table, whose
// frame is drawn by the renderer of the window (re.DrawStretchRaw)
procedure TTestQ3GlWindow.IFilmatiDiCgameEUiDovrebberoEssereDisegnatiDalRenderer;
var
  LHandle, LCalls: Integer;
begin
  PutVideo;
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  Assert.IsTrue(Assigned(FServer.Parts.Cinematics));
  LHandle := FServer.Parts.Cinematics.Play('basic.roq', 0, 0, 320, 240, 0);
  Assert.AreEqual(0, LHandle);
  Assert.AreEqual(Q3_FMV_PLAY, FServer.Parts.Cinematics.Run(LHandle));
  FServer.Parts.CgameFrames.BeginFrame;
  LCalls := FServer.Parts.CgameGlCalls.CallCount;
  FServer.Parts.Cinematics.Draw(LHandle);
  FServer.Parts.CgameFrames.EndFrame('1');
  Assert.IsTrue(FServer.Parts.CgameGlCalls.CallCount > LCalls, 'the frame of the cinematic is drawn');
  Assert.IsTrue(FApi.Count('TexImage2D') + FApi.Count('TexSubImage2D') > 0, FApi.Lines.Text);
  // a file that is not there: -1, as CIN_PlayCinematic
  Assert.AreEqual(-1, FServer.Parts.Cinematics.Play('missing.roq', 0, 0, 320, 240, 0));
end;

// cl_cin.c has one cinTable: the "cinematic" command takes the next free handle of the table cgame and ui use
procedure TTestQ3GlWindow.IlComandoCinematicDovrebbeUsareLaTabellaDiCgameEUi;
begin
  PutVideo;
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame', '-glwindow'], Opener());
  Assert.AreEqual(0, FServer.Parts.Cinematics.Play('basic.roq', 0, 0, 320, 240, 0));
  Assert.AreEqual(Q3_FMV_EOF, FServer.Parts.Cinematics.Run(1));
  FServer.Parts.ClientConsole.Commands.ExecuteString('cinematic basic.roq');
  Assert.IsTrue(FServer.Parts.Cinematic.IsPlaying, FOutput.ToString);
  Assert.AreEqual(Q3_FMV_PLAY, FServer.Parts.Cinematics.Run(1));
end;

procedure TTestQ3GlWindow.SenzaFinestraCgameNonDovrebbeAvereLaTabellaDeiFilmati;
begin
  FServer := CreateServer(['-fs_basepath', FFolder, '-cgame'], Opener());
  Assert.IsFalse(Assigned(FServer.Parts.Cinematics));
  Assert.IsFalse(Assigned(FServer.Parts.Cinematic));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3GlWindow);

end.
