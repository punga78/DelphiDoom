{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.GameData.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.ChunkSource.Intf, DelphiDoom.Keen.Graphics.Intf, DelphiDoom.Keen.MapSource.Intf;

type
  /// <summary>The three files of the game, opened</summary>
  IKeenGameData = interface
    /// <summary>Returns the graphics service.</summary>
    ['{4C9A2E71-B053-4F8D-A6E4-82D17B0C5F93}']
    function GetGraphics: IKeenGraphics;
    /// <summary>Returns the map source.</summary>
    function GetMaps: IKeenMapSource;
    /// <summary>Returns the audio chunk source.</summary>
    function GetAudio: IKeenChunkSource;
    /// <summary>Graphics service.</summary>
    property Graphics: IKeenGraphics read GetGraphics;
    /// <summary>Map source.</summary>
    property Maps: IKeenMapSource read GetMaps;
    /// <summary>Audio chunk source.</summary>
    property Audio: IKeenChunkSource read GetAudio;
  end;

implementation

end.
