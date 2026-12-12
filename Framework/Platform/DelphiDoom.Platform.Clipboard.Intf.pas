{******************************************************************************}
{                                                                              }
{  DelphiDoom: platform library - the text of the clipboard                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Platform.Clipboard.Intf;
{$I DelphiDoom.Platform.inc}

interface

type
  /// <summary>The 8 bit text of the clipboard of the system (CF_TEXT), read only</summary>
  IClipboardText = interface
    ['{A2F4C7E1-5B93-4D08-8E6A-1C70D9B24F35}']
    /// <summary>False, and an empty text, when there is no text or the clipboard cannot be opened. The text ends
    /// before the first NUL</summary>
    function TryGetText(out AText: AnsiString): Boolean;
  end;

implementation

end.
