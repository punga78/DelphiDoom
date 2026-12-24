{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: the reader             }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Reader;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Intf,
  DelphiDoom.Models.Md4Reader.Intf;

type
  /// <summary>
  ///   R_LoadMD4: surface names are lowercased, shaders are names. Where the C trusts the counts and offsets of the
  ///   file the reader checks them. The bone names, the bone references and ofsHeader of the surfaces are not read
  ///   (the renderer of the C uses only ofsHeader, which points at the header). No state
  /// </summary>
  TMd4Reader = class(TInterfacedObject, IMd4Reader)
  strict private
    const
      HeaderSize = 100;
      SurfaceSize = 168;
      FrameHeaderSize = 40;
      BoneSize = MD4_BONE_FLOATS * 4;
      VertexSize = 24;
      WeightSize = 20;
      LodSize = 12;
    class procedure CheckRange(const AData: TBytes; AOffset, ASize: Int64; const AWhat: string); static;
    class function ReadInt(const AData: TBytes; AOffset: Int64): Integer; static;
    class function ReadFloat(const AData: TBytes; AOffset: Int64): Single; static;
    class function ReadVector(const AData: TBytes; AOffset: Int64): TMd4Vector; static;
    class function ReadName(const AData: TBytes; AOffset: Int64): AnsiString; static;
    class function ReadFrames(const AData: TBytes; ACount, ABones: Integer;
      AOffset: Int64): TArray<TMd4Frame>; static;
    class function ReadSurface(const AData: TBytes; AStart: Int64; ABones: Integer;
      out ANext: Int64): TMd4Surface; static;
  public
    /// <inheritdoc/>
    function Read(const AData: TBytes; const AName: AnsiString): IMd4Model;
  end;

implementation

uses
  DelphiDoom.Models.Md4.Model;

resourcestring
  SMd4Range = 'MD4: %s leaves the file (offset %d, size %d)';
  SMd4Version = 'MD4: wrong version (%d should be %d)';
  SMd4Count = 'MD4: bad %s (%d)';

class procedure TMd4Reader.CheckRange(const AData: TBytes; AOffset, ASize: Int64; const AWhat: string);
begin
  if (AOffset < 0) or (ASize < 0) or (AOffset + ASize > Length(AData)) then
    raise EMd4Exception.CreateResFmt(@SMd4Range, [AWhat, AOffset, ASize]);
end;

class function TMd4Reader.ReadInt(const AData: TBytes; AOffset: Int64): Integer;
begin
  Move(AData[NativeInt(AOffset)], Result, SizeOf(Result));
end;

class function TMd4Reader.ReadFloat(const AData: TBytes; AOffset: Int64): Single;
begin
  Move(AData[NativeInt(AOffset)], Result, SizeOf(Result));
end;

class function TMd4Reader.ReadVector(const AData: TBytes; AOffset: Int64): TMd4Vector;
begin
  Move(AData[NativeInt(AOffset)], Result, SizeOf(Result));
end;

class function TMd4Reader.ReadName(const AData: TBytes; AOffset: Int64): AnsiString;
var
  LLength: Integer;
begin
  LLength := 0;
  while (LLength < MD4_MAX_PATH) and (AData[NativeInt(AOffset) + LLength] <> 0) do
    Inc(LLength);
  SetString(Result, PAnsiChar(@AData[NativeInt(AOffset)]), LLength);
end;

class function TMd4Reader.ReadFrames(const AData: TBytes; ACount, ABones: Integer;
  AOffset: Int64): TArray<TMd4Frame>;
var
  LIndex, LFloat: Integer;
  LStart, LFrameSize: Int64;
begin
  LFrameSize := FrameHeaderSize + ABones * BoneSize;
  CheckRange(AData, AOffset, ACount * LFrameSize, 'frames');
  SetLength(Result, ACount);
  for LIndex := 0 to ACount - 1 do
  begin
    LStart := AOffset + LIndex * LFrameSize;
    Result[LIndex].BoundsMin := ReadVector(AData, LStart);
    Result[LIndex].BoundsMax := ReadVector(AData, LStart + 12);
    Result[LIndex].LocalOrigin := ReadVector(AData, LStart + 24);
    Result[LIndex].Radius := ReadFloat(AData, LStart + 36);
    SetLength(Result[LIndex].Bones, ABones * MD4_BONE_FLOATS);
    for LFloat := 0 to High(Result[LIndex].Bones) do
      Result[LIndex].Bones[LFloat] := ReadFloat(AData, LStart + FrameHeaderSize + LFloat * 4);
  end;
end;

class function TMd4Reader.ReadSurface(const AData: TBytes; AStart: Int64; ABones: Integer;
  out ANext: Int64): TMd4Surface;
var
  LNumVerts, LNumTriangles, LIndex, LWeight, LNumWeights, LTotal: Integer;
  LAt, LOffset: Int64;
