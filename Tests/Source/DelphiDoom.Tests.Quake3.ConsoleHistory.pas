{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the history of the console    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleHistory;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Console.History;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleHistory = class
  strict private
    FHistory: TQ3ConsoleHistory;
    procedure AddNumbers(ACount: Integer);
    function Older: string;
    function Newer: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure VuotoDovrebbeDareUnaRigaVuotaIndietroENullaInAvanti;
    [Test]
    procedure DovrebbeRestituireAncheCursoreEScorrimento;
    [Test]
    procedure DovrebbeTenereLeUltimeTrentadueRighe;
    [Test]
    procedure PienoInAvantiOltreLaPiuNuovaDovrebbeDareLaPiuVecchiaComeInC;
  end;

implementation

uses
  System.SysUtils;

{ TTestQ3ConsoleHistory }

procedure TTestQ3ConsoleHistory.Setup;
begin
  FHistory := TQ3ConsoleHistory.Create;
end;

procedure TTestQ3ConsoleHistory.TearDown;
begin
  FHistory.Free;
end;

procedure TTestQ3ConsoleHistory.AddNumbers(ACount: Integer);
var
  LIndex: Integer;
  LState: TQ3ConsoleFieldState;
begin
  LState := Default(TQ3ConsoleFieldState);
  for LIndex := 1 to ACount do
  begin
    LState.Text := AnsiString(IntToStr(LIndex));
    FHistory.Add(LState);
  end;
end;

function TTestQ3ConsoleHistory.Older: string;
begin
  Result := string(FHistory.Older.Text);
end;

function TTestQ3ConsoleHistory.Newer: string;
var
  LState: TQ3ConsoleFieldState;
begin
  Assert.IsTrue(FHistory.Newer(LState), 'gia'' sulla riga nuova');
  Result := string(LState.Text);
end;

procedure TTestQ3ConsoleHistory.VuotoDovrebbeDareUnaRigaVuotaIndietroENullaInAvanti;
var
  LState: TQ3ConsoleFieldState;
begin
  Assert.AreEqual('', Older);
  Assert.IsFalse(FHistory.Newer(LState));
end;

procedure TTestQ3ConsoleHistory.DovrebbeRestituireAncheCursoreEScorrimento;
var
  LState: TQ3ConsoleFieldState;
begin
  LState.Text := 'abc';
  LState.Cursor := 2;
  LState.Scroll := 1;
  FHistory.Add(LState);
  LState := FHistory.Older;
  Assert.AreEqual<Integer>(2, LState.Cursor);
  Assert.AreEqual<Integer>(1, LState.Scroll);
end;

procedure TTestQ3ConsoleHistory.DovrebbeTenereLeUltimeTrentadueRighe;
var
  LIndex: Integer;
begin
  AddNumbers(40);
  for LIndex := 1 to 31 do
    Older;
  Assert.AreEqual('9', Older);
  Assert.AreEqual('9', Older);
  Assert.AreEqual('10', Newer);
end;

procedure TTestQ3ConsoleHistory.PienoInAvantiOltreLaPiuNuovaDovrebbeDareLaPiuVecchiaComeInC;
var
  LState: TQ3ConsoleFieldState;
begin
  AddNumbers(32);
  Assert.AreEqual('32', Older);
  Assert.AreEqual('1', Newer);
  Assert.IsFalse(FHistory.Newer(LState));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleHistory);

end.
