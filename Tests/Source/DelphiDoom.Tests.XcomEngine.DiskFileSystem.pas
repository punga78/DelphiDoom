{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - the file system on disk}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.DiskFileSystem;

interface

uses
  System.SysUtils, System.IOUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.DiskFileSystem;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomDiskFileSystem = class(TObject)
  strict private
    FFolder: string;
    FFiles: TXcomDiskFileSystem;
    FKeep: IInterface;
    function Path(const AName: string): string;
  public
    /// <summary>A temporary folder and a file system over it</summary>
    [Setup]
    procedure Setup;
    /// <summary>Removes the folder</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A file written is read back, and the folder lists it without the extension</summary>
    [Test]
    procedure DovrebbeScrivereELeggereUnFile;
    /// <summary>Replacing a file puts the bytes of the source in the destination and removes the source</summary>
    [Test]
    procedure DovrebbeSostituireIlFileDiDestinazione;
    /// <summary>The copy leaves the source where it is and overwrites the destination</summary>
    [Test]
    procedure DovrebbeCopiareSovrascrivendoLaDestinazione;
    /// <summary>A file that is deleted is gone, and deleting a missing one does nothing</summary>
    [Test]
    procedure DovrebbeCancellareUnFileEdIgnorareUnoMancante;
  end;

implementation

{ TTestXcomDiskFileSystem }

procedure TTestXcomDiskFileSystem.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddoom-diskfs-' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
  FFiles := TXcomDiskFileSystem.Create;
  FKeep := FFiles;
end;

procedure TTestXcomDiskFileSystem.TearDown;
begin
  FKeep := nil;
  TDirectory.Delete(FFolder, True);
end;

function TTestXcomDiskFileSystem.Path(const AName: string): string;
begin
  Result := TPath.Combine(FFolder, AName);
end;

procedure TTestXcomDiskFileSystem.DovrebbeScrivereELeggereUnFile;
begin
  FFiles.WriteAll(Path('a.sav'), TBytes.Create(1, 2, 3));
  Assert.IsTrue(FFiles.FileExists(Path('a.sav')));
  Assert.IsTrue(FFiles.FolderExists(FFolder));
  Assert.AreEqual(3, Integer(Length(FFiles.ReadAll(Path('a.sav')))));
  Assert.AreEqual('a', FFiles.FolderContents(FFolder, 'sav')[0]);
end;

procedure TTestXcomDiskFileSystem.DovrebbeSostituireIlFileDiDestinazione;
begin
  FFiles.WriteAll(Path('old.bin'), TBytes.Create(1));
  FFiles.WriteAll(Path('new.bin'), TBytes.Create(7, 8));
  FFiles.ReplaceFile(Path('new.bin'), Path('old.bin'));
  Assert.AreEqual(2, Integer(Length(FFiles.ReadAll(Path('old.bin')))));
  Assert.IsFalse(FFiles.FileExists(Path('new.bin')));
end;

procedure TTestXcomDiskFileSystem.DovrebbeCopiareSovrascrivendoLaDestinazione;
begin
  FFiles.WriteAll(Path('from.bin'), TBytes.Create(5, 5, 5, 5));
  FFiles.WriteAll(Path('to.bin'), TBytes.Create(1));
  FFiles.CopyFile(Path('from.bin'), Path('to.bin'));
  Assert.AreEqual(4, Integer(Length(FFiles.ReadAll(Path('to.bin')))));
  Assert.IsTrue(FFiles.FileExists(Path('from.bin')));
end;

procedure TTestXcomDiskFileSystem.DovrebbeCancellareUnFileEdIgnorareUnoMancante;
begin
  FFiles.WriteAll(Path('x.bin'), TBytes.Create(1));
  FFiles.DeleteFile(Path('x.bin'));
  Assert.IsFalse(FFiles.FileExists(Path('x.bin')));
  FFiles.DeleteFile(Path('x.bin'));
  Assert.IsFalse(FFiles.FileExists(Path('x.bin')));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomDiskFileSystem);

end.