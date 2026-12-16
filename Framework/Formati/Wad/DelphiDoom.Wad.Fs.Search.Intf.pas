{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system: what a pure client leaves out of     }
{  the search list                                                             }
{                                                                              }
{  Written from the behaviour of the pure client of Quake III Arena            }
{  (qcommon\files.c: FS_PakIsPure, FS_ReorderPurePaks); licensed under the     }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.Search.Intf;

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

  /// <summary>
  ///   What a client does to the search list of the file system that it cannot do with the plain interface:
  ///   a filter, and the order of the paks that the server gives. A file system that supports it is asked with
  ///   <c>Supports</c>
  /// </summary>
  IGameSearchControl = interface
    ['{5D2A9C47-0E83-4B61-B7F5-A1C46E8D3029}']
    /// <summary>
    ///   The filter used from now on; nil: no restriction. The file system does not own it (a reference that does not
    ///   keep it alive: the filter usually refers back to the file system), so the caller keeps it
    /// </summary>
    procedure SetFilter(const AFilter: IGameSearchFilter);
    /// <summary>
    ///   FS_ReorderPurePaks: the search list as it was when the file system started, with the paks of the checksums
    ///   (as the signed numbers that a server sends) moved to the front in that order. Empty list: the list as it was.
    ///   True when a pak was moved (<c>fs_reordered</c>)
    /// </summary>
    function ReorderPacks(const AChecksums: TArray<Integer>): Boolean;
  end;

implementation

end.
