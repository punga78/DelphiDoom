{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the drawing of the client console}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleDrawer;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.Classes, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>A line that says what it was told</summary>
  TQ3FakeConsoleLine = class(TInterfacedObject, IQ3ConsoleLine)
  public
    /// <summary>The answers of the next calls</summary>
    Open: Boolean;
    Text: AnsiString;
    Column: Integer;
    /// <inheritdoc/>
    function IsOpen: Boolean;
    /// <inheritdoc/>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

  /// <summary>A chat line that says what it was told</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeChatLine = class(TInterfacedObject, IQ3ChatState, IQ3ChatLine)
  public
    /// <summary>The answers of the next calls</summary>
    Active: Boolean;
    Team: Boolean;
    Text: AnsiString;
    Column: Integer;
    /// <inheritdoc/>
    function IsActive: Boolean;
    /// <inheritdoc/>
    function IsTeam: Boolean;
    /// <inheritdoc/>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

  /// <summary>Printed text that says what it was told</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleLines = class(TInterfacedObject, IQ3ConsoleNotify, IQ3ConsoleLines)
  public
    /// <summary>The lines from the bottom of the open console and the notify ones</summary>
    Bottom: TArray<TQ3ConsoleCells>;
    Notify: TArray<TQ3ConsoleCells>;
    /// <summary>The duration of the last NotifyLines</summary>
    Duration: Single;
    /// <summary>The answer of IsScrolledBack</summary>
    ScrolledBack: Boolean;
    /// <inheritdoc/>
    function IsScrolledBack: Boolean;
    /// <inheritdoc/>
    procedure ClearNotify;
    /// <inheritdoc/>
    function LineFromBottom(ARow: Integer; out ACells: TQ3ConsoleCells): Boolean;
    /// <inheritdoc/>
    function NotifyLines(ADurationMilliseconds: Single): TArray<TQ3ConsoleCells>;
  end;

  /// <summary>A canvas that writes down the calls; the shaders are numbered 1 console, 2 white, 3 bigchars</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleCanvas = class(TInterfacedObject, IQ3ConsoleCanvas)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The console shader cannot be used</summary>
    WithoutConsole: Boolean;
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <inheritdoc/>
    procedure SetColor(ARed, AGreen, ABlue, AAlpha: Single);
    /// <inheritdoc/>
    procedure DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AShader: Integer);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finti usati solo da questa fixture
  TTestQ3ConsoleDrawer = class
  strict private
    FCalls: TStringList;
    FLine: TQ3FakeConsoleLine;
    FCanvas: TQ3FakeConsoleCanvas;
    FLines: TQ3FakeConsoleLines;
    FChat: TQ3FakeChatLine;
    FDrawer: IQ3ConsoleOverlay;
    FMilliseconds: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ChiusaESenzaNotificheNonDovrebbeDisegnareNulla;
    [Test]
    procedure ChiusaDovrebbeDisegnareLeNotificheInAlto;
    [Test]
    procedure ApertaDovrebbeDisegnareIlTestoStampatoDalBassoVersoLAlto;
    [Test]
    procedure ApertaDovrebbeFermarsiInCimaAlloSchermo;
    [Test]
    procedure ApertaDovrebbeDisegnareSfondoLineaERiga;
    [Test]
    procedure IlCursoreNonDovrebbeEsserciNellaMetaSpentaDelLampeggio;
    [Test]
    procedure SenzaShaderDellaConsoleDovrebbeUsareIlBianco;
    [Test]
    procedure TornataIndietroDovrebbeMettereLeFrecceRosseSottoIlTesto;
    [Test]
    procedure LaChatDovrebbeAvereLaScrittaLaRigaEIlCursoreGrandiConLOmbra;
    [Test]
    procedure LaChatDovrebbeStareSottoLeNotifiche;
    [Test]
    procedure LaChatDiSquadraDovrebbeCominciareDallaColonna11;
    [Test]
    procedure ICodiciColoreNonDovrebberoOccupareColonne;
    [Test]
    procedure ConLaConsoleApertaLaChatNonDovrebbeEsserci;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Console.Drawer;

{ TQ3FakeConsoleLine }

function TQ3FakeConsoleLine.IsOpen: Boolean;
begin
  Result := Open;
end;

