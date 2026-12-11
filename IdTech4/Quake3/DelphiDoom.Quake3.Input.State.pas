{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys and buttons of the window          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_KeyEvent, Key_ClearStates (cl_keys.c).                                   }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.State;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>
  ///   Turns the events of the window into the state of the keys. The repeats of a held key are not new presses;
  ///   when the window loses the focus every key is let go; Esc and the closing of the window ask to quit
  /// </summary>
  TQ3InputState = class(TInterfacedObject, IGameHostEventSink, IQ3KeyInput)
  strict private
    const
      KEY_COUNT = 256;
    type
      TKeys = set of Byte;
    var
      FHeld: TKeys;
      FPressed: TKeys;
      FReleased: TKeys;
      FQuit: Boolean;
    procedure KeyDown(AKey: Integer);
    procedure KeyUp(AKey: Integer);
    class function KeyOfButton(AButton: TGameHostMouseButton): Integer; static;
    class function Contains(const AKeys: TKeys; AKey: Integer): Boolean; static;
  public
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    function IsHeld(AKey: Integer): Boolean;
    /// <inheritdoc/>
    function WasPressed(AKey: Integer): Boolean;
    /// <inheritdoc/>
    function WasReleased(AKey: Integer): Boolean;
    /// <inheritdoc/>
    function IsAnyHeld: Boolean;
    /// <inheritdoc/>
    function IsQuitRequested: Boolean;
    /// <inheritdoc/>
    procedure NextFrame;
  end;

implementation

uses
  Winapi.Windows;

{ TQ3InputState }

class function TQ3InputState.KeyOfButton(AButton: TGameHostMouseButton): Integer;
begin
  case AButton of
    hmbLeft:
      Result := VK_LBUTTON;
    hmbMiddle:
      Result := VK_MBUTTON;
    hmbRight:
      Result := VK_RBUTTON;
  else
    Result := 0;
  end;
end;

class function TQ3InputState.Contains(const AKeys: TKeys; AKey: Integer): Boolean;
begin
  Result := (AKey > 0) and (AKey < KEY_COUNT) and (Byte(AKey) in AKeys);
end;

procedure TQ3InputState.KeyDown(AKey: Integer);
begin
  if (AKey <= 0) or (AKey >= KEY_COUNT) or Contains(FHeld, AKey) then
    Exit;
  Include(FHeld, Byte(AKey));
  Include(FPressed, Byte(AKey));
end;

procedure TQ3InputState.KeyUp(AKey: Integer);
begin
  // a release without its press (the focus came back with the key down) is nothing
  if not Contains(FHeld, AKey) then
    Exit;
  Exclude(FHeld, Byte(AKey));
  Include(FReleased, Byte(AKey));
end;

procedure TQ3InputState.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      if AEvent.VirtualKey = VK_ESCAPE then
        FQuit := True
      else
        KeyDown(AEvent.VirtualKey);
    hekKeyUp:
      KeyUp(AEvent.VirtualKey);
    hekMouseDown:
      KeyDown(KeyOfButton(AEvent.Button));
    hekMouseUp:
      KeyUp(KeyOfButton(AEvent.Button));
    hekQuit:
      FQuit := True;
    hekActive:
      if not AEvent.Focused then
      begin
        FHeld := [];
        FPressed := [];
        FReleased := [];
      end;
  end;
end;

function TQ3InputState.IsHeld(AKey: Integer): Boolean;
begin
  Result := Contains(FHeld, AKey);
end;

function TQ3InputState.WasPressed(AKey: Integer): Boolean;
begin
  Result := Contains(FPressed, AKey);
end;

function TQ3InputState.WasReleased(AKey: Integer): Boolean;
begin
  Result := Contains(FReleased, AKey);
end;

function TQ3InputState.IsAnyHeld: Boolean;
begin
  Result := FHeld <> [];
end;

function TQ3InputState.IsQuitRequested: Boolean;
begin
  Result := FQuit;
end;

procedure TQ3InputState.NextFrame;
begin
  FPressed := [];
  FReleased := [];
end;

end.
