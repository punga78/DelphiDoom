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
unit DelphiDoom.Greed.Sound.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types,
  DelphiDoom.Greed.EffectChannel.Intf, DelphiDoom.Greed.MusicChannel.Intf;

type
  /// <summary>
  ///   What plays the sound (BASS in the original). Samples are the bytes of a WAV file and songs the bytes of
  ///   a module (S3M, MOD)
  /// </summary>
  IGreedSoundDevice = interface
    ['{E70B3C59-2D16-4F84-9A0E-5C8D1B6F7A32}']
    /// <summary>False when there is no device: the game goes on without sound</summary>
    function Initialize: Boolean;
    /// <summary>Shuts down the sound device.</summary>
    procedure Shutdown;
    /// <summary>Starts the sample; nil when the device cannot play it</summary>
    function StartEffect(const AWave: TBytes): IGreedEffectChannel;
    /// <summary>Starts the song, looping; nil when the device cannot play it</summary>
    function StartMusic(const AModule: TBytes; AVolume: Single): IGreedMusicChannel;
  end;

implementation

end.
