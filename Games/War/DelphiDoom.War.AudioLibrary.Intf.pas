{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - audio contracts                                   }
{                                                                              }
{  Port of war1 (acoto87/war1), war_audio.c and wres_loadXmi/Wave/Voc of       }
{  war_resources.c, (c) 2019 Alejandro Coto Gutierrez, zlib License (see       }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.AudioLibrary.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Audio.Types;

type
  /// <summary>The sounds and the songs of DATA.WAR, ready to play</summary>
  IWarAudioLibrary = interface
    ['{A2E58C10-93D7-4F46-B8A1-0C5D3E92F7B6}']
    /// <summary>What the record AIndex plays; EWarException if it is not a song or a sound</summary>
    function KindOf(AIndex: Integer): TWarAudioKind;
    /// <summary>
    ///   The sound of a VOC or WAVE record at WAR_PLAYBACK_RATE (wres_loadVoc, wres_loadWave); the mixer reads
    ///   it as 8 bit unsigned mono. EWarException if it is not a sound or cannot be decoded
    /// </summary>
    function GetSound(AIndex: Integer): TWarPcmBuffer;
    /// <summary>The standard MIDI file of an XMID record (wres_loadXmi); EWarException if it cannot be converted</summary>
    function GetMusic(AIndex: Integer): TBytes;
  end;

implementation

end.
