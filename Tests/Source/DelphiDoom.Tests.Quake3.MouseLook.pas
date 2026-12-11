{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the relative motion of the     }
{  mouse, with a window and a cursor that are fakes                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MouseLook;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>A client area of 640 x 480 at (100, 50) that is in the foreground until told otherwise</summary>
  // stile-ok: S05 finti usati solo da questa fixture
  TQ3FakeCursorArea = class(TInterfacedObject, IGameHostCursorArea)
  public
    /// <summary>What IsForeground answers</summary>
    Foreground: Boolean;
    /// <inheritdoc/>
    function ClientOrigin(out AX, AY: Integer): Boolean;
    /// <inheritdoc/>
    function ClientWidth: Integer;
    /// <inheritdoc/>
    function ClientHeight: Integer;
    /// <inheritdoc/>
    function IsForeground: Boolean;
  end;

  /// <summary>A cursor that stays where it is put, or is held at one place</summary>
  // stile-ok: S05 finti usati solo da questa fixture
  TQ3FakeCursor = class(TInterfacedObject, IQ3Cursor)
  public
    /// <summary>Where the cursor is</summary>
    X: Integer;
    Y: Integer;
    /// <summary>SetPosition does nothing (a system that does not let the cursor go there)</summary>
    Stuck: Boolean;
    /// <inheritdoc/>
    procedure GetPosition(out AX, AY: Integer);
    /// <inheritdoc/>
    procedure SetPosition(AX, AY: Integer);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 la fixture e i suoi finti
  TTestQ3MouseLook = class
  strict private
    FArea: TQ3FakeCursorArea;
    FAreaKeeper: IGameHostCursorArea;
    FCursor: TQ3FakeCursor;
    FCursorKeeper: IQ3Cursor;
    FLook: IQ3MouseLook;
    procedure Check(AX, AY: Integer);
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure LaPrimaLetturaDovrebbePortareIlCursoreAlCentroSenzaMoto;
    [Test]
    procedure IlMotoDovrebbeEssereMisuratoDalCentro;
    [Test]
    procedure SenzaFuocoNonDovrebbeLeggereNeSpostare;
    [Test]
    procedure UnCursoreCheNonSiLasciaSpostareNonDovrebbeMuovere;
  end;

implementation

uses
  DelphiDoom.Quake3.Input.MouseLook;

function TQ3FakeCursorArea.ClientOrigin(out AX, AY: Integer): Boolean;
begin
  AX := 100;
  AY := 50;
  Result := True;
end;

function TQ3FakeCursorArea.ClientWidth: Integer;
begin
  Result := 640;
end;

function TQ3FakeCursorArea.ClientHeight: Integer;
begin
  Result := 480;
end;

function TQ3FakeCursorArea.IsForeground: Boolean;
begin
  Result := Foreground;
end;

procedure TQ3FakeCursor.GetPosition(out AX, AY: Integer);
begin
  AX := X;
  AY := Y;
end;

procedure TQ3FakeCursor.SetPosition(AX, AY: Integer);
begin
  if Stuck then
    Exit;
  X := AX;
  Y := AY;
end;

procedure TTestQ3MouseLook.Setup;
begin
  FArea := TQ3FakeCursorArea.Create;
  FArea.Foreground := True;
  FAreaKeeper := FArea;
  FCursor := TQ3FakeCursor.Create;
  FCursorKeeper := FCursor;
  FLook := TQ3CursorMouseLook.Create(FAreaKeeper, FCursorKeeper);
end;

procedure TTestQ3MouseLook.Check(AX, AY: Integer);
var
  LX: Integer;
  LY: Integer;
begin
  FLook.Read(LX, LY);
  Assert.AreEqual<Integer>(AX, LX);
  Assert.AreEqual<Integer>(AY, LY);
end;

procedure TTestQ3MouseLook.LaPrimaLetturaDovrebbePortareIlCursoreAlCentroSenzaMoto;
begin
  Check(0, 0);
  Assert.AreEqual<Integer>(420, FCursor.X);
  Assert.AreEqual<Integer>(290, FCursor.Y);
end;

procedure TTestQ3MouseLook.IlMotoDovrebbeEssereMisuratoDalCentro;
begin
  Check(0, 0);
  FCursor.X := 430;
  FCursor.Y := 285;
  Check(10, -5);
  Assert.AreEqual<Integer>(420, FCursor.X);
  Check(0, 0);
end;

procedure TTestQ3MouseLook.SenzaFuocoNonDovrebbeLeggereNeSpostare;
begin
  Check(0, 0);
  FArea.Foreground := False;
  FCursor.X := 5;
  Check(0, 0);
  Assert.AreEqual<Integer>(5, FCursor.X);
  // the focus is back: the first reading only takes the cursor
  FArea.Foreground := True;
  Check(0, 0);
end;

procedure TTestQ3MouseLook.UnCursoreCheNonSiLasciaSpostareNonDovrebbeMuovere;
begin
  FCursor.X := 12;
  FCursor.Y := 34;
  FCursor.Stuck := True;
  Check(0, 0);
  Check(0, 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MouseLook);

end.
