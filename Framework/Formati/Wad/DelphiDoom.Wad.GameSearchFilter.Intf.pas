{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - IGameSearchFilter                                 }
{  the search list                                                             }
{                                                                              }
{  Written from the behaviour of the pure client of Quake III Arena            }
{  (qcommon\files.c: FS_PakIsPure, FS_ReorderPurePaks); licensed under the     }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.GameSearchFilter.Intf;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>
  ///   The rule of a client that is connected to a pure server: which paks it may read from and which files of a
  ///   folder it may read. The file system asks it on every search and holds no state about it
  /// </summary>
  IGameSearchFilter = interface
    ['{3B8F6A12-C5D4-4E97-8A03-71E9D0B4F6C8}']
    /// <summary>True when there is a restriction: the folders are no longer listed and only some of their files are read</summary>
    function IsRestricted: Boolean;
    /// <summary>FS_PakIsPure: a pak may be searched (always, when nothing restricts the list)</summary>
    function AllowsPack(const APack: IGamePack): Boolean;
    /// <summary>
    ///   A file of a folder may be read (always, when nothing restricts the list): a pure client reads only the
    ///   configuration files and the other files that are no data
    /// </summary>
    function AllowsDirectoryFile(const ARelativePath: string): Boolean;
  end;

implementation

end.
