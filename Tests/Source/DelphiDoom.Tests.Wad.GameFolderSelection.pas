{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - the game folder changed on a file    }
{  system that already exists (FS_Restart of Quake III with a new fs_game)     }
{                                                                              }
{  Two game folders in memory: the base game and a mod.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.GameFolderSelection;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.Wad.Fs.GameFolder.Intf, DelphiDoom.Tests.Wad.MemoryDisk,
  DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  [TestFixture]
  [Category('wad')]
  TTestGameFolderSelection = class(TObject)
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRead: IGameDisk;
    FDiskWrite: IGameDiskWriter;
    FSystem: IGameFileSystem;
    FSelection: IGameFolderSelection;
    FWriter: IGameFileWriter;
    function ReadText(const APath: string): string;
    function FirstFolder: string;
    function CurrentFolder: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeDareIlGiocoDelleImpostazioni;
    [Test]
    procedure DovrebbeNonCambiareLaListaPrimaDelloStartup;
    [Test]
    procedure DovrebbeMettereIlModInTestaDopoIlRiavvio;
    [Test]
    procedure DovrebbeScrivereNellaCartellaDelModDopoIlRiavvio;
    [Test]
    procedure DovrebbeTornareAlGiocoDiBaseConUnNomeVuoto;
    [Test]
    procedure DovrebbePassareDaUnModAllAltroSulloStessoOggetto;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Factory;

const
  BASE_PATH = 'C:\q3';
  SAVE_PATH = 'C:\home';

procedure TTestGameFolderSelection.Setup;
var
  LSettings: TGameFsSettings;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRead := FDisk;
  FDiskWrite := FDisk;
  FDisk.AddFile('C:\q3\baseoa\pak0.pk3', TMemoryZip.Make(['a.txt', 'default.cfg'], ['base-a', 'base-cfg']));
  FDisk.AddFile('C:\q3\moda\pak0.pk3', TMemoryZip.Make(['a.txt', 'only-a.txt'], ['mod-a', 'only in a']));
  FDisk.AddFile('C:\q3\modb\pak0.pk3', TMemoryZip.Make(['a.txt'], ['mod-b']));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := BASE_PATH;
  LSettings.SavePath := SAVE_PATH;
  LSettings.GameBase := 'baseoa';
  LSettings.Game := 'baseoa';
  LSettings.PakExtension := '.pk3';
  FSystem := TGameFileSystemFactory.CreateWithDisk(FDiskRead, LSettings);
  FSystem.Startup;
  FWriter := TGameFileSystemFactory.CreateWriterWithDisk(FDiskWrite, FSystem, LSettings);
  Assert.IsTrue(Supports(FSystem, IGameFolderSelection, FSelection));
end;

procedure TTestGameFolderSelection.TearDown;
begin
  FSelection := nil;
  FWriter := nil;
  FSystem := nil;
  FDiskRead := nil;
  FDiskWrite := nil;
  FDisk := nil;
end;

function TTestGameFolderSelection.ReadText(const APath: string): string;
var
  LData: TBytes;
begin
  if not FSystem.ReadFile(APath, LData) then
    Exit('');
  Result := TEncoding.ASCII.GetString(LData);
end;

function TTestGameFolderSelection.FirstFolder: string;
var
  LPath: TGameSearchPath;
begin
  for LPath in FSystem.SearchPaths do
    if LPath.IsDirectory then
      Exit(LPath.GameDir);
  Result := '';
end;

function TTestGameFolderSelection.CurrentFolder: string;
var
  LInspector: IGameFileSystemInspector;
begin
  Assert.IsTrue(Supports(FSystem, IGameFileSystemInspector, LInspector));
  Result := LInspector.GameFolder;
end;

procedure TTestGameFolderSelection.DovrebbeDareIlGiocoDelleImpostazioni;
begin
  Assert.AreEqual('baseoa', FSelection.SelectedGame);
  FSelection.SelectGame('moda');
  Assert.AreEqual('moda', FSelection.SelectedGame);
end;

procedure TTestGameFolderSelection.DovrebbeNonCambiareLaListaPrimaDelloStartup;
begin
  FSelection.SelectGame('moda');
  Assert.AreEqual('base-a', ReadText('a.txt'));
  Assert.AreEqual('baseoa', CurrentFolder);
  Assert.AreEqual('baseoa', FirstFolder);
end;

procedure TTestGameFolderSelection.DovrebbeMettereIlModInTestaDopoIlRiavvio;
begin
  FSelection.SelectGame('moda');
  FSystem.Restart;
  Assert.AreEqual('moda', CurrentFolder);
  Assert.AreEqual('moda', FirstFolder);
  Assert.AreEqual('mod-a', ReadText('a.txt'));
  Assert.AreEqual('only in a', ReadText('only-a.txt'));
  // FS_Startup always adds the base game first: its files stay
  Assert.AreEqual('base-cfg', ReadText('default.cfg'));
end;

procedure TTestGameFolderSelection.DovrebbeScrivereNellaCartellaDelModDopoIlRiavvio;
begin
  FWriter.WriteFile('q3config.cfg', TEncoding.ASCII.GetBytes('base'));
  FSelection.SelectGame('moda');
  FSystem.Restart;
  FWriter.WriteFile('q3config.cfg', TEncoding.ASCII.GetBytes('mod'));
  Assert.AreEqual('base', FDisk.ReadText('C:\home\baseoa\q3config.cfg'));
  Assert.AreEqual('mod', FDisk.ReadText('C:\home\moda\q3config.cfg'));
end;

procedure TTestGameFolderSelection.DovrebbeTornareAlGiocoDiBaseConUnNomeVuoto;
begin
  FSelection.SelectGame('moda');
  FSystem.Restart;
  FSelection.SelectGame('');
  FSystem.Restart;
  Assert.AreEqual('baseoa', CurrentFolder);
  Assert.AreEqual('base-a', ReadText('a.txt'));
  Assert.AreEqual('', ReadText('only-a.txt'));
end;

procedure TTestGameFolderSelection.DovrebbePassareDaUnModAllAltroSulloStessoOggetto;
var
  LBefore: IGameFileSystem;
begin
  LBefore := FSystem;
  FSelection.SelectGame('moda');
  FSystem.Restart;
  FSelection.SelectGame('modb');
  FSystem.Shutdown;
  FSystem.Startup;
  Assert.IsTrue(LBefore = FSystem);
  Assert.AreEqual('modb', CurrentFolder);
  Assert.AreEqual('mod-b', ReadText('a.txt'));
  Assert.AreEqual('', ReadText('only-a.txt'), 'the first mod is out of the list');
end;

end.
