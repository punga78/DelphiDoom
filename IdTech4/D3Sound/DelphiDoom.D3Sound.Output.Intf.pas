{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the device the mixing goes to              }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later. It stands for idAudioHardware (sound\snd_local.h) as    }
{  the write API of idSoundSystemLocal::AsyncUpdateWrite uses it.              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.Output.Intf;

{$I DelphiDoom.D3Sound.inc}

interface

type
  /// <summary>The device that plays the blocks of the mixing; a null one counts them</summary>
  ID3SoundOutput = interface
    ['{C51A7E93-6F02-4D8B-9E35-0A8B4D27F16E}']
    /// <summary>GetNumberOfSpeakers: 2 or 6</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>A block of 16-bit samples, ACount values (frames times speakers)</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
  end;

implementation

end.
