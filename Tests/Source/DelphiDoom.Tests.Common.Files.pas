{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the file routines of d_delphi (temporary folder only)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Files;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  DUnitX.TestFramework;

type
  /// <summary>Names, existence, copy, rename and search of files</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonFiles = class(TObject)
  strict private
    FFolder: string;
    function TempFile(const AName: string): string;
    function NewFile(const AName, AText: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDividereIlNomeDiUnFile;
    [Test]
    procedure DovrebbeCancellareERinominare;
    [Test]
    procedure DovrebbeCopiareUnFile;
    [Test]
    procedure DovrebbeCreareUnaCopiaVuotaSeLaSorgenteManca;
    [Test]
    procedure DovrebbeDareDimensioneZeroSeIlFileManca;
    [Test]
    procedure DovrebbeRifiutareUnModoDiAperturaSconosciuto;
    [Test]
    procedure DovrebbeTrovareIFileDiUnaMaschera;
    [Test]
    procedure DovrebbeCreareLeCartelle;
    [Test]
    procedure DovrebbeDareFalsoSeLaCartellaNonSiCrea;
    [Test]
    procedure DovrebbeLeggereUnaVariabileDAmbiente;
    [Test]
    procedure DovrebbeUsareLaProceduraDiUscita;
  end;

implementation

uses
  d_delphi;

var
  // the output procedure is a plain procedure: it can only write in a global of the test unit
  GOutput: string;

procedure CollectOutput(const AText: string);
begin
  GOutput := GOutput + AText;
end;

procedure TTestCommonFiles.Setup;
begin
  GOutput := '';
  FFolder := TPath.Combine(TPath.GetTempPath, 'DelphiDoomFiles_' + TPath.GetGUIDFileName(False));
  TDirectory.CreateDirectory(FFolder);
end;

procedure TTestCommonFiles.TearDown;
begin
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestCommonFiles.TempFile(const AName: string): string;
begin
  Result := TPath.Combine(FFolder, AName);
end;

function TTestCommonFiles.NewFile(const AName, AText: string): string;
begin
  Result := TempFile(AName);
  System.IOUtils.TFile.WriteAllText(Result, AText, TEncoding.ASCII);
end;

procedure TTestCommonFiles.DovrebbeDividereIlNomeDiUnFile;
var
  LName: string;
begin
  LName := 'c:\a\b.wad';
  Assert.AreEqual('c:\a\', TDelphiRoutines.fpath(LName));
  Assert.AreEqual('.wad', TDelphiRoutines.fext(LName));
  Assert.AreEqual('b.wad', TDelphiRoutines.fname(LName));
  Assert.AreEqual(ExpandFileName('b.wad'), TDelphiRoutines.fexpand('b.wad'));
end;

procedure TTestCommonFiles.DovrebbeCancellareERinominare;
var
  LSource, LTarget: string;
begin
  LSource := NewFile('a.txt', 'nuovo');
  LTarget := NewFile('b.txt', 'vecchio');
  TDelphiRoutines.frename(LSource, LTarget);
  Assert.IsFalse(TDelphiRoutines.fexists(LSource));
  Assert.AreEqual('nuovo', System.IOUtils.TFile.ReadAllText(LTarget));
  // senza sorgente la destinazione resta
  TDelphiRoutines.frename(LSource, LTarget);
  Assert.IsTrue(TDelphiRoutines.fexists(LTarget));
  TDelphiRoutines.fdelete(LTarget);
  TDelphiRoutines.fdelete(LTarget);
  Assert.IsFalse(TDelphiRoutines.fexists(LTarget));
end;

procedure TTestCommonFiles.DovrebbeCopiareUnFile;
var
  LSource: string;
begin
  LSource := NewFile('a.txt', StringOfChar('k', 20000));
  TDelphiRoutines.CopyFile(LSource, TempFile('b.txt'));
  TDelphiRoutines.CopyFile2(LSource, TempFile('c.txt'));
  Assert.AreEqual(20000, TDelphiRoutines.fsize(TempFile('b.txt')));
  Assert.AreEqual(20000, TDelphiRoutines.fsize(TempFile('c.txt')));
end;

procedure TTestCommonFiles.DovrebbeCreareUnaCopiaVuotaSeLaSorgenteManca;
begin
  TDelphiRoutines.CopyFile(TempFile('manca'), TempFile('vuoto'));
  TDelphiRoutines.CopyFile2(TempFile('manca'), TempFile('niente'));
  Assert.IsTrue(TDelphiRoutines.fexists(TempFile('vuoto')));
  Assert.AreEqual(0, TDelphiRoutines.fsize(TempFile('vuoto')));
  Assert.IsFalse(TDelphiRoutines.fexists(TempFile('niente')));
end;

procedure TTestCommonFiles.DovrebbeDareDimensioneZeroSeIlFileManca;
begin
  Assert.AreEqual(0, TDelphiRoutines.fsize(TempFile('manca')));
  Assert.AreEqual(5, TDelphiRoutines.fsize(NewFile('a.txt', 'cinqu')));
end;

procedure TTestCommonFiles.DovrebbeRifiutareUnModoDiAperturaSconosciuto;
var
  LFile: file;
begin
  Assert.IsFalse(TDelphiRoutines.fopen(LFile, TempFile('x'), 77));
  Assert.IsFalse(TDelphiRoutines.fexists(TempFile('x')));
end;

procedure TTestCommonFiles.DovrebbeTrovareIFileDiUnaMaschera;
var
  LList: TDStringList;
begin
  NewFile('a.wad', '1');
  NewFile('b.wad', '2');
  Assert.AreEqual('a.wad', TDelphiRoutines.findfile(TempFile('a.*')));
  Assert.AreEqual('', TDelphiRoutines.findfile(TempFile('*.pk3')));
  LList := TDelphiRoutines.findfiles(TempFile('*.wad'));
  try
    Assert.AreEqual(2, LList.Count);
  finally
    LList.Free;
  end;
  LList := TDelphiRoutines.findfiles(TempFile('*.pk3'));
  try
    Assert.AreEqual(0, LList.Count);
  finally
    LList.Free;
  end;
  // una maschera vuota vale "*.*" nella cartella corrente
  Assert.AreNotEqual('', TDelphiRoutines.findfile(''));
end;

procedure TTestCommonFiles.DovrebbeCreareLeCartelle;
begin
  TDelphiRoutines.MakeDir(TempFile('una'));
  Assert.IsTrue(TDelphiRoutines.direxists(TempFile('una')));
  Assert.IsTrue(TDelphiRoutines.MkDir(TempFile('una')));
  Assert.IsTrue(TDelphiRoutines.MkDir(TempFile('due\tre')));
  Assert.IsTrue(TDelphiRoutines.direxists(TempFile('due\tre')));
end;

procedure TTestCommonFiles.DovrebbeDareFalsoSeLaCartellaNonSiCrea;
begin
  NewFile('file', 'x');
  Assert.IsFalse(TDelphiRoutines.MkDir(TempFile('file\sotto')));
end;

procedure TTestCommonFiles.DovrebbeLeggereUnaVariabileDAmbiente;
begin
  Assert.AreNotEqual('', TDelphiRoutines.getenv('SystemRoot'));
  Assert.AreEqual('', TDelphiRoutines.getenv('DELPHIDOOM_NON_ESISTE'));
end;

procedure TTestCommonFiles.DovrebbeUsareLaProceduraDiUscita;
var
  LPrevious: TOutProc;
begin
  LPrevious := TDelphiRoutines.outproc;
  try
    TDelphiRoutines.outproc := CollectOutput;
    Assert.IsTrue(Assigned(TDelphiRoutines.outproc));
    TConsolePrinter.Printf('n=%d', [2]);
    Assert.AreEqual('n=2', GOutput);
  finally
    TDelphiRoutines.outproc := LPrevious;
  end;
end;

end.