begin
  CheckRange(AData, AStart, SurfaceSize, 'surface');
  Result.Name := AnsiString(LowerCase(string(ReadName(AData, AStart + 4))));
  Result.Shader := ReadName(AData, AStart + 68);
  LNumVerts := ReadInt(AData, AStart + 140);
  LNumTriangles := ReadInt(AData, AStart + 148);
  if (LNumVerts < 0) or (LNumVerts > MD4_SHADER_MAX_VERTEXES) then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of vertexes', LNumVerts]);
  if (LNumTriangles < 0) or (LNumTriangles > MD4_SHADER_MAX_INDEXES div 3) then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of triangles', LNumTriangles]);
  ANext := ReadInt(AData, AStart + 164);
  if ANext < SurfaceSize then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['end of the surface', ANext]);
  ANext := AStart + ANext;

  LOffset := AStart + ReadInt(AData, AStart + 152);
  CheckRange(AData, LOffset, LNumTriangles * 12, 'triangles');
  SetLength(Result.Triangles, LNumTriangles * 3);
  for LIndex := 0 to High(Result.Triangles) do
  begin
    Result.Triangles[LIndex] := ReadInt(AData, LOffset + LIndex * 4);
    if (Result.Triangles[LIndex] < 0) or (Result.Triangles[LIndex] >= LNumVerts) then
      raise EMd4Exception.CreateResFmt(@SMd4Count, ['vertex of a triangle', Result.Triangles[LIndex]]);
  end;

  LAt := AStart + ReadInt(AData, AStart + 144);
  SetLength(Result.Vertexes, LNumVerts);
  SetLength(Result.Weights, LNumVerts);
  LTotal := 0;
  for LIndex := 0 to LNumVerts - 1 do
  begin
    CheckRange(AData, LAt, VertexSize, 'vertex');
    Result.Vertexes[LIndex].Normal := ReadVector(AData, LAt);
    Result.Vertexes[LIndex].S := ReadFloat(AData, LAt + 12);
    Result.Vertexes[LIndex].T := ReadFloat(AData, LAt + 16);
    LNumWeights := ReadInt(AData, LAt + 20);
    Inc(LAt, VertexSize);
    CheckRange(AData, LAt, Int64(LNumWeights) * WeightSize, 'weights');
    Result.Vertexes[LIndex].FirstWeight := LTotal;
    Result.Vertexes[LIndex].NumWeights := LNumWeights;
    if LTotal + LNumWeights > Length(Result.Weights) then
      SetLength(Result.Weights, (LTotal + LNumWeights) * 2);
    for LWeight := LTotal to LTotal + LNumWeights - 1 do
    begin
      Result.Weights[LWeight].BoneIndex := ReadInt(AData, LAt);
      if (Result.Weights[LWeight].BoneIndex < 0) or (Result.Weights[LWeight].BoneIndex >= ABones) then
        raise EMd4Exception.CreateResFmt(@SMd4Count, ['bone of a weight', Result.Weights[LWeight].BoneIndex]);
      Result.Weights[LWeight].BoneWeight := ReadFloat(AData, LAt + 4);
      Result.Weights[LWeight].Offset := ReadVector(AData, LAt + 8);
      Inc(LAt, WeightSize);
    end;
    Inc(LTotal, LNumWeights);
  end;
  SetLength(Result.Weights, LTotal);
end;

function TMd4Reader.Read(const AData: TBytes; const AName: AnsiString): IMd4Model;
var
  LVersion, LNumFrames, LNumBones, LNumLods, LLod, LSurface, LNumSurfaces: Integer;
  LLodStart, LSurfaceStart, LNext: Int64;
  LFrames: TArray<TMd4Frame>;
  LLods: TArray<TMd4Lod>;
begin
  CheckRange(AData, 0, HeaderSize, 'header');
  LVersion := ReadInt(AData, 4);
  if LVersion <> MD4_VERSION then
    raise EMd4Exception.CreateResFmt(@SMd4Version, [LVersion, MD4_VERSION]);
  LNumFrames := ReadInt(AData, 72);
  LNumBones := ReadInt(AData, 76);
  LNumLods := ReadInt(AData, 88);
  if (LNumFrames < 1) or (LNumFrames > Length(AData) div FrameHeaderSize) then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of frames', LNumFrames]);
  if (LNumBones < 0) or (LNumBones > MD4_MAX_BONES) then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of bones', LNumBones]);
  if (LNumLods < 1) or (LNumLods > Length(AData) div LodSize) then
    raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of levels of detail', LNumLods]);
  LFrames := ReadFrames(AData, LNumFrames, LNumBones, ReadInt(AData, 84));
  SetLength(LLods, LNumLods);
  LLodStart := ReadInt(AData, 92);
  for LLod := 0 to LNumLods - 1 do
  begin
    CheckRange(AData, LLodStart, LodSize, 'level of detail');
    LNumSurfaces := ReadInt(AData, LLodStart);
    if (LNumSurfaces < 0) or (LNumSurfaces > Length(AData) div SurfaceSize) then
      raise EMd4Exception.CreateResFmt(@SMd4Count, ['number of surfaces', LNumSurfaces]);
    SetLength(LLods[LLod].Surfaces, LNumSurfaces);
    LSurfaceStart := LLodStart + ReadInt(AData, LLodStart + 4);
    for LSurface := 0 to LNumSurfaces - 1 do
    begin
      LLods[LLod].Surfaces[LSurface] := ReadSurface(AData, LSurfaceStart, LNumBones, LNext);
      LSurfaceStart := LNext;
    end;
    LLodStart := LLodStart + ReadInt(AData, LLodStart + 8);
  end;
  Result := TMd4Model.Create(string(AName), LNumBones, LFrames, LLods);
end;

end.
