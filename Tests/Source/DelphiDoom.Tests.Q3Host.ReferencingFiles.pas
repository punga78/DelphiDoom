{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the file system that tells }
{  the paks what is read (TQ3ReferencingFileSystem): what it passes straight    }
{  on to the file system around, and the arguments that are nil                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ReferencingFiles;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.IOUtils, System.Zip, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Factory, DelphiDoom.Q3Host.Pak.Intf, DelphiDoom.Q3Host.PakChecksums,
  DelphiDoom.Q3Host.PakReferencingFiles;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ReferencingFiles = class
  strict private
    FRoot: string;
    FInner: IGameFileSystem;
    FPaks: IQ3PakChecksums;
    FFiles: IGameFileSystem;
    procedure MakePak(const AName: string; const AFiles: array of string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnFileSystemInternoNil;
    [Test]
    procedure DovrebbeRifiutareIChecksumDeiPakNil;
    [Test]
    procedure DovrebbeSeguireLoStatoDelFileSystemInterno;
    [Test]
    procedure DovrebbeDareLaLunghezzaDiUnFileOMenoUno;
    [Test]
    procedure DovrebbeLeggereUnFileOConfermareCheManca;
    [Test]
    procedure UnNomeVuotoDovrebbeEssereLErroreDelFileSystemInterno;
    [Test]
    procedure DovrebbeDireSeUnFileEInUnPak;
    [Test]
    procedure DovrebbeElencareIFileComeIlFileSystemInterno;
    [Test]
    procedure DovrebbeDareIPercorsiDiRicercaEIChecksumDeiPak;
    [Test]
    procedure DovrebbeRicordareIPakLettiEDimenticarliSuRichiesta;
    [Test]
    procedure UnaBandieraDiversaNonDovrebbeDimenticareLaReferenza;
  end;

implementation

procedure TTestQ3ReferencingFiles.Setup;
var
  LSettings: TGameFsSettings;
  LInspector: IGameFileSystemInspector;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'q3ref_' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'base\baseoa'));
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'home'));
  MakePak('pak0.pk3', ['vm/cgame.qvm', 'vm/ui.qvm', 'textures/t.tga']);
  MakePak('pak1.pk3', ['vm/qagame.qvm']);
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := TPath.Combine(FRoot, 'base');
  LSettings.GameBase := 'baseoa';
  LSettings.Game := 'baseoa';
  LSettings.SavePath := TPath.Combine(FRoot, 'home');
  LSettings.PakExtension := '.pk3';
  FInner := TGameFileSystemFactory.CreateOnDisk(LSettings);
  FInner.Startup;
  Assert.IsTrue(Supports(FInner, IGameFileSystemInspector, LInspector));
  FPaks := TQ3PakChecksums.Create(LInspector, 'baseoa', '.dm_71',
    function: Integer
    begin
      Result := 1;
    end);
  FFiles := TQ3ReferencingFileSystem.Create(FInner, FPaks);
end;

procedure TTestQ3ReferencingFiles.TearDown;
begin
  FFiles := nil;
  FPaks := nil;
  FInner := nil;
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

// every file holds its own name as text
procedure TTestQ3ReferencingFiles.MakePak(const AName: string; const AFiles: array of string);
var
  LZip: TZipFile;
  LName: string;
begin
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(FRoot, 'base\baseoa\' + AName), zmWrite);
    for LName in AFiles do
      LZip.Add(TEncoding.ASCII.GetBytes(LName + ' of ' + AName), LName);
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

procedure TTestQ3ReferencingFiles.DovrebbeRifiutareUnFileSystemInternoNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ReferencingFileSystem.Create(nil, FPaks);
    end, EArgumentNilException);
end;

