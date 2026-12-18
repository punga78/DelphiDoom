{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio mix library - contracts                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.AudioMix.Intf;

{$I DelphiDoom.AudioMix.inc}

interface

uses
  DelphiDoom.AudioMix.Types;

type
  /// <summary>
  ///   One sound that plays. The voice adds its next samples to a destination that the caller owns: the type of the
  ///   sample (16 bit mono, 16 bit stereo, a wide sum) is a convention between the voice and the code that mixes, not
  ///   something the list knows. Called once per voice and per block, never per sample
  /// </summary>
  IPcmVoice = interface
    ['{B5E7219A-48C3-4D06-9F82-E1A60D7C3B54}']
    /// <summary>
    ///   Adds ACount units (samples or frames, as the voice defines them) to ADestination. True when the voice has
    ///   ended (or was stopped) and must leave the list
    /// </summary>
    function Mix(ADestination: Pointer; ACount: Integer): Boolean;
  end;

implementation

end.
