{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the files of a console made    }
{  before them                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.DeferredFiles;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Intf, DelphiDoom.Quake3.DeferredFiles;

type
  /// <summary>A file system with one file in memory</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3OneFile = class(TInterfacedObject, IQ3FileSystem)
  public
    /// <inheritdoc/>
    function TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3DeferredFiles = class
  strict private
    FFiles: TQ3DeferredFiles;
    FKeeper: IQ3FileSystem;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure PrimaDiEssereCollegatoNonDovrebbeTrovareNulla;
    [Test]
    procedure CollegatoDovrebbeLeggereDalFileSystemVero;
    [Test]
    procedure CollegatoUnFileCheNonCEDovrebbeDareFalsoETestoVuoto;
  end;

implementation

{ TQ3OneFile }

function TQ3OneFile.TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
begin
  AText := '';
  Result := AName = 'prova.cfg';
  if Result then
    AText := 'echo uno';
end;

{ TTestQ3DeferredFiles }

procedure TTestQ3DeferredFiles.Setup;
begin
  FFiles := TQ3DeferredFiles.Create;
  FKeeper := FFiles;
end;

procedure TTestQ3DeferredFiles.TearDown;
begin
  FKeeper := nil;
end;

procedure TTestQ3DeferredFiles.PrimaDiEssereCollegatoNonDovrebbeTrovareNulla;
var
  LText: AnsiString;
begin
  LText := 'vecchio';
  Assert.IsFalse(FKeeper.TryReadFile('prova.cfg', LText));
  Assert.AreEqual('', string(LText));
end;

procedure TTestQ3DeferredFiles.CollegatoDovrebbeLeggereDalFileSystemVero;
var
  LText: AnsiString;
begin
  FFiles.Connect(TQ3OneFile.Create);
  Assert.IsTrue(FKeeper.TryReadFile('prova.cfg', LText));
  Assert.AreEqual('echo uno', string(LText));
end;

procedure TTestQ3DeferredFiles.CollegatoUnFileCheNonCEDovrebbeDareFalsoETestoVuoto;
var
  LText: AnsiString;
begin
  FFiles.Connect(TQ3OneFile.Create);
  LText := 'vecchio';
  Assert.IsFalse(FKeeper.TryReadFile('manca.cfg', LText));
  Assert.AreEqual('', string(LText));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3DeferredFiles);

end.
