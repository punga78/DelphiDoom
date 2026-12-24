{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idSaveGame                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SaveGame.cpp (idSaveGame) and    }
{  the typed writers of framework\File.cpp (idFile::WriteInt ... WriteMat3).   }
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
unit DelphiDoom.D3Game.SaveGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Vec5,
  DelphiDoom.MathCore.Float.Vec6, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idSaveGame on a stream (the idFile of the original, not owned): the writers of the types, the list of the
  ///   objects (index 0 is nil) and <c>Close</c>, which saves every object of the list by its classes. It lives for
  ///   one save: the classes and the shared state are kept only until it is freed.
  /// </summary>
  /// <remarks>
  ///   Unlike the original, the destructor does not call <c>Close</c> (an error while saving would be raised from a
  ///   destructor): whoever saves calls it.
  /// </remarks>
  TD3SaveGame = class(TInterfacedObject, ID3SaveGame)
  strict private
    FStream: TStream;
    FClasses: ID3SaveClasses;
    FSharedState: ID3SaveSharedState;
    FDebugPrint: TD3SaveDebugPrint;
    FObjects: TList<TObject>;
    procedure WriteGeoVec3(const AValue: TGeoVec3);
    procedure WriteGeoMat3(const AValue: TGeoMat3);
  public
    /// <summary>
    ///   A save on a stream; the classes say the name of an object and save it, the shared state (may be nil: nothing
    ///   is written before the objects) is saved by <c>Close</c>, the debug print (may be nil) gets the line of an
    ///   object that is not in the list.
    /// </summary>
    constructor Create(const AStream: TStream; const AClasses: ID3SaveClasses;
      const ASharedState: ID3SaveSharedState; const ADebugPrint: TD3SaveDebugPrint);
    destructor Destroy; override;
    /// <summary>idSaveGame::Write</summary>
    procedure Write(const ABuffer; const ALength: Integer);
    /// <summary>idSaveGame::WriteInt</summary>
    procedure WriteInt(const AValue: Integer);
    /// <summary>idSaveGame::WriteJoint</summary>
    procedure WriteJoint(const AValue: Integer);
    /// <summary>idSaveGame::WriteShort</summary>
    procedure WriteShort(const AValue: SmallInt);
    /// <summary>idSaveGame::WriteByte</summary>
    procedure WriteByte(const AValue: Byte);
    /// <summary>idSaveGame::WriteSignedChar</summary>
    procedure WriteSignedChar(const AValue: ShortInt);
    /// <summary>idSaveGame::WriteFloat</summary>
    procedure WriteFloat(const AValue: Single);
    /// <summary>idSaveGame::WriteBool</summary>
    procedure WriteBool(const AValue: Boolean);
    /// <summary>idSaveGame::WriteString</summary>
    procedure WriteString(const AValue: AnsiString);
    /// <summary>idSaveGame::WriteVec2</summary>
    procedure WriteVec2(const AValue: TIdVec2);
    /// <summary>idSaveGame::WriteVec3</summary>
    procedure WriteVec3(const AValue: TIdVec3);
    /// <summary>idSaveGame::WriteVec4</summary>
    procedure WriteVec4(const AValue: TIdVec4);
    /// <summary>idSaveGame::WriteVec6</summary>
    procedure WriteVec6(const AValue: TIdVec6);
    /// <summary>idSaveGame::WriteWinding</summary>
    procedure WriteWinding(const APoints: TArray<TIdVec5>);
    /// <summary>idSaveGame::WriteBounds</summary>
    procedure WriteBounds(const AValue: TGeoBounds);
    /// <summary>idSaveGame::WriteMat3</summary>
    procedure WriteMat3(const AValue: TIdMat3);
    /// <summary>idSaveGame::WriteAngles</summary>
    procedure WriteAngles(const AValue: TIdAngles);
    /// <summary>idSaveGame::WriteObject</summary>
    procedure WriteObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteStaticObject</summary>
    procedure WriteStaticObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteDict</summary>
    procedure WriteDict(const ADict: TIdDict);
    /// <summary>idSaveGame::WriteMaterial</summary>
    procedure WriteMaterial(const AName: AnsiString);
    /// <summary>idSaveGame::WriteUsercmd</summary>
    procedure WriteUsercmd(const AValue: TD3Usercmd);
    /// <summary>idSaveGame::WriteContactInfo</summary>
    procedure WriteContactInfo(const AValue: TContactInfo);
    /// <summary>idSaveGame::WriteTrace</summary>
    procedure WriteTrace(const AValue: TCollisionTrace);
    /// <summary>idSaveGame::WriteTraceModel</summary>
    procedure WriteTraceModel(const AValue: TTraceModel);
    /// <summary>idSaveGame::WriteBuildNumber</summary>
    procedure WriteBuildNumber(const AValue: Integer);
    /// <summary>idSaveGame::AddObject</summary>
    procedure AddObject(const AObject: TObject);
    /// <summary>idSaveGame::WriteObjectList</summary>
    procedure WriteObjectList;
    /// <summary>idSaveGame::Close</summary>
    procedure Close;
  end;