function TQ3FakeConsoleLine.VisibleText(out ACursorColumn: Integer): AnsiString;
begin
  ACursorColumn := Column;
  Result := Text;
end;

{ TQ3FakeChatLine }

function TQ3FakeChatLine.IsActive: Boolean;
begin
  Result := Active;
end;

function TQ3FakeChatLine.IsTeam: Boolean;
begin
  Result := Team;
end;

function TQ3FakeChatLine.VisibleText(out ACursorColumn: Integer): AnsiString;
begin
  ACursorColumn := Column;
  Result := Text;
end;

{ TQ3FakeConsoleLines }

procedure TQ3FakeConsoleLines.ClearNotify;
begin
  Notify := nil;
end;

function TQ3FakeConsoleLines.LineFromBottom(ARow: Integer; out ACells: TQ3ConsoleCells): Boolean;
begin
  ACells := nil;
  Result := ARow < Length(Bottom);
  if Result then
    ACells := Bottom[ARow];
end;

function TQ3FakeConsoleLines.NotifyLines(ADurationMilliseconds: Single): TArray<TQ3ConsoleCells>;
begin
  Duration := ADurationMilliseconds;
  Result := Notify;
end;

function TQ3FakeConsoleLines.IsScrolledBack: Boolean;
begin
  Result := ScrolledBack;
end;

{ TQ3FakeConsoleCanvas }

constructor TQ3FakeConsoleCanvas.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TQ3FakeConsoleCanvas.RegisterShader(const AName: AnsiString): Integer;
begin
  Result := 0;
  if AName = 'console' then
  begin
    if not WithoutConsole then
      Result := 1;
  end
  else if AName = 'white' then
    Result := 2
  else if AName = 'gfx/2d/bigchars' then
    Result := 3;
end;

procedure TQ3FakeConsoleCanvas.SetColor(ARed, AGreen, ABlue, AAlpha: Single);
begin
  FCalls.Add(Format('color %.1f %.1f %.1f %.1f', [ARed, AGreen, ABlue, AAlpha], TFormatSettings.Invariant));
end;

procedure TQ3FakeConsoleCanvas.DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single;
  AShader: Integer);
begin
  FCalls.Add(Format('pic %g %g %g %g %g %g %g %g %d', [AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2, AShader],
    TFormatSettings.Invariant));
end;

{ TTestQ3ConsoleDrawer }

procedure TTestQ3ConsoleDrawer.Setup;
begin
  FCalls := TStringList.Create;
  FLine := TQ3FakeConsoleLine.Create;
  FCanvas := TQ3FakeConsoleCanvas.Create(FCalls);
  FLines := TQ3FakeConsoleLines.Create;
  FMilliseconds := 0;
  FChat := TQ3FakeChatLine.Create;
  FDrawer := TQ3ConsoleDrawer.Create(FLine, FCanvas, FLines,
    function: Integer
    begin
      Result := FMilliseconds;
    end,
    function: Single
    begin
      Result := 3;
    end, FChat);
end;

procedure TTestQ3ConsoleDrawer.TearDown;
begin
  // the drawer holds the line, the canvas and the text
  FDrawer := nil;
  FCalls.Free;
end;

procedure TTestQ3ConsoleDrawer.ChiusaESenzaNotificheNonDovrebbeDisegnareNulla;
begin
  FDrawer.Draw;
  Assert.AreEqual<Integer>(0, FCalls.Count);
  Assert.AreEqual(Single(3000), FLines.Duration, 0.01);
end;

procedure TTestQ3ConsoleDrawer.ChiusaDovrebbeDisegnareLeNotificheInAlto;
begin
  // 'a' bianca, spazio, 'b' rossa; la seconda riga e' vuota ma occupa il suo posto
  FLines.Notify := [TQ3ConsoleCells.Create($0761, $0720, $0162), TQ3ConsoleCells.Create($0720),
    TQ3ConsoleCells.Create($0761)];
  FDrawer.Draw;
  Assert.AreEqual(
    'color 1.0 1.0 1.0 1.0|pic 8 0 8 16 0.0625 0.375 0.125 0.4375 3|color 1.0 0.0 0.0 1.0|' +
    'pic 24 0 8 16 0.125 0.375 0.1875 0.4375 3|color 1.0 1.0 1.0 1.0|pic 8 32 8 16 0.0625 0.375 0.125 0.4375 3|' +
    'color 1.0 1.0 1.0 1.0', string.Join('|', FCalls.ToStringArray));
