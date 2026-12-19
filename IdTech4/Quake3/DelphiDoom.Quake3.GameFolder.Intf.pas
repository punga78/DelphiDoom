{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the game folder changed in place            }
{                                                                              }
{  FS_Restart (files.c) when fs_game changed: the search list on the new       }
{  folder, the check on default.cfg, "exec q3config.cfg". Based on the Quake   }
{  III Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id         }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.GameFolder.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>
  ///   The change of fs_game on the one file system of the program, without starting the program again: the file
  ///   system stops and starts on the same object with the new game folder (whoever holds it, the writer among
  ///   them, follows it)
  /// </summary>
  IQ3GameFolderRestarter = interface
    ['{2F6B1D84-93A7-4C05-8E21-D5C07A3B6E19}']
    /// <summary>The game folder in use, as fs_game has it (empty: the base game)</summary>
    function CurrentGame: string;
    /// <summary>
    ///   The file system may move to AGame in place: False when what would be written there falls in the data of
    ///   the game (the program then starts again on it, as before)
    /// </summary>
    function CanChange(const AGame: string): Boolean;
    /// <summary>
    ///   FS_Restart with AGame as fs_game. False when the new search list has no default.cfg ("Invalid game
    ///   folder"): the file system is back on the game folder of before, fs_game too
    /// </summary>
    function Change(const AGame: string): Boolean;
  end;

implementation

end.
