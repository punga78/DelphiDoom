{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio mix library - IPcmResampler                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.AudioMix.PcmResampler.Intf;

{$I DelphiDoom.AudioMix.inc}

interface

uses
  DelphiDoom.AudioMix.Types;

type
  /// <summary>
  ///   Changes the sample rate of a buffer. The strategies differ in the formats they accept and in how they take
  ///   the samples (linear interpolation, nearest sample): each game keeps the one that gives its samples
  /// </summary>
  IPcmResampler = interface
    ['{6D0A4C71-2E93-4B58-A7F1-3C85B9E20D46}']
    /// <summary>The samples at ATargetRate; EAudioMixException for a format the strategy cannot handle</summary>
    function Resample(const ASource: TPcmBuffer; ATargetRate: Cardinal): TPcmBuffer;
  end;

implementation

end.
