{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - contracts of the minimal session          }
{                                                                              }
{  Written for this repository (no code of Session.cpp is used): what the      }
{  minimal session asks of the game that loads a map and runs its frames.      }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.Session.Intf;

{$I DelphiDoom.D3Host.inc}

interface

type
  /// <summary>Loads what a map needs (the .map, the declarations, the scripts) and starts its main script</summary>
  ID3MapLoader = interface
    ['{3F8A21C6-D0B4-4E97-9A15-B7C60E4D8329}']
    /// <summary>Loads the map of that name (<c>maps/name</c>)</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>Unloads the map that is loaded</summary>
    procedure UnloadMap;
  end;

  /// <summary>One frame of the game: called once for every frame of the session while a map is running</summary>
  // stile-ok: S05 le interfacce piccole della sessione stanno insieme nella unit Intf
  ID3GameRunner = interface
    ['{A94D6B07-1E52-4C38-8F0D-2C73B5E9A614}']
    /// <summary>Runs the frame of that tic</summary>
    procedure RunFrame(const ATicNumber: Integer);
  end;

  /// <summary>
  ///   What the game asks of the session after a frame: <c>gameReturn_t.sessionCommand</c> (<c>map name</c>,
  ///   <c>devmap name</c>, <c>died</c>, <c>disconnect</c>...)
  /// </summary>
  // stile-ok: S05 le interfacce piccole della sessione stanno insieme nella unit Intf
  ID3SessionCommandSource = interface
    ['{6C2E8B14-9F5A-4D73-A1C0-58B3E7D946F2}']
    /// <summary>The command, empty for none; it stays until another map is loaded</summary>
    function GetSessionCommand: AnsiString;
  end;

implementation

end.
