{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Mouse.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The mouse as the input manager sees it (the driver of the DOS mouse: the movement since the last look and the buttons)</summary>
  IKeenMouse = interface
    /// <summary>Tells whether a mouse is present.</summary>
    ['{6A2D9F04-C1B7-4E83-95A6-0D3E7B8F21C5}']
    function IsPresent: Boolean;
    /// <summary>INL_GetMouseDelta: how far the mouse moved since the last call, in mickeys</summary>
    procedure GetDelta(out ADeltaX, ADeltaY: Integer);
    /// <summary>INL_GetMouseButtons: bit 0 the left button, bit 1 the right one, bit 2 the middle one</summary>
    function GetButtons: Word;
  end;

implementation

end.
