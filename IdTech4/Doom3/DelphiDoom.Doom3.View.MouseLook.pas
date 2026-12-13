{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the mouse                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.MouseLook;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Doom3.View.Cursor.Intf;

type
  /// <summary>
  ///   Reads the mouse as relative movement: while the window is in front the cursor is put back in its middle and
  ///   what it moved away from there is the movement
  /// </summary>
  TD3ViewMouseLook = class
  strict private
    FArea: IGameHostCursorArea;
    FCursor: ID3ViewCursor;
    FAnchored: Boolean;
    FAnchorX: Integer;
    FAnchorY: Integer;
  public
    /// <summary>EArgumentNilException when one is nil</summary>
    constructor Create(const AArea: IGameHostCursorArea; const ACursor: ID3ViewCursor);
    /// <summary>The movement since the last call; 0 on the first one and when the window is not in front</summary>
    procedure Read(out ADeltaX, ADeltaY: Integer);
  end;

implementation

constructor TD3ViewMouseLook.Create(const AArea: IGameHostCursorArea; const ACursor: ID3ViewCursor);
begin
  inherited Create;
  if not Assigned(AArea) then
    raise EArgumentNilException.Create('AArea');
  if not Assigned(ACursor) then
    raise EArgumentNilException.Create('ACursor');
  FArea := AArea;
  FCursor := ACursor;
end;

procedure TD3ViewMouseLook.Read(out ADeltaX, ADeltaY: Integer);
var
  LOriginX: Integer;
  LOriginY: Integer;
  LX: Integer;
  LY: Integer;
begin
  ADeltaX := 0;
  ADeltaY := 0;
  if not FArea.IsForeground or not FArea.ClientOrigin(LOriginX, LOriginY) then
  begin
    FAnchored := False;
    Exit;
  end;
  if FAnchored then
  begin
    FCursor.GetPosition(LX, LY);
    ADeltaX := LX - FAnchorX;
    ADeltaY := LY - FAnchorY;
  end;
  FCursor.SetPosition(LOriginX + FArea.ClientWidth div 2, LOriginY + FArea.ClientHeight div 2);
  // read back: the system may put it somewhere else, which must not look like movement
  FCursor.GetPosition(FAnchorX, FAnchorY);
  FAnchored := True;
end;

end.
