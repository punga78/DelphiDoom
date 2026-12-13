//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Base binary serializer: the facade of the serializer library (DelphiDoom.Serializer.*)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_serializer;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.Types;

type
  // The order is the one of TSerializerFieldKind of the library
  serializetype_t = (
    st_generic,
    st_byte,
    st_shortint,
    st_word,
    st_smallint,
    st_longword,
    st_integer,
    st_int64,
    st_float,
    st_state,
    st_mobj,
    st_player,
    st_string,
    st_nativeint // as wide as a pointer in the record, 4 bytes in the saved game (issue #40)
  );

//==============================================================================
//
// P_ConfigureSerializer
//
// The factory of the serializers (the library): ComposeEngine gives it, before
// the first TSerializer is created
//
//==============================================================================
procedure P_ConfigureSerializer(const AFactory: ISerializerFactory);

//==============================================================================
//
// P_ConfigureSaveRecords
//
// The layouts on disk of the records that the saved games keep "raw" (the whole
// record: players, thinkers of the sectors, the old formats of the mobjs).
// ComposeEngine gives them. On disk a record is what the 32 bit program has in
// memory (a pointer is 4 bytes), whatever the program that writes or reads it:
// a game saved by the 32 bit program is read by the 64 bit one and back.
//
//==============================================================================
procedure P_ConfigureSaveRecords(const ALayouts: IDiskLayouts; const AWriter: IDiskRecordWriter);

//==============================================================================
//
// P_SaveRecords
//
//==============================================================================
function P_SaveRecords: IDiskLayouts;

//==============================================================================
//
// P_RecordDiskSize
//
// typ is TypeInfo(the record). The bytes of the record in a saved game.
//
//==============================================================================
function P_RecordDiskSize(const ATyp: pointer): integer;

//==============================================================================
//
// P_PackRecord
//
// Writes the record rec as it lies in a saved game (P_RecordDiskSize bytes)
//
//==============================================================================
procedure P_PackRecord(const ATyp: pointer; const ARec: pointer; const ADisk: pointer);

//==============================================================================
//
// P_UnpackRecord
//
// Reads the record rec from the bytes of a saved game. A value that is a pointer
// in memory comes back with its sign (-1 stays -1).
//
//==============================================================================
procedure P_UnpackRecord(const ATyp: pointer; const ADisk: pointer; const ARec: pointer);

//==============================================================================
//
// P_PutRecord
//
// P_PackRecord at buf, then buf moves after the record
//
//==============================================================================
procedure P_PutRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);

//==============================================================================
//
// P_GetRecord
//
// P_UnpackRecord from buf, then buf moves after the record
//
//==============================================================================
procedure P_GetRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);

//==============================================================================
//
// P_ReserveRecord
//
// For the code that copies a record into the buffer and then changes the pointers
// of the copy into numbers: gives a copy of src in memory (to change) and keeps
// its place at buf, which moves after the record. P_CommitRecords writes the
// copies to their places: call it before the buffer is used.
//
//==============================================================================
function P_ReserveRecord(var ABuf: pointer; const ATyp: pointer; const ASrc: pointer): pointer;

//==============================================================================
//
// P_CommitRecords
//
//==============================================================================
procedure P_CommitRecords;

//==============================================================================
//
// P_UnpackRecordPrefix
//
// Reads the record of an old version of the saved games (oldtyp) over the start
// of the record of today (typ), as the engine has always done with a memcpy: the
// old record is the start of the new one in a saved game, that is in the memory
// of the 32 bit program, but not always in the memory of the 64 bit one.
//
//==============================================================================
procedure P_UnpackRecordPrefix(const ATyp: pointer; const ADisk: pointer; const ARec: pointer; const AOldtyp: pointer);

//==============================================================================
//
// P_GetRecordPrefix
//
// P_UnpackRecordPrefix from buf, then buf moves after the old record
//
//==============================================================================
procedure P_GetRecordPrefix(var ABuf: pointer; const ATyp: pointer; const ARec: pointer; const AOldtyp: pointer);

