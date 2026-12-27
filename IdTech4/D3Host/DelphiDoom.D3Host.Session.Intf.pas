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

  /// <summary>
  ///   A loader that loads the map again for the same player: what he brought into the map
  ///   (<c>mapSpawnData.persistentPlayerInfo</c>) is given again, as MoveToNewMap does when the restart menu has no
  ///   autosave and as LoadGame does with the info of the save
  /// </summary>
  // stile-ok: S05 le interfacce piccole della sessione stanno insieme nella unit Intf
  ID3MapReloader = interface
    ['{8B4F2D71-6A3E-4C95-B0D8-1E7C59A3F462}']
    /// <summary>Loads the map of that name (<c>maps/name</c>) with the info of the player of the last load</summary>
    procedure ReloadMap(const AMapName: AnsiString);
  end;

  /// <summary>The saves of the session (idSessionLocal::SaveGame, the file part of LoadGame, GetAutoSaveName)</summary>
  // stile-ok: S05 le interfacce piccole della sessione stanno insieme nella unit Intf
  ID3SessionSaves = interface
    ['{4B91E6D2-37A8-4C05-9F1E-A2D6C80B5E73}']
    /// <summary>GetAutoSaveName of the map (<c>maps/name</c>): the name of the autosave of the start of the level</summary>
    function GetAutoSaveName(const AMapName: AnsiString): AnsiString;
    /// <summary>
    ///   Saves the game that runs on the map (<c>si_map</c>, written in the header of the file) under that name; false
    ///   when it cannot be saved (nothing is written)
    /// </summary>
    function SaveGame(const ASaveName, AMapName: AnsiString; const AAutosave: Boolean): Boolean;
    /// <summary>
    ///   The header of the save of that name (LoadGame up to the map change): false when the file is missing or is not
    ///   a save of the game; otherwise the map of the save and whether its version can be restored (a save of another
    ///   version starts the map with the persistent info of the player only). The persistent info of the header is
    ///   what the next map load gives the player
    /// </summary>
    function OpenSaveGame(const ASaveName: AnsiString; out AMapName: AnsiString; out ACanRestore: Boolean): Boolean;
    /// <summary>Restores the save of that name into the map that has just been loaded again, before its first frame</summary>
    procedure RestoreGame(const ASaveName: AnsiString);
  end;

  /// <summary>
  ///   The saves and loads by name that the commands of the session ask (idSessionLocal::SaveGame and LoadGame, as
  ///   SaveGame_f and LoadGame_f call them)
  /// </summary>
  // stile-ok: S05 le interfacce piccole della sessione stanno insieme nella unit Intf
  ID3SessionGames = interface
    ['{C2A7E5B9-4D16-4F83-9B0E-71D3A86F2C45}']
    /// <summary>Saves the game that runs under that name (not an autosave); false when nothing was written</summary>
    function SaveGame(const ASaveName: AnsiString): Boolean;
    /// <summary>Loads the save of that name (its map, then the save); false when there is no such save</summary>
    function LoadGame(const ASaveName: AnsiString): Boolean;
  end;

implementation

end.
