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
  DUnitX.TestFramework, DelphiDoom.Quake3.Console.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleScrollBuffer = class
  strict private
    FTranscript: IQ3ConsoleTranscript;
    FLines: IQ3ConsoleLines;
    FMilliseconds: Integer;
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
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Console.ScrollBuffer;

{ TTestQ3ConsoleScrollBuffer }

procedure TTestQ3ConsoleScrollBuffer.Setup;
var
  LBuffer: TQ3ConsoleScrollBuffer;
begin
  FMilliseconds := 1000;
  LBuffer := TQ3ConsoleScrollBuffer.Create(
    function: Integer
    begin
      Result := FMilliseconds;
    end);
  FTranscript := LBuffer;
  FLines := LBuffer;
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

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleScrollBuffer);

end.
