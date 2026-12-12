{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the edit line of the console  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleField;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.Console.Field, DelphiDoom.Quake3.Console.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleField = class
  strict private
    FField: TQ3ConsoleField;
    procedure Write(const AText: AnsiString);
    procedure CheckShown(const AText: string; AColumn: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICaratteriDovrebberoEntrareAlCursore;
    [Test]
    procedure ICaratteriDiControlloDovrebberoEssereIgnorati;
    [Test]
    procedure BackspaceDovrebbeTogliereIlCaratterePrimaDelCursore;
    [Test]
    procedure BackspaceAllInizioNonDovrebbeFareNulla;
    [Test]
    procedure CancDovrebbeTogliereIlCarattereSottoIlCursore;
    [Test]
    procedure LaRigaDovrebbeFermarsiA255Caratteri;
    [Test]
    procedure UnaRigaLungaDovrebbeScorrereETenereIlCursoreVisibile;
    [Test]
    procedure HomeEFineDovrebberoMostrareIDueCapi;
    [Test]
    procedure ClearDovrebbeSvuotare;
    [Test]
    procedure RipristinareDovrebbeTenereLaPrimaColonnaOltreIlCursore;
    [Test]
    procedure IncollareDovrebbeInserireAlCursore;
    [Test]
    procedure IncollareDovrebbeFermarsiAllaPrimaFineDiRiga;
    [Test]
    procedure IncollareDovrebbeSaltareLeFiniDiRigaDavanti;
    [Test]
    procedure IncollareUnBackspaceDavantiDovrebbeCancellare;
    [Test]
    procedure IncollareDovrebbeScartareControlliEByteAlti;
    [Test]
    procedure IncollareIControlliDiRigaDovrebbeAgireComeBattuti;
    [Test]
    procedure IncollareOltreIl255CarattereDovrebbeTroncare;
  end;

implementation

uses
  System.SysUtils;

procedure TTestQ3ConsoleField.Setup;
begin
  FField := TQ3ConsoleField.Create;
end;

procedure TTestQ3ConsoleField.TearDown;
begin
  FField.Free;
end;

procedure TTestQ3ConsoleField.Write(const AText: AnsiString);
var
  LIndex: Integer;
begin
  for LIndex := 1 to Length(AText) do
    FField.Insert(AText[LIndex]);
end;

procedure TTestQ3ConsoleField.CheckShown(const AText: string; AColumn: Integer);
var
  LColumn: Integer;
begin
  Assert.AreEqual(AText, string(FField.VisibleText(LColumn)));
  Assert.AreEqual(AColumn, LColumn);
end;

procedure TTestQ3ConsoleField.ICaratteriDovrebberoEntrareAlCursore;
begin
  Write('ac');
  FField.MoveLeft;
  Write('b');
  CheckShown('abc', 2);
end;

procedure TTestQ3ConsoleField.ICaratteriDiControlloDovrebberoEssereIgnorati;
begin
  Write(#8#13#27'a');
  CheckShown('a', 1);
end;

procedure TTestQ3ConsoleField.BackspaceDovrebbeTogliereIlCaratterePrimaDelCursore;
begin
  Write('abc');
  FField.MoveLeft;
  FField.Backspace;
  CheckShown('ac', 1);
end;

procedure TTestQ3ConsoleField.BackspaceAllInizioNonDovrebbeFareNulla;
begin
  Write('ab');
  FField.MoveHome;
  FField.Backspace;
  CheckShown('ab', 0);
end;

procedure TTestQ3ConsoleField.CancDovrebbeTogliereIlCarattereSottoIlCursore;
begin
  Write('abc');
  FField.MoveHome;
  FField.MoveRight;
  FField.Delete;
  CheckShown('ac', 1);
end;

procedure TTestQ3ConsoleField.LaRigaDovrebbeFermarsiA255Caratteri;
begin
  Write(AnsiString(StringOfChar('x', 300)));
  Assert.AreEqual<Integer>(255, Length(FField.Text));
end;

procedure TTestQ3ConsoleField.UnaRigaLungaDovrebbeScorrereETenereIlCursoreVisibile;
begin
  // 78 columns, the last one for the cursor at the end
  Write(AnsiString(StringOfChar('a', 23) + StringOfChar('b', 77)));
  CheckShown(StringOfChar('b', 77), 77);
end;

procedure TTestQ3ConsoleField.HomeEFineDovrebberoMostrareIDueCapi;
begin
  Write(AnsiString(StringOfChar('a', 23) + StringOfChar('b', 77)));
  FField.MoveHome;
  // the C draws the cursor one column on when the line goes on past the window
  CheckShown(StringOfChar('a', 23) + StringOfChar('b', 55), 1);
  FField.MoveEnd;
  CheckShown(StringOfChar('b', 77), 77);
end;

procedure TTestQ3ConsoleField.ClearDovrebbeSvuotare;
begin
  Write('abc');
  FField.Clear;
  CheckShown('', 0);
end;

// after a completion with several matches in a long line the C leaves the first column where it was
procedure TTestQ3ConsoleField.RipristinareDovrebbeTenereLaPrimaColonnaOltreIlCursore;
var
  LState: TQ3ConsoleFieldState;
begin
  LState.Text := AnsiString(StringOfChar('a', 100));
  LState.Cursor := 3;
  LState.Scroll := 50;
  FField.Restore(LState);
  Assert.AreEqual<Integer>(3, FField.State.Cursor);
  Assert.AreEqual<Integer>(50, FField.State.Scroll);
end;

procedure TTestQ3ConsoleField.IncollareDovrebbeInserireAlCursore;
begin
  Write('ad');
  FField.MoveLeft;
  // ` e ~ entrano: il filtro del tasto della console e' solo di CL_CharEvent
  FField.Paste('b`~c');
  CheckShown('ab`~cd', 5);
end;

procedure TTestQ3ConsoleField.IncollareDovrebbeFermarsiAllaPrimaFineDiRiga;
begin
  FField.Paste('uno'#13#10'due');
  FField.Paste(' tre'#8'quattro');
  Assert.AreEqual('uno tre', string(FField.Text));
end;

procedure TTestQ3ConsoleField.IncollareDovrebbeSaltareLeFiniDiRigaDavanti;
begin
  // strtok salta i delimitatori iniziali senza toglierli; il CR e il LF sono controlli ignorati
  FField.Paste(#13#10'uno'#10'due');
  Assert.AreEqual('uno', string(FField.Text));
end;

procedure TTestQ3ConsoleField.IncollareUnBackspaceDavantiDovrebbeCancellare;
begin
  Write('abc');
  FField.Paste(#8'z');
  Assert.AreEqual('abz', string(FField.Text));
  FField.Paste(#8#8);
  Assert.AreEqual('a', string(FField.Text), 'solo delimitatori: restano tutti');
end;

procedure TTestQ3ConsoleField.IncollareDovrebbeScartareControlliEByteAlti;
begin
  // tab, ctrl-v (che nel C incollerebbe di nuovo senza fine) e la e accentata, negativa in un char del C
  FField.Paste('a'#9'b'#22'c'#$E8'd'#127);
  Assert.AreEqual('abcd'#127, string(FField.Text));
end;

procedure TTestQ3ConsoleField.IncollareIControlliDiRigaDovrebbeAgireComeBattuti;
begin
  Write('vecchia');
  FField.Paste(#3'bc'#1'a'#5'd');
  CheckShown('abcd', 4);
end;

procedure TTestQ3ConsoleField.IncollareOltreIl255CarattereDovrebbeTroncare;
var
  LText: AnsiString;
begin
  Write('x');
  SetLength(LText, 300);
  FillChar(LText[1], Length(LText), Ord('a'));
  FField.Paste(LText);
  Assert.AreEqual<Integer>(255, Length(FField.Text));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleField);

end.
