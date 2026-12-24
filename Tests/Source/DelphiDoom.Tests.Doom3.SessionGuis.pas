{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the guis of the session of the Doom 3 headless program }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SessionGuis;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.SessionMenu.Intf,
  DelphiDoom.D3Host.SessionMenu.Types, DelphiDoom.D3Host.SessionMenu, DelphiDoom.Doom3.SessionGuis, DelphiDoom.Tests.D3Host.SessionWorld;

type
  /// <summary>
  ///   The menus of the session on the gui library (a main menu and an intro written for the test, in memory): what
  ///   the screen counts, a click on a window, the time events that give the commands
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SessionGuis = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IInterface;
    FState: TD3CommonState;
    FWorld: TFakeSessionWorld;
    FWorldRef: IInterface;
    FGuis: TD3SessionGuis;
    FGuisRef: IInterface;
    FMenu: TD3SessionMenu;
    FMenuRef: ID3SessionMenu;
    procedure Click(const AWindow: AnsiString);
    procedure RunFrames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeContareCioCheIlMenuDisegna;
    [Test]
    procedure IlClicDovrebbeIniziareLaPartitaDopoLAnimazione;
    [Test]
    procedure IlClicDovrebbeUscire;
    [Test]
    procedure UnaGuiCheNonCeDovrebbeEssereDisegnataComeInvalida;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Factory, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.Doom3.GuiWindowProbe.Intf, DelphiDoom.Doom3.SessionScreen.Types, DelphiDoom.Tests.Doom3.View.Data;

const
  SMainMenu = 'windowDef Desktop {'#10 +
    '  rect 0, 0, 640, 480'#10 +
    '  backcolor 0, 0, 0, 1'#10 +
    '  menugui 1'#10 +
    '  windowDef NewGame {'#10 +
    '    rect 100, 100, 200, 40'#10 +
    '    backcolor 0, 0, 1, 1'#10 +
    '    onAction {'#10 +
    '      set "gui::skill" "2" ;'#10 +
    '      resetTime "Anim" "0" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '  windowDef Quit {'#10 +
    '    rect 100, 200, 200, 40'#10 +
    '    backcolor 1, 0, 0, 1'#10 +
    '    onAction {'#10 +
    '      set "cmd" "quit" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '  windowDef Anim {'#10 +
    '    rect 0, 0, 0, 0'#10 +
    '    visible 0'#10 +
    '    notime 1'#10 +
    '    onTime 100 {'#10 +
    '      set "cmd" "startgame game/test" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '}'#10;
  SIntro = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'  backcolor 0, 1, 0, 1'#10'}'#10;
  // 60 Hz frames
  FRAME_MSEC = 16;

{ TTestDoom3SessionGuis }

procedure TTestDoom3SessionGuis.Setup;
var
  LServices: TD3SessionMenuServices;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('guis/mainmenu.gui', SMainMenu);
  FFiles.SetFile('guis/intro.gui', SIntro);
  FState := TD3CommonState.Create;
  FWorld := TFakeSessionWorld.Create;
  FWorldRef := FWorld as IInterface;
  FGuis := TD3SessionGuis.Create(FFiles,
    function: IDeclFinder
    begin
      Result := TDeclFactory.CreateStandardManagerOnFileSystem(
        TD3ViewTestData.CreateFileSystem(TD3ViewTestData.CreateDisk));
    end);
  FGuisRef := FGuis as IInterface;
  LServices := Default(TD3SessionMenuServices);
  LServices.Guis := FGuis;
  LServices.Screen := FGuis;
  LServices.Host := FWorld;
  LServices.Sounds := FWorld;
  LServices.CVars := FWorld;
  LServices.Values := FWorld;
  LServices.Buffer := FWorld;
  FMenu := TD3SessionMenu.Create(FState, LServices);
  FMenuRef := FMenu;
end;

procedure TTestDoom3SessionGuis.TearDown;
begin
  FMenuRef := nil;
  FGuisRef := nil;
  FWorldRef := nil;
  FreeAndNil(FState);
  FFilesRef := nil;
end;

procedure TTestDoom3SessionGuis.Click(const AWindow: AnsiString);
var
  LProbe: ID3GuiWindowProbe;
  LCursorX, LCursorY, LX, LY: Single;
begin
  Assert.IsTrue(Supports(FMenu.ActiveGui, ID3GuiWindowProbe, LProbe));
  Assert.IsTrue(LProbe.TryWindowCenter(AWindow, LX, LY), string(AWindow));
  LProbe.GetCursor(LCursorX, LCursorY);
  FMenu.ProcessEvent(TD3SysEvent.Make(SE_MOUSE, Round(LX - LCursorX), Round(LY - LCursorY)));
  FMenu.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 1));
  FMenu.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 0));