procedure TTestQ3ReferencingFiles.DovrebbeRifiutareIChecksumDeiPakNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ReferencingFileSystem.Create(FInner, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3ReferencingFiles.DovrebbeSeguireLoStatoDelFileSystemInterno;
begin
  Assert.IsTrue(FFiles.IsInitialized);
  FFiles.Restart;
  Assert.IsTrue(FFiles.IsInitialized);
  FFiles.Shutdown;
  Assert.IsFalse(FFiles.IsInitialized);
  Assert.IsFalse(FInner.IsInitialized);
  FFiles.Startup;
  Assert.IsTrue(FInner.IsInitialized);
end;

procedure TTestQ3ReferencingFiles.DovrebbeDareLaLunghezzaDiUnFileOMenoUno;
begin
  Assert.AreEqual<Integer>(Length('vm/ui.qvm of pak0.pk3'), FFiles.FileLength('vm/ui.qvm'));
  Assert.AreEqual(-1, FFiles.FileLength('vm/none.qvm'));
end;

procedure TTestQ3ReferencingFiles.DovrebbeLeggereUnFileOConfermareCheManca;
var
  LData: TBytes;
begin
  Assert.IsTrue(FFiles.ReadFile('vm/qagame.qvm', LData));
  Assert.AreEqual('vm/qagame.qvm of pak1.pk3', TEncoding.ASCII.GetString(LData));
  LData := TBytes.Create(1, 2, 3);
  Assert.IsFalse(FFiles.ReadFile('vm/none.qvm', LData));
  Assert.AreEqual<Integer>(0, Length(LData));
end;

procedure TTestQ3ReferencingFiles.UnNomeVuotoDovrebbeEssereLErroreDelFileSystemInterno;
var
  LData: TBytes;
begin
  Assert.WillRaiseAny(
    procedure
    begin
      FFiles.ReadFile('', LData);
    end);
end;

procedure TTestQ3ReferencingFiles.DovrebbeDireSeUnFileEInUnPak;
begin
  Assert.IsTrue(FFiles.FileIsInPak('vm/cgame.qvm'));
  Assert.IsFalse(FFiles.FileIsInPak('vm/none.qvm'));
end;

procedure TTestQ3ReferencingFiles.DovrebbeElencareIFileComeIlFileSystemInterno;
begin
  Assert.AreEqual<Integer>(Length(FInner.ListFiles('vm', 'qvm', True)), Length(FFiles.ListFiles('vm', 'qvm', True)));
  Assert.AreEqual<Integer>(3, Length(FFiles.ListFiles('vm', 'qvm', True)));
  Assert.AreEqual<Integer>(Length(FInner.ListFilesTree('', 'qvm', True)),
    Length(FFiles.ListFilesTree('', 'qvm', True)));
end;

procedure TTestQ3ReferencingFiles.DovrebbeDareIPercorsiDiRicercaEIChecksumDeiPak;
begin
  Assert.AreEqual<Integer>(Length(FInner.SearchPaths), Length(FFiles.SearchPaths));
  Assert.IsTrue(Length(FFiles.SearchPaths) > 0);
  Assert.AreEqual<Integer>(2, Length(FFiles.PackChecksums));
  Assert.AreEqual<Integer>(Length(FInner.AddonPackFileNames), Length(FFiles.AddonPackFileNames));
end;

procedure TTestQ3ReferencingFiles.DovrebbeRicordareIPakLettiEDimenticarliSuRichiesta;
var
  LData: TBytes;
begin
  Assert.IsTrue(FFiles.ReadFile('textures/t.tga', LData));
  Assert.AreNotEqual('', string(FPaks.ReferencedChecksums), 'a texture marks its pak as referenced');
  // zero: every flag
  FPaks.ClearReferences(0);
  Assert.AreEqual('', string(FPaks.ReferencedChecksums));
end;

procedure TTestQ3ReferencingFiles.UnaBandieraDiversaNonDovrebbeDimenticareLaReferenza;
var
  LData: TBytes;
  LReferenced: string;
begin
  Assert.IsTrue(FFiles.ReadFile('textures/t.tga', LData));
  LReferenced := string(FPaks.ReferencedChecksums);
  // the reference of a texture is the general one (1): forgetting the one of the ui (2) leaves it
  FPaks.ClearReferences(2);
  Assert.AreEqual(LReferenced, string(FPaks.ReferencedChecksums));
  FPaks.ClearReferences(1);
  Assert.AreEqual('', string(FPaks.ReferencedChecksums));
end;

end.
