{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system: the game folder on top of the base   }
{  game, changed on a file system that already exists                         }
{                                                                              }
{  Written from the behaviour of FS_Restart of Quake III Arena                 }
{  (qcommon\files.c: fs_gamedirvar read again by FS_Startup); licensed under   }
{  the GNU General Public License, version 2 or later.                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.GameFolder.Intf;

{$I DelphiDoom.Wad.inc}

interface

type
  /// <summary>
  ///   The game folder (fs_game) of a file system that is already there: whoever holds the file system keeps it,
  ///   and the next Startup (or Restart) builds the search list on the new folder. A file system that supports it
  ///   is asked with <c>Supports</c>
  /// </summary>
  IGameFolderSelection = interface
    ['{C83E5A12-6F94-4D27-9B0E-31A7D45C8E60}']
    /// <summary>The game folder the next Startup uses (the <c>Game</c> of the settings; empty: none)</summary>
    function SelectedGame: string;
    /// <summary>
    ///   The game folder of the next Startup; the search list in use does not change until then (FS_Restart reads
    ///   fs_game in FS_Startup)
    /// </summary>
    procedure SelectGame(const AGame: string);
  end;

implementation

end.
