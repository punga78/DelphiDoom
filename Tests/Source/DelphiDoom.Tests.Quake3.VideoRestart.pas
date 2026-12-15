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
  DelphiDoom.Quake3.VideoRestart;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3VideoRestart = class
  strict private
    FConsole: TQ3Console;
    FCalls: TStringList;
    FInGame: Boolean;
    FRestart: TQ3VideoRestart;
    procedure CreateRestart(const ACurrentGame: string);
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
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.CommandLine, DelphiDoom.Tests.Quake3.CommandForwarder;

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
  FreeAndNil(FCalls);
end;

procedure TTestQ3VideoRestart.CreateRestart(const ACurrentGame: string);
var
  LSettings: TQ3VideoRestartSettings;
  LCalls: TStringList;
begin
  LCalls := FCalls;
  LSettings := Default(TQ3VideoRestartSettings);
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

end.
