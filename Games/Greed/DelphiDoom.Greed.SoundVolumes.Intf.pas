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
unit DelphiDoom.Greed.SoundVolumes.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>The volumes of the music and of the effects, 0..255 (SC.musicvol, SC.sfxvol)</summary>
  IGreedSoundVolumes = interface
    /// <summary>Returns the music volume.</summary>
    ['{C4F17B20-9E65-4A38-B2D0-3E8A5F916C07}']
    function GetMusicVolume: Integer;
    /// <summary>Returns the sound effects volume.</summary>
    function GetSfxVolume: Integer;
    /// <summary>Each over 255 becomes 255 (SetVolumes)</summary>
    procedure SetVolumes(AMusic, ASfx: Integer);
    /// <summary>Music volume.</summary>
    property MusicVolume: Integer read GetMusicVolume;
    /// <summary>Sound effects volume.</summary>
    property SfxVolume: Integer read GetSfxVolume;
  end;

implementation

end.
