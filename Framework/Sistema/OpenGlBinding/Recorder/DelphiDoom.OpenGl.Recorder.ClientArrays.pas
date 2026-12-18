{******************************************************************************}
{                                                                              }
{  DelphiDoom: OpenGL call recorder - the client arrays (glVertexPointer...)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.OpenGl.Recorder.ClientArrays;

{$I DelphiDoom.OpenGl.Recorder.inc}

interface

type
  /// <summary>The client arrays the recorder follows (the texture coordinates are those of the client unit)</summary>
  TGlClientArrayKind = (cakVertex, cakTexCoord, cakColor, cakNormal);

const
  /// <summary>The texture units whose coordinates are followed (glClientActiveTextureARB)</summary>
  GLR_CLIENT_TEXTURE_UNITS = 8;
  /// <summary>The generic vertex attributes that are followed (glVertexAttribPointerARB)</summary>
  GLR_VERTEX_ATTRIBS = 16;

type
  /// <summary>
  ///   Follows glVertexPointer, glTexCoordPointer, glColorPointer, glNormalPointer, glVertexAttribPointerARB, the
  ///   client texture unit and glEnable/DisableClientState and glEnable/DisableVertexAttribArrayARB, so that a
  ///   glDrawArrays or a glDrawElements can be written with a hash of the elements it draws. The pointers themselves
  ///   change from a run to the next and are never written.
  /// </summary>
  TGlClientArrays = class
  strict private
    type
      TArrayState = record
        Enabled: Boolean;
        Size: Integer;
        DataType: Cardinal;
        Stride: Integer;
        Data: Pointer;
      end;
      PArrayState = ^TArrayState;
  strict private
    FVertex: TArrayState;
    FColor: TArrayState;
    FNormal: TArrayState;
    FTexCoords: array[0..GLR_CLIENT_TEXTURE_UNITS - 1] of TArrayState;
    FAttribs: array[0..GLR_VERTEX_ATTRIBS - 1] of TArrayState;
    FClientUnit: Integer;
    function StateOf(const AKind: TGlClientArrayKind): PArrayState;
    class function DescribeState(const AState: TArrayState; const AFirst, ACount: Integer): string; static;
    class function DescribeIndexedState(const AState: TArrayState; const AIndexes: TArray<Integer>): string; static;
    function EnabledStates(out ANames: TArray<string>): TArray<PArrayState>;
  public
    /// <summary>Sets what glVertexPointer, glTexCoordPointer (for the client unit), glColorPointer or glNormalPointer gave</summary>
    procedure SetPointer(const AKind: TGlClientArrayKind; const ASize: Integer; const ADataType: Cardinal;
      const AStride: Integer; const AData: Pointer);
    /// <summary>Follows glEnableClientState and glDisableClientState (a capability that is not followed is ignored)</summary>
    procedure SetCapability(const ACapability: Cardinal; const AEnabled: Boolean);
    /// <summary>glClientActiveTextureARB: GL_TEXTURE0_ARB + unit (a unit out of range is ignored)</summary>
    procedure SetClientActiveTexture(const ATexture: Cardinal);
    /// <summary>glVertexAttribPointerARB (an index out of range is ignored)</summary>
    procedure SetAttribPointer(const AIndex, ASize: Integer; const ADataType: Cardinal; const AStride: Integer;
      const AData: Pointer);
    /// <summary>glEnableVertexAttribArrayARB and glDisableVertexAttribArrayARB</summary>
    procedure SetAttribEnabled(const AIndex: Integer; const AEnabled: Boolean);
    /// <summary>
    ///   What to write for the elements AFirst..AFirst + ACount - 1 of an array: empty if the array is
    ///   not enabled, 'unknown' if its pointer or type are not known, otherwise a hash of the bytes of
    ///   the elements (without the padding between them) and the number of bytes.
    /// </summary>
    function Describe(const AKind: TGlClientArrayKind; const AFirst, ACount: Integer): string;
    /// <summary>
    ///   Every enabled array as <c>name=description</c> of the elements AFirst..AFirst + ACount - 1: vertex,
    ///   texcoord (unit 0) and texcoord1.. (the other units), color, normal, attrib0..
    /// </summary>
    function DescribeEnabled(const AFirst, ACount: Integer): TArray<string>;
    /// <summary>The same for the elements of an index list (glDrawElements), in its order</summary>
    function DescribeEnabledIndexed(const AIndexes: TArray<Integer>): TArray<string>;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.OpenGl.Recorder.Fnv,
  DelphiDoom.OpenGl.Recorder.PixelFormats,
  DelphiDoom.OpenGl.Recorder.Types;

const
  // the largest number of elements hashed for one draw
  MAX_ELEMENTS = 16777216;
  SUnknown = 'unknown';

{ TGlClientArrays }

function TGlClientArrays.StateOf(const AKind: TGlClientArrayKind): PArrayState;
begin
  case AKind of
    cakVertex: Result := @FVertex;
    cakTexCoord: Result := @FTexCoords[FClientUnit];
    cakColor: Result := @FColor;
  else
    Result := @FNormal;
  end;
end;

procedure TGlClientArrays.SetPointer(const AKind: TGlClientArrayKind; const ASize: Integer;
  const ADataType: Cardinal; const AStride: Integer; const AData: Pointer);
var
  LState: PArrayState;
begin
  LState := StateOf(AKind);
  LState.Size := ASize;
  LState.DataType := ADataType;
  LState.Stride := AStride;
  LState.Data := AData;
end;

procedure TGlClientArrays.SetCapability(const ACapability: Cardinal; const AEnabled: Boolean);
begin
  case ACapability of
    GLR_VERTEX_ARRAY: FVertex.Enabled := AEnabled;
    GLR_TEXTURE_COORD_ARRAY: FTexCoords[FClientUnit].Enabled := AEnabled;
    GLR_COLOR_ARRAY: FColor.Enabled := AEnabled;
    GLR_NORMAL_ARRAY: FNormal.Enabled := AEnabled;
  end;
end;

procedure TGlClientArrays.SetClientActiveTexture(const ATexture: Cardinal);
begin
  if (ATexture >= GLR_TEXTURE0) and (ATexture < GLR_TEXTURE0 + GLR_CLIENT_TEXTURE_UNITS) then
    FClientUnit := ATexture - GLR_TEXTURE0;
end;

procedure TGlClientArrays.SetAttribPointer(const AIndex, ASize: Integer; const ADataType: Cardinal;
  const AStride: Integer; const AData: Pointer);
begin
  if (AIndex < 0) or (AIndex >= GLR_VERTEX_ATTRIBS) then
    Exit;
  FAttribs[AIndex].Size := ASize;
  FAttribs[AIndex].DataType := ADataType;
  FAttribs[AIndex].Stride := AStride;
  FAttribs[AIndex].Data := AData;
end;

procedure TGlClientArrays.SetAttribEnabled(const AIndex: Integer; const AEnabled: Boolean);
begin
  if (AIndex >= 0) and (AIndex < GLR_VERTEX_ATTRIBS) then
    FAttribs[AIndex].Enabled := AEnabled;
end;

class function TGlClientArrays.DescribeState(const AState: TArrayState; const AFirst, ACount: Integer): string;
var
  LElementBytes: Int64;
  LStride: Int64;
  LHash: UInt64;
  LIndex: Integer;
  LElement: PByte;
begin
  if not AState.Enabled then
    Exit('');
  LElementBytes := Int64(AState.Size) * TGlPixelFormats.TypeSize(AState.DataType);
  if not Assigned(AState.Data) or (LElementBytes <= 0) or (AFirst < 0) or (ACount < 0) or
    (ACount > MAX_ELEMENTS) then
    Exit(SUnknown);
  LStride := AState.Stride;
  if LStride <= 0 then
    LStride := LElementBytes;
  LHash := TGlFnv.Start;
  LElement := PByte(AState.Data) + Int64(AFirst) * LStride;
  for LIndex := 0 to ACount - 1 do
  begin
    LHash := TGlFnv.UpdateBuffer(LHash, LElement, LElementBytes);
    Inc(LElement, LStride);
  end;
  Result := 'h:' + TGlFnv.ToHex(LHash) + '/' + IntToStr(LElementBytes * ACount);
end;

class function TGlClientArrays.DescribeIndexedState(const AState: TArrayState;
  const AIndexes: TArray<Integer>): string;
var
  LElementBytes: Int64;
  LStride: Int64;
  LHash: UInt64;
  LIndex: Integer;
begin
  if not AState.Enabled then
    Exit('');
  LElementBytes := Int64(AState.Size) * TGlPixelFormats.TypeSize(AState.DataType);
  if not Assigned(AState.Data) or (LElementBytes <= 0) or (Length(AIndexes) > MAX_ELEMENTS) then
    Exit(SUnknown);
  LStride := AState.Stride;
  if LStride <= 0 then
    LStride := LElementBytes;
  LHash := TGlFnv.Start;
  for LIndex := 0 to High(AIndexes) do
  begin
    if AIndexes[LIndex] < 0 then
      Exit(SUnknown);
    LHash := TGlFnv.UpdateBuffer(LHash, PByte(AState.Data) + Int64(AIndexes[LIndex]) * LStride, LElementBytes);
  end;
  Result := 'h:' + TGlFnv.ToHex(LHash) + '/' + IntToStr(LElementBytes * Length(AIndexes));
end;

function TGlClientArrays.Describe(const AKind: TGlClientArrayKind; const AFirst, ACount: Integer): string;
begin
  Result := DescribeState(StateOf(AKind)^, AFirst, ACount);
end;

function TGlClientArrays.EnabledStates(out ANames: TArray<string>): TArray<PArrayState>;

  procedure AddState(const AName: string; const AState: PArrayState);
  begin
    if AState.Enabled then
    begin
      Result := Result + [AState];
      ANames := ANames + [AName];
    end;
  end;

var
  LIndex: Integer;
begin
  Result := nil;
  ANames := nil;
  // the order of the first recorder: vertex, then the texture coordinates of unit 0
  AddState('vertex', @FVertex);
  AddState('texcoord', @FTexCoords[0]);
  for LIndex := 1 to GLR_CLIENT_TEXTURE_UNITS - 1 do
    AddState('texcoord' + IntToStr(LIndex), @FTexCoords[LIndex]);
  AddState('color', @FColor);
  AddState('normal', @FNormal);
  for LIndex := 0 to GLR_VERTEX_ATTRIBS - 1 do
    AddState('attrib' + IntToStr(LIndex), @FAttribs[LIndex]);
end;

function TGlClientArrays.DescribeEnabled(const AFirst, ACount: Integer): TArray<string>;
var
  LStates: TArray<PArrayState>;
  LNames: TArray<string>;
  LIndex: Integer;
begin
  LStates := EnabledStates(LNames);
  SetLength(Result, Length(LStates));
  for LIndex := 0 to High(LStates) do
    Result[LIndex] := LNames[LIndex] + '=' + DescribeState(LStates[LIndex]^, AFirst, ACount);
end;

function TGlClientArrays.DescribeEnabledIndexed(const AIndexes: TArray<Integer>): TArray<string>;
var
  LStates: TArray<PArrayState>;
  LNames: TArray<string>;
  LIndex: Integer;
begin
  LStates := EnabledStates(LNames);
  SetLength(Result, Length(LStates));
  for LIndex := 0 to High(LStates) do
    Result[LIndex] := LNames[LIndex] + '=' + DescribeIndexedState(LStates[LIndex]^, AIndexes);
end;

end.
