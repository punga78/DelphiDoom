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
    FDrawer: IQ3ConsoleOverlay;
    FMilliseconds: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ChiusaNonDovrebbeDisegnareNulla;
    [Test]
    procedure ApertaDovrebbeDisegnareSfondoLineaERiga;
    [Test]
    procedure IlCursoreNonDovrebbeEsserciNellaMetaSpentaDelLampeggio;
    [Test]
    procedure SenzaShaderDellaConsoleDovrebbeUsareIlBianco;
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
  FMilliseconds := 0;
  FDrawer := TQ3ConsoleDrawer.Create(FLine, FCanvas,
    function: Integer
    begin
      Result := FMilliseconds;
    end);
end;

procedure TTestQ3ConsoleDrawer.TearDown;
begin
  // the drawer holds the line and the canvas
  FDrawer := nil;
  FCalls.Free;
end;

procedure TTestQ3ConsoleDrawer.ChiusaNonDovrebbeDisegnareNulla;
begin
  FDrawer.Draw;
  Assert.AreEqual<Integer>(0, FCalls.Count);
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
    'color 1.0 1.0 1.0 1.0|pic 8 208 8 16 0.8125 0.3125 0.875 0.375 3|' +
    'pic 16 208 8 16 0.0625 0.375 0.125 0.4375 3|pic 32 208 8 16 0.125 0.375 0.1875 0.4375 3|' +
    'pic 40 208 8 16 0.625 0 0.6875 0.0625 3|color 1.0 1.0 1.0 1.0', string.Join('|', FCalls.ToStringArray));
end;

procedure TTestQ3ConsoleDrawer.IlCursoreNonDovrebbeEsserciNellaMetaSpentaDelLampeggio;
begin
  FLine.Open := True;
  FMilliseconds := 256;
  FDrawer.Draw;
  // background, line and ']' only
  Assert.AreEqual<Integer>(7, FCalls.Count);
end;

procedure TTestQ3ConsoleDrawer.SenzaShaderDellaConsoleDovrebbeUsareIlBianco;
begin
  FLine.Open := True;
  FCanvas.WithoutConsole := True;
  FDrawer.Draw;
  Assert.AreEqual('color 0.1 0.1 0.1 1.0', FCalls[0]);
  Assert.AreEqual('pic 0 0 640 238 0 0 0 0 2', FCalls[1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleDrawer);

end.
