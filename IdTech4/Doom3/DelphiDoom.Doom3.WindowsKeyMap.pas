{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the keys of Windows as keys of Doom 3          }
{                                                                              }
{  Written for this repository: Doom 3 maps the scan codes of DirectInput      }
{  (s_scantokey of sys\win32\win_input.cpp); the keyboard of                   }
{  Framework\Sistema\Input gives the virtual keys of GetKeyboardState, so this }
{  table goes from a virtual key (US layout) to the K_* of keyNum_t.           }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.WindowsKeyMap;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>
  ///   The key of Doom 3 of a virtual key of Windows: letters in lower case, digits and the punctuation of the US
  ///   layout as their character, the other keys as their <c>K_*</c>. Only the generic shift, control and alt keys
  ///   count (the left and right ones of the table of <c>GetKeyboardState</c> would give each key twice); the mouse
  ///   buttons are not keys here (the mouse gives them). 0 for a virtual key that has no key.
  /// </summary>
  TD3WindowsKeyMap = class
  public
    /// <summary>The <c>K_*</c> of the virtual key, 0 if none</summary>
    class function Translate(const AVirtualKey: Integer): Integer; static;
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.D3Host.Input.Types;

class function TD3WindowsKeyMap.Translate(const AVirtualKey: Integer): Integer;
begin
  case AVirtualKey of
    Ord('A')..Ord('Z'):
      Result := AVirtualKey + 32;
    Ord('0')..Ord('9'):
      Result := AVirtualKey;
    VK_F1..VK_F12:
      Result := K_F1 + AVirtualKey - VK_F1;
    VK_F13..VK_F15:
      Result := K_F13 + AVirtualKey - VK_F13;
    VK_SPACE:
      Result := K_SPACE;
    VK_RETURN:
      Result := K_ENTER;
    VK_ESCAPE:
      Result := K_ESCAPE;
    VK_TAB:
      Result := K_TAB;
    VK_BACK:
      Result := K_BACKSPACE;
    VK_UP:
      Result := K_UPARROW;
    VK_DOWN:
      Result := K_DOWNARROW;
    VK_LEFT:
      Result := K_LEFTARROW;
    VK_RIGHT:
      Result := K_RIGHTARROW;
    VK_INSERT:
      Result := K_INS;
    VK_DELETE:
      Result := K_DEL;
    VK_HOME:
      Result := K_HOME;
    VK_END:
      Result := K_END;
    VK_PRIOR:
      Result := K_PGUP;
    VK_NEXT:
      Result := K_PGDN;
    VK_SHIFT:
      Result := K_SHIFT;
    VK_CONTROL:
      Result := K_CTRL;
    VK_MENU:
      Result := K_ALT;
    VK_LWIN:
      Result := K_LWIN;
    VK_RWIN:
      Result := K_RWIN;
    VK_APPS:
      Result := K_MENU;
    VK_PAUSE:
      Result := K_PAUSE;
    VK_CAPITAL:
      Result := K_CAPSLOCK;
    VK_SCROLL:
      Result := K_SCROLL;
    VK_SNAPSHOT:
      Result := K_PRINT_SCR;
    VK_NUMPAD0:
      Result := K_KP_INS;
    VK_NUMPAD1:
      Result := K_KP_END;
    VK_NUMPAD2:
      Result := K_KP_DOWNARROW;
    VK_NUMPAD3:
      Result := K_KP_PGDN;
    VK_NUMPAD4:
      Result := K_KP_LEFTARROW;
    VK_NUMPAD5:
      Result := K_KP_5;
    VK_NUMPAD6:
      Result := K_KP_RIGHTARROW;
    VK_NUMPAD7:
      Result := K_KP_HOME;
    VK_NUMPAD8:
      Result := K_KP_UPARROW;
    VK_NUMPAD9:
      Result := K_KP_PGUP;
    VK_DECIMAL:
      Result := K_KP_DEL;
    VK_DIVIDE:
      Result := K_KP_SLASH;
    VK_MULTIPLY:
      Result := K_KP_STAR;
    VK_SUBTRACT:
      Result := K_KP_MINUS;
    VK_ADD:
      Result := K_KP_PLUS;
    VK_NUMLOCK:
      Result := K_KP_NUMLOCK;
    VK_OEM_1:
      Result := Ord(';');
    VK_OEM_PLUS:
      Result := Ord('=');
    VK_OEM_COMMA:
      Result := Ord(',');
    VK_OEM_MINUS:
      Result := Ord('-');
    VK_OEM_PERIOD:
      Result := Ord('.');
    VK_OEM_2:
      Result := Ord('/');
    VK_OEM_3:
      Result := Ord('`');
    VK_OEM_4:
      Result := Ord('[');
    VK_OEM_5:
      Result := Ord('\');
    VK_OEM_6:
      Result := Ord(']');
    VK_OEM_7:
      Result := Ord('''');
  else
    Result := 0;
  end;
end;

end.
