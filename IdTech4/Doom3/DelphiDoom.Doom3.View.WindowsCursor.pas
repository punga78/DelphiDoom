{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the cursor of Windows                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.WindowsCursor;

{$I DelphiDoom.Doom3.inc}

interface

uses
  Winapi.Windows, DelphiDoom.Doom3.View.Cursor.Intf;

type
  /// <summary>The cursor in the coordinates of ClientToScreen</summary>
  TD3ViewWindowsCursor = class(TInterfacedObject, ID3ViewCursor)
  public
    /// <inheritdoc/>
    procedure GetPosition(out AX, AY: Integer);
    /// <inheritdoc/>
    procedure SetPosition(const AX, AY: Integer);
  end;

implementation

procedure TD3ViewWindowsCursor.GetPosition(out AX, AY: Integer);
var
  LPoint: TPoint;
begin
  LPoint.X := 0;
  LPoint.Y := 0;
  GetCursorPos(LPoint);
  AX := LPoint.X;
  AY := LPoint.Y;
end;

procedure TD3ViewWindowsCursor.SetPosition(const AX, AY: Integer);
begin
  SetCursorPos(AX, AY);
end;

end.
