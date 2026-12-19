{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - FS_Restart with a new fs_game  }
{  on the one file system of the program                                       }
{                                                                              }
{  The expected values come from reading FS_Restart of qcommon\files.c; the    }
{  base game and two mods are folders in memory.                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.GameFolderRestart;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Quake3.GameFolder.Intf, DelphiDoom.Tests.Wad.MemoryDisk;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3GameFolderRestart = class
  strict private
    FConsole: TQ3Console;
    FServerConsole: TQ3Console;
    FDisk: TMemoryGameDisk;
    FDiskIntf: IGameDisk;
    FFiles: IGameFileSystem;
    FRegistry: IQ3RestartRegistry;
    FRestart: IQ3GameFolderRestarter;
    FCalls: TStringList;
    procedure CreateRestart(const AStartGame: string; ASafe: Boolean = False;
      const AMayWrite: TFunc<string, Boolean> = nil);
    function ReadText(const APath: string): string;
    function CurrentFolder: string;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePassareAlModSulloStessoFileSystem;
    [Test]
    procedure DovrebbeEseguireQ3ConfigUnaVoltaPerUnGiocoNuovo;
    [Test]
    procedure ConSafeNonDovrebbeLeggereQ3Config;
    [Test]
    procedure DovrebbeTornareAlGiocoDiBaseConFsGameVuoto;
    [Test]
    procedure SenzaDefaultCfgDovrebbeTornareAlGiocoDiPrima;
    [Test]
    procedure DovrebbeChiedereSeLaCartellaSiPuoScrivere;
    [Test]
    procedure DovrebbeRifiutareDipendenzeNil;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Wad.Fs.GameFolder.Intf,
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.Restart.Registry, DelphiDoom.Quake3.Restart.FileSystem,
  DelphiDoom.Quake3.GameFolderRestart, DelphiDoom.Tests.Quake3.CommandForwarder;

procedure TTestQ3GameFolderRestart.Setup;
var
  LSettings: TGameFsSettings;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FServerConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FServerConsole.Init;
  FCalls := TStringList.Create;
  FDisk := TMemoryGameDisk.Create;
  FDiskIntf := FDisk;
  // the base has no default.cfg here: moda has it, modb does not (with OpenArena baseoa has it, so a mod is
  // never invalid: the case of the C is a pure server or a broken fs_basepath)
  FDisk.AddFile('C:\q3\baseoa\pak0.pk3', TMemoryZip.Make(['a.txt'], ['base-a']));
  FDisk.AddFile('C:\q3\moda\pak0.pk3', TMemoryZip.Make(['a.txt', 'default.cfg'], ['mod-a', 'cfg-a']));
  FDisk.AddFile('C:\q3\modb\pak0.pk3', TMemoryZip.Make(['a.txt'], ['mod-b']));
  FDisk.AddFile('C:\q3\modc\pak0.pk3', TMemoryZip.Make(['a.txt', 'default.cfg'], ['mod-c', 'cfg-c']));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := 'C:\q3';
  LSettings.GameBase := 'baseoa';
  LSettings.PakExtension := '.pk3';
  LSettings.Game := 'moda';
  FFiles := TGameFileSystemFactory.CreateWithDisk(FDiskIntf, LSettings);
  FFiles.Startup;
end;

procedure TTestQ3GameFolderRestart.TearDown;
begin
  FRestart := nil;
  FRegistry := nil;
  FFiles := nil;
  FDiskIntf := nil;
  FDisk := nil;
  FreeAndNil(FServerConsole);
  FreeAndNil(FConsole);
  FreeAndNil(FCalls);
end;

procedure TTestQ3GameFolderRestart.CreateRestart(const AStartGame: string; ASafe: Boolean;
  const AMayWrite: TFunc<string, Boolean>);
var
  LSettings: TQ3GameFolderRestartSettings;
  LSelection: IGameFolderSelection;
begin
  FRegistry := TQ3RestartRegistry.Create;
  FRegistry.Add(TQ3RestartStage.FileSystem, TQ3FileSystemRestart.Create(FFiles, nil, nil));
  Assert.IsTrue(Supports(FFiles, IGameFolderSelection, LSelection));
  FConsole.CVars.Get('fs_game', AnsiString(AStartGame), 0);
  LSettings := Default(TQ3GameFolderRestartSettings);
  LSettings.Registry := FRegistry;
  LSettings.Selection := LSelection;
  LSettings.Files := FFiles;
  LSettings.ClientCVars := FConsole.CVars;
  LSettings.ServerCVars := FServerConsole.CVars;
  LSettings.Buffer := FConsole.Buffer;
  LSettings.Safe := ASafe;
  LSettings.BaseGame := 'baseoa';
  LSettings.StartGame := AStartGame;
  LSettings.MayWrite := AMayWrite;
  LSettings.Print := TQ3FakeForwardPrint.Create(FCalls);
  FRestart := TQ3GameFolderRestart.Create(LSettings);
end;

function TTestQ3GameFolderRestart.ReadText(const APath: string): string;
var
  LData: TBytes;
begin
  if not FFiles.ReadFile(APath, LData) then
    Exit('');
  Result := TEncoding.ASCII.GetString(LData);
end;

function TTestQ3GameFolderRestart.CurrentFolder: string;
var
  LInspector: IGameFileSystemInspector;
begin
  Assert.IsTrue(Supports(FFiles, IGameFileSystemInspector, LInspector));
  Result := LInspector.GameFolder;
end;

function TTestQ3GameFolderRestart.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3GameFolderRestart.DovrebbePassareAlModSulloStessoFileSystem;
begin
  CreateRestart('moda');
  Assert.IsTrue(FRestart.Change('modc'));
  Assert.AreEqual('modc', FRestart.CurrentGame);
  Assert.AreEqual('modc', CurrentFolder);
  Assert.AreEqual('mod-c', ReadText('a.txt'));
  // FS_Shutdown and FS_Startup once, through the registry
  Assert.AreEqual<Integer>(1, FRegistry.Shutdowns(TQ3RestartStage.FileSystem));
  Assert.AreEqual<Integer>(1, FRegistry.Startups(TQ3RestartStage.FileSystem));
  // the one console of the C: the server sees it too
  Assert.AreEqual('modc', string(FConsole.CVars.VariableString('fs_game')));
  Assert.AreEqual('modc', string(FServerConsole.CVars.VariableString('fs_game')));
  Assert.AreEqual('', Calls);
end;

procedure TTestQ3GameFolderRestart.DovrebbeEseguireQ3ConfigUnaVoltaPerUnGiocoNuovo;
begin
  CreateRestart('moda');
  Assert.IsTrue(FRestart.Change('modc'));
  Assert.AreEqual('exec q3config.cfg'#10, string(FConsole.Buffer.Pending));
  FConsole.Buffer.Execute;
  // the same folder as the last valid one: q3config.cfg is not read again
  Assert.IsTrue(FRestart.Change('modc'));
  Assert.AreEqual('', string(FConsole.Buffer.Pending));
  Assert.AreEqual<Integer>(2, FRegistry.Startups(TQ3RestartStage.FileSystem));
end;

procedure TTestQ3GameFolderRestart.ConSafeNonDovrebbeLeggereQ3Config;
begin
  CreateRestart('moda', True);
  Assert.IsTrue(FRestart.Change('modc'));
  Assert.AreEqual('', string(FConsole.Buffer.Pending));
  Assert.AreEqual('mod-c', ReadText('a.txt'));
end;

procedure TTestQ3GameFolderRestart.DovrebbeTornareAlGiocoDiBaseConFsGameVuoto;
begin
  FDisk.AddFile('C:\q3\baseoa\pak1.pk3', TMemoryZip.Make(['default.cfg'], ['cfg-base']));
  FFiles.Restart;
  CreateRestart('moda');
  Assert.IsTrue(FRestart.Change(''));
  Assert.AreEqual('', FRestart.CurrentGame);
  Assert.AreEqual('baseoa', CurrentFolder);
  Assert.AreEqual('base-a', ReadText('a.txt'));
  Assert.AreEqual('cfg-base', ReadText('default.cfg'));
  Assert.AreEqual('', string(FConsole.CVars.VariableString('fs_game')));
end;

procedure TTestQ3GameFolderRestart.SenzaDefaultCfgDovrebbeTornareAlGiocoDiPrima;
begin
  CreateRestart('moda');
  Assert.IsFalse(FRestart.Change('modb'));
  // FS_Restart( checksumFeed ) on the game of before, then Com_Error( ERR_DROP, "Invalid game folder\n" )
  Assert.AreEqual('moda', FRestart.CurrentGame);
  Assert.AreEqual('moda', CurrentFolder);
  Assert.AreEqual('mod-a', ReadText('a.txt'));
  Assert.AreEqual('moda', string(FConsole.CVars.VariableString('fs_game')));
  Assert.AreEqual('moda', string(FServerConsole.CVars.VariableString('fs_game')));
  Assert.AreEqual('Invalid game folder'#10, string(FConsole.CVars.VariableString('com_errorMessage')));
  Assert.AreEqual('Invalid game folder', Calls);
  Assert.AreEqual('', string(FConsole.Buffer.Pending), 'no q3config.cfg of the folder that failed');
  Assert.AreEqual<Integer>(2, FRegistry.Startups(TQ3RestartStage.FileSystem), 'on modb, then back on moda');
end;

procedure TTestQ3GameFolderRestart.DovrebbeChiedereSeLaCartellaSiPuoScrivere;
var
  LAsked: string;
begin
  CreateRestart('moda', False,
    function(AFolder: string): Boolean
    begin
      LAsked := LAsked + AFolder + ';';
      Result := AFolder <> 'modb';
    end);
  Assert.IsTrue(FRestart.CanChange('modc'));
  Assert.IsFalse(FRestart.CanChange('modb'));
  // an empty fs_game is the base game
  Assert.IsTrue(FRestart.CanChange(''));
  Assert.AreEqual('modc;modb;baseoa;', LAsked);
  Assert.AreEqual<Integer>(0, FRegistry.Startups(TQ3RestartStage.FileSystem), 'asking changes nothing');
end;

procedure TTestQ3GameFolderRestart.DovrebbeRifiutareDipendenzeNil;
var
  LSettings: TQ3GameFolderRestartSettings;
  LRaised: Boolean;
begin
  LSettings := Default(TQ3GameFolderRestartSettings);
  LRaised := False;
  try
    TQ3GameFolderRestart.Create(LSettings).Free;
  except
    on EArgumentNilException do
      LRaised := True;
  end;
  Assert.IsTrue(LRaised);
end;

end.
