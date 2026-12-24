{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of printf (TConsolePrinter)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.ConsolePrinter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Text.ConsolePrinter;

type
  /// <summary>
  ///   printf gives the text to the output procedure, or to the console of the program when there is none; the
  ///   formatted form is sprintf then printf. The tests install a recorder and give back the procedure that was
  ///   there (the output procedure is one for the whole program)
  /// </summary>
  [TestFixture]
  [Category('common')]
  TTestConsolePrinter = class(TObject)
  strict private
    FSavedProc: TPrintOutputProc;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlTestoAllaProceduraDiUscita;
    [Test]
    procedure DovrebbeDareIlTestoFormattatoAllaProceduraDiUscita;
    [Test]
    procedure DovrebbeDareITestiNellOrdineDelleChiamate;
    [Test]
    procedure DovrebbeLasciareIlTestoSenzaInterpretarloQuandoNonCiSonoArgomenti;
    [Test]
    procedure DovrebbeInterpretareIlFormatoQuandoCiSonoArgomenti;
    [Test]
    procedure DovrebbeSollevareEConvertErrorENonScrivereSeMancaUnArgomento;
    [Test]
    procedure DovrebbeNonSollevareSenzaProceduraDiUscita;
    [Test]
    procedure DovrebbeDareLoStessoTestoDiSprintfSuUnCorpusDiFormati;
    [Test]
    procedure DovrebbeDareUnTestoLungoSenzaTroncarlo;
    [Test]
    procedure DovrebbeDareUnTestoUnicodeSenzaConvertirlo;
    [Test]
    procedure DovrebbeTenereLaProceduraDiUscitaDiTDelphiRoutinesEDellaClasseUguali;
  end;

implementation

uses
  DelphiDoom.Text.Formatter,
  d_delphi;

var
  GLines: array of string;

// Length of a dynamic array is a NativeInt at 64 bit: the asserts of the fixture want an Integer
function LineCount: Integer;
begin
  Result := Length(GLines);
end;

procedure RecordLine(const AText: string);
begin
  SetLength(GLines, Length(GLines) + 1);
  GLines[High(GLines)] := AText;
end;

procedure TTestConsolePrinter.Setup;
begin
  SetLength(GLines, 0);
  FSavedProc := TConsolePrinter.OutputProc;
  TConsolePrinter.OutputProc := RecordLine;
end;

procedure TTestConsolePrinter.TearDown;
begin
  TConsolePrinter.OutputProc := FSavedProc;
  SetLength(GLines, 0);
end;

procedure TTestConsolePrinter.DovrebbeDareIlTestoAllaProceduraDiUscita;
begin
  TConsolePrinter.Printf('hello'#13#10);
  Assert.AreEqual(1, LineCount);
  Assert.AreEqual('hello'#13#10, GLines[0]);
end;

procedure TTestConsolePrinter.DovrebbeDareIlTestoFormattatoAllaProceduraDiUscita;
begin
  TConsolePrinter.Printf('%s: %d/%d'#13#10, ['Kills', 10, 20]);
  Assert.AreEqual(1, LineCount);
  Assert.AreEqual('Kills: 10/20'#13#10, GLines[0]);
end;

procedure TTestConsolePrinter.DovrebbeDareITestiNellOrdineDelleChiamate;
begin
  TConsolePrinter.Printf('a');
  TConsolePrinter.Printf('%d', [2]);
  TConsolePrinter.Printf('c');
  Assert.AreEqual(3, LineCount);
  Assert.AreEqual('a', GLines[0]);
  Assert.AreEqual('2', GLines[1]);
  Assert.AreEqual('c', GLines[2]);
end;

procedure TTestConsolePrinter.DovrebbeLasciareIlTestoSenzaInterpretarloQuandoNonCiSonoArgomenti;
begin
  // the form with one text does not read it as a format: a "%d" stays as it is
  TConsolePrinter.Printf('100% sure %d');
  Assert.AreEqual('100% sure %d', GLines[0]);
end;

procedure TTestConsolePrinter.DovrebbeInterpretareIlFormatoQuandoCiSonoArgomenti;
begin
  TConsolePrinter.Printf('100%% of %s', ['it']);
  Assert.AreEqual('100% of it', GLines[0]);
end;

procedure TTestConsolePrinter.DovrebbeSollevareEConvertErrorENonScrivereSeMancaUnArgomento;
begin
  Assert.WillRaise(
    procedure
    begin
      TConsolePrinter.Printf('%d %d', [1]);
    end,
    EConvertError);
  Assert.AreEqual(0, LineCount);
end;

procedure TTestConsolePrinter.DovrebbeNonSollevareSenzaProceduraDiUscita;
begin
  // with no procedure the text goes to the console of the program: an empty text writes nothing there
  TConsolePrinter.OutputProc := nil;
  Assert.WillNotRaise(
    procedure
    begin
      TConsolePrinter.Printf('');
    end);
  Assert.AreEqual(0, LineCount);
end;

procedure TTestConsolePrinter.DovrebbeDareLoStessoTestoDiSprintfSuUnCorpusDiFormati;
const
  FORMATS: array[0..4] of string = ('%d', '%5d|', '%-6d|', '%.3d', '%x');
var
  LIndex: Integer;
  LExpected: string;
begin
  for LIndex := Low(FORMATS) to High(FORMATS) do
  begin
    SetLength(GLines, 0);
    TConsolePrinter.Printf(FORMATS[LIndex], [255]);
    TTextFormatter.Sprintf(LExpected, FORMATS[LIndex], [255]);
    Assert.AreEqual(1, LineCount);
    Assert.AreEqual(LExpected, GLines[0]);
  end;
end;

procedure TTestConsolePrinter.DovrebbeDareUnTestoLungoSenzaTroncarlo;
var
  LLong: string;
begin
  LLong := StringOfChar('z', 70000);
  TConsolePrinter.Printf(LLong);
  TConsolePrinter.Printf('%s', [LLong]);
  Assert.AreEqual(70000, Length(GLines[0]));
  Assert.AreEqual(70000, Length(GLines[1]));
end;

procedure TTestConsolePrinter.DovrebbeDareUnTestoUnicodeSenzaConvertirlo;
var
  LText: string;
begin
  // the output procedure takes a string: a character outside the ANSI code page arrives as it is
  LText := #$20AC + 'uro ' + #$00E8;
  TConsolePrinter.Printf(LText);
  Assert.AreEqual(LText, GLines[0]);
  TConsolePrinter.Printf('%s', [LText]);
  Assert.AreEqual(LText, GLines[1]);
end;

procedure TTestConsolePrinter.DovrebbeTenereLaProceduraDiUscitaDiTDelphiRoutinesEDellaClasseUguali;
var
  LProc: TPrintOutputProc;
begin
  // outproc of d_delphi is the property of the same variable: the writers of the old name keep working
  LProc := TDelphiRoutines.outproc;
  Assert.IsTrue(Pointer(@LProc) = Pointer(@RecordLine));
  TDelphiRoutines.outproc := nil;
  Assert.IsFalse(Assigned(TConsolePrinter.OutputProc));
  TDelphiRoutines.outproc := RecordLine;
  TConsolePrinter.Printf('via old name');
  Assert.AreEqual('via old name', GLines[0]);
end;

end.
