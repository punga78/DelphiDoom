{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - a window and a cursor that do not exist            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.FakePointer;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Doom3.View.Cursor.Intf;

type
  /// <summary>A client area of 200x100 at (50, 40) and the cursor over the screen</summary>
  TD3ViewFakePointer = class(TInterfacedObject, IGameHostCursorArea, ID3ViewCursor)
  strict private
    FForeground: Boolean;
    FX: Integer;
    FY: Integer;
  public
    /// <summary>A window in front, with the cursor at the corner of the screen</summary>
    constructor Create;
    /// <summary>The player moves the mouse</summary>
    procedure Move(const ADeltaX, ADeltaY: Integer);
    /// <inheritdoc/>
    function ClientOrigin(out AX, AY: Integer): Boolean;
    /// <inheritdoc/>
    function ClientWidth: Integer;
    /// <inheritdoc/>
    function ClientHeight: Integer;
    /// <inheritdoc/>
    function IsForeground: Boolean;
    /// <inheritdoc/>
    procedure GetPosition(out AX, AY: Integer);
    /// <inheritdoc/>
    procedure SetPosition(const AX, AY: Integer);
    /// <summary>The window is in front</summary>
    property Foreground: Boolean read FForeground write FForeground;
    /// <summary>Where the cursor is</summary>
    property X: Integer read FX;
    /// <summary>Where the cursor is</summary>
    property Y: Integer read FY;
  end;

implementation

constructor TD3ViewFakePointer.Create;
begin
  inherited Create;
  FForeground := True;
end;

procedure TD3ViewFakePointer.Move(const ADeltaX, ADeltaY: Integer);
begin
  Inc(FX, ADeltaX);
  Inc(FY, ADeltaY);
end;

function TD3ViewFakePointer.ClientOrigin(out AX, AY: Integer): Boolean;
begin
  AX := 50;
  AY := 40;
  Result := True;
end;

function TD3ViewFakePointer.ClientWidth: Integer;
begin
  Result := 200;
end;

function TD3ViewFakePointer.ClientHeight: Integer;
begin
  Result := 100;
end;

function TD3ViewFakePointer.IsForeground: Boolean;
begin
  Result := FForeground;
end;

procedure TD3ViewFakePointer.GetPosition(out AX, AY: Integer);
begin
  AX := FX;
  AY := FY;
end;

procedure TD3ViewFakePointer.SetPosition(const AX, AY: Integer);
begin
  FX := AX;
  FY := AY;
end;

end.
