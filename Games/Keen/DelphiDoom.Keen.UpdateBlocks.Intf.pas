{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.UpdateBlocks.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>
  ///   The update array of the refresh manager as the double buffer of the menus uses it (updateptr of id_rf.c
  ///   that id_vw.c shares): a drawing marks the tiles that it touched, and the update copies them from the
  ///   buffer page to the page that is shown
  /// </summary>
  IKeenUpdateBlocks = interface
    ['{0A4E7C15-93B2-4D68-8F01-C6E5A2D7B349}']
    /// <summary>VW_MarkUpdateBlock: the tiles of a block of pixels; false if the whole block is off the screen</summary>
    function MarkUpdateBlock(AX1, AY1, AX2, AY2: Integer): Boolean;
    /// <summary>VWL_UpdateScreenBlocks: the marked tiles go from the buffer to the display and the marks are cleared</summary>
    procedure UpdateScreenBlocks;
  end;

implementation

end.