end;

procedure TTestQ3ConsoleDrawer.ApertaDovrebbeDisegnareIlTestoStampatoDalBassoVersoLAlto;
begin
  FLine.Open := True;
  FMilliseconds := 256;
  FLines.Bottom := [TQ3ConsoleCells.Create($0761), TQ3ConsoleCells.Create($0262)];
  FLines.Notify := [TQ3ConsoleCells.Create($0761)];
  FDrawer.Draw;
  // background and line (4 calls), the text, then the input line; no notify line
  Assert.AreEqual('color 1.0 1.0 1.0 1.0', FCalls[4]);
  Assert.AreEqual('pic 8 192 8 16 0.0625 0.375 0.125 0.4375 3', FCalls[5]);
  Assert.AreEqual('color 0.0 1.0 0.0 1.0', FCalls[6]);
  Assert.AreEqual('pic 8 176 8 16 0.125 0.375 0.1875 0.4375 3', FCalls[7]);
  Assert.AreEqual('color 1.0 1.0 1.0 1.0', FCalls[8]);
  Assert.AreEqual<Integer>(11, FCalls.Count);
end;

procedure TTestQ3ConsoleDrawer.ApertaDovrebbeFermarsiInCimaAlloSchermo;
var
  LIndex: Integer;
begin
  FLine.Open := True;
  FMilliseconds := 256;
  SetLength(FLines.Bottom, 20);
  for LIndex := 0 to High(FLines.Bottom) do
    FLines.Bottom[LIndex] := TQ3ConsoleCells.Create($0761);
  FDrawer.Draw;
  // 13 lines from y 192 to 0, and the 8 calls of an empty open console
  Assert.AreEqual<Integer>(21, FCalls.Count);
  Assert.AreEqual('pic 8 0 8 16 0.0625 0.375 0.125 0.4375 3', FCalls[17]);
end;

procedure TTestQ3ConsoleDrawer.ApertaDovrebbeDisegnareSfondoLineaERiga;
begin
  FLine.Open := True;
  FLine.Text := 'a b';
  FLine.Column := 3;
  FDrawer.Draw;
  // ']' is 93 (row 5, column 13), 'a' 97, 'b' 98, the cursor 10; the space is not drawn
  Assert.AreEqual(
    'color 1.0 1.0 1.0 1.0|pic 0 0 640 238 0 0 1 1 1|color 1.0 0.0 0.0 1.0|pic 0 238 640 2 0 0 0 0 2|' +
    'color 1.0 1.0 1.0 1.0|color 1.0 1.0 1.0 1.0|pic 8 208 8 16 0.8125 0.3125 0.875 0.375 3|' +
    'pic 16 208 8 16 0.0625 0.375 0.125 0.4375 3|pic 32 208 8 16 0.125 0.375 0.1875 0.4375 3|' +
    'pic 40 208 8 16 0.625 0 0.6875 0.0625 3|color 1.0 1.0 1.0 1.0', string.Join('|', FCalls.ToStringArray));
end;

procedure TTestQ3ConsoleDrawer.IlCursoreNonDovrebbeEsserciNellaMetaSpentaDelLampeggio;
begin
  FLine.Open := True;
  FMilliseconds := 256;
  FDrawer.Draw;
  // background, line, the color of the text and ']' only
  Assert.AreEqual<Integer>(8, FCalls.Count);
end;

procedure TTestQ3ConsoleDrawer.SenzaShaderDellaConsoleDovrebbeUsareIlBianco;
begin
  FLine.Open := True;
  FCanvas.WithoutConsole := True;
  FDrawer.Draw;
  Assert.AreEqual('color 0.1 0.1 0.1 1.0', FCalls[0]);
  Assert.AreEqual('pic 0 0 640 238 0 0 0 0 2', FCalls[1]);
end;

