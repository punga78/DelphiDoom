{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - vid_restart after a change of  }
{  fs_game (the menu Mods) and the command line of the new start              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.VideoRestart;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Quake3.VideoRestart, DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Tests.Quake3.RestartFakes,
  DelphiDoom.Quake3.GameFolder.Intf, DelphiDoom.Tests.Quake3.GameFolderFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3VideoRestart = class
  strict private
    FConsole: TQ3Console;
    FCalls: TStringList;
    FInGame: Boolean;
    FRestart: TQ3VideoRestart;
    FRegistry: IQ3RestartRegistry;
    FClient: TQ3FakeRestartClient;
    procedure CreateRestart(const ACurrentGame: string; AWithRegistry: Boolean = False;
      const AGameFolder: IQ3GameFolderRestarter = nil);
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure FsGameDovrebbeEsistereColGiocoInUso;
    [Test]
    procedure UnaModNuovaDovrebbeFarRipartireIlProgramma;
    [Test]
    procedure IlGiocoDiBaseVuotoOColNomeDovrebbeEssereLoStesso;
    [Test]
    procedure TornareAlGiocoDiBaseDovrebbeFarRipartire;
    [Test]
    procedure InPartitaNonDovrebbeRipartire;
    [Test]
    procedure LaRigaDiComandoDovrebbeTenereSoloSetESafeEAggiungereFsGame;
    [Test]
    procedure ConIlRegistroVidRestartDovrebbeAspettareIlGiroERiavviareComeIlC;
    [Test]
    procedure SndRestartDovrebbeRiavviarePrimaIlSuono;
    [Test]
    procedure FuoriPartitaCgameEIlFileSystemNonDovrebberoRipartire;
    [Test]
    procedure UnaModNuovaConIlRegistroDovrebbeAncoraFarRipartireIlProgramma;
    [Test]
    procedure DopoDetachVidRestartNonDovrebbeRiavviareNulla;
    [Test]
    procedure UnaModNuovaFuoriPartitaDovrebbeCambiareIlFileSystemSulPosto;
    [Test]
    procedure UnaCartellaInvalidaDovrebbeRiavviareComunqueRendererEUi;
    [Test]
    procedure UnaModCheNonSiPuoScrivereDovrebbeFarRipartireIlProgramma;
    [Test]
    procedure UnaModNuovaInPartitaDovrebbeAspettareAncheSulPosto;
    [Test]
    procedure LaModDelServerDovrebbeCambiareIlFileSystemSenzaAvviareCgame;
    [Test]
    procedure UnNomeDiModDelServerCheNonECartellaDovrebbeEssereRifiutato;
    [Test]
    procedure LaModDelServerCheNonSiPuoScrivereDovrebbeLasciareIlClientDovE;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.CommandLine, DelphiDoom.Tests.Quake3.CommandForwarder,
  DelphiDoom.Quake3.Restart.Registry;

procedure TTestQ3VideoRestart.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FCalls := TStringList.Create;
  FInGame := False;
end;

procedure TTestQ3VideoRestart.TearDown;
begin
  // the fixture lives for all its tests: a test that makes no restart must not free the one of the test before
  FreeAndNil(FConsole);
  FreeAndNil(FRestart);
  FRegistry := nil;
  FClient := nil;
  FreeAndNil(FCalls);
end;

procedure TTestQ3VideoRestart.CreateRestart(const ACurrentGame: string; AWithRegistry: Boolean;
  const AGameFolder: IQ3GameFolderRestarter);
var
  LSettings: TQ3VideoRestartSettings;
  LCalls: TStringList;
begin
  LCalls := FCalls;
  LSettings := Default(TQ3VideoRestartSettings);
  if AWithRegistry then
  begin
    FRegistry := TQ3RestartRegistry.Create;
    FRegistry.Add(TQ3RestartStage.Ui, TQ3FakeRestartable.Create('ui', FCalls));
    FRegistry.Add(TQ3RestartStage.ClientGame, TQ3FakeRestartable.Create('cgame', FCalls));
    FRegistry.Add(TQ3RestartStage.Renderer, TQ3FakeRestartable.Create('renderer', FCalls));
    FRegistry.Add(TQ3RestartStage.Sound, TQ3FakeRestartable.Create('sound', FCalls));
    FRegistry.Add(TQ3RestartStage.FileSystem, TQ3FakeRestartable.Create('fs', FCalls));
    // the settings keep the client alive; the test reads and sets it through FClient
    FClient := TQ3FakeRestartClient.Create(FCalls);
    FClient.InGame := True;
    FClient.Feed := 7;
    LSettings.Registry := FRegistry;
    LSettings.Client := FClient;
    LSettings.FileSystem := TQ3FakeFileSystemRestarter.Create(FCalls);
  end;
  LSettings.CVars := FConsole.CVars;
  LSettings.CurrentGame := ACurrentGame;
  LSettings.BaseGame := 'baseoa';
  LSettings.Print := TQ3FakeForwardPrint.Create(FCalls);
  LSettings.InGame :=
    function: Boolean
    begin
      Result := FInGame;
    end;
  LSettings.Restart :=
    procedure(AGame: string)
    begin
      LCalls.Add('restart ' + AGame);
    end;
  LSettings.GameFolder := AGameFolder;
  FRestart := TQ3VideoRestart.Create(LSettings);
  FRestart.Register(FConsole.Commands);
end;

function TTestQ3VideoRestart.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3VideoRestart.FsGameDovrebbeEsistereColGiocoInUso;
begin
  CreateRestart('missionpack');
  Assert.AreEqual('missionpack', string(FConsole.CVars.VariableString('fs_game')));
end;

procedure TTestQ3VideoRestart.UnaModNuovaDovrebbeFarRipartireIlProgramma;
begin
  CreateRestart('');
  // ui_mods.c: trap_Cvar_Set( "fs_game", ... ) then "vid_restart;"
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('vid_restart: fs_game "missionpack", the program starts again,restart missionpack', Calls);
end;

procedure TTestQ3VideoRestart.IlGiocoDiBaseVuotoOColNomeDovrebbeEssereLoStesso;
begin
  CreateRestart('');
  FConsole.CVars.SetValueText('fs_game', 'BASEOA');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.IsFalse(Calls.Contains('restart '), Calls);
  Assert.AreEqual<Integer>(1, FCalls.Count, 'one line says that nothing starts again');
end;

procedure TTestQ3VideoRestart.TornareAlGiocoDiBaseDovrebbeFarRipartire;
begin
  CreateRestart('missionpack');
  FConsole.CVars.SetValueText('fs_game', '');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('restart ', FCalls[FCalls.Count - 1]);
end;

procedure TTestQ3VideoRestart.InPartitaNonDovrebbeRipartire;
begin
  CreateRestart('');
  FInGame := True;
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('vid_restart: fs_game "missionpack" waits: leave the game first', Calls);
end;

procedure TTestQ3VideoRestart.LaRigaDiComandoDovrebbeTenereSoloSetESafeEAggiungereFsGame;
var
  LLines: TArray<AnsiString>;
  LLine: AnsiString;
  LText: string;
begin
  LLines := TQ3CommandLine.RestartCommands(['set fs_basepath c:\oa', 'map oa_dm1', 'safe', 'seta r_gamma 1.5',
    'connect 1.2.3.4', 'set fs_game baseoa'], 'missionpack');
  LText := '';
  for LLine in LLines do
    LText := LText + string(LLine) + '|';
  // the last "set fs_game" wins
  Assert.AreEqual('set fs_basepath c:\oa|safe|seta r_gamma 1.5|set fs_game baseoa|set fs_game missionpack|', LText);
  LLines := TQ3CommandLine.RestartCommands(nil, '');
  Assert.AreEqual('set fs_game ""', string(LLines[0]), 'the base game is an empty fs_game');
end;

procedure TTestQ3VideoRestart.ConIlRegistroVidRestartDovrebbeAspettareIlGiroERiavviareComeIlC;
begin
  CreateRestart('', True);
  FConsole.CVars.Get('cl_paused', '1', 0);
  FConsole.Commands.ExecuteString('vid_restart');
  // the command may come from cgame or ui while they run: nothing happens until the stage of the loop
  Assert.AreEqual('', Calls);
  Assert.IsTrue(FRestart.IsPending);
  FRestart.Frame;
  // CL_Vid_Restart_f: ui, cgame, the renderer, vdr, FS_ConditionalRestart( clc.checksumFeed ), CL_InitRef,
  // CL_StartHunkUsers (ui), CL_InitCGame, CL_SendPureChecksums; the sound only stops its sounds
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,fs 7,up renderer,up ui,up cgame,cp', Calls);
  Assert.AreEqual<Integer>(0, FConsole.CVars.VariableIntegerValue('cl_paused'));
  Assert.IsFalse(FRestart.IsPending);
  Assert.AreEqual<Integer>(0, FRegistry.Startups(TQ3RestartStage.Sound));
  FCalls.Clear;
  FRestart.Frame;
  Assert.AreEqual('', Calls, 'one command, one restart');
end;

procedure TTestQ3VideoRestart.SndRestartDovrebbeRiavviarePrimaIlSuono;
begin
  CreateRestart('', True);
  FConsole.Commands.ExecuteString('snd_restart');
  FRestart.Frame;
  // CL_Snd_Restart_f: S_Shutdown, S_Init, then CL_Vid_Restart_f
  Assert.AreEqual('down sound,up sound,down ui,down cgame,down renderer,vdr,fs 7,up renderer,up ui,up cgame,cp',
    Calls);
  Assert.AreEqual<Integer>(1, FRegistry.Shutdowns(TQ3RestartStage.Sound));
  Assert.AreEqual<Integer>(1, FRegistry.Startups(TQ3RestartStage.Sound));
end;

procedure TTestQ3VideoRestart.FuoriPartitaCgameEIlFileSystemNonDovrebberoRipartire;
begin
  CreateRestart('', True);
  FClient.InGame := False;
  FConsole.Commands.ExecuteString('vid_restart');
  FRestart.Frame;
  // the cgame service is started and decides by itself (it is told the client is not in a game): no checksums
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,up renderer,up ui,up cgame', Calls);
end;

procedure TTestQ3VideoRestart.UnaModNuovaConIlRegistroDovrebbeAncoraFarRipartireIlProgramma;
begin
  CreateRestart('', True);
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('vid_restart: fs_game "missionpack", the program starts again,restart missionpack', Calls);
  Assert.IsFalse(FRestart.IsPending);
end;

procedure TTestQ3VideoRestart.DopoDetachVidRestartNonDovrebbeRiavviareNulla;
begin
  CreateRestart('', True);
  FConsole.Commands.ExecuteString('vid_restart');
  FRestart.Detach;
  Assert.IsFalse(FRestart.IsPending);
  FRestart.Frame;
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual<Integer>(1, FCalls.Count, FCalls.Text);
  Assert.StartsWith('vid_restart: the renderer is not started again', FCalls[0]);
end;

procedure TTestQ3VideoRestart.UnaModNuovaFuoriPartitaDovrebbeCambiareIlFileSystemSulPosto;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, '', ''));
  FClient.InGame := False;
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('', Calls, 'the program does not start again: Frame does the work');
  Assert.IsTrue(FRestart.IsPending);
  FRestart.Frame;
  // CL_Vid_Restart_f with FS_ConditionalRestart that sees fs_game modified: FS_Restart on the new folder
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,game missionpack,up renderer,up ui,up cgame', Calls);
  // the game in use is the new one: the same fs_game is a plain vid_restart, without the file system
  FCalls.Clear;
  FConsole.Commands.ExecuteString('vid_restart');
  FRestart.Frame;
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,up renderer,up ui,up cgame', Calls);
  // and back to the base game in place
  FCalls.Clear;
  FConsole.CVars.SetValueText('fs_game', '');
  FConsole.Commands.ExecuteString('vid_restart');
  FRestart.Frame;
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,game ,up renderer,up ui,up cgame', Calls);
end;

