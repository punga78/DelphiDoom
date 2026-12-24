{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - where the windows of a gui are        }
{                                                                              }
{  Written for this repository (no C++ counterpart): what the gui events of a  }
{  run without a window need to click a window by its name.                    }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiWindowProbe.Intf;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>The cursor of a gui and the center of its windows on the screen of 640 by 480</summary>
  ID3GuiWindowProbe = interface
    ['{C4E91B37-0A5D-4F86-B2C3-71D8E6A05F94}']
    /// <summary>The cursor of the gui (cursorX, cursorY)</summary>
    procedure GetCursor(out AX, AY: Single);
    /// <summary>
    ///   The center of the window of that name as it was last laid out (actualX, actualY and the size of drawRect);
    ///   false if the gui has no such window
    /// </summary>
    function TryWindowCenter(const AName: AnsiString; out AX, AY: Single): Boolean;
  end;

implementation

end.
