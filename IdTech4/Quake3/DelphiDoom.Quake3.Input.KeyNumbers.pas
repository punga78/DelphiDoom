{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the key numbers of the window keys          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): MapKey and      }
{  s_scantokey (win_wndproc.c), keycodes.h.                                    }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.KeyNumbers;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Types;

type
  /// <summary>
  ///   The key numbers of keycodes.h for the events of the window; 0 for a key that has none here (the keypad).
  ///   Letters, digits and named keys go by virtual key (so by the layout, unlike the C, which reads the scan code);
  ///   the punctuation keys go by the scan code with the US table of the C
  /// </summary>
  TQ3KeyNumbers = class sealed
  public
    const
      ESCAPE_KEY = 27;
      CONSOLE_KEY = 96;
      MOUSE1 = 178;
      MOUSE2 = 179;
      MOUSE3 = 180;
      WHEEL_DOWN = 183;
      WHEEL_UP = 184;
      /// <summary>K_JOY1</summary>
      JOY1 = 185;
      /// <summary>
      ///   A key that has no virtual key (the joystick) travels in the events of the window as this plus its number:
      ///   above every virtual key, so that the code that looks at the virtual key sees none it knows
      /// </summary>
      KEY_NUMBER_BASE = $10000;
    /// <summary>The number of a key of the keyboard, or of a key made with VirtualKeyOf</summary>
    class function OfKey(AVirtualKey, AScanCode: Integer): Integer; static;
    /// <summary>
    ///   The virtual key an event gives to a key number: the arrows are the ones of the keyboard (in the C the
    ///   joystick posts K_UPARROW and the others), any other number is KEY_NUMBER_BASE plus the number
    /// </summary>
    class function VirtualKeyOf(AKeyNumber: Integer): Integer; static;
    /// <summary>The number of a mouse button</summary>
    class function OfButton(AButton: TGameHostMouseButton): Integer; static;
  strict private
    class function OfNamed(AVirtualKey: Integer): Integer; static;
    class function OfPunctuation(AScanCode: Integer): Integer; static;
  end;

implementation

uses
  Winapi.Windows;

const
  // the scan code win_wndproc.c maps to the console key
  SCAN_CONSOLE = $29;
  // K_F1
  FIRST_FUNCTION_KEY = 145;

{ TQ3KeyNumbers }

class function TQ3KeyNumbers.OfNamed(AVirtualKey: Integer): Integer;
begin
  case AVirtualKey of
    VK_TAB:
      Result := 9;
    VK_RETURN:
      Result := 13;
    VK_ESCAPE:
      Result := ESCAPE_KEY;
    VK_SPACE:
      Result := 32;
    VK_BACK:
      Result := 127;
    VK_CAPITAL:
      Result := 129;
    VK_PAUSE:
      Result := 131;
    VK_UP:
      Result := 132;
    VK_DOWN:
      Result := 133;
    VK_LEFT:
      Result := 134;
    VK_RIGHT:
      Result := 135;
    VK_MENU:
      Result := 136;
    VK_CONTROL:
      Result := 137;
    VK_SHIFT:
      Result := 138;
    VK_INSERT:
      Result := 139;
    VK_DELETE:
      Result := 140;
    VK_NEXT:
      Result := 141;
    VK_PRIOR:
      Result := 142;
    VK_HOME:
      Result := 143;
    VK_END:
      Result := 144;
    VK_F1..VK_F12:
      Result := FIRST_FUNCTION_KEY + AVirtualKey - VK_F1;
  else
    Result := 0;
  end;
end;

class function TQ3KeyNumbers.OfPunctuation(AScanCode: Integer): Integer;
begin
  case AScanCode of
    $0C:
      Result := Ord('-');
    $0D:
      Result := Ord('=');
    $1A:
      Result := Ord('[');
    $1B:
      Result := Ord(']');
    $27:
      Result := Ord(';');
    $28:
      Result := Ord('''');
    $2B:
      Result := Ord('\');
    $33:
      Result := Ord(',');
    $34:
      Result := Ord('.');
    $35:
      Result := Ord('/');
  else
    Result := 0;
  end;
end;

class function TQ3KeyNumbers.OfKey(AVirtualKey, AScanCode: Integer): Integer;
begin
  if AVirtualKey >= KEY_NUMBER_BASE then
    Exit(AVirtualKey - KEY_NUMBER_BASE);
  if AScanCode = SCAN_CONSOLE then
    Exit(CONSOLE_KEY);
  case AVirtualKey of
    // keys are passed as lowercased ascii
    Ord('A')..Ord('Z'):
      Result := AVirtualKey + Ord('a') - Ord('A');
    Ord('0')..Ord('9'):
      Result := AVirtualKey;
    // VK_OEM_1..VK_OEM_102
    $BA..$E2:
      Result := OfPunctuation(AScanCode);
  else
    Result := OfNamed(AVirtualKey);
  end;
end;

class function TQ3KeyNumbers.VirtualKeyOf(AKeyNumber: Integer): Integer;
begin
  case AKeyNumber of
    132:
      Result := VK_UP;
    133:
      Result := VK_DOWN;
    134:
      Result := VK_LEFT;
    135:
      Result := VK_RIGHT;
  else
    Result := KEY_NUMBER_BASE + AKeyNumber;
  end;
end;

class function TQ3KeyNumbers.OfButton(AButton: TGameHostMouseButton): Integer;
begin
  case AButton of
    hmbLeft:
      Result := MOUSE1;
    hmbRight:
      Result := MOUSE2;
    hmbMiddle:
      Result := MOUSE3;
  else
    Result := 0;
  end;
end;

end.
