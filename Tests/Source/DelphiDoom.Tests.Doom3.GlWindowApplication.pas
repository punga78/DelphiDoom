{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - Doom3 -glwindow without a window  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GlWindowApplication;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Backend.GlContext.Intf, DelphiDoom.Tests.Wad.MemoryWriteDisk, DelphiDoom.Tests.Doom3.FakeGlContext;

type
  /// <summary>
  ///   Doom3 -glwindow on the game in memory of TTestDoom3SyntheticGame with a window that is not one and the
  ///   recording device (no context, no driver): the renderer made again for every map, the frames outside the game
  ///   with -events or with the devices of the window (here recorded events given as the devices)
  /// </summary>
  [TestFixture]
  [Category('doom3')]
  TTestDoom3GlWindowApplication = class(TObject)
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    FContext: TTestDoom3FakeGlContext;
    FContextRef: ID3GlContext;
    // what the factory of the input gives (nil: a window without devices) and how many times it was asked
    FDevices: ID3InputFeed;
    FDeviceRequests: Integer;
    FDeviceContext: ID3GlContext;
    function Run(const AArguments: TArray<string>): Integer;
    function Output: string;
    procedure UseClickAsDevices(const AFrame: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The next level: the window draws the map b with a second renderer</summary>
    [Test]
    procedure DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
    /// <summary>With -events the window stays after died, the click restarts the map and the drawing goes on</summary>
    [Test]
    procedure ConEventsDovrebbeRicominciareDopoLaMorte;
    /// <summary>Without -events the window ends when the map is no longer in game, as before</summary>
    [Test]
    procedure SenzaEventsLaMorteDovrebbeChiudereLaFinestra;
    /// <summary>The devices of the window, as -events: the click after died restarts the map</summary>
    [Test]
    procedure ConIDispositiviDovrebbeRicominciareDopoLaMorte;
    /// <summary>A Quit of the menu clicked with the mouse: exit 0, the lines of the run written</summary>
    [Test]
    procedure IlQuitDelMenuDovrebbeUscireConZeroEScrivereIlResoconto;
    /// <summary>ESC in game opens the main menu, its Quit clicked: exit 0 with the map loaded</summary>
    [Test]
    procedure IlQuitDelMenuPrincipaleInPartitaDovrebbeUscireConZero;
    /// <summary>With -events the devices of the window are not asked: one source of events</summary>
    [Test]
    procedure ConEventsNonDovrebbeLeggereIDispositivi;
    /// <summary>The factory of the input is not optional</summary>
    [Test]
    procedure DovrebbeRifiutareUnaFabbricaDellInputNil;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.RecordedInput,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.RecordingGlDevice, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.GlWindowApplication,
  DelphiDoom.Tests.D3Backend.FakeRecorder, DelphiDoom.Tests.Doom3.SyntheticGame;

const
  // the restart menu of TTestDoom3SyntheticGame with a Quit instead of Restart
  SRestartGui = 'c:\doom3\base\guis\restart.gui';
  // the main menu that ESC opens in game: the same Quit on the whole screen
  SMainMenuGui = 'c:\doom3\base\guis\mainmenu.gui';
  SQuitMenu = 'windowDef Desktop {'#10 +
    '  rect 0, 0, 640, 480'#10 +
    '  menugui 1'#10 +
    '  windowDef Quit {'#10 +
    '    rect 0, 0, 640, 480'#10 +
    '    onAction {'#10 +
    '      set "cmd" "quit" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '}'#10;

{ TTestDoom3GlWindowApplication }

procedure TTestDoom3GlWindowApplication.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FOutput := TStringBuilder.Create;
  FContext := TTestDoom3FakeGlContext.Create;
  FContextRef := FContext;
  // the fixture object lives for every test: what the factory saw starts again
  FDevices := nil;
  FDeviceRequests := 0;
  FDeviceContext := nil;
end;

procedure TTestDoom3GlWindowApplication.TearDown;
begin
  FDeviceContext := nil;
  FDevices := nil;
  FContextRef := nil;
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

function TTestDoom3GlWindowApplication.Run(const AArguments: TArray<string>): Integer;
var
  LContext: ID3GlContext;
begin
  LContext := FContextRef;
  Result := TD3GlWindowApplication.Run(['-glwindow'] + AArguments,
    TTestDoom3SyntheticGame.Environment(FDisk, FOutput),
    function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext
    begin
      Result := LContext;
    end,
    function: ID3GlDevice
    begin
      Result := TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create);
    end,
    function(const AContext: ID3GlContext): ID3InputFeed
    begin
      Inc(FDeviceRequests);
      FDeviceContext := AContext;
      Result := FDevices;
    end);
end;

procedure TTestDoom3GlWindowApplication.UseClickAsDevices(const AFrame: Integer);
begin
  FDevices := TD3RecordedInput.Create([TD3InputEvent.Make(AFrame, iekMouseButton, 1, 1),
    TD3InputEvent.Make(AFrame + 1, iekMouseButton, 1, 0)]);
