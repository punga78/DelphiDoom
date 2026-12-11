{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the relative motion of the mouse            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  IN_Win32Mouse (win_input.c).                                                }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.MouseLook;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>
  ///   While the window is the one in the foreground the cursor is put back in its middle at every reading and what
  ///   it moved from there is the motion. The place it was put is read back, so a system that moves the cursor
  ///   elsewhere (a clipped or scaled one) does not make a motion of its own. The first reading after the focus
  ///   comes is 0
  /// </summary>
  TQ3CursorMouseLook = class(TInterfacedObject, IQ3MouseLook)
  strict private
    FArea: IGameHostCursorArea;
    FCursor: IQ3Cursor;
    FTaken: Boolean;
    FAnchorX: Integer;
    FAnchorY: Integer;
  public
    /// <summary>EArgumentNilException if one is nil</summary>
    constructor Create(const AArea: IGameHostCursorArea; const ACursor: IQ3Cursor);
    /// <inheritdoc/>
    procedure Read(out ADeltaX, ADeltaY: Integer);
  end;

implementation

uses
  System.SysUtils;

{ TQ3CursorMouseLook }

constructor TQ3CursorMouseLook.Create(const AArea: IGameHostCursorArea; const ACursor: IQ3Cursor);
begin
  inherited Create;
  if not Assigned(AArea) then
    raise EArgumentNilException.Create('AArea');
  if not Assigned(ACursor) then
    raise EArgumentNilException.Create('ACursor');
  FArea := AArea;
  FCursor := ACursor;
end;

procedure TQ3CursorMouseLook.Read(out ADeltaX, ADeltaY: Integer);
var
  LOriginX: Integer;
  LOriginY: Integer;
  LX: Integer;
  LY: Integer;
begin
  ADeltaX := 0;
  ADeltaY := 0;
  if not (FArea.IsForeground and FArea.ClientOrigin(LOriginX, LOriginY)) then
  begin
    FTaken := False;
    Exit;
  end;
  if FTaken then
  begin
    FCursor.GetPosition(LX, LY);
    ADeltaX := LX - FAnchorX;
    ADeltaY := LY - FAnchorY;
  end;
  FCursor.SetPosition(LOriginX + FArea.ClientWidth div 2, LOriginY + FArea.ClientHeight div 2);
  FCursor.GetPosition(FAnchorX, FAnchorY);
  FTaken := True;
end;

end.