type
  TSerializer = class(TObject)
  strict private
    class function P_RecordLayout(const ATyp: pointer): IDiskLayout; static;
    class function WrapLoadProc(const ALproc: PPointerParmProcedure): TSerializerLoadedProc; static;
  private
    FSerializer: ISerializer;
  public
    /// <summary>Creates the serializer with the configured factory.</summary>
    constructor Create; virtual;
    /// <summary>Releases the serializer of the library.</summary>
    destructor Destroy; override;
    /// <summary>Removes all the fields.</summary>
    procedure Clear;
    /// <summary>Adds a field of raw bytes.</summary>
    procedure AddItem(const AOffs: Pointer; const ASize: integer; const ALproc: PPointerParmProcedure = nil);
    /// <summary>Adds a text field with its default.</summary>
    procedure AddStringItem(const AOffs: Pointer; const ADef: string; const ALproc: PPointerParmProcedure = nil);
    /// <summary>Adds a floating point field with its default.</summary>
    procedure AddFloatItem(const AOffs: Pointer; const ADef: float; const ALproc: PPointerParmProcedure = nil);
    /// <summary>Adds a field of a known kind with its default.</summary>
    procedure AddTypedItem(const AOffs: Pointer; const ATyp: serializetype_t; const ADef: int64; const ALproc: PPointerParmProcedure = nil);
    /// <summary>Writes the record to memory and returns the bytes written.</summary>
    function SaveToMem(const AMem, AStruct: Pointer; const AMaxsize: integer): integer;
    /// <summary>Writes the record to a stream and returns the bytes written.</summary>
    function SaveToStream(const AStrm: TDStream; const AStruct: Pointer; const AMaxsize: integer): integer;
    /// <summary>Reads the record from memory and returns the bytes read.</summary>
    function LoadFromMem(const AMem, AStruct: Pointer; const AMaxsize: integer): integer;
    /// <summary>Reads the record from a stream and returns the bytes read.</summary>
    function LoadFromStream(const AStrm: TDStream; const AStruct: Pointer; const AMaxsize: integer): integer;
    /// <summary>Turns the saved numbers of the record back into pointers.</summary>
    procedure ResolvePointers(const AStruct: Pointer);
    /// <summary>Sets the factory of the serializers (composition root).</summary>
    class procedure P_ConfigureSerializer(const AFactory: ISerializerFactory); static;
    /// <summary>Sets the layouts on disk of the records kept whole and their writer (composition root).</summary>
    class procedure P_ConfigureSaveRecords(const ALayouts: IDiskLayouts; const AWriter: IDiskRecordWriter); static;
    /// <summary>The layouts on disk of the records kept whole; fails if they were not configured.</summary>
    class function P_SaveRecords: IDiskLayouts; static;
    /// <summary>The bytes of a record in a saved game.</summary>
    class function P_RecordDiskSize(const ATyp: pointer): integer; static;
    /// <summary>Writes a record as it lies in a saved game.</summary>
    class procedure P_PackRecord(const ATyp: pointer; const ARec: pointer; const ADisk: pointer); static;
    /// <summary>Reads a record from the bytes of a saved game.</summary>
    class procedure P_UnpackRecord(const ATyp: pointer; const ADisk: pointer; const ARec: pointer); static;
    /// <summary>Packs a record at the buffer and moves the buffer after it.</summary>
    class procedure P_PutRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer); static;
    /// <summary>Unpacks a record from the buffer and moves the buffer after it.</summary>
    class procedure P_GetRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer); static;
    /// <summary>Gives a copy of a record to change and keeps its place in the buffer.</summary>
    class function P_ReserveRecord(var ABuf: pointer; const ATyp: pointer; const ASrc: pointer): pointer; static;
    /// <summary>Writes the reserved copies to their places in the buffer.</summary>
    class procedure P_CommitRecords; static;
    /// <summary>Reads the record of an old version over the start of the record of today.</summary>
    class procedure P_UnpackRecordPrefix(const ATyp: pointer; const ADisk: pointer; const ARec: pointer; const AOldtyp: pointer); static;
    /// <summary>Unpacks an old record from the buffer over the start of the new one and moves the buffer.</summary>
    class procedure P_GetRecordPrefix(var ABuf: pointer; const ATyp: pointer; const ARec: pointer; const AOldtyp: pointer); static;
  end;

