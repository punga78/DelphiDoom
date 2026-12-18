{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - IDiskLayout                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.DiskLayout.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types;

type
  /// <summary>
  ///   How a record that is saved "raw" (the whole record, not field by field) lies on disk. On disk it
  ///   is what the 32 bit program keeps in memory: a pointer and a NativeInt are 4 bytes and the fields are
  ///   aligned as the 32 bit compiler aligns them. In memory it is what the running program has. With a
  ///   32 bit program the two are the same bytes (issue #40)
  /// </summary>
  IDiskLayout = interface
    /// <summary>
    /// Name of the record type of the layout.
    /// </summary>
    ['{6D0B4F1A-93C7-4E52-8A1D-B7E260F4C935}']
    function GetName: string;
    /// <summary>
    /// Size of the record in the memory of the running program.
    /// </summary>
    function GetNativeSize: Integer;
    /// <summary>
    /// Size of the record in the saved game, as the 32 bit compiler lays it out.
    /// </summary>
    function GetDiskSize: Integer;
    /// <summary>Writes the record of memory into ADisk (DiskSize bytes)</summary>
    procedure Pack(const ANative: Pointer; const ADisk: Pointer);
    /// <summary>Reads the DiskSize bytes of ADisk into the record of memory; a 4 byte value keeps its sign</summary>
    procedure Unpack(const ADisk: Pointer; const ANative: Pointer);
    /// <summary>
    ///   Reads only the first ADiskBytes bytes of the layout on disk. The engine reads the record of an old
    ///   version of the saved games over the start of the record of today: the old one is a prefix of it
    ///   for the 32 bit program, so on disk, but not always in the memory of the 64 bit program
    /// </summary>
    procedure UnpackPrefix(const ADisk: Pointer; const ANative: Pointer; ADiskBytes: Integer);
    /// <summary>
    ///   The layout on disk in words: the size, then offset, size and name of every field and the offsets of
    ///   the values that are pointers in memory. It never tells anything of the layout in memory, so the
    ///   32 and the 64 bit programs must say the same lines
    /// </summary>
    function Describe: TArray<string>;
    /// <summary>
    /// The record type name, as it appears in the first line of Describe.
    /// </summary>
    property Name: string read GetName;
    /// <summary>
    /// Bytes the record takes in memory; it differs from DiskSize in a 64 bit program with pointers.
    /// </summary>
    property NativeSize: Integer read GetNativeSize;
    /// <summary>
    /// Bytes the record takes in the saved game; it is the same for the 32 and the 64 bit program.
    /// </summary>
    property DiskSize: Integer read GetDiskSize;
  end;

implementation

end.
