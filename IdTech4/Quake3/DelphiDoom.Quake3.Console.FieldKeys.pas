{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys that edit a typed line            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Field_CharEvent, Field_KeyDownEvent (cl_keys.c).                           }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.FieldKeys;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.Quake3.Console.Field;

type
  /// <summary>What a key press does to a line: the same for the line of the console and the one of the chat</summary>
  TQ3FieldKeys = class sealed
  strict private
    class function TryPaste(const AField: TQ3ConsoleField; const AEvent: TGameHostEvent;
      const AClipboard: IClipboardText): Boolean; static;
  public
    /// <summary>Ctrl without Alt: AltGr is Ctrl and Alt, it types and does not command</summary>
    class function IsControlOnly(const AModifiers: TGameHostModifiers): Boolean; static;
    /// <summary>
    ///   Ctrl+V and Shift+Ins paste (without AClipboard nothing is pasted); Backspace, Del, the arrows, Home and End
    ///   edit; any other key types its character, '`' and '~' excluded
    /// </summary>
    class procedure Apply(const AField: TQ3ConsoleField; const AEvent: TGameHostEvent;
      const AClipboard: IClipboardText); static;
  end;

implementation

uses
  Winapi.Windows;

{ TQ3FieldKeys }

class function TQ3FieldKeys.IsControlOnly(const AModifiers: TGameHostModifiers): Boolean;
begin
  Result := (hmControl in AModifiers) and not (hmAlt in AModifiers);
end;

// Ctrl+V (the character 22 of Field_CharEvent) and Shift+Ins (Field_KeyDownEvent)
class function TQ3FieldKeys.TryPaste(const AField: TQ3ConsoleField; const AEvent: TGameHostEvent;
  const AClipboard: IClipboardText): Boolean;
var
  LText: AnsiString;
begin
  Result := ((AEvent.VirtualKey = Ord('V')) and IsControlOnly(AEvent.Modifiers)) or
    ((AEvent.VirtualKey = VK_INSERT) and (hmShift in AEvent.Modifiers));
  if Result and Assigned(AClipboard) and AClipboard.TryGetText(LText) then
    AField.Paste(LText);
end;

class procedure TQ3FieldKeys.Apply(const AField: TQ3ConsoleField; const AEvent: TGameHostEvent;
  const AClipboard: IClipboardText);
begin
  if TryPaste(AField, AEvent, AClipboard) then
    Exit;
  case AEvent.VirtualKey of
    VK_BACK:
      AField.Backspace;
    VK_DELETE:
      AField.Delete;
    VK_LEFT:
      AField.MoveLeft;
    VK_RIGHT:
      AField.MoveRight;
    VK_HOME:
      AField.MoveHome;
    VK_END:
      AField.MoveEnd;
  else
    // the characters of the font are 8 bit; '`' and '~' are never typed (CL_CharEvent)
    case AEvent.Character of
      32..95, 97..125, 160..255:
        AField.Insert(AnsiChar(AEvent.Character));
    end;
  end;
end;

end.
