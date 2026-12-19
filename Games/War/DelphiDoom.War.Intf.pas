{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts                                         }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Types;

type
  /// <summary>What each record of the archive is (the table assets[] of the original)</summary>
  IWarCatalog = interface
    /// <summary>Returns the number of entries.</summary>
    ['{E4172B9A-5C03-4F8D-A6E1-93D0B7F24C65}']
    function GetCount: Integer;
    /// <summary>The APosition-th entry of the table, in the order of the original</summary>
    function GetEntry(APosition: Integer): TWarCatalogEntry;
    /// <summary>The entry of the record AIndex; False if the table does not list it</summary>
    function TryFind(AIndex: Integer; out AEntry: TWarCatalogEntry): Boolean;
    /// <summary>The type of the record AIndex; wrtUnknown if the table does not list it</summary>
    function RecordTypeOf(AIndex: Integer): TWarRecordType;
    /// <summary>True if the table lists the record with the unknown type: the game does not decode it</summary>
    function IsSkipped(AIndex: Integer): Boolean;
    /// <summary>
    ///   wres_tryGetPredefinedCustomMapIndex: the index of the level with that name among those that can be
    ///   played as a custom map (a level info with Param2 = 1), ASCII letters in any case
    /// </summary>
    function TryGetPredefinedCustomMapIndex(const AName: string; out AIndex: Integer): Boolean;
    /// <summary>Number of entries.</summary>
    property Count: Integer read GetCount;
  end;

implementation

end.
