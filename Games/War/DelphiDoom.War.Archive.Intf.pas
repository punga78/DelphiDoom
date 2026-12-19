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
unit DelphiDoom.War.Archive.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Types;

type
  /// <summary>The archive DATA.WAR: a directory of records and the bytes of each, expanded when asked</summary>
  IWarArchive = interface
    /// <summary>Returns the type of the archive file.</summary>
    ['{A93D61F4-27CB-4E80-9D16-0F5B8C3E7A52}']
    function GetFileType: TWarFileType;
    /// <summary>Returns the identifier of the archive.</summary>
    function GetArchiveId: Cardinal;
    /// <summary>Returns the number of entries in the archive.</summary>
    function GetEntryCount: Integer;
    /// <summary>The line of the directory of the record AIndex (0..EntryCount - 1)</summary>
    function GetRecordInfo(AIndex: Integer): TWarRecordInfo;
    /// <summary>True if the record can be read (Status = wrsAvailable)</summary>
    function IsAvailable(AIndex: Integer): Boolean;
    /// <summary>The bytes of the record, expanded if it is compressed; EWarException if it cannot be read</summary>
    function ReadRecord(AIndex: Integer): TBytes;
    /// <summary>Type of the archive file.</summary>
    property FileType: TWarFileType read GetFileType;
    /// <summary>Identifier of the archive.</summary>
    property ArchiveId: Cardinal read GetArchiveId;
    /// <summary>Number of entries in the archive.</summary>
    property EntryCount: Integer read GetEntryCount;
  end;

implementation

end.
