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
    procedure ChiudereLaFinestraDovrebbeFermareIlCiclo;
    [Test]
    procedure UnaFinestraCheNonSiApreDovrebbeUscireConLaRagione;
    [Test]
    procedure EscDovrebbeFermareIlCiclo;
    [Test]
    procedure UnTastoNumericoDovrebbeEssereEseguitoNellaConsoleDelClient;
    [Test]
    procedure ConLaConsoleApertaITastiNonDovrebberoArrivareAlGiocatore;
  end;

implementation

uses
  System.IOUtils, Winapi.Windows, DelphiDoom.GameHost.Types, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory,
  DelphiDoom.Quake3.Application;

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
begin
  Assert.IsTrue(TQ3CommandLine.Parse(AArguments, LOptions, LError), LError);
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

initialization
  TDUnitX.RegisterTestFixture(TTestQ3GlWindow);

end.
