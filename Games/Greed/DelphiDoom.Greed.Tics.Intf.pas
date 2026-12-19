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
unit DelphiDoom.Greed.Tics.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>The time of the game, in tics (Wait of the original)</summary>
  IGreedTics = interface
    /// <summary>Waits for the given number of tics.</summary>
    ['{08D6A3E1-47B9-4C52-A1F8-E5B07D294C63}']
    procedure Wait(ATics: Integer);
  end;

implementation

end.
