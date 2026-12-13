{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the cursor of the system                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Cursor.Intf;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>The cursor of the system, in pixels of the screen</summary>
  ID3ViewCursor = interface
    ['{5A0E9C31-77B4-4D2A-9C1E-6B3F8A2D4E51}']
    /// <summary>Where the cursor is</summary>
    procedure GetPosition(out AX, AY: Integer);
    /// <summary>Moves the cursor</summary>
    procedure SetPosition(const AX, AY: Integer);
  end;

implementation

end.
