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
unit DelphiDoom.War.MusicConverter.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Audio.Types;

type
  /// <summary>Turns the bytes of an XMI song into a standard MIDI file: how the game gets its music</summary>
  IWarMusicConverter = interface
    ['{4D1B7E93-0A26-4C58-9E3F-71B2C86D5A04}']
    /// <summary>False if the data are not a convertible song</summary>
    function TryConvert(const AXmi: TBytes; out AMidi: TBytes): Boolean;
  end;

implementation

end.