end;

procedure TTestDoom3SessionGuis.RunFrames(const ACount: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to ACount do
  begin
    FState.FrameTime := FState.FrameTime + FRAME_MSEC;
    FMenu.GuiFrameEvents;
    FMenu.UpdateScreen;
  end;
end;

procedure TTestDoom3SessionGuis.DovrebbeContareCioCheIlMenuDisegna;
var
  LStats: TArray<TD3SessionScreenStats>;
  LFirst: UInt64;
begin
  FMenu.StartMenu(True);
  FMenu.UpdateScreen;
  LStats := FGuis.Stats;
  Assert.AreEqual(1, Integer(Length(LStats)));
  Assert.AreEqual('gui guis/mainmenu.gui', string(LStats[0].What));
  // the desktop and the two buttons have a back color, the menu gui draws the cursor; the animation is not visible
  Assert.AreEqual(4, LStats[0].Quads);
  Assert.AreEqual(16, LStats[0].Verts);
  LFirst := LStats[0].Digest;
  FMenu.UpdateScreen;
  LStats := FGuis.Stats;
  Assert.AreEqual(2, LStats[0].Frames);
  Assert.AreEqual(8, LStats[0].TotalQuads);
  Assert.AreEqual(LFirst, LStats[0].Digest, 'the same screen gives the same digest');
end;

procedure TTestDoom3SessionGuis.IlClicDovrebbeIniziareLaPartitaDopoLAnimazione;
begin
  FMenu.StartMenu(False);
  Click('NewGame');
  RunFrames(3);
  Assert.AreEqual(-1, FWorld.Log.IndexOf('new game game/test'), 'the animation has not reached 100 ms');
  RunFrames(10);
  Assert.AreNotEqual(-1, FWorld.Log.IndexOf('new game game/test'));
  Assert.AreEqual(2, FWorld.GetInteger('g_skill'));
  Assert.AreEqual('guis/intro.gui', string(FMenu.ActiveGuiName));
end;

procedure TTestDoom3SessionGuis.IlClicDovrebbeUscire;
begin
  FMenu.StartMenu(False);
  Click('Quit');
  Assert.AreEqual('quit', FWorld.Log[FWorld.Log.Count - 1]);
  Assert.IsFalse(FMenu.IsActive);
end;

procedure TTestDoom3SessionGuis.UnaGuiCheNonCeDovrebbeEssereDisegnataComeInvalida;
var
  LStats: TArray<TD3SessionScreenStats>;
begin
  FMenu.BeginMapChange('maps/game/none');
  Assert.IsFalse(FGuis.CheckGui('guis/map/none.gui'));
  FMenu.UpdateScreen;
  FMenu.EndMapChange;
  LStats := FGuis.Stats;
  Assert.AreEqual('loading guis/map/loading.gui', string(LStats[0].What),
    'FindGui of a missing file gives the Invalid GUI desktop');
  Assert.IsTrue(FGuis.Log.Warnings.Text.Contains('Couldn''t load gui: ''guis/map/loading.gui'''), FGuis.Log.Warnings.Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SessionGuis);

end.