procedure TTestQ3ConsoleDrawer.TornataIndietroDovrebbeMettereLeFrecceRosseSottoIlTesto;
begin
  FLine.Open := True;
  FMilliseconds := 256;
  FLines.ScrolledBack := True;
  FLines.Bottom := [TQ3ConsoleCells.Create($0761)];
  FDrawer.Draw;
  // background and line (4 calls), 20 arrows ('^' is 94: row 5, column 14), then the text one line higher
  Assert.AreEqual('color 1.0 0.0 0.0 1.0', FCalls[4]);
  Assert.AreEqual('pic 8 192 8 16 0.875 0.3125 0.9375 0.375 3', FCalls[5]);
  Assert.AreEqual('pic 616 192 8 16 0.875 0.3125 0.9375 0.375 3', FCalls[24]);
  Assert.AreEqual('color 1.0 1.0 1.0 1.0', FCalls[25]);
  Assert.AreEqual('pic 8 176 8 16 0.0625 0.375 0.125 0.4375 3', FCalls[26]);
  // then the color of the input, ']' and the white at the end
  Assert.AreEqual<Integer>(30, FCalls.Count);
end;

// 's' is in the cell 3 of the row 7, the cursor of the insert mode is the character 10
procedure TTestQ3ConsoleDrawer.LaChatDovrebbeAvereLaScrittaLaRigaEIlCursoreGrandiConLOmbra;
var
  LCalls: string;
begin
  FChat.Active := True;
  FChat.Text := 'a';
  FChat.Column := 1;
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  // the shadow of "say:" in black, two pixels right and down, then the white text
  Assert.IsTrue(LCalls.StartsWith('color 0.0 0.0 0.0 1.0|pic 10 2 16 16 0.1875 0.4375 0.25 0.5 3|'), LCalls);
  Assert.IsTrue(LCalls.Contains('|color 1.0 1.0 1.0 1.0|pic 8 0 16 16 0.1875 0.4375 0.25 0.5 3|'), LCalls);
  // the line in the sixth column, the cursor after its one character
  Assert.IsTrue(LCalls.Contains('|pic 80 0 16 16 0.0625 0.375 0.125 0.4375 3|'), LCalls);
  Assert.IsTrue(LCalls.Contains('|pic 98 2 16 16 0.625 0 0.6875 0.0625 3|'), LCalls);
  Assert.IsTrue(LCalls.Contains('|pic 96 0 16 16 0.625 0 0.6875 0.0625 3|'), LCalls);
  // off in the second half of the blink
  FCalls.Clear;
  FMilliseconds := 256;
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  Assert.IsFalse(LCalls.Contains(' 0.625 0 0.6875 0.0625 3'), LCalls);
end;

procedure TTestQ3ConsoleDrawer.LaChatDovrebbeStareSottoLeNotifiche;
var
  LCalls: string;
begin
  FLines.Notify := [TQ3ConsoleCells.Create($0761), TQ3ConsoleCells.Create($0720)];
  FChat.Active := True;
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  Assert.IsTrue(LCalls.Contains('|pic 8 32 16 16 0.1875 0.4375 0.25 0.5 3|'), LCalls);
end;

procedure TTestQ3ConsoleDrawer.LaChatDiSquadraDovrebbeCominciareDallaColonna11;
var
  LCalls: string;
begin
  FChat.Active := True;
  FChat.Team := True;
  FChat.Text := 'a';
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  Assert.IsTrue(LCalls.Contains('|pic 176 0 16 16 0.0625 0.375 0.125 0.4375 3|'), LCalls);
end;

// "a^1b": the cursor is after two columns, 'b' is red
procedure TTestQ3ConsoleDrawer.ICodiciColoreNonDovrebberoOccupareColonne;
var
  LCalls: string;
begin
  FChat.Active := True;
  FChat.Text := 'a^1b';
  FChat.Column := 4;
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  Assert.IsTrue(LCalls.Contains('|color 1.0 0.0 0.0 1.0|pic 96 0 16 16 0.125 0.375 0.1875 0.4375 3|'), LCalls);
  Assert.IsTrue(LCalls.Contains('|pic 112 0 16 16 0.625 0 0.6875 0.0625 3|'), LCalls);
end;

procedure TTestQ3ConsoleDrawer.ConLaConsoleApertaLaChatNonDovrebbeEsserci;
var
  LCalls: string;
begin
  FLine.Open := True;
  FChat.Active := True;
  FDrawer.Draw;
  LCalls := string.Join('|', FCalls.ToStringArray);
  Assert.IsFalse(LCalls.Contains(' 16 16 0.1875 0.4375 '), LCalls);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleDrawer);

end.
