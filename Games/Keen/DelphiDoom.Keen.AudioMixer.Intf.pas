{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.AudioMixer.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The timer interrupt of the sound manager as a stream of samples: for each 1/140 of a second of samples the
  ///   service of the manager runs once and then the devices (PC speaker, AdLib) give their sound
  /// </summary>
  IKeenAudioMixer = interface
    /// <summary>Returns the output sample rate in Hz.</summary>
    ['{84E7B2C9-103F-4D6A-B5E8-2A9C60D7F413}']
    function GetRate: Integer;
    /// <summary>Fills AByteCount bytes (a multiple of 4) with 16 bit samples, left and right</summary>
    procedure Render(ABuffer: PByte; AByteCount: Integer);
    /// <summary>What was rendered since the mixer was made: the proof that the sound runs, without ears</summary>
    function Statistics: TKeenAudioStatistics;
    /// <summary>Output sample rate in Hz.</summary>
    property Rate: Integer read GetRate;
  end;

implementation

end.
