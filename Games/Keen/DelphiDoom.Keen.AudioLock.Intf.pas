{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.AudioLock.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   What keeps the thread of the sound output and the one of the game from touching the sound manager at the
  ///   same time (the C turns the interrupts off: pushf, cli ... popf). The same thread can enter more than once
  /// </summary>
  IKeenAudioLock = interface
    /// <summary>Acquires the lock shared with the audio thread.</summary>
    ['{F05A3D71-6E28-4B4C-A7D9-0C13B8E652A4}']
    procedure Enter;
    /// <summary>Releases the lock shared with the audio thread.</summary>
    procedure Leave;
  end;

implementation

end.