implementation

uses
  DelphiDoom.Engine.Serializer.Stream,
  i_system;

var
  serializerfactory: ISerializerFactory = nil;

const
  SERIALIZERKINDS: array[serializetype_t] of TSerializerFieldKind = (
    TSerializerFieldKind.Generic,
    TSerializerFieldKind.UnsignedByte,
    TSerializerFieldKind.SignedByte,
    TSerializerFieldKind.UnsignedWord,
    TSerializerFieldKind.SignedWord,
    TSerializerFieldKind.UnsignedLong,
    TSerializerFieldKind.SignedLong,
    TSerializerFieldKind.SignedQuad,
    TSerializerFieldKind.Float,
    TSerializerFieldKind.State,
    TSerializerFieldKind.Mobj,
    TSerializerFieldKind.Player,
    TSerializerFieldKind.Text,
    TSerializerFieldKind.NativeInteger
  );

procedure P_ConfigureSerializer(const AFactory: ISerializerFactory);
begin
  TSerializer.P_ConfigureSerializer(AFactory);
end;

procedure P_ConfigureSaveRecords(const ALayouts: IDiskLayouts; const AWriter: IDiskRecordWriter);
begin
  TSerializer.P_ConfigureSaveRecords(ALayouts, AWriter);
end;

function P_SaveRecords: IDiskLayouts;
begin
  Result := TSerializer.P_SaveRecords;
end;

function P_RecordDiskSize(const ATyp: pointer): integer;
begin
  Result := TSerializer.P_RecordDiskSize(ATyp);
end;

procedure P_PackRecord(const ATyp: pointer; const ARec: pointer; const ADisk: pointer);
begin
  TSerializer.P_PackRecord(ATyp, ARec, ADisk);
end;

procedure P_UnpackRecord(const ATyp: pointer; const ADisk: pointer; const ARec: pointer);
begin
  TSerializer.P_UnpackRecord(ATyp, ADisk, ARec);
end;

procedure P_PutRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);
begin
  TSerializer.P_PutRecord(ABuf, ATyp, ARec);
end;

procedure P_GetRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);
begin
  TSerializer.P_GetRecord(ABuf, ATyp, ARec);
end;

function P_ReserveRecord(var ABuf: pointer; const ATyp: pointer; const ASrc: pointer): pointer;
begin
  Result := TSerializer.P_ReserveRecord(ABuf, ATyp, ASrc);
end;

procedure P_CommitRecords;
begin
  TSerializer.P_CommitRecords;
end;

procedure P_UnpackRecordPrefix(const ATyp: pointer; const ADisk: pointer; const ARec: pointer; const AOldtyp: pointer);
begin
  TSerializer.P_UnpackRecordPrefix(ATyp, ADisk, ARec, AOldtyp);
end;

procedure P_GetRecordPrefix(var ABuf: pointer; const ATyp: pointer; const ARec: pointer; const AOldtyp: pointer);
begin
  TSerializer.P_GetRecordPrefix(ABuf, ATyp, ARec, AOldtyp);
end;

//==============================================================================
//
// P_ConfigureSerializer
//
//==============================================================================
class procedure TSerializer.P_ConfigureSerializer(const AFactory: ISerializerFactory);
begin
  serializerfactory := AFactory;
end;

var
  saverecords: IDiskLayouts = nil;
  saverecordwriter: IDiskRecordWriter = nil;

//==============================================================================
//
// P_ConfigureSaveRecords
//
//==============================================================================
class procedure TSerializer.P_ConfigureSaveRecords(const ALayouts: IDiskLayouts; const AWriter: IDiskRecordWriter);
begin
  saverecords := ALayouts;
  saverecordwriter := AWriter;
end;

//==============================================================================
//
// P_SaveRecords
//
//==============================================================================
class function TSerializer.P_SaveRecords: IDiskLayouts;
begin
  if not Assigned(saverecords) then
    I_Error('P_SaveRecords(): the layouts of the saved records were not configured (P_ConfigureSaveRecords)');
  result := saverecords;