end;

function TTestDoom3GlWindowApplication.Output: string;
begin
  Result := FOutput.ToString;
end;

procedure TTestDoom3GlWindowApplication.DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '60', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.END_LEVEL_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('backend: 60 frames drawn, 0 failures'), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  Assert.AreEqual(60, FContext.Swaps, 'one swap a frame');
end;

procedure TTestDoom3GlWindowApplication.ConEventsDovrebbeRicominciareDopoLaMorte;
begin
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '80', '+map', 'a',
    '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  // the window runs the frame of the map command before the N frames it draws
  Assert.IsTrue(Output.Contains('session maps: 81 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 2 maps loaded, 1 restarts, '), Output);
  Assert.IsFalse(Output.Contains('backend: 80 frames drawn'), 'nothing drawn with the menu up: ' + Output);
  Assert.IsTrue((FContext.Swaps > 40) and (FContext.Swaps < 80), 'drawn before and after: ' + IntToStr(FContext.Swaps));
end;

procedure TTestDoom3GlWindowApplication.SenzaEventsLaMorteDovrebbeChiudereLaFinestra;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '80', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(FContext.Swaps < 30, 'the window ends with the map: ' + IntToStr(FContext.Swaps));
  Assert.IsFalse(Output.Contains('backend prepared'), Output);
  Assert.AreEqual(1, FDeviceRequests, 'the window is asked for its devices once');
  Assert.IsFalse(Output.Contains('input: the keyboard and the mouse'), Output);
end;

procedure TTestDoom3GlWindowApplication.ConIDispositiviDovrebbeRicominciareDopoLaMorte;
begin
  UseClickAsDevices(40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '80', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.AreEqual(1, FDeviceRequests);
  Assert.IsTrue(FDeviceContext = FContextRef, 'the devices of the window just made');
  Assert.IsTrue(Output.Contains('input: the keyboard and the mouse of the window'), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  Assert.IsTrue(Output.Contains('session maps: 81 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 2 maps loaded, 1 restarts, '), Output);
  Assert.IsTrue((FContext.Swaps > 40) and (FContext.Swaps < 80), 'drawn before and after: ' + IntToStr(FContext.Swaps));
end;

procedure TTestDoom3GlWindowApplication.IlQuitDelMenuDovrebbeUscireConZeroEScrivereIlResoconto;
begin
  FDisk.AddText(SRestartGui, SQuitMenu);
  UseClickAsDevices(40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '80', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('the menu quit the program in frame '), Output);
  Assert.IsTrue(Output.Contains(' frames drawn, 0 failures'), Output);
  Assert.IsTrue(Output.Contains('session maps: '), Output);
  Assert.IsFalse(Output.Contains('Fatal'), Output);
  Assert.IsTrue(FContext.Swaps < 40, 'nothing after the quit: ' + IntToStr(FContext.Swaps));
end;

procedure TTestDoom3GlWindowApplication.IlQuitDelMenuPrincipaleInPartitaDovrebbeUscireConZero;
begin
  FDisk.AddText(SMainMenuGui, SQuitMenu);
  FDevices := TD3RecordedInput.Create([TD3InputEvent.Make(30, iekKey, K_ESCAPE, 1),
    TD3InputEvent.Make(31, iekKey, K_ESCAPE, 0), TD3InputEvent.Make(35, iekMouseButton, 1, 1),
    TD3InputEvent.Make(36, iekMouseButton, 1, 0)]);
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '80', '+map', 'a']), Output);
  Assert.IsTrue(Output.Contains('the menu quit the program in frame '), Output);
  Assert.IsTrue(Output.Contains(' frames drawn, 0 failures'), Output);
  Assert.IsFalse(Output.Contains('Fatal'), Output);
  Assert.IsTrue(FContext.Swaps < 40, 'nothing after the quit: ' + IntToStr(FContext.Swaps));
end;

procedure TTestDoom3GlWindowApplication.ConEventsNonDovrebbeLeggereIDispositivi;
begin
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  UseClickAsDevices(10);
  Assert.AreEqual(D3_EXIT_OK, Run(['-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '30', '+map', 'a']),
    Output);
  Assert.AreEqual(0, FDeviceRequests);
  Assert.IsFalse(Output.Contains('input: the keyboard and the mouse'), Output);
end;

procedure TTestDoom3GlWindowApplication.DovrebbeRifiutareUnaFabbricaDellInputNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlWindowApplication.Run(['-glwindow', '+map', 'a'], TTestDoom3SyntheticGame.Environment(FDisk, FOutput),
        function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext
        begin
          Result := nil;
        end,
        function: ID3GlDevice
        begin
          Result := nil;
        end,
        nil);
    end, EArgumentNilException);
end;

end.
