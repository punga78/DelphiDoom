{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.OffsetTable.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The offsets that start every file of chunks (EGAHEAD, AUDIOHHD): 32 bit, -1 for a chunk that is not there</summary>
  IKeenOffsetTable = interface
    ['{B7094E1A-D6F2-43C8-A951-0E8C3D72B5F6}']
    /// <summary>Entries of the table, one more than the chunks: the last is the end of the file</summary>
    function GetCount: Integer;
    /// <summary>Returns the offset stored at the given index.</summary>
    function GetOffset(AIndex: Integer): Integer;
    /// <summary>True if the chunk has no data (offset -1, a sparse tile)</summary>
    function IsSparse(AIndex: Integer): Boolean;
    /// <summary>Where the data of the chunk end: the offset of the next chunk that is there</summary>
    function EndOf(AIndex: Integer): Integer;
    /// <summary>Number of entries in the table.</summary>
    property Count: Integer read GetCount;
    /// <summary>Offset stored at the given index.</summary>
    property Offsets[AIndex: Integer]: Integer read GetOffset; default;
  end;

implementation

end.
