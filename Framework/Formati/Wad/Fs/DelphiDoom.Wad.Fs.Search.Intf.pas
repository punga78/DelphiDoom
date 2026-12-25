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

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.GameSearchFilter.Intf;

type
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