procedure TTestQ3VideoRestart.UnaCartellaInvalidaDovrebbeRiavviareComunqueRendererEUi;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, '', 'broken'));
  FClient.InGame := False;
  FConsole.CVars.SetValueText('fs_game', 'broken');
  FConsole.Commands.ExecuteString('vid_restart');
  FRestart.Frame;
  // ERR_DROP: CL_FlushMemory starts the renderer and ui again on the game of before
  Assert.AreEqual('down ui,down cgame,down renderer,vdr,game broken invalid,up renderer,up ui,up cgame', Calls);
  Assert.IsFalse(Calls.Contains('restart '), Calls);
end;

procedure TTestQ3VideoRestart.UnaModCheNonSiPuoScrivereDovrebbeFarRipartireIlProgramma;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, 'missionpack', ''));
  FClient.InGame := False;
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('vid_restart: fs_game "missionpack", the program starts again,restart missionpack', Calls);
  Assert.IsFalse(FRestart.IsPending);
end;

procedure TTestQ3VideoRestart.UnaModNuovaInPartitaDovrebbeAspettareAncheSulPosto;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, '', ''));
  FInGame := True;
  FConsole.CVars.SetValueText('fs_game', 'missionpack');
  FConsole.Commands.ExecuteString('vid_restart');
  Assert.AreEqual('vid_restart: fs_game "missionpack" waits: leave the game first', Calls);
  Assert.IsFalse(FRestart.IsPending);
