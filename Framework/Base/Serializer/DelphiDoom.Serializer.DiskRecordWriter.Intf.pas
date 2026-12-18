{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - IDiskRecordWriter                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.DiskRecordWriter.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types, DelphiDoom.Serializer.DiskLayout.Intf;

type
  /// <summary>
  ///   The raw records being written to the buffer of a saved game: a copy in memory to change (pointers
  ///   into numbers) and, at the end, the copies written to their places with the layout on disk
  /// </summary>
  IDiskRecordWriter = interface
    ['{2C9E61B4-A7D3-4F08-B5E2-90D14C3F7A68}']
    /// <summary>A copy of ASource to change; its place is ADisk, which moves after the record</summary>
    function Reserve(const ALayout: IDiskLayout; const ASource: Pointer; var ADisk: Pointer): Pointer;
    /// <summary>Writes the copies to their places and frees them</summary>
    procedure Commit;
  end;

implementation

end.
