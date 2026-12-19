{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the music: contracts                              }
{                                                                              }
{  Port of wa_playMidi of war_audio.c, war1 (acoto87/war1), (c) 2019 Alejandro  }
{  Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an    }
{  altered version, not the original.                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Music.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Music.Types;

type
  /// <summary>One song at a time, mixed into the output of the game</summary>
  IWarMusicPlayer = interface
    ['{F19D7A26-5B03-4C8E-B6A1-02E4C93D8570}']
    /// <summary>
    ///   Starts a song, the one that plays stops at once. AFadeInMs is the milliseconds the volume takes to
    ///   rise from silence (0: full at once). False if the bytes are not a song that can be read
    /// </summary>
    function Play(const AMidi: TBytes; ALoop: Boolean; AFadeInMs: Integer): Boolean;
    /// <summary>The song fades out in AFadeOutMs and then stops; 0 stops it at once (wa_removeAudiosOfType)</summary>
    procedure Stop(AFadeOutMs: Integer);
    /// <summary>musicVolume (clamped to 0..1) and musicEnabled of the context; at volume 0 the song does not advance</summary>
    procedure SetVolume(AVolume: Single; AEnabled: Boolean);
    /// <summary>While True nothing is heard and the song does not advance (the change of scene of the original)</summary>
    procedure SetSilenced(ASilenced: Boolean);
    /// <summary>Adds ASampleCount samples of the music to ABuffer (it does not clear it)</summary>
    procedure Mix(ABuffer: PSmallInt; ASampleCount: Integer);
    /// <summary>Returns the playback state.</summary>
    function GetState: TWarMusicState;
    /// <summary>Playback state.</summary>
    property State: TWarMusicState read GetState;
  end;

implementation

end.
