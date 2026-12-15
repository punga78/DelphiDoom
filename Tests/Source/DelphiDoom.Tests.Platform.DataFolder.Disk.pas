{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TDiskDataFolderProbe and TDataFolderFactory            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Platform.DataFolder.Disk;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The probe on the disk, on a temporary folder created for each test</summary>
  [TestFixture]
  [Category('platform')]
  TTestDiskDataFolderProbe = class(TObject)
  strict private
    FFolder: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure FolderExistsDovrebbeDareVeroPerUnaCartellaEsistente;
    [Test]
    procedure FolderExistsDovrebbeDareFalsoPerUnaCartellaMancante;
    [Test]
    procedure HasGameFilesDovrebbeDareFalsoPerUnaCartellaMancante;
    [Test]
    procedure HasGameFilesDovrebbeDareFalsoPerUnaCartellaVuota;
    [Test]
    procedure HasGameFilesDovrebbeDareFalsoPerFileDiAltroTipo;
    [Test]
    procedure HasGameFilesDovrebbeRiconoscereLaCartellaDATA;
    [Test]
    [TestCase('wad', 'gioco.wad')]
    [TestCase('pk3', 'gioco.pk3')]
    [TestCase('swd', 'gioco32.swd')]
    [TestCase('ini', 'gioco.ini')]
    [TestCase('dat', 'gioco.dat')]
    [TestCase('maiuscole', 'GIOCO.WAD')]
    procedure HasGameFilesDovrebbeRiconoscereLeEstensioniDiGioco(const AFileName: string);
    [Test]
    procedure FullPathDovrebbeRendereAssolutoUnPercorsoRelativo;
    [Test]
    procedure FullPathDiUnPercorsoAssolutoNonDovrebbeCambiare;
    [Test]
    procedure LaFabbricaDovrebbeDareUnLocalizzatoreSulDisco;
    [Test]
    procedure LaFabbricaSuUnaSondaDovrebbeUsareLaSondaDataAlLocalizzatore;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, DelphiDoom.Platform.DataFolder.Intf,
  DelphiDoom.Platform.DataFolder.Disk, DelphiDoom.Platform.DataFolder.Factory;

type
  /// <summary>A probe that answers with fixed values and records the folders it was asked about</summary>
  TFakeProbe = class(TInterfacedObject, IDataFolderProbe)
  strict private
    FAskedFolders: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    function FolderExists(const AFolder: string): Boolean;
    function HasGameFiles(const AFolder: string): Boolean;
    function FullPath(const AFolder: string): string;
    property AskedFolders: TStringList read FAskedFolders;
  end;

constructor TFakeProbe.Create;
begin
  inherited Create;
  FAskedFolders := TStringList.Create;
end;

destructor TFakeProbe.Destroy;
begin
  FAskedFolders.Free;
  inherited Destroy;
end;

function TFakeProbe.FolderExists(const AFolder: string): Boolean;
begin
  FAskedFolders.Add(AFolder);
  Result := True;
end;

function TFakeProbe.HasGameFiles(const AFolder: string): Boolean;
begin
  Result := False;
end;

function TFakeProbe.FullPath(const AFolder: string): string;
begin
  Result := AFolder;
end;

procedure TTestDiskDataFolderProbe.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'DelphiDoomProbe_' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
end;

procedure TTestDiskDataFolderProbe.TearDown;
begin
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

procedure TTestDiskDataFolderProbe.FolderExistsDovrebbeDareVeroPerUnaCartellaEsistente;
begin
  Assert.IsTrue(TDiskDataFolderProbe.Create.FolderExists(FFolder));
end;

procedure TTestDiskDataFolderProbe.FolderExistsDovrebbeDareFalsoPerUnaCartellaMancante;
begin
  Assert.IsFalse(TDiskDataFolderProbe.Create.FolderExists(TPath.Combine(FFolder, 'manca')));
end;

procedure TTestDiskDataFolderProbe.HasGameFilesDovrebbeDareFalsoPerUnaCartellaMancante;
begin
  Assert.IsFalse(TDiskDataFolderProbe.Create.HasGameFiles(TPath.Combine(FFolder, 'manca')));
end;

procedure TTestDiskDataFolderProbe.HasGameFilesDovrebbeDareFalsoPerUnaCartellaVuota;
begin
  Assert.IsFalse(TDiskDataFolderProbe.Create.HasGameFiles(FFolder));
end;

procedure TTestDiskDataFolderProbe.HasGameFilesDovrebbeDareFalsoPerFileDiAltroTipo;
begin
  TFile.WriteAllText(TPath.Combine(FFolder, 'note.txt'), 'x');
  Assert.IsFalse(TDiskDataFolderProbe.Create.HasGameFiles(FFolder));
end;

procedure TTestDiskDataFolderProbe.HasGameFilesDovrebbeRiconoscereLaCartellaDATA;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'DATA'));
  Assert.IsTrue(TDiskDataFolderProbe.Create.HasGameFiles(FFolder));
end;

procedure TTestDiskDataFolderProbe.HasGameFilesDovrebbeRiconoscereLeEstensioniDiGioco(const AFileName: string);
begin
  TFile.WriteAllText(TPath.Combine(FFolder, AFileName), 'x');
  Assert.IsTrue(TDiskDataFolderProbe.Create.HasGameFiles(FFolder));
end;

procedure TTestDiskDataFolderProbe.FullPathDovrebbeRendereAssolutoUnPercorsoRelativo;
var
  LFull: string;
begin
  LFull := TDiskDataFolderProbe.Create.FullPath('qualcosa\file.txt');
  Assert.IsTrue(TPath.IsPathRooted(LFull));
  Assert.IsTrue(LFull.EndsWith('qualcosa\file.txt', True));
end;

procedure TTestDiskDataFolderProbe.FullPathDiUnPercorsoAssolutoNonDovrebbeCambiare;
begin
  Assert.AreEqual(FFolder, TDiskDataFolderProbe.Create.FullPath(FFolder));
end;

procedure TTestDiskDataFolderProbe.LaFabbricaDovrebbeDareUnLocalizzatoreSulDisco;
var
  LLocator: IDataFolderLocator;
begin
  LLocator := TDataFolderFactory.CreateLocator;
  Assert.IsNotNull(LLocator);
  // la cartella dell'eseguibile ha i file di gioco: e' la cartella del lavoro (con la barra finale)
  TFile.WriteAllText(TPath.Combine(FFolder, 'gioco.wad'), 'x');
  Assert.AreEqual(IncludeTrailingPathDelimiter(FFolder), LLocator.Locate(FFolder, ''));
end;

procedure TTestDiskDataFolderProbe.LaFabbricaSuUnaSondaDovrebbeUsareLaSondaDataAlLocalizzatore;
var
  LProbe: TFakeProbe;
  LLocator: IDataFolderLocator;
begin
  LProbe := TFakeProbe.Create;
  LLocator := TDataFolderFactory.CreateLocatorOn(LProbe);
  LLocator.Locate('C:\Prova', 'C:\Richiesta');
  Assert.IsTrue(LProbe.AskedFolders.Count > 0);
end;

end.