implementation

const
  SObjectNotFound = 'idSaveGame::WriteObject - WriteObject FindIndex failed';

constructor TD3SaveGame.Create(const AStream: TStream; const AClasses: ID3SaveClasses;
  const ASharedState: ID3SaveSharedState; const ADebugPrint: TD3SaveDebugPrint);
begin
  inherited Create;
  if not Assigned(AStream) then
    raise EArgumentNilException.Create('AStream');
  if not Assigned(AClasses) then
    raise EArgumentNilException.Create('AClasses');
  FStream := AStream;
  FClasses := AClasses;
  FSharedState := ASharedState;
  FDebugPrint := ADebugPrint;
  FObjects := TList<TObject>.Create;
  // NULL at the start of the list so that it can be skipped
  FObjects.Add(nil);
end;

destructor TD3SaveGame.Destroy;
begin
  FObjects.Free;
  inherited Destroy;
end;

procedure TD3SaveGame.Write(const ABuffer; const ALength: Integer);
begin
  if ALength > 0 then
    FStream.WriteBuffer(ABuffer, ALength);
end;

procedure TD3SaveGame.WriteInt(const AValue: Integer);
begin
  Write(AValue, SizeOf(AValue));
end;

procedure TD3SaveGame.WriteJoint(const AValue: Integer);
begin
  WriteInt(AValue);
end;

procedure TD3SaveGame.WriteShort(const AValue: SmallInt);
begin
  Write(AValue, SizeOf(AValue));
end;

procedure TD3SaveGame.WriteByte(const AValue: Byte);
begin
  Write(AValue, SizeOf(AValue));
end;

procedure TD3SaveGame.WriteSignedChar(const AValue: ShortInt);
begin
  Write(AValue, SizeOf(AValue));
end;

procedure TD3SaveGame.WriteFloat(const AValue: Single);
begin
  Write(AValue, SizeOf(AValue));
end;

procedure TD3SaveGame.WriteBool(const AValue: Boolean);
begin
  WriteByte(Ord(AValue));
end;

procedure TD3SaveGame.WriteString(const AValue: AnsiString);
begin
  WriteInt(Length(AValue));
  if AValue <> '' then
    Write(PAnsiChar(AValue)^, Length(AValue));
end;

procedure TD3SaveGame.WriteVec2(const AValue: TIdVec2);
begin
  WriteFloat(AValue.X);
  WriteFloat(AValue.Y);
end;

procedure TD3SaveGame.WriteVec3(const AValue: TIdVec3);
begin
  WriteFloat(AValue.X);
  WriteFloat(AValue.Y);
  WriteFloat(AValue.Z);
end;

procedure TD3SaveGame.WriteGeoVec3(const AValue: TGeoVec3);
begin
  WriteFloat(AValue.X);
  WriteFloat(AValue.Y);
  WriteFloat(AValue.Z);
end;

procedure TD3SaveGame.WriteVec4(const AValue: TIdVec4);
begin
  WriteFloat(AValue.X);
  WriteFloat(AValue.Y);
  WriteFloat(AValue.Z);
  WriteFloat(AValue.W);
end;

procedure TD3SaveGame.WriteVec6(const AValue: TIdVec6);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AValue.P) do
    WriteFloat(AValue.P[LIndex]);
end;

procedure TD3SaveGame.WriteWinding(const APoints: TArray<TIdVec5>);
var
  LIndex: Integer;
begin
  WriteInt(Length(APoints));
  for LIndex := 0 to High(APoints) do
  begin
    WriteFloat(APoints[LIndex].X);
    WriteFloat(APoints[LIndex].Y);
    WriteFloat(APoints[LIndex].Z);
    WriteFloat(APoints[LIndex].S);
    WriteFloat(APoints[LIndex].T);
  end;
end;

procedure TD3SaveGame.WriteBounds(const AValue: TGeoBounds);
begin
  WriteGeoVec3(AValue.Mins);
  WriteGeoVec3(AValue.Maxs);
end;

procedure TD3SaveGame.WriteMat3(const AValue: TIdMat3);
var
  LRow: Integer;
begin
  for LRow := 0 to 2 do
    WriteVec3(AValue.Rows[LRow]);
end;

procedure TD3SaveGame.WriteGeoMat3(const AValue: TGeoMat3);
var
  LRow: Integer;
begin
  for LRow := 0 to 2 do
    WriteGeoVec3(AValue.Rows[LRow]);
end;

procedure TD3SaveGame.WriteAngles(const AValue: TIdAngles);
begin
  WriteFloat(AValue.Pitch);
  WriteFloat(AValue.Yaw);
  WriteFloat(AValue.Roll);
end;

procedure TD3SaveGame.WriteObject(const AObject: TObject);
var
  LIndex: Integer;
begin
  LIndex := FObjects.IndexOf(AObject);
  if LIndex < 0 then
  begin
    if Assigned(FDebugPrint) then
      FDebugPrint(SObjectNotFound);
    // the NULL index
    LIndex := 0;
  end;
  WriteInt(LIndex);
end;

