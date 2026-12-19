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
unit DelphiDoom.Greed.SoundEffects.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>The sound effects of the game: up to 64 at a time, heard from the listener</summary>
  IGreedSoundEffects = interface
    ['{B2E85F04-1D7A-4936-8C0B-A9F3E6D52174}']
    /// <summary>SoundEffect: nothing if it is too far, or there is no free channel, or the lump is empty</summary>
    procedure Start(ASoundNumber, AVariation: Integer; AX, AY: TGreedFixed);
    /// <summary>UpdateSound: frees the channels that ended, and moves the others as the listener moved</summary>
    procedure Update;
    /// <summary>Stops every effect</summary>
    procedure StopAll;
  end;

implementation

end.