end;

procedure TTestQ3VideoRestart.LaModDelServerDovrebbeCambiareIlFileSystemSenzaAvviareCgame;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, '', ''));
  // the client is in the game of the server: no "leave the game first" here
  FInGame := True;
  Assert.IsTrue(FRestart.FollowServerGame('missionpack'));
  Assert.AreEqual('down ui,down cgame,down renderer,game missionpack,up renderer,up ui', Calls);
  FCalls.Clear;
  Assert.IsFalse(FRestart.FollowServerGame('missionpack'));
  Assert.AreEqual('', Calls);
  // a server on the base game has no fs_game
  Assert.IsTrue(FRestart.FollowServerGame(''));
  Assert.AreEqual('down ui,down cgame,down renderer,game ,up renderer,up ui', Calls);
end;

procedure TTestQ3VideoRestart.UnNomeDiModDelServerCheNonECartellaDovrebbeEssereRifiutato;
var
  LName: string;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, '', ''));
  for LName in TArray<string>.Create('..', '.', 'a/b', 'a\b', 'c:', '..\x') do
  begin
    FCalls.Clear;
    Assert.IsFalse(FRestart.FollowServerGame(LName), LName);
    Assert.AreEqual(Format('fs_game "%s" of the server is not a folder name: ignored', [LName]), Calls);
  end;
end;

procedure TTestQ3VideoRestart.LaModDelServerCheNonSiPuoScrivereDovrebbeLasciareIlClientDovE;
begin
  CreateRestart('', True, TQ3FakeGameFolder.Create(FCalls, 'missionpack', ''));
  Assert.IsFalse(FRestart.FollowServerGame('missionpack'));
  Assert.AreEqual('fs_game "missionpack" of the server: the client stays on ""', Calls);
end;

end.
