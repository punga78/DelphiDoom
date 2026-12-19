{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the contracts of the sound                       }
{  Port of xGreed (Jim Valavanis): modplay.pas                                  }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Listener.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>Where the player is: the effects are heard from there (player.x, player.y, player.angle)</summary>
  IGreedListener = interface
    /// <summary>Returns the X position of the listener.</summary>
    ['{5A2D8E46-B031-4C97-83F5-D6E09A1C7B84}']
    function GetX: TGreedFixed;
    /// <summary>Returns the Y position of the listener.</summary>
    function GetY: TGreedFixed;
    /// <summary>0..1023</summary>
    function GetAngle: Integer;
  end;

implementation

end.