procedure TD3SaveGame.WriteStaticObject(const AObject: TObject);
begin
  FClasses.SaveObject(AObject, Self);
end;

procedure TD3SaveGame.WriteDict(const ADict: TIdDict);
var
  LIndex: Integer;
  LPair: TIdKeyValue;
begin
  if not Assigned(ADict) then
  begin
    WriteInt(-1);
    Exit;
  end;
  WriteInt(ADict.GetNumKeyVals);
  for LIndex := 0 to ADict.GetNumKeyVals - 1 do
  begin
    ADict.TryGetKeyVal(LIndex, LPair);
    WriteString(LPair.Key);
    WriteString(LPair.Value);
  end;
end;

procedure TD3SaveGame.WriteMaterial(const AName: AnsiString);
begin
  WriteString(AName);
end;

procedure TD3SaveGame.WriteUsercmd(const AValue: TD3Usercmd);
begin
  WriteInt(AValue.GameFrame);
  WriteInt(AValue.GameTime);
  WriteInt(AValue.DuplicateCount);
  WriteByte(AValue.Buttons);
  WriteSignedChar(AValue.ForwardMove);
  WriteSignedChar(AValue.RightMove);
  WriteSignedChar(AValue.UpMove);
  WriteShort(AValue.Angles[0]);
  WriteShort(AValue.Angles[1]);
  WriteShort(AValue.Angles[2]);
  WriteShort(AValue.Mx);
  WriteShort(AValue.My);
  WriteSignedChar(AValue.Impulse);
  WriteByte(AValue.Flags);
  WriteInt(AValue.Sequence);
end;

procedure TD3SaveGame.WriteContactInfo(const AValue: TContactInfo);
begin
  WriteInt(Ord(AValue.ContactType));
  WriteGeoVec3(AValue.Point);
  WriteGeoVec3(AValue.Normal);
  WriteFloat(AValue.Dist);
  WriteInt(AValue.Contents);
  if Assigned(AValue.Material) then
    WriteMaterial(AnsiString(AValue.Material.Name))
  else
    WriteMaterial('');
  WriteInt(AValue.ModelFeature);
  WriteInt(AValue.TrmFeature);
  WriteInt(AValue.EntityNum);
  WriteInt(AValue.Id);
end;

procedure TD3SaveGame.WriteTrace(const AValue: TCollisionTrace);
begin
  WriteFloat(AValue.Fraction);
  WriteGeoVec3(AValue.EndPos);
  WriteGeoMat3(AValue.EndAxis);
  WriteContactInfo(AValue.C);
end;

procedure TD3SaveGame.WriteTraceModel(const AValue: TTraceModel);
const
  // the padding of the win32 native structs
  CPadding: array[0..2] of Byte = (0, 0, 0);
var
  LIndex: Integer;
  LEdge: Integer;
begin
  WriteInt(Ord(AValue.Kind));
  WriteInt(AValue.NumVerts);
  for LIndex := 0 to MAX_TRACEMODEL_VERTS - 1 do
    WriteGeoVec3(AValue.Verts[LIndex]);
  WriteInt(AValue.NumEdges);
  for LIndex := 0 to MAX_TRACEMODEL_EDGES do
  begin
    WriteInt(AValue.Edges[LIndex].V[0]);
    WriteInt(AValue.Edges[LIndex].V[1]);
    WriteGeoVec3(AValue.Edges[LIndex].Normal);
  end;
  WriteInt(AValue.NumPolys);
  for LIndex := 0 to MAX_TRACEMODEL_POLYS - 1 do
  begin
    WriteGeoVec3(AValue.Polys[LIndex].Normal);
    WriteFloat(AValue.Polys[LIndex].Dist);
    WriteBounds(AValue.Polys[LIndex].Bounds);
    WriteInt(AValue.Polys[LIndex].NumEdges);
    for LEdge := 0 to MAX_TRACEMODEL_POLYEDGES - 1 do
      WriteInt(AValue.Polys[LIndex].Edges[LEdge]);
  end;
  WriteGeoVec3(AValue.Offset);
  WriteBounds(AValue.Bounds);
  WriteBool(AValue.IsConvex);
  Write(CPadding, SizeOf(CPadding));
end;

procedure TD3SaveGame.WriteBuildNumber(const AValue: Integer);
begin
  WriteInt(D3_BUILD_NUMBER);
end;

procedure TD3SaveGame.AddObject(const AObject: TObject);
begin
  if FObjects.IndexOf(AObject) < 0 then
    FObjects.Add(AObject);
end;

procedure TD3SaveGame.WriteObjectList;
var
  LIndex: Integer;
begin
  WriteInt(FObjects.Count - 1);
  for LIndex := 1 to FObjects.Count - 1 do
    WriteString(FClasses.GetClassname(FObjects[LIndex]));
end;

procedure TD3SaveGame.Close;
var
  LIndex: Integer;
begin
  if Assigned(FSharedState) then
    FSharedState.Save(Self);
  for LIndex := 1 to FObjects.Count - 1 do
    FClasses.SaveObject(FObjects[LIndex], Self);
  FObjects.Clear;
end;

end.
