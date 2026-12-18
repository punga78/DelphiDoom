{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - the table of fields and the stream         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.RecordSerializer;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types, DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.FieldCodec;

type
  /// <summary>
  ///   What the old TSerializer of the engine: the table of the fields of a record and the format of
  ///   the stream. The bytes written are the same as before, on 32 and on 64 bit
  /// </summary>
  TRecordSerializer = class(TInterfacedObject, ISerializer)
  strict private
    FCodec: TSerializerFieldCodec;
    FFields: TArray<TSerializerField>;
    function Append(AOffset: NativeInt; AKind: TSerializerFieldKind; ASize: Integer;
      const AOnLoaded: TSerializerLoadedProc): Integer;
  public
    /// <summary>
    /// Creates the serializer around its codec and takes ownership of it.
    /// </summary>
    /// <exception cref="EArgumentNilException">The codec is nil.</exception>
    constructor Create(const ACodec: TSerializerFieldCodec);
    destructor Destroy; override;
    /// <summary>
    /// Discards the field table.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Number of fields in the table.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// Adds a block of ASize bytes at AOffset, written only when some byte is not zero; the default is
    /// all zeros.
    /// </summary>
    procedure AddGeneric(AOffset: NativeInt; ASize: Integer; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>
    /// Adds a short string field of 256 bytes (length byte and characters), always written, even when
    /// empty.
    /// </summary>
    /// <remarks>The default is cut to 255 characters and one byte is stored per character.</remarks>
    procedure AddText(AOffset: NativeInt; const ADefault: AnsiString; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>
    /// Adds a 4-byte Single field, written only when it differs from ADefault.
    /// </summary>
    procedure AddFloat(AOffset: NativeInt; ADefault: Single; const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>
    /// Adds a field of the given kind whose size comes from the kind; it is written only when it
    /// differs from ADefault.
    /// </summary>
    /// <remarks>State, mobj and player fields have no default: nil means not written.</remarks>
    procedure AddTyped(AOffset: NativeInt; AKind: TSerializerFieldKind; ADefault: Int64;
      const AOnLoaded: TSerializerLoadedProc = nil);
    /// <summary>
    /// Writes each field that is not at its default as a 16-bit id and its value, then the 16-bit end
    /// marker.
    /// </summary>
    /// <returns>Bytes written, end marker included.</returns>
    function SaveToStream(const AStream: TStream; const AStruct: Pointer): Integer;
    /// <summary>
    /// Sets every field to its default, then reads (id, value) pairs until the end marker.
    /// </summary>
    /// <returns>Bytes read from the stream.</returns>
    /// <exception cref="ESerializerException">An id is larger than the number of fields.</exception>
    /// <exception cref="EReadError">The stream ends before the end marker.</exception>
    function LoadFromStream(const AStream: TStream; const AStruct: Pointer): Integer;
    /// <summary>
    /// Saves into a block of AMaxSize bytes that does not grow.
    /// </summary>
    /// <returns>Bytes written.</returns>
    /// <exception cref="ESerializerException">The record does not fit in the block.</exception>
    function SaveToMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
    /// <summary>
    /// Loads from a block of AMaxSize bytes; reading past it fails like a short stream.
    /// </summary>
    /// <returns>Bytes read.</returns>
    function LoadFromMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
    /// <summary>
    /// Asks the codec to convert the raw numbers of every state, mobj and player field into pointers.
    /// </summary>
    procedure ResolvePointers(const AStruct: Pointer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Serializer.MemoryStream;

{ TRecordSerializer }

constructor TRecordSerializer.Create(const ACodec: TSerializerFieldCodec);
begin
  inherited Create;
  if not Assigned(ACodec) then
    raise EArgumentNilException.Create('ACodec');
  FCodec := ACodec;
end;

destructor TRecordSerializer.Destroy;
begin
  FCodec.Free;
  inherited;
end;

procedure TRecordSerializer.Clear;
begin
  FFields := nil;
end;

function TRecordSerializer.GetCount: Integer;
begin
  Result := Length(FFields);
end;

function TRecordSerializer.Append(AOffset: NativeInt; AKind: TSerializerFieldKind; ASize: Integer;
  const AOnLoaded: TSerializerLoadedProc): Integer;
begin
  Result := Length(FFields);
  SetLength(FFields, Result + 1);
  FFields[Result].Id := Result + 1;
  FFields[Result].Offset := AOffset;
  FFields[Result].Kind := AKind;
  FFields[Result].Size := ASize;
  FFields[Result].IntegerDefault := 0;
  FFields[Result].FloatDefault := 0.0;
  FFields[Result].TextDefault := '';
  FFields[Result].OnLoaded := AOnLoaded;
end;

procedure TRecordSerializer.AddGeneric(AOffset: NativeInt; ASize: Integer; const AOnLoaded: TSerializerLoadedProc);
begin
  Append(AOffset, TSerializerFieldKind.Generic, ASize, AOnLoaded);
end;

procedure TRecordSerializer.AddText(AOffset: NativeInt; const ADefault: AnsiString;
  const AOnLoaded: TSerializerLoadedProc);
var
  LIndex: Integer;
begin
  LIndex := Append(AOffset, TSerializerFieldKind.Text, SERIALIZER_TEXT_CAPACITY, AOnLoaded);
  // a short string holds at most 255 characters
  FFields[LIndex].TextDefault := Copy(ADefault, 1, SERIALIZER_TEXT_CAPACITY);
end;

procedure TRecordSerializer.AddFloat(AOffset: NativeInt; ADefault: Single; const AOnLoaded: TSerializerLoadedProc);
var
  LIndex: Integer;
begin
  LIndex := Append(AOffset, TSerializerFieldKind.Float, SERIALIZER_FIELD_SIZES[TSerializerFieldKind.Float],
    AOnLoaded);
  FFields[LIndex].FloatDefault := ADefault;
end;

procedure TRecordSerializer.AddTyped(AOffset: NativeInt; AKind: TSerializerFieldKind; ADefault: Int64;
  const AOnLoaded: TSerializerLoadedProc);
var
  LIndex: Integer;
begin
  LIndex := Append(AOffset, AKind, SERIALIZER_FIELD_SIZES[AKind], AOnLoaded);
  FFields[LIndex].IntegerDefault := ADefault;
end;

function TRecordSerializer.SaveToStream(const AStream: TStream; const AStruct: Pointer): Integer;
var
  LStart: Int64;
  LEnd: Word;
  LIndex: Integer;
begin
  LStart := AStream.Position;
  for LIndex := 0 to High(FFields) do
    FCodec.Save(AStream, AStruct, FFields[LIndex]);
  LEnd := SERIALIZER_END_MARKER;
  AStream.WriteBuffer(LEnd, SizeOf(Word));
  Result := Integer(AStream.Position - LStart);
end;

function TRecordSerializer.LoadFromStream(const AStream: TStream; const AStruct: Pointer): Integer;
var
  LStart: Int64;
  LId: Word;
  LIndex: Integer;
begin
  LStart := AStream.Position;
  for LIndex := 0 to High(FFields) do
    FCodec.ApplyDefault(AStruct, FFields[LIndex]);
  while True do
  begin
    AStream.ReadBuffer(LId, SizeOf(Word));
    if LId = SERIALIZER_END_MARKER then
      Break;
    if LId > Length(FFields) then
      raise ESerializerException.CreateFmt(SSerializerUnknownFieldId, [LId, Length(FFields)]);
    FCodec.Load(AStream, AStruct, FFields[LId - 1]);
  end;
  Result := Integer(AStream.Position - LStart);
end;

function TRecordSerializer.SaveToMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
var
  LStream: TSerializerMemoryStream;
begin
  LStream := TSerializerMemoryStream.Create(AMemory, AMaxSize);
  try
    try
      Result := SaveToStream(LStream, AStruct);
    except
      on EWriteError do
        raise ESerializerException.CreateFmt(SSerializerBufferOverrun, [AMaxSize]);
    end;
  finally
    LStream.Free;
  end;
end;

function TRecordSerializer.LoadFromMemory(const AMemory, AStruct: Pointer; AMaxSize: Integer): Integer;
var
  LStream: TSerializerMemoryStream;
begin
  LStream := TSerializerMemoryStream.Create(AMemory, AMaxSize);
  try
    Result := LoadFromStream(LStream, AStruct);
  finally
    LStream.Free;
  end;
end;

procedure TRecordSerializer.ResolvePointers(const AStruct: Pointer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FFields) do
    FCodec.Resolve(AStruct, FFields[LIndex]);
end;

end.