end;

//==============================================================================
//
// P_RecordLayout
//
//==============================================================================
class function TSerializer.P_RecordLayout(const ATyp: pointer): IDiskLayout;
begin
  result := nil;
  try
    result := TSerializer.P_SaveRecords.LayoutOf(ATyp);
  except
    on E: ESerializerException do
      I_Error('P_RecordLayout(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// P_RecordDiskSize
//
//==============================================================================
class function TSerializer.P_RecordDiskSize(const ATyp: pointer): integer;
begin
  result := TSerializer.P_RecordLayout(ATyp).DiskSize;
end;

//==============================================================================
//
// P_PackRecord
//
//==============================================================================
class procedure TSerializer.P_PackRecord(const ATyp: pointer; const ARec: pointer; const ADisk: pointer);
begin
  TSerializer.P_RecordLayout(ATyp).Pack(ARec, ADisk);
end;

//==============================================================================
//
// P_UnpackRecord
//
//==============================================================================
class procedure TSerializer.P_UnpackRecord(const ATyp: pointer; const ADisk: pointer; const ARec: pointer);
begin
  TSerializer.P_RecordLayout(ATyp).Unpack(ADisk, ARec);
end;

//==============================================================================
//
// P_PutRecord
//
//==============================================================================
class procedure TSerializer.P_PutRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);
var
  LLayout: IDiskLayout;
begin
  LLayout := TSerializer.P_RecordLayout(ATyp);
  LLayout.Pack(ARec, ABuf);
  ABuf := pointer(NativeUInt(ABuf) + NativeUInt(LLayout.DiskSize));
end;

//==============================================================================
//
// P_GetRecord
//
//==============================================================================
class procedure TSerializer.P_GetRecord(var ABuf: pointer; const ATyp: pointer; const ARec: pointer);
var
  LLayout: IDiskLayout;
begin
  LLayout := TSerializer.P_RecordLayout(ATyp);
  LLayout.Unpack(ABuf, ARec);
  ABuf := pointer(NativeUInt(ABuf) + NativeUInt(LLayout.DiskSize));
end;

//==============================================================================
//
// P_ReserveRecord
//
//==============================================================================
class function TSerializer.P_ReserveRecord(var ABuf: pointer; const ATyp: pointer; const ASrc: pointer): pointer;
begin
  if not Assigned(saverecordwriter) then
    I_Error('P_ReserveRecord(): the layouts of the saved records were not configured (P_ConfigureSaveRecords)');
  result := saverecordwriter.Reserve(TSerializer.P_RecordLayout(ATyp), ASrc, ABuf);
end;

//==============================================================================
//
// P_CommitRecords
//
//==============================================================================
class procedure TSerializer.P_CommitRecords;
begin
  if Assigned(saverecordwriter) then
    saverecordwriter.Commit;
end;

//==============================================================================
//
// P_UnpackRecordPrefix
//
//==============================================================================
class procedure TSerializer.P_UnpackRecordPrefix(const ATyp: pointer; const ADisk: pointer; const ARec: pointer; const AOldtyp: pointer);
begin
  TSerializer.P_RecordLayout(ATyp).UnpackPrefix(ADisk, ARec, TSerializer.P_RecordLayout(AOldtyp).DiskSize);
end;

//==============================================================================
//
// P_GetRecordPrefix
//
//==============================================================================
class procedure TSerializer.P_GetRecordPrefix(var ABuf: pointer; const ATyp: pointer; const ARec: pointer; const AOldtyp: pointer);
var
  LSize: integer;
begin
  LSize := TSerializer.P_RecordLayout(AOldtyp).DiskSize;
  TSerializer.P_RecordLayout(ATyp).UnpackPrefix(ABuf, ARec, LSize);
  ABuf := pointer(NativeUInt(ABuf) + NativeUInt(LSize));
end;

//==============================================================================
//
// WrapLoadProc
//
//==============================================================================
class function TSerializer.WrapLoadProc(const ALproc: PPointerParmProcedure): TSerializerLoadedProc;
begin
  if not Assigned(ALproc) then
  begin
    Result := nil;
    exit;
  end;
  Result :=
    procedure(const AStruct: Pointer)
    begin
      ALproc(AStruct);
    end;
