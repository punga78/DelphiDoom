{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of fprintf (TTextFileWriter)                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.TextFileWriter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes,
  System.IOUtils,
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Text.FileWriter;

type
  /// <summary>
  ///   fprintf writes the text of a string as 8 bit characters to an untyped file opened with record size 1; the
  ///   bytes are compared with what the old routine wrote (AnsiString of the text, nothing for an empty text)
  /// </summary>
  [TestFixture]
  [Category('common')]
  TTestTextFileWriter = class(TObject)
  strict private
    FFileName: string;
    function ReadBytes: TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereITestoComeByte;
    [Test]
    procedure DovrebbeScrivereIlTestoFormattato;
    [Test]
    procedure DovrebbeTenereIFineRigaScritti;
    [Test]
    procedure DovrebbeNonScrivereNullaPerUnTestoVuoto;
    [Test]
    procedure DovrebbeAccodareLeScritture;
    [Test]
    procedure DovrebbeScrivereITestiConCaratteriOltreAscii;
    [Test]
    procedure DovrebbeConvertireUnCarattereFuoriDallaPaginaDiCodiciInUnSoloByte;
    [Test]
    procedure DovrebbeScrivereUnTestoLungo;
    [Test]
    procedure DovrebbeSollevareEConvertErrorSeMancaUnArgomentoENonScrivere;
    [Test]
    procedure DovrebbeLasciareLErroreInIOResultSeIlFileNonEAperto;
  end;

implementation

procedure TTestTextFileWriter.Setup;
begin
  FFileName := TPath.Combine(TPath.GetTempPath, 'DelphiDoomFprintf_' + TPath.GetGUIDFileName(False) + '.txt');
end;

procedure TTestTextFileWriter.TearDown;
begin
  if TFile.Exists(FFileName) then
    TFile.Delete(FFileName);
end;

function TTestTextFileWriter.ReadBytes: TBytes;
begin
  Result := TFile.ReadAllBytes(FFileName);
end;

procedure TTestTextFileWriter.DovrebbeScrivereITestoComeByte;
var
  LFile: file;
  LBytes: TBytes;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, 'AB');
  CloseFile(LFile);
  LBytes := ReadBytes;
  Assert.AreEqual(2, Integer(Length(LBytes)));
  Assert.AreEqual(Integer(65), Integer(LBytes[0]));
  Assert.AreEqual(Integer(66), Integer(LBytes[1]));
end;

procedure TTestTextFileWriter.DovrebbeScrivereIlTestoFormattato;
var
  LFile: file;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, 'Internal Error No %d (%s)', [3, 'x']);
  CloseFile(LFile);
  Assert.AreEqual('Internal Error No 3 (x)', TFile.ReadAllText(FFileName, TEncoding.ASCII));
end;

procedure TTestTextFileWriter.DovrebbeTenereIFineRigaScritti;
var
  LFile: file;
  LBytes: TBytes;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, '%s'#13#10, ['a']);
  CloseFile(LFile);
  LBytes := ReadBytes;
  Assert.AreEqual(3, Integer(Length(LBytes)));
  Assert.AreEqual(13, Integer(LBytes[1]));
  Assert.AreEqual(10, Integer(LBytes[2]));
end;

procedure TTestTextFileWriter.DovrebbeNonScrivereNullaPerUnTestoVuoto;
var
  LFile: file;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, '');
  TTextFileWriter.Fprintf(LFile, '%s', ['']);
  CloseFile(LFile);
  Assert.AreEqual(0, Integer(Length(ReadBytes)));
end;

procedure TTestTextFileWriter.DovrebbeAccodareLeScritture;
var
  LFile: file;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, 'one ');
  TTextFileWriter.Fprintf(LFile, '%d ', [2]);
  TTextFileWriter.Fprintf(LFile, 'three');
  CloseFile(LFile);
  Assert.AreEqual('one 2 three', TFile.ReadAllText(FFileName, TEncoding.ASCII));
end;

procedure TTestTextFileWriter.DovrebbeScrivereITestiConCaratteriOltreAscii;
var
  LFile: file;
  LText: string;
  LExpected: AnsiString;
  LBytes: TBytes;
  LIndex: Integer;
begin
  // the bytes are those of the AnsiString of the text (the code page of the system), one per character
  LText := 'caff' + #$00E8 + ' ' + #$00FC;
  LExpected := AnsiString(LText);
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, LText);
  CloseFile(LFile);
  LBytes := ReadBytes;
  Assert.AreEqual(Length(LExpected), Integer(Length(LBytes)));
  for LIndex := 0 to High(LBytes) do
    Assert.AreEqual(Integer(Ord(LExpected[LIndex + 1])), Integer(LBytes[LIndex]));
end;

procedure TTestTextFileWriter.DovrebbeConvertireUnCarattereFuoriDallaPaginaDiCodiciInUnSoloByte;
var
  LFile: file;
  LText: string;
  LBytes: TBytes;
begin
  // kept defect: what the code page has not is written as a replacement (a "?" at 1252), without an error
  LText := 'a' + #$4E2D + 'b';
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, LText);
  CloseFile(LFile);
  LBytes := ReadBytes;
  Assert.AreEqual(Length(AnsiString(LText)), Integer(Length(LBytes)));
  Assert.AreEqual(Integer(Ord('a')), Integer(LBytes[0]));
  Assert.AreEqual(Integer(Ord('b')), Integer(LBytes[High(LBytes)]));
end;

procedure TTestTextFileWriter.DovrebbeScrivereUnTestoLungo;
var
  LFile: file;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  TTextFileWriter.Fprintf(LFile, '%s', [StringOfChar('q', 200000)]);
  CloseFile(LFile);
  Assert.AreEqual(200000, Integer(Length(ReadBytes)));
end;

procedure TTestTextFileWriter.DovrebbeSollevareEConvertErrorSeMancaUnArgomentoENonScrivere;
var
  LFile: file;
  LRaised: Boolean;
begin
  AssignFile(LFile, FFileName);
  Rewrite(LFile, 1);
  LRaised := False;
  try
    try
      TTextFileWriter.Fprintf(LFile, '%d %d', [1]);
    except
      on EConvertError do
        LRaised := True;
    end;
  finally
    CloseFile(LFile);
  end;
  Assert.IsTrue(LRaised);
  Assert.AreEqual(0, Integer(Length(ReadBytes)));
end;

procedure TTestTextFileWriter.DovrebbeLasciareLErroreInIOResultSeIlFileNonEAperto;
var
  LFile: file;
begin
  // kept defect: the write is made with {$I-}, so a file that is not open does not raise: the error waits in IOResult
  AssignFile(LFile, FFileName);
  TTextFileWriter.Fprintf(LFile, 'x');
  Assert.AreNotEqual(0, IOResult);
end;

end.
