{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - the contracts                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Imaging.Types,
  DelphiDoom.Cinematic.Types;

type
  /// <summary>Who receives the audio of the file as the decoder meets it</summary>
  IRoqAudioSink = interface
    ['{91D5A0E3-2C47-4B8F-A6D1-7E30F2B84C15}']
    /// <summary>
    ///   PCM of 16 bits, interleaved when there are two channels; a mono chunk arrives as
    ///   two identical channels, as in Quake III
    /// </summary>
    procedure AudioReceived(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
  end;

  TRoqPlayerStatus = (rpsPlaying, rpsEnded);

implementation

end.
