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
unit DelphiDoom.Greed.Door.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the doors ask of the game: the time (timecount) and the sound of a door that closes</summary>
  IGreedDoorHost = interface
    /// <summary>Returns the current time count.</summary>
    ['{B7C3E1A4-5D92-4F08-A6B1-29E0D4F7C583}']
    function GetTimeCount: Integer;
    /// <summary>SoundEffect(SN_DOOR, 15, x, y)</summary>
    procedure PlayDoorSound(AX, AY: TGreedFixed);
  end;

implementation

end.
