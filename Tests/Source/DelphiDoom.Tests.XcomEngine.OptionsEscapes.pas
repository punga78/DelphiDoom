{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the escapes of options.cfg (issue #259): the old  }
{  value that the trace of TXcomFileOptionsStore reads from a string between   }
{  double quotes with backslashes and quotes (\" is taken away before \\)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.OptionsEscapes;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.OptionsAudit.Intf,
  DelphiDoom.Tests.XcomEngine.OptionsPersistence;

type
  [TestFixture]
  [Category('XcomOptions')]
  TTestXcomOptionsEscapes = class
  strict private
    FFiles: TPersistFiles;
    FFilesRef: IXcomFileSystem;
    FAudit: TPersistAudit;
    FAuditRef: IXcomOptionsAudit;
    /// <summary>A string between double quotes as TXcomOptions writes it (a copy: the writer is private there)</summary>
    class function Quoted(const AValue: string): string; static;
    /// <summary>
    ///   Writes AValue quoted as the shader option of the file, reads it, saves once with the key unchanged and once
    ///   changed, and checks what the trace says of the old value
    /// </summary>
    procedure CheckQuotedValue(const AValue: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaTracciaLeggeIlValoreVecchioConBarreEApici;
    [Test]
    procedure LaTracciaLeggeOgniValoreDiBarreEApiciFinoAQuattroCaratteri;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Yaml.Factory, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.FileOptionsStore,
  DelphiDoom.XcomEngine.OptionsStore.Intf;

const
  USER_FILE = 'user\options.cfg';

{ TTestXcomOptionsEscapes }

procedure TTestXcomOptionsEscapes.Setup;
begin
  FFiles := TPersistFiles.Create;
  FFilesRef := FFiles;
  FAudit := TPersistAudit.Create;
  FAuditRef := FAudit;
end;

procedure TTestXcomOptionsEscapes.TearDown;
begin
  FAuditRef := nil;
  FFilesRef := nil;
end;

class function TTestXcomOptionsEscapes.Quoted(const AValue: string): string;
begin
  Result := '"' + AValue.Replace('\', '\\').Replace('"', '\"') + '"';
end;

procedure TTestXcomOptionsEscapes.CheckQuotedValue(const AValue: string);
var
  LStore: IXcomOptionsStore;
  LOptions: TXcomOptions;
begin
  FAudit.Reports.Clear;
  FFiles.Put(USER_FILE, 'options:'#10'  keyOk: 14'#10'  useOpenGLShader: ' + Quoted(AValue) + #10);
  LStore := TXcomFileOptionsStore.Create(FFilesRef, TYamlFactory.CreateParser, 'user', FAuditRef);
  LOptions := TXcomOptions.Create;
  try
    LStore.Load(LOptions);
    Assert.AreEqual(AValue, LOptions.UseOpenGLShader, 'the YAML parser reads the value');
    // the key is not changed: the value in the file and the one in memory are the same
    LOptions.KeyOk := 13;
    LStore.Save(LOptions, 'ok');
    Assert.IsTrue(Pos('useOpenGLShader', FAudit.Reports[1]) = 0, AValue + ': ' + FAudit.Reports[1]);
    // the key is changed: the trace has the old value as the file has it, without the escapes
    LOptions.UseOpenGLShader := 'plain';
    LStore.Save(LOptions, 'ok');
    Assert.IsTrue(Pos('useOpenGLShader: ' + AValue + ' -> plain', FAudit.Reports[2]) > 0,
      AValue + ': ' + FAudit.Reports[2]);
  finally
    LOptions.Free;
  end;
end;

procedure TTestXcomOptionsEscapes.LaTracciaLeggeIlValoreVecchioConBarreEApici;
const
  // the cases where taking away \" before \\ could go wrong: a backslash just before a quote
  CValues: array [0 .. 5] of string = ('x\', 'a\"b', '\\"', '"\', '\\\', '\"\"');
var
  LValue: string;
begin
  for LValue in CValues do
    CheckQuotedValue(LValue);
end;

procedure TTestXcomOptionsEscapes.LaTracciaLeggeOgniValoreDiBarreEApiciFinoAQuattroCaratteri;
const
  CAlphabet: array [0 .. 2] of Char = ('a', '\', '"');
var
  LLength: Integer;
  LCount: Integer;
  LCode: Integer;
  LRest: Integer;
  LIndex: Integer;
  LValue: string;
begin
  LCount := 1;
  for LLength := 1 to 4 do
  begin
    LCount := LCount * Length(CAlphabet);
    for LCode := 0 to LCount - 1 do
    begin
      LValue := '';
      LRest := LCode;
      for LIndex := 1 to LLength do
      begin
        LValue := LValue + CAlphabet[LRest mod Length(CAlphabet)];
        LRest := LRest div Length(CAlphabet);
      end;
      CheckQuotedValue(LValue);
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomOptionsEscapes);

end.
