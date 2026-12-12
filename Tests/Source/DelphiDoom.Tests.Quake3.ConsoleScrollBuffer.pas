{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the printed text of the console}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleScrollBuffer;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Console.ScrollBuffer;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleScrollBuffer = class
  strict private
    FTranscript: IQ3ConsoleTranscript;
    FLines: IQ3ConsoleLines;
    FScrolling: IQ3ConsoleScrolling;
    // the object behind the interfaces, for "clear"
    FBuffer: TQ3ConsoleScrollBuffer;
    FMilliseconds: Integer;
    procedure PrintNumbers(ACount: Integer);
    function Row(ARow: Integer): string;
    function Notify: string;
    class function TextOf(const ACells: TQ3ConsoleCells): string; static;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure SenzaTestoNonDovrebbeEsserciNessunaNotifica;
    [Test]
    procedure LUltimaRigaDovrebbeEssereInFondo;
    [Test]
    procedure LaParolaCheNonCiStaDovrebbeAndareACapo;
    [Test]
    procedure LaParolaPiuLungaDellaRigaDovrebbeEssereSpezzata;
    [Test]
    procedure IColoriDovrebberoStareNelleCelle;
    [Test]
    procedure IlColoreDovrebbeTornareBiancoAlMessaggioDopo;
    [Test]
    procedure UnCarattereAltoDovrebbeEssereBianco;
    [Test]
    procedure IlRitornoCarrelloDovrebbeRiscrivereLaRiga;
    [Test]
    procedure LeNotificheDovrebberoScadere;
    [Test]
    procedure LeNotificheDovrebberoEssereLeUltimeQuattroRigheCompresaQuellaVuota;
    [Test]
    procedure ToltoLeNotificheNonDovrebberoRestareEIlTestoSi;
    [Test]
    procedure SkipnotifyDovrebbeRestareSoloNellaConsole;
    [Test]
    procedure LeRigheVecchieDovrebberoUscireDallAnello;
    [Test]
    procedure PagSuEPagGiuDovrebberoMuovereLaVistaDiDueRighe;
    [Test]
    procedure LaVistaTornataIndietroDovrebbeStareFermaMentreSiStampa;
    [Test]
    procedure PagSuNonDovrebbeSuperareLInizioDellAnello;
    [Test]
    procedure ScrollTopDovrebbeMostrareLeRighePiuVecchieEScrollBottomLeNuove;
    [Test]
    procedure ScrollTopConPocoTestoDovrebbeMostrareSoloLaPrimaRiga;
    [Test]
    procedure ClearDovrebbeSvuotareLeRigheETornareInFondo;
    [Test]
    procedure DopoClearIlTestoDovrebbeContinuareDallaStessaColonna;
    [Test]
    procedure ClearNonDovrebbeToccareITempiDelleNotifiche;
  end;

implementation

uses
  System.SysUtils;

{ TTestQ3ConsoleScrollBuffer }

procedure TTestQ3ConsoleScrollBuffer.Setup;
begin
  FMilliseconds := 1000;
  FBuffer := TQ3ConsoleScrollBuffer.Create(
    function: Integer
    begin
      Result := FMilliseconds;
    end);
  FTranscript := FBuffer;
  FLines := FBuffer;
  FScrolling := FBuffer;
end;

