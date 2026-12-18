{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - the contracts                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types;

type
  /// <summary>
  ///   The table of the fields of a record and the way to write it to a stream and to read it
  ///   back. A record in the stream is a list of (field number, value) of the fields that are not
  ///   at their default, then the end marker 0; numbers are 16 bit, values little endian
  /// </summary>
  ISerializer = interface
    /// <summary>
    /// Removes every field from the table; the numbering of the field ids starts again at 1.
    /// </summary>
    ['{57F0A3C8-D914-4B27-86E1-0A9C35B7D2F6}']
    procedure Clear;
    /// <summary>
    /// Accessor behind Count: the number of field entries the table holds.
    /// </summary>
    function GetCount: Integer;
    /// <summary>A block of AOffset..AOffset+ASize bytes, at zero when not in the stream</summary>
    procedure AddGeneric(AOffset: NativeInt; ASize: Integer; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>A short string (the record holds 256 bytes: length and characters)</summary>
    procedure AddText(AOffset: NativeInt; const ADefault: AnsiString; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>
    /// A 4-byte Single field, written only when it differs from ADefault.
    /// </summary>
    procedure AddFloat(AOffset: NativeInt; ADefault: Single; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>A field of a kind other than Generic, Float and Text; ADefault is what it is when it is not in the stream</summary>
    procedure AddTyped(AOffset: NativeInt; AKind: TSerializerFieldKind; ADefault: Int64;
      const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>Writes the record; gives the bytes written. Raises ESerializerException/EWriteError if it cannot</summary>
    function SaveToStream(const AStream: TStream; const AStruct: Pointer): Integer;
    /// <summary>Sets the defaults, reads the record; gives the bytes read. Raises ESerializerException/EReadError for a stream the table cannot read</summary>
    function LoadFromStream(const AStream: TStream; const AStruct: Pointer): Integer;
    /// <summary>Writes into AMemory, that has AMaxSize bytes</summary>
    function SaveToMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
    /// <summary>
    /// Reads a record from AMemory, which has AMaxSize bytes, after setting every field to its default.
    /// </summary>
    /// <returns>The number of bytes read, end marker included.</returns>
    /// <exception cref="ESerializerException">An unknown field number is found.</exception>
    /// <exception cref="EReadError">The block ends before the end marker.</exception>
    function LoadFromMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
    /// <summary>
    ///   After the whole level is read: the slots of mobj, player and state fields (that hold the
    ///   raw numbers read from the stream) become pointers
    /// </summary>
    procedure ResolvePointers(const AStruct: Pointer);
    /// <summary>
    /// How many fields were added since the last Clear; a field id is its position, counted from 1.
    /// </summary>
    property Count: Integer read GetCount;
  end;

implementation

end.