end;

//==============================================================================
//
// TSerializer.Create
//
//==============================================================================
constructor TSerializer.Create;
begin
  if not Assigned(serializerfactory) then
    I_Error('TSerializer.Create(): the serializer is not configured (ComposeEngine has not run)');
  FSerializer := serializerfactory.CreateSerializer;
  inherited Create;
end;

//==============================================================================
//
// TSerializer.Destroy
//
//==============================================================================
destructor TSerializer.Destroy;
begin
  FSerializer := nil;
  inherited;
end;

//==============================================================================
//
// TSerializer.Clear
//
//==============================================================================
procedure TSerializer.Clear;
begin
  FSerializer.Clear;
end;

//==============================================================================
//
// TSerializer.AddItem
//
//==============================================================================
procedure TSerializer.AddItem(const AOffs: Pointer; const ASize: integer; const ALproc: PPointerParmProcedure = nil);
begin
  FSerializer.AddGeneric(NativeInt(AOffs), ASize, WrapLoadProc(ALproc));
end;

//==============================================================================
//
// TSerializer.AddStringItem
//
//==============================================================================
procedure TSerializer.AddStringItem(const AOffs: Pointer; const ADef: string; const ALproc: PPointerParmProcedure = nil);
begin
  FSerializer.AddText(NativeInt(AOffs), AnsiString(ADef), WrapLoadProc(ALproc));
end;

//==============================================================================
//
// TSerializer.AddFloatItem
//
//==============================================================================
procedure TSerializer.AddFloatItem(const AOffs: Pointer; const ADef: float; const ALproc: PPointerParmProcedure = nil);
begin
  FSerializer.AddFloat(NativeInt(AOffs), ADef, WrapLoadProc(ALproc));
end;

//==============================================================================
//
// TSerializer.AddTypedItem
//
//==============================================================================
procedure TSerializer.AddTypedItem(const AOffs: Pointer; const ATyp: serializetype_t; const ADef: int64; const ALproc: PPointerParmProcedure = nil);
begin
  FSerializer.AddTyped(NativeInt(AOffs), SERIALIZERKINDS[ATyp], ADef, WrapLoadProc(ALproc));
end;

//==============================================================================
//
// TSerializer.SaveToMem
//
//==============================================================================
function TSerializer.SaveToMem(const AMem, AStruct: Pointer; const AMaxsize: integer): integer;
begin
  result := FSerializer.SaveToMemory(AMem, AStruct, AMaxsize);
end;

//==============================================================================
//
// TSerializer.SaveToStream
//
//==============================================================================
function TSerializer.SaveToStream(const AStrm: TDStream; const AStruct: Pointer; const AMaxsize: integer): integer;
var
  LAdapter: TEngineSerializerStream;
begin
  LAdapter := TEngineSerializerStream.Create(AStrm);
  try
    result := FSerializer.SaveToStream(LAdapter, AStruct);
  finally
    LAdapter.Free;
  end;
end;

//==============================================================================
//
// TSerializer.LoadFromMem
//
//==============================================================================
function TSerializer.LoadFromMem(const AMem, AStruct: Pointer; const AMaxsize: integer): integer;
begin
  result := FSerializer.LoadFromMemory(AMem, AStruct, AMaxsize);
end;

//==============================================================================
//
// TSerializer.LoadFromStream
//
//==============================================================================
function TSerializer.LoadFromStream(const AStrm: TDStream; const AStruct: Pointer; const AMaxsize: integer): integer;
var
  LAdapter: TEngineSerializerStream;
begin
  LAdapter := TEngineSerializerStream.Create(AStrm);
  try
    result := FSerializer.LoadFromStream(LAdapter, AStruct);
  finally
    LAdapter.Free;
  end;
end;

//==============================================================================
//
// TSerializer.ResolvePointers
//
//==============================================================================
procedure TSerializer.ResolvePointers(const AStruct: Pointer);
begin
  FSerializer.ResolvePointers(AStruct);
end;

end.