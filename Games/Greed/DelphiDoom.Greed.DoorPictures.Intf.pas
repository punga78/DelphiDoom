{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the contracts of the doors                       }
{  Port of xGreed (Jim Valavanis): what CheckDoors asks of the game                  }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.DoorPictures.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>The wall number of the picture of each kind of door (the lumps door_1 .. door_7 of the archive)</summary>
  IGreedDoorPictures = interface
    ['{4A9D2C61-E7B3-4015-8F6A-C1D3E5B70924}']
    /// <summary>ADoorKind is 1..7</summary>
    function PictureOf(ADoorKind: Integer): Integer;
  end;

implementation

end.
