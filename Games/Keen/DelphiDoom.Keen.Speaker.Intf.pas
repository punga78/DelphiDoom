{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Speaker.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The speaker of the PC: the timer 2 and the bits 0 and 1 of the port 61h (what SDL_PCService writes to the ports)</summary>
  IKeenSpeaker = interface
    ['{A5D20C86-71E3-4B19-8C04-E9F6B3A17D52}']
    /// <summary>A tone: the divisor goes to the timer and the speaker and its gate are turned on</summary>
    procedure Tone(ADivisor: Word);
    /// <summary>Silence between two tones: the speaker and its gate are turned off</summary>
    procedure Silence;
    /// <summary>SDL_PCStopSound: the speaker is turned off (the gate is not touched)</summary>
    procedure Stop;
  end;

implementation

end.
