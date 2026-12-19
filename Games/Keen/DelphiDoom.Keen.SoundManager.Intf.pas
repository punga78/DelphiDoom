{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.SoundManager.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The sound effects (id_sd.c): which sound plays, with its priority, and the service that the timer calls</summary>
  IKeenSoundManager = interface
    /// <summary>Returns the current sound mode.</summary>
    ['{3F7B91D4-C068-4E25-A1B9-08D7E5C42A63}']
    function GetMode: TKeenSoundMode;
    /// <summary>Sets the sound mode.</summary>
    procedure SetMode(AMode: TKeenSoundMode);
    /// <summary>SD_PlaySound: it plays if the priority of the sound is not lower than the one that plays; an EKeenException for a sound that is not cached</summary>
    procedure PlaySound(ASound: Integer);
    /// <summary>SD_StopSound</summary>
    procedure StopSound;
    /// <summary>SD_SoundPlaying: the number of the sound that plays, 0 if none (the sound 0 reads as none, as in the C)</summary>
    function SoundPlaying: Integer;
    /// <summary>The timer interrupt: 140 times per second (KEEN_PC_SERVICE_RATE)</summary>
    procedure Service;
    /// <summary>SD_WaitSoundDone</summary>
    procedure WaitSoundDone;
    /// <summary>AdLibPresent: the manager was given an AdLib card</summary>
    function AdLibPresent: Boolean;
    /// <summary>
    ///   SD_SetSoundMode: false, and nothing changes but the sound that stops, when the device of the mode is not
    ///   there. A new mode shuts the old device and starts the new one
    /// </summary>
    function TrySetMode(AMode: TKeenSoundMode): Boolean;
    /// <summary>
    ///   SD_Default: the mode of the configuration file if it was read (AGotIt) and its device is there, otherwise
    ///   the AdLib when there is one and the PC speaker when not
    /// </summary>
    procedure SetDefault(AGotIt: Boolean; AMode: TKeenSoundMode);
    /// <summary>Current sound mode.</summary>
    property Mode: TKeenSoundMode read GetMode write SetMode;
  end;

implementation

end.
