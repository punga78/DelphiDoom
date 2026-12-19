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
unit DelphiDoom.Greed.EffectChannel.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types;

type
  /// <summary>One sound effect that is playing: what the original asks of a BASS channel</summary>
  IGreedEffectChannel = interface
    ['{3B5E9A71-0C84-4D2F-A6E1-8F7D2C40B953}']
    /// <summary>-1.0 (left) .. 1.0 (right)</summary>
    procedure SetPan(APan: Single);
    /// <summary>0.0 .. 1.0</summary>
    procedure SetVolume(AVolume: Single);
    /// <summary>False when the sound has ended (BASS_ACTIVE_STOPPED)</summary>
    function IsActive: Boolean;
    /// <summary>Stops the effect.</summary>
    procedure Stop;
  end;

implementation

end.
