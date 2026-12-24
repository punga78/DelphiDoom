{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system of id Tech 4: the search list as a    }
{  whole                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.SearchArrangement.Intf;

{$I DelphiDoom.Wad.inc}

interface

uses
  DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>
  ///   The search list as a whole, for the restart in pure mode of id Tech 4, which moves its elements
  /// </summary>
  IGameSearchArrangement = interface
    ['{A7C3E915-4B2D-4F68-9E0A-8D51B6C27F43}']
    /// <summary>The elements of the search list, first searched first: the pak, or nil for a folder</summary>
    function SearchSlotPacks: TArray<IGamePack>;
    /// <summary>
    ///   Puts the search list in a new order, which also becomes the order of the start. <c>AOrder</c> holds the
    ///   positions of <c>SearchSlotPacks</c>, each one once; <c>EGameFsException</c> if not
    /// </summary>
    procedure ArrangeSearch(const AOrder: TArray<Integer>);
  end;

implementation

end.
