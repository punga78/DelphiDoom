{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idRestoreGame                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SaveGame.cpp (idRestoreGame)     }
{  and the typed readers of framework\File.cpp (idFile::ReadInt ... ReadMat3). }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RestoreGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Vec5,
  DelphiDoom.MathCore.Float.Vec6, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idRestoreGame on a stream (not owned): the readers of the types, <c>CreateObjects</c> (the objects of the save,
  ///   made by their classes; index 0 is nil), <c>RestoreObjects</c> and the errors. The objects made belong to the
  ///   caller after <c>RestoreObjects</c>; <c>DeleteObjects</c> frees them, an error frees them only before
  ///   <c>RestoreObjects</c> starts (from then on they refer to each other: the caller frees them with
  ///   <c>DeleteObjects</c>; the original deletes them in its Error).
  /// </summary>
  /// <remarks>
  ///   A read past the end of the stream is an error of the game (the idFile_Memory of the original stops and leaves
  ///   the rest of the value as it was).
  /// </remarks>
  TD3RestoreGame = class(TInterfacedObject, ID3RestoreGame)
  strict private
    FStream: TStream;
    FClasses: ID3SaveClasses;
    FSharedState: ID3SaveSharedState;
    FPrinter: ID3GamePrinter;
    FMaterialFinder: TD3SaveMaterialFinder;
    FObjects: TList<TObject>;
    FOwnsObjects: Boolean;
    // RestoreObjects has started: an error does not free the objects any more
    FHandedOver: Boolean;
    FBuildNumber: Integer;
    procedure FreeObjects;
    procedure CheckTraceModel(const ATarget: TTraceModel);
    function ReadGeoVec3: TGeoVec3;
    function ReadGeoMat3: TGeoMat3;
  public
    /// <summary>
    ///   A restore from a stream; the classes make and restore the objects, the shared state (may be nil) is read by
    ///   <c>RestoreObjects</c>, the printer (may be nil) gets the errors, the finder (may be nil) gives the materials of
    ///   the contacts.
    /// </summary>
    constructor Create(const AStream: TStream; const AClasses: ID3SaveClasses;
      const ASharedState: ID3SaveSharedState; const APrinter: ID3GamePrinter;
      const AMaterialFinder: TD3SaveMaterialFinder);
    destructor Destroy; override;
    /// <summary>idRestoreGame::Error</summary>
    procedure Error(const AText: AnsiString);
    /// <summary>idRestoreGame::Read</summary>
    procedure Read(var ABuffer; const ALength: Integer);
    /// <summary>idRestoreGame::ReadInt</summary>
    function ReadInt: Integer;
    /// <summary>idRestoreGame::ReadJoint</summary>
    function ReadJoint: Integer;
    /// <summary>idRestoreGame::ReadShort</summary>
    function ReadShort: SmallInt;
    /// <summary>idRestoreGame::ReadByte</summary>
    function ReadByte: Byte;
    /// <summary>idRestoreGame::ReadSignedChar</summary>
    function ReadSignedChar: ShortInt;
    /// <summary>idRestoreGame::ReadFloat</summary>
    function ReadFloat: Single;
    /// <summary>idRestoreGame::ReadBool</summary>
    function ReadBool: Boolean;
    /// <summary>idRestoreGame::ReadString</summary>
    function ReadString: AnsiString;
    /// <summary>idRestoreGame::ReadVec2</summary>
    function ReadVec2: TIdVec2;
    /// <summary>idRestoreGame::ReadVec3</summary>
    function ReadVec3: TIdVec3;
    /// <summary>idRestoreGame::ReadVec4</summary>
    function ReadVec4: TIdVec4;
    /// <summary>idRestoreGame::ReadVec6</summary>
    function ReadVec6: TIdVec6;
    /// <summary>idRestoreGame::ReadWinding</summary>
    function ReadWinding: TArray<TIdVec5>;
    /// <summary>idRestoreGame::ReadBounds</summary>
    function ReadBounds: TGeoBounds;
    /// <summary>idRestoreGame::ReadMat3</summary>
    function ReadMat3: TIdMat3;
    /// <summary>idRestoreGame::ReadAngles</summary>
    function ReadAngles: TIdAngles;
    /// <summary>idRestoreGame::ReadObject</summary>
    function ReadObject: TObject;
    /// <summary>idRestoreGame::ReadStaticObject</summary>
    procedure ReadStaticObject(const AObject: TObject);
    /// <summary>idRestoreGame::ReadDict</summary>
    procedure ReadDict(const ADict: TIdDict);
    /// <summary>idRestoreGame::ReadMaterial</summary>
    function ReadMaterial: AnsiString;
    /// <summary>idRestoreGame::ReadUsercmd</summary>
    function ReadUsercmd: TD3Usercmd;
    /// <summary>idRestoreGame::ReadContactInfo</summary>
    function ReadContactInfo: TContactInfo;
    /// <summary>idRestoreGame::ReadTrace</summary>
    function ReadTrace: TCollisionTrace;
    /// <summary>idRestoreGame::ReadTraceModel</summary>
    procedure ReadTraceModel(const ATarget: TTraceModel);
    /// <summary>idRestoreGame::ReadBuildNumber</summary>
    procedure ReadBuildNumber;
    /// <summary>idRestoreGame::GetBuildNumber</summary>
    function GetBuildNumber: Integer;
    /// <summary>idRestoreGame::CreateObjects</summary>
    procedure CreateObjects;
    /// <summary>idRestoreGame::RestoreObjects</summary>
    procedure RestoreObjects;
    /// <summary>idRestoreGame::DeleteObjects</summary>
    procedure DeleteObjects;
    /// <summary>The list of the objects over objects of the caller (not freed by an error)</summary>
    procedure UseObjects(const AObjects: TArray<TObject>);
    /// <summary>The number of entries of the list of the objects, the nil at index 0 included (0 before CreateObjects)</summary>
    function ObjectCount: Integer;
    /// <summary>An object of the list by its index (index 0 is nil)</summary>
    function ObjectAt(const AIndex: Integer): TObject;
  end;

implementation

uses
  DelphiDoom.D3Game.Errors;

const
  SInvalidLength = 'idRestoreGame::ReadString: invalid length';
  SInvalidObjectIndex = 'idRestoreGame::ReadObject: invalid object index';
  SUnknownClass = 'idRestoreGame::CreateObjects: Unknown class ''%s''';
  SInvalidObjectCount = 'idRestoreGame::CreateObjects: invalid number of objects (%d)';
  SReadPastEnd = 'idRestoreGame::Read: read past the end of the save';
  SNilDictionary = 'idRestoreGame::ReadDict: no dictionary for %d pairs';
  SBadTraceModelCounts = 'idRestoreGame::ReadTraceModel: invalid counts (%d vertexes, %d edges, %d polygons)';
  SBadTraceModelEdge = 'idRestoreGame::ReadTraceModel: edge %d has the vertex %d';
  SBadTraceModelPoly = 'idRestoreGame::ReadTraceModel: polygon %d has %d edges';
  SBadTraceModelPolyEdge = 'idRestoreGame::ReadTraceModel: polygon %d has the edge %d';

constructor TD3RestoreGame.Create(const AStream: TStream; const AClasses: ID3SaveClasses;
  const ASharedState: ID3SaveSharedState; const APrinter: ID3GamePrinter;
  const AMaterialFinder: TD3SaveMaterialFinder);
begin
  inherited Create;
  if not Assigned(AStream) then
    raise EArgumentNilException.Create('AStream');
  if not Assigned(AClasses) then
    raise EArgumentNilException.Create('AClasses');
  FStream := AStream;
  FClasses := AClasses;
  FSharedState := ASharedState;
  FPrinter := APrinter;
  FMaterialFinder := AMaterialFinder;
  FObjects := TList<TObject>.Create;
  FOwnsObjects := True;
end;

destructor TD3RestoreGame.Destroy;
begin
  // the objects belong to the caller once they are made (~idRestoreGame frees nothing)
  FObjects.Free;
  inherited Destroy;
end;

procedure TD3RestoreGame.FreeObjects;
var
  LIndex: Integer;
  LObjects: TArray<TObject>;
begin
  // the list goes first: a destructor that looks for an object of the restore finds none, and a second call frees
  // nothing
  LObjects := FObjects.ToArray;
  FObjects.Clear;
  if FOwnsObjects then
    for LIndex := 0 to Length(LObjects) - 1 do
      LObjects[LIndex].Free;
  FOwnsObjects := False;
  FHandedOver := False;
end;

procedure TD3RestoreGame.Error(const AText: AnsiString);
begin
  // from RestoreObjects on the objects refer to each other and the caller may be using them: they are left to it
  // (DeleteObjects); before, they are only the instances that CreateObjects made
  if not FHandedOver then
    FreeObjects;
  TD3GameErrors.RaiseError(FPrinter, AText);
end;

procedure TD3RestoreGame.Read(var ABuffer; const ALength: Integer);
begin
  if ALength <= 0 then
    Exit;
  if FStream.Read(ABuffer, ALength) <> ALength then
    Error(SReadPastEnd);
end;

function TD3RestoreGame.ReadInt: Integer;
begin
  Read(Result, SizeOf(Result));
end;

function TD3RestoreGame.ReadJoint: Integer;
begin
  Result := ReadInt;
end;

function TD3RestoreGame.ReadShort: SmallInt;
begin
  Read(Result, SizeOf(Result));
end;

function TD3RestoreGame.ReadByte: Byte;
begin
  Read(Result, SizeOf(Result));
end;

function TD3RestoreGame.ReadSignedChar: ShortInt;
begin
  Read(Result, SizeOf(Result));
end;

function TD3RestoreGame.ReadFloat: Single;
begin
  Read(Result, SizeOf(Result));
end;

function TD3RestoreGame.ReadBool: Boolean;
begin
  Result := ReadByte <> 0;
end;

function TD3RestoreGame.ReadString: AnsiString;
var
  LLength: Integer;
begin
  LLength := ReadInt;
  if LLength < 0 then
    Error(SInvalidLength);
  // a length longer than what is left is not allocated
  if LLength > FStream.Size - FStream.Position then
    Error(SReadPastEnd);
  SetLength(Result, LLength);
  if LLength > 0 then
    Read(PAnsiChar(Result)^, LLength);
end;

function TD3RestoreGame.ReadVec2: TIdVec2;
begin
  Result.X := ReadFloat;
  Result.Y := ReadFloat;
end;

function TD3RestoreGame.ReadVec3: TIdVec3;
begin
  Result.X := ReadFloat;
  Result.Y := ReadFloat;
  Result.Z := ReadFloat;
end;

function TD3RestoreGame.ReadGeoVec3: TGeoVec3;
begin
  Result.X := ReadFloat;
  Result.Y := ReadFloat;
  Result.Z := ReadFloat;
end;

function TD3RestoreGame.ReadVec4: TIdVec4;
begin
  Result.X := ReadFloat;
  Result.Y := ReadFloat;
  Result.Z := ReadFloat;
  Result.W := ReadFloat;
end;

function TD3RestoreGame.ReadVec6: TIdVec6;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(Result.P) do
    Result.P[LIndex] := ReadFloat;
end;

function TD3RestoreGame.ReadWinding: TArray<TIdVec5>;
var
  LCount: Integer;
  LIndex: Integer;
begin
  LCount := ReadInt;
  // 20 bytes a point: a count larger than what is left is not allocated
  if (LCount < 0) or (Int64(LCount) * SizeOf(TIdVec5) > FStream.Size - FStream.Position) then
    Error(SReadPastEnd);
  SetLength(Result, LCount);
  for LIndex := 0 to LCount - 1 do
  begin
    Result[LIndex].X := ReadFloat;
    Result[LIndex].Y := ReadFloat;
    Result[LIndex].Z := ReadFloat;
    Result[LIndex].S := ReadFloat;
    Result[LIndex].T := ReadFloat;
  end;
end;

function TD3RestoreGame.ReadBounds: TGeoBounds;
begin
  Result.Mins := ReadGeoVec3;
  Result.Maxs := ReadGeoVec3;
end;

function TD3RestoreGame.ReadMat3: TIdMat3;
var
  LRow: Integer;
begin
  for LRow := 0 to 2 do
    Result.Rows[LRow] := ReadVec3;
end;

function TD3RestoreGame.ReadGeoMat3: TGeoMat3;
var
  LRow: Integer;
begin
  for LRow := 0 to 2 do
    Result.Rows[LRow] := ReadGeoVec3;
end;

function TD3RestoreGame.ReadAngles: TIdAngles;
begin
  Result.Pitch := ReadFloat;
  Result.Yaw := ReadFloat;
  Result.Roll := ReadFloat;
end;

function TD3RestoreGame.ReadObject: TObject;
var
  LIndex: Integer;
begin
  LIndex := ReadInt;
  if (LIndex < 0) or (LIndex >= FObjects.Count) then
    Error(SInvalidObjectIndex);
  Result := FObjects[LIndex];
end;

procedure TD3RestoreGame.ReadStaticObject(const AObject: TObject);
begin
  FClasses.RestoreObject(AObject, Self);
end;

procedure TD3RestoreGame.ReadDict(const ADict: TIdDict);
var
  LCount: Integer;
  LIndex: Integer;
  LKey: AnsiString;
  LValue: AnsiString;
begin
  LCount := ReadInt;
  // -1: the original sets its own pointer to NULL and leaves the dictionary as it is
  if LCount < 0 then
    Exit;
  if not Assigned(ADict) then
    Error(AnsiString(Format(SNilDictionary, [LCount])));
  ADict.Clear;
  for LIndex := 0 to LCount - 1 do
  begin
    LKey := ReadString;
    LValue := ReadString;
    ADict.SetValue(LKey, LValue);
  end;
end;

function TD3RestoreGame.ReadMaterial: AnsiString;
begin
  Result := ReadString;
end;

function TD3RestoreGame.ReadUsercmd: TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  Result.GameFrame := ReadInt;
  Result.GameTime := ReadInt;
  Result.DuplicateCount := ReadInt;
  Result.Buttons := ReadByte;
  Result.ForwardMove := ReadSignedChar;
  Result.RightMove := ReadSignedChar;
  Result.UpMove := ReadSignedChar;
  Result.Angles[0] := ReadShort;
  Result.Angles[1] := ReadShort;
  Result.Angles[2] := ReadShort;
  Result.Mx := ReadShort;
  Result.My := ReadShort;
  Result.Impulse := ReadSignedChar;
  Result.Flags := ReadByte;
  Result.Sequence := ReadInt;
end;

function TD3RestoreGame.ReadContactInfo: TContactInfo;
var
  LType: Integer;
  LName: AnsiString;
begin
  Result := Default(TContactInfo);
  LType := ReadInt;
  // (int &)contactInfo.type: a value out of the enumeration is kept as the nearest one (the original keeps the integer)
  if (LType >= Ord(Low(TContactType))) and (LType <= Ord(High(TContactType))) then
    Result.ContactType := TContactType(LType);
  Result.Point := ReadGeoVec3;
  Result.Normal := ReadGeoVec3;
  Result.Dist := ReadFloat;
  Result.Contents := ReadInt;
  LName := ReadMaterial;
  if (LName <> '') and Assigned(FMaterialFinder) then
    Result.Material := FMaterialFinder(LName);
  Result.ModelFeature := ReadInt;
  Result.TrmFeature := ReadInt;
  Result.EntityNum := ReadInt;
  Result.Id := ReadInt;
end;

function TD3RestoreGame.ReadTrace: TCollisionTrace;
begin
  Result.Fraction := ReadFloat;
  Result.EndPos := ReadGeoVec3;
  Result.EndAxis := ReadGeoMat3;
  Result.C := ReadContactInfo;
end;

procedure TD3RestoreGame.ReadTraceModel(const ATarget: TTraceModel);
var
  LKind: Integer;
  LIndex: Integer;
  LEdge: Integer;
  LPadding: array[0..2] of Byte;
begin
  LKind := ReadInt;
  if (LKind >= Ord(Low(TTraceModelKind))) and (LKind <= Ord(High(TTraceModelKind))) then
    ATarget.Kind := TTraceModelKind(LKind)
  else
    ATarget.Kind := tmkInvalid;
  ATarget.NumVerts := ReadInt;
  for LIndex := 0 to MAX_TRACEMODEL_VERTS - 1 do
    ATarget.Verts[LIndex] := ReadGeoVec3;
  ATarget.NumEdges := ReadInt;
  for LIndex := 0 to MAX_TRACEMODEL_EDGES do
  begin
    ATarget.Edges[LIndex].V[0] := ReadInt;
    ATarget.Edges[LIndex].V[1] := ReadInt;
    ATarget.Edges[LIndex].Normal := ReadGeoVec3;
  end;
  ATarget.NumPolys := ReadInt;
  for LIndex := 0 to MAX_TRACEMODEL_POLYS - 1 do
  begin
    ATarget.Polys[LIndex].Normal := ReadGeoVec3;
    ATarget.Polys[LIndex].Dist := ReadFloat;
    ATarget.Polys[LIndex].Bounds := ReadBounds;
    ATarget.Polys[LIndex].NumEdges := ReadInt;
    for LEdge := 0 to MAX_TRACEMODEL_POLYEDGES - 1 do
      ATarget.Polys[LIndex].Edges[LEdge] := ReadInt;
  end;
  ATarget.Offset := ReadGeoVec3;
  ATarget.Bounds := ReadBounds;
  ATarget.IsConvex := ReadBool;
  // the padding of the win32 native structs
  Read(LPadding, SizeOf(LPadding));
  CheckTraceModel(ATarget);
end;

procedure TD3RestoreGame.CheckTraceModel(const ATarget: TTraceModel);
var
  LIndex: Integer;
  LEdge: Integer;
  LEdgeNumber: Integer;
begin
  // the original reads the counts and the indexes as they are: a damaged save makes every user of the trace model
  // index outside its fixed arrays. Here such a save is an error (only the used slots are checked: the others are what
  // the memory of the saving game had there)
  if (ATarget.NumVerts < 0) or (ATarget.NumVerts > MAX_TRACEMODEL_VERTS) or (ATarget.NumEdges < 0) or
    (ATarget.NumEdges > MAX_TRACEMODEL_EDGES) or (ATarget.NumPolys < 0) or
    (ATarget.NumPolys > MAX_TRACEMODEL_POLYS) then
    Error(AnsiString(Format(SBadTraceModelCounts, [ATarget.NumVerts, ATarget.NumEdges, ATarget.NumPolys])));
  // the edges are numbered from 1 (edges[0] is not used)
  for LIndex := 1 to ATarget.NumEdges do
    for LEdge := 0 to 1 do
      if (ATarget.Edges[LIndex].V[LEdge] < 0) or (ATarget.Edges[LIndex].V[LEdge] >= ATarget.NumVerts) then
        Error(AnsiString(Format(SBadTraceModelEdge, [LIndex, ATarget.Edges[LIndex].V[LEdge]])));
  for LIndex := 0 to ATarget.NumPolys - 1 do
  begin
    if (ATarget.Polys[LIndex].NumEdges < 0) or (ATarget.Polys[LIndex].NumEdges > MAX_TRACEMODEL_POLYEDGES) then
      Error(AnsiString(Format(SBadTraceModelPoly, [LIndex, ATarget.Polys[LIndex].NumEdges])));
    // an edge of a polygon is the number of an edge, negative when it is walked backwards
    for LEdge := 0 to ATarget.Polys[LIndex].NumEdges - 1 do
    begin
      LEdgeNumber := Abs(ATarget.Polys[LIndex].Edges[LEdge]);
      if (LEdgeNumber < 1) or (LEdgeNumber > ATarget.NumEdges) then
        Error(AnsiString(Format(SBadTraceModelPolyEdge, [LIndex, ATarget.Polys[LIndex].Edges[LEdge]])));
    end;
  end;
end;

procedure TD3RestoreGame.ReadBuildNumber;
begin
  FBuildNumber := ReadInt;
end;

function TD3RestoreGame.GetBuildNumber: Integer;
begin
  Result := FBuildNumber;
end;

procedure TD3RestoreGame.CreateObjects;
var
  LCount: Integer;
  LIndex: Integer;
  LClassName: AnsiString;
  LObject: TObject;
begin
  LCount := ReadInt;
  // every class name is at least the four bytes of its length: a count larger than that is not allocated
  if (LCount < 0) or (Int64(LCount) * SizeOf(Integer) > FStream.Size - FStream.Position) then
    Error(AnsiString(Format(SInvalidObjectCount, [LCount])));
  // objects.SetNum: what an earlier list held is not freed here (it may belong to the caller)
  FObjects.Clear;
  FOwnsObjects := True;
  FHandedOver := False;
  FObjects.Count := LCount + 1;
  for LIndex := 1 to LCount do
  begin
    LClassName := ReadString;
    LObject := FClasses.CreateInstance(LClassName);
    if not Assigned(LObject) then
      Error(AnsiString(Format(SUnknownClass, [string(LClassName)])));
    FObjects[LIndex] := LObject;
  end;
end;

procedure TD3RestoreGame.RestoreObjects;
var
  LIndex: Integer;
begin
  // the objects are the caller's from here on, also when an error stops the restore (idRestoreGame::Error deletes
  // them half restored, with their references to each other: here DeleteObjects does it when the caller says so)
  FHandedOver := True;
  if Assigned(FSharedState) then
    FSharedState.Restore(Self);
  for LIndex := 1 to FObjects.Count - 1 do
    FClasses.RestoreObject(FObjects[LIndex], Self);
  // the render entities and the render lights are not saved: they are made again
  for LIndex := 1 to FObjects.Count - 1 do
    FClasses.Regenerate(FObjects[LIndex]);
end;

procedure TD3RestoreGame.DeleteObjects;
begin
  FreeObjects;
end;

procedure TD3RestoreGame.UseObjects(const AObjects: TArray<TObject>);
begin
  FObjects.Clear;
  FObjects.Add(nil);
  FObjects.AddRange(AObjects);
  FOwnsObjects := False;
  FHandedOver := False;
end;

function TD3RestoreGame.ObjectCount: Integer;
begin
  Result := FObjects.Count;
end;

function TD3RestoreGame.ObjectAt(const AIndex: Integer): TObject;
begin
  Result := FObjects[AIndex];
end;

end.
