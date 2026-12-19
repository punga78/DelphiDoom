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
unit DelphiDoom.Greed.Music.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>The music of the game: a song at a time</summary>
  IGreedMusic = interface
    ['{7F31C9D5-A248-4B60-95E7-2D0B8E1A4C36}']
    /// <summary>PlaySong: stops the song that plays and starts that; the pattern is not used (BASS ignores it)</summary>
    procedure Play(const AFileName: string; APattern: Integer);
    /// <summary>StopMusic: the volume goes down to 0 and the song stops (not in a net game)</summary>
    procedure Stop;
  end;

implementation

end.