procedure TTestQ3ConsoleScrollBuffer.PrintNumbers(ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FTranscript.Print(AnsiString(IntToStr(LIndex) + #10));
end;

class function TTestQ3ConsoleScrollBuffer.TextOf(const ACells: TQ3ConsoleCells): string;
var
  LCell: Word;
begin
  Result := '';
  for LCell in ACells do
    Result := Result + Char(LCell and $FF);
  Result := TrimRight(Result);
end;

function TTestQ3ConsoleScrollBuffer.Row(ARow: Integer): string;
var
  LCells: TQ3ConsoleCells;
begin
  Assert.IsTrue(FLines.LineFromBottom(ARow, LCells), 'manca la riga');
  Result := TextOf(LCells);
end;

function TTestQ3ConsoleScrollBuffer.Notify: string;
var
  LCells: TQ3ConsoleCells;
begin
  Result := '';
  for LCells in FLines.NotifyLines(3000) do
    Result := Result + TextOf(LCells) + '|';
end;

procedure TTestQ3ConsoleScrollBuffer.SenzaTestoNonDovrebbeEsserciNessunaNotifica;
begin
  Assert.AreEqual('', Notify);
end;

procedure TTestQ3ConsoleScrollBuffer.LUltimaRigaDovrebbeEssereInFondo;
begin
  FTranscript.Print('uno'#10'due'#10);
  Assert.AreEqual('due', Row(0));
  Assert.AreEqual('uno', Row(1));
  FTranscript.Print('tre');
  Assert.AreEqual('tre', Row(0));
  Assert.AreEqual('due', Row(1));
end;

procedure TTestQ3ConsoleScrollBuffer.LaParolaCheNonCiStaDovrebbeAndareACapo;
begin
  FTranscript.Print(AnsiString(StringOfChar('a', 70) + ' bbbbbbbbbb'));
  Assert.AreEqual('bbbbbbbbbb', Row(0));
  Assert.AreEqual(StringOfChar('a', 70), Row(1));
end;

procedure TTestQ3ConsoleScrollBuffer.LaParolaPiuLungaDellaRigaDovrebbeEssereSpezzata;
begin
  FTranscript.Print(AnsiString(StringOfChar('a', 80)));
  // come il C: quando il resto della parola scende sotto la riga, va a capo (dopo 3 caratteri)
  Assert.AreEqual(StringOfChar('a', 77), Row(0));
  Assert.AreEqual('aaa', Row(1));
end;

procedure TTestQ3ConsoleScrollBuffer.IColoriDovrebberoStareNelleCelle;
var
  LCells: TQ3ConsoleCells;
begin
  FTranscript.Print('a^1b^2c^^');
  Assert.IsTrue(FLines.LineFromBottom(0, LCells));
  // "^^" non e' un colore: il secondo circonflesso, in fondo, resta
  Assert.AreEqual('abc^^', TextOf(LCells));
  Assert.AreEqual<Integer>($0761, LCells[0]);
  Assert.AreEqual<Integer>($0162, LCells[1]);
  Assert.AreEqual<Integer>($0263, LCells[2]);
end;

procedure TTestQ3ConsoleScrollBuffer.IlColoreDovrebbeTornareBiancoAlMessaggioDopo;
var
  LCells: TQ3ConsoleCells;
begin
  FTranscript.Print('^1a');
  FTranscript.Print('b');
  Assert.IsTrue(FLines.LineFromBottom(0, LCells));
  Assert.AreEqual<Integer>($0762, LCells[1]);
end;

procedure TTestQ3ConsoleScrollBuffer.UnCarattereAltoDovrebbeEssereBianco;
var
  LCells: TQ3ConsoleCells;
  LText: AnsiString;
begin
  LText := '^1x';
  LText[3] := AnsiChar(200);
  FTranscript.Print(LText);
  Assert.IsTrue(FLines.LineFromBottom(0, LCells));
  Assert.AreEqual<Integer>($FF00 or 200, LCells[0]);
end;

procedure TTestQ3ConsoleScrollBuffer.IlRitornoCarrelloDovrebbeRiscrivereLaRiga;
begin
  FTranscript.Print('abc'#13'x');
  Assert.AreEqual('xbc', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.LeNotificheDovrebberoScadere;
begin
  FTranscript.Print('uno'#10);
  FMilliseconds := 4000;
  Assert.AreEqual('uno||', Notify);
  FMilliseconds := 4001;
  Assert.AreEqual('', Notify);
end;

procedure TTestQ3ConsoleScrollBuffer.LeNotificheDovrebberoEssereLeUltimeQuattroRigheCompresaQuellaVuota;
begin
  FTranscript.Print('a'#10'b'#10'c'#10'd'#10);
  Assert.AreEqual('b|c|d||', Notify);
end;

procedure TTestQ3ConsoleScrollBuffer.ToltoLeNotificheNonDovrebberoRestareEIlTestoSi;
begin
  FTranscript.Print('uno'#10);
  FLines.ClearNotify;
  Assert.AreEqual('', Notify);
  Assert.AreEqual('uno', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.SkipnotifyDovrebbeRestareSoloNellaConsole;
begin
  FTranscript.Print('[skipnotify]nascosto'#10);
  Assert.AreEqual('', Notify);
  Assert.AreEqual('nascosto', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.LeRigheVecchieDovrebberoUscireDallAnello;
var
  LCells: TQ3ConsoleCells;
  LIndex: Integer;
begin
  for LIndex := 1 to 500 do
    FTranscript.Print(AnsiString(IntToStr(LIndex) + #10));
  Assert.AreEqual('500', Row(0));
  // 420 righe: quella in corso, vuota, e le 419 precedenti
  Assert.AreEqual('82', Row(418));
  Assert.IsFalse(FLines.LineFromBottom(419, LCells));
end;

procedure TTestQ3ConsoleScrollBuffer.PagSuEPagGiuDovrebberoMuovereLaVistaDiDueRighe;
begin
  PrintNumbers(10);
  Assert.IsFalse(FLines.IsScrolledBack);
  FScrolling.PageUp;
  Assert.IsTrue(FLines.IsScrolledBack);
  Assert.AreEqual('8', Row(0));
  FScrolling.PageDown;
  Assert.IsFalse(FLines.IsScrolledBack);
  Assert.AreEqual('10', Row(0));
  // oltre il fondo non si va
  FScrolling.PageDown;
  Assert.IsFalse(FLines.IsScrolledBack);
  Assert.AreEqual('10', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.LaVistaTornataIndietroDovrebbeStareFermaMentreSiStampa;
begin
  PrintNumbers(10);
  FScrolling.PageUp;
  FTranscript.Print('nuova'#10);
  Assert.AreEqual('8', Row(0));
  FScrolling.ScrollBottom;
  Assert.AreEqual('nuova', Row(0));
  // tornata in fondo segue di nuovo
  FTranscript.Print('altra'#10);
  Assert.AreEqual('altra', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.PagSuNonDovrebbeSuperareLInizioDellAnello;
var
  LIndex: Integer;
  LCells: TQ3ConsoleCells;
begin
  PrintNumbers(500);
  for LIndex := 1 to 300 do
    FScrolling.PageUp;
  // come nel C, allo scorrimento massimo la riga in fondo alla vista e' gia' fuori dall'anello: non si disegna nulla
  Assert.IsFalse(FLines.LineFromBottom(0, LCells));
  Assert.IsTrue(FLines.IsScrolledBack);
  // un passo in giu' mostra le righe piu' vecchie rimaste
  FScrolling.PageDown;
  Assert.AreEqual('83', Row(0));
  Assert.AreEqual('82', Row(1));
  Assert.IsFalse(FLines.LineFromBottom(2, LCells));
end;

procedure TTestQ3ConsoleScrollBuffer.ScrollTopDovrebbeMostrareLeRighePiuVecchieEScrollBottomLeNuove;
var
  LCells: TQ3ConsoleCells;
begin
  PrintNumbers(500);
  FScrolling.ScrollTop;
  // la stessa posizione di PagSu ripetuto: vedi il test sopra
  Assert.IsFalse(FLines.LineFromBottom(0, LCells));
  FScrolling.PageDown;
  Assert.AreEqual('83', Row(0));
  FScrolling.ScrollBottom;
  Assert.AreEqual('500', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.ScrollTopConPocoTestoDovrebbeMostrareSoloLaPrimaRiga;
begin
  PrintNumbers(10);
  FScrolling.ScrollTop;
  Assert.AreEqual('1', Row(0));
  Assert.IsTrue(FLines.IsScrolledBack);
end;

procedure TTestQ3ConsoleScrollBuffer.ClearDovrebbeSvuotareLeRigheETornareInFondo;
var
  LCells: TQ3ConsoleCells;
begin
  PrintNumbers(10);
  FScrolling.PageUp;
  FBuffer.Clear;
  Assert.IsFalse(FLines.IsScrolledBack);
  // come il C: le righe dell'anello ci sono ancora, vuote
  Assert.AreEqual('', Row(0));
  Assert.AreEqual('', Row(1));
  Assert.IsTrue(FLines.LineFromBottom(0, LCells));
  Assert.AreEqual<Integer>($0720, LCells[0]);
end;

procedure TTestQ3ConsoleScrollBuffer.DopoClearIlTestoDovrebbeContinuareDallaStessaColonna;
begin
  FTranscript.Print('abc');
  FBuffer.Clear;
  FTranscript.Print('x');
  Assert.AreEqual('   x', Row(0));
end;

procedure TTestQ3ConsoleScrollBuffer.ClearNonDovrebbeToccareITempiDelleNotifiche;
begin
  FTranscript.Print('uno'#10);
  FBuffer.Clear;
  // le due righe di notifica restano, senza testo
  Assert.AreEqual('||', Notify);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleScrollBuffer);

end.
