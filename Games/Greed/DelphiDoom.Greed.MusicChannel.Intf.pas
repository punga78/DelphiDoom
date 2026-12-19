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
unit DelphiDoom.Greed.MusicChannel.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>The song that is playing</summary>
  IGreedMusicChannel = interface
    ['{91C4F2D8-6A37-4E05-B8D9-1A5E7C3042F6}']
    /// <summary>0.0 .. 1.0</summary>
    procedure SetVolume(AVolume: Single);
    /// <summary>Stops the music.</summary>
    procedure Stop;
  end;

implementation

end.
