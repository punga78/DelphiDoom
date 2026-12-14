{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the menu of the game with the  }
{  real ui.qvm of OpenArena 0.8.8 on oa_dm1, a fake screen and a manual clock  }
{  (ignored if the files are not there)                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MenuReach;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3MenuReach = class
  public
    [Test]
    procedure EscDovrebbeAprireEChiudereIlMenuDiGioco;
    [Test]
    procedure SenzaMappaDovrebbeAprireIlMenuPrincipaleEDisconnectTornarci;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, Winapi.Windows, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Tests.Quake3.ScreenFake,
  DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Q3Render.GlContextFake, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Skip, DelphiDoom.Q3Host.ServerSnapshots;

function OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3MenuReach.EscDovrebbeAprireEChiudereIlMenuDiGioco;
const
  MAXIMUM_FRAMES = 100;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LHome: string;
  LClock: IClock;
  LScreen: IQ3Screen;
  LEvents: IGameHostEventSink;
  LServer: TQ3DedicatedServer;
  LFrame: Integer;

  procedure PressEsc;
  var
    LEvent: TGameHostEvent;
  begin
    LEvent := TGameHostEvent.Make(hekKeyDown);
    LEvent.VirtualKey := VK_ESCAPE;
    LEvent.ScanCode := 1;
    LEvents.Post(LEvent);
    LEvent.Kind := hekKeyUp;
    LEvents.Post(LEvent);
    LServer.Parts.Loop.RunFrame;
  end;

begin
  // q3config.cfg is read and written in a folder of the test
  LHome := TPath.Combine(TPath.GetTempPath, 'ddq3menu_' + TGUID.NewGuid.ToString.Substring(1, 8));
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', LHome, '-cgame', '-glwindow',
    '+map', 'oa_dm1'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(TQ3FakeGlApi.Create));
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
    end,
    function(const ASink: IGameHostEventSink): IQ3Screen
    begin
      LEvents := ASink;
      Result := LScreen;
    end);
  try
    LFrame := 0;
    while (LFrame < MAXIMUM_FRAMES) and (LServer.Parts.ClientDriver.Draws < 3) do
    begin
      LServer.Parts.Loop.RunFrame;
      Inc(LFrame);
    end;
    Assert.IsTrue(LServer.Parts.Dummy.Phase = TQ3DummyClientPhase.Playing, 'il client non e'' in partita');
    Assert.IsTrue(LServer.Parts.ClientUi.IsRunning, 'ui non e'' partita');
    Assert.IsFalse(LServer.Parts.ClientUi.IsActive);
    PressEsc;
    Assert.IsTrue(LServer.Parts.ClientUi.IsActive, 'Esc apre il menu');
    Assert.AreEqual<Integer>(1, LServer.Parts.ClientConsole.CVars.VariableIntegerValue('cl_paused'));
    // ADD BOTS, REMOVE BOTS and RESTART ARENA are not grey
    Assert.AreEqual<Integer>(1, LServer.Parts.ClientConsole.CVars.VariableIntegerValue('sv_running'));
    Assert.AreEqual<Integer>(1, LServer.Parts.ClientConsole.CVars.VariableIntegerValue('bot_enable'));
    // a frame of the menu over the paused game
    LServer.Parts.Loop.RunFrame;
    PressEsc;
    Assert.IsFalse(LServer.Parts.ClientUi.IsActive, 'Esc chiude il menu');
    Assert.AreEqual<Integer>(0, LServer.Parts.ClientConsole.CVars.VariableIntegerValue('cl_paused'));
    Assert.IsFalse(LServer.Parts.Loop.IsQuitRequested);
  finally
    LServer.Free;
    LEvents := nil;
    if TDirectory.Exists(LHome) then
      TDirectory.Delete(LHome, True);
  end;
end;

procedure TTestQ3MenuReach.SenzaMappaDovrebbeAprireIlMenuPrincipaleEDisconnectTornarci;
const
  MAXIMUM_FRAMES = 100;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LHome: string;
  LClock: IClock;
  LScreen: IQ3Screen;
  LServer: TQ3DedicatedServer;

  procedure PlayMap;
  var
    LFrame: Integer;
    LDraws: Integer;
  begin
    LDraws := LServer.Parts.ClientDriver.Draws;
    LServer.Parts.ClientConsole.Commands.ExecuteString('map oa_dm1');
    LFrame := 0;
    while (LFrame < MAXIMUM_FRAMES) and (LServer.Parts.ClientDriver.Draws < LDraws + 3) do
    begin
      LServer.Parts.Loop.RunFrame;
      Inc(LFrame);
    end;
    Assert.IsTrue(LServer.Parts.Server.IsRunning, 'il server non e'' partito');
    Assert.IsTrue(LServer.Parts.Dummy.Phase = TQ3DummyClientPhase.Playing, 'il client non e'' in partita');
  end;

  function Bots: Integer;
  var
    LSlot: Integer;
  begin
    Result := 0;
    for LSlot := 0 to 7 do
      if (LServer.Parts.Server.ClientPhase[LSlot] >= TQ3ServerClientPhase.Connected) and
        LServer.Parts.Server.ClientIsBot[LSlot] then
        Inc(Result);
  end;

  // what the menu of the game runs: the lines go from the console of the client to the server
  procedure RunFromMenu(const ALine: AnsiString);
  begin
    LServer.Parts.ClientConsole.Commands.ExecuteString(ALine);
    LServer.Parts.Loop.RunFrame;
    LServer.Parts.Loop.RunFrame;
  end;

  procedure CheckMainMenu;
  begin
    LServer.Parts.Loop.RunFrame;
    Assert.IsFalse(LServer.Parts.Server.IsRunning, 'il server gira');
    Assert.IsTrue(LServer.Parts.ClientUi.IsRunning, 'ui non e'' partita');
    Assert.IsTrue(LServer.Parts.ClientUi.IsActive, 'il menu principale non e'' su');
    LServer.Parts.Loop.RunFrame;
  end;

begin
  LHome := TPath.Combine(TPath.GetTempPath, 'ddq3main_' + TGUID.NewGuid.ToString.Substring(1, 8));
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', LHome, '-cgame',
    '-glwindow'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(TQ3FakeGlApi.Create));
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
    end,
    function(const ASink: IGameHostEventSink): IQ3Screen
    begin
      Result := LScreen;
    end);
  try
    CheckMainMenu;
    PlayMap;
    // "Leave arena"
    LServer.Parts.ClientConsole.Commands.ExecuteString('disconnect');
    CheckMainMenu;
    Assert.IsTrue(LServer.Parts.Dummy.Phase = TQ3DummyClientPhase.Waiting);
    Assert.IsFalse(LServer.Parts.ClientGame.IsRunning);
    // a second game after the first, with a new botlib
    PlayMap;
    RunFromMenu('addbot Sarge 3');
    Assert.AreEqual(1, Bots, 'il bot non c''e''');
    RunFromMenu('map_restart 0');
    Assert.AreEqual(1, Bots, 'il bot non c''e'' dopo il riavvio');
    Assert.IsTrue(LServer.Parts.Dummy.Phase = TQ3DummyClientPhase.Playing);
    Assert.IsFalse(LServer.Parts.Loop.IsQuitRequested);
  finally
    LServer.Free;
    if TDirectory.Exists(LHome) then
      TDirectory.Delete(LHome, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MenuReach);

end.
