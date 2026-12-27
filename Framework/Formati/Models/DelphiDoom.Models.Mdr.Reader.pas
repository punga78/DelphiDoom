{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: the reader }
{  (R_LoadMDR of renderergl1\tr_model.c). Based on ioquake3, itself based on   }
{  the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software,   }
{  Inc. and the ioquake3 contributors. This unit is derived from that source   }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Reader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf, DelphiDoom.Models.MdrReader.Intf;

type
  /// <summary>
  ///   R_LoadMDR. The C copies the file into a block of ofsEnd bytes (enlarged for compressed frames) laid out its own
  ///   way, and refuses the file when the copy would not fit: the reader keeps the place the C would have reached in
  ///   that block and makes the same checks in the same order, with the unsigned arithmetic of the first one.
  ///   Compressed bones are uncompressed while reading, surface names are lowercased, shaders are names
  /// </summary>
  /// <remarks>
  ///   Checks that the C does not make (it reads outside the file or, later, outside the model): every block read is
  ///   inside the file (mleOutOfFile), an ofsEnd below zero (the C asks the hunk for a negative size), the bone of a
  ///   weight or of a tag and the vertexes of a triangle name something (mleBadIndex). The bone references of the
  ///   surfaces are not read (the C does not copy them either). No state
  /// </remarks>
  TMdrReader = class(TInterfacedObject, IMdrReader)
  strict private
    const
      // the sizes of the structures of the block of the C (sizeof of qfiles.h)
      HeaderSize = 104;
      FrameSize = 104;
      FrameNameSize = 16;
      BoneSize = 48;
      CompressedBoneSize = 24;
      LodSize = 12;
      SurfaceSize = 168;
      VertexSize = 44;
      VertexHeaderSize = 24;
      WeightSize = 20;
      TriangleSize = 12;
      TagSize = 36;
    class procedure Fail(AReason: TMdrLoadError; const AName: AnsiString); static;
    class procedure CheckRange(const AData: TBytes; AOffset, ASize: Int64; const AName: AnsiString); static;
    class function CopyName(const AChars: array of AnsiChar; ASize: Integer): AnsiString; static;
    class function LowerAscii(const AText: AnsiString): AnsiString; static;
    class function ReadFrames(const AData: TBytes; const AHeader: TMdrFileHeader;
      const AName: AnsiString): TArray<TMdrFrame>; static;
    class function ReadSurface(const AData: TBytes; AStart: Int64; ANumBones, ASize: Integer; var APlace: Int64;
      const AName: AnsiString): TMdrSurface; static;
    class function ReadTags(const AData: TBytes; const AHeader: TMdrFileHeader; ASize: Integer; APlace: Int64;
      const AName: AnsiString): TArray<TMdrTag>; static;
  public
    /// <inheritdoc/>
    function Read(const AData: TBytes; const AName: AnsiString): IMdrModel;
  end;

implementation

uses
  DelphiDoom.Models.Mdr.Model, DelphiDoom.Models.Mdr.BoneDecompressor;

resourcestring
  SMdrVersion = 'R_LoadMDR: %s has wrong version';
  SMdrFileSize = 'R_LoadMDR: Header of %s is broken. Wrong filesize declared!';
  SMdrStructure = 'R_LoadMDR: %s has broken structure.';
  SMdrNoFrames = 'R_LoadMDR: %s has no frames';
  SMdrVertexes = 'R_LoadMDR: %s has more than 999 verts on a surface';
  SMdrTriangles = 'R_LoadMDR: %s has more than 1999 triangles on a surface';
  SMdrOutOfFile = 'R_LoadMDR: %s has a block outside the file';
  SMdrBadIndex = 'R_LoadMDR: %s has a bone or a vertex number that names nothing';

class procedure TMdrReader.Fail(AReason: TMdrLoadError; const AName: AnsiString);
const
  MESSAGES: array[TMdrLoadError] of PResStringRec = (@SMdrVersion, @SMdrFileSize, @SMdrStructure, @SMdrNoFrames,
    @SMdrVertexes, @SMdrTriangles, @SMdrOutOfFile, @SMdrBadIndex);
begin
  raise EMdrException.CreateReason(AReason, Format(LoadResString(MESSAGES[AReason]), [string(AName)]));
end;

class procedure TMdrReader.CheckRange(const AData: TBytes; AOffset, ASize: Int64; const AName: AnsiString);
begin
  if (AOffset < 0) or (ASize < 0) or (AOffset + ASize > Length(AData)) then
    Fail(mleOutOfFile, AName);
end;

class function TMdrReader.CopyName(const AChars: array of AnsiChar; ASize: Integer): AnsiString;
var
  LLength: Integer;
begin
  // Q_strncpyz( dest, src, size ): at most size - 1 characters, up to the first NUL
  LLength := 0;
  while (LLength < ASize - 1) and (AChars[LLength] <> #0) do
    Inc(LLength);
  SetString(Result, PAnsiChar(@AChars[0]), LLength);
end;

class function TMdrReader.LowerAscii(const AText: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  // Q_strlwr: tolower of the C locale, only A to Z change
  Result := AText;
  UniqueString(Result);
  for LIndex := 1 to Length(Result) do
    if Result[LIndex] in ['A'..'Z'] then
      Result[LIndex] := AnsiChar(Ord(Result[LIndex]) + 32);
end;

class function TMdrReader.ReadFrames(const AData: TBytes; const AHeader: TMdrFileHeader;
  const AName: AnsiString): TArray<TMdrFrame>;
var
  LIndex, LBone: Integer;
  LAt, LStride: Int64;
  LFrameHeader: TMdrFileFrameHeader;
  LNameChars: array[0..FrameNameSize - 1] of AnsiChar;
  LComp: TMdrCompressedBone;
  LMatrix: TMdrBoneMatrix;
begin
  if AHeader.OfsFrames < 0 then
  begin
    LAt := -Int64(AHeader.OfsFrames);
    LStride := SizeOf(TMdrFileFrameHeader) + Int64(AHeader.NumBones) * CompressedBoneSize;
  end
  else
  begin
    LAt := AHeader.OfsFrames;
    LStride := SizeOf(TMdrFileFrameHeader) + FrameNameSize + Int64(AHeader.NumBones) * BoneSize;
  end;
  CheckRange(AData, LAt, Int64(AHeader.NumFrames) * LStride, AName);
  SetLength(Result, AHeader.NumFrames);
  for LIndex := 0 to AHeader.NumFrames - 1 do
  begin
    Move(AData[NativeInt(LAt)], LFrameHeader, SizeOf(LFrameHeader));
    Result[LIndex].BoundsMin := LFrameHeader.BoundsMin;
    Result[LIndex].BoundsMax := LFrameHeader.BoundsMax;
    Result[LIndex].LocalOrigin := LFrameHeader.LocalOrigin;
    Result[LIndex].Radius := LFrameHeader.Radius;
    SetLength(Result[LIndex].Bones, AHeader.NumBones * MDR_BONE_FLOATS);
    if AHeader.OfsFrames < 0 then
    begin
      // no name supplied in the compressed version
      Result[LIndex].Name := '';
      for LBone := 0 to AHeader.NumBones - 1 do
      begin
        Move(AData[NativeInt(LAt) + SizeOf(LFrameHeader) + LBone * CompressedBoneSize], LComp, SizeOf(LComp));
        TMdrBoneDecompressor.UnCompress(LComp, LMatrix);
        Move(LMatrix, Result[LIndex].Bones[LBone * MDR_BONE_FLOATS], SizeOf(LMatrix));
      end;
    end
    else
    begin
      Move(AData[NativeInt(LAt) + SizeOf(LFrameHeader)], LNameChars, SizeOf(LNameChars));
      Result[LIndex].Name := CopyName(LNameChars, FrameNameSize);
      if AHeader.NumBones > 0 then
        Move(AData[NativeInt(LAt) + SizeOf(LFrameHeader) + FrameNameSize], Result[LIndex].Bones[0],
          AHeader.NumBones * BoneSize);
    end;
    Inc(LAt, LStride);
  end;
end;

class function TMdrReader.ReadSurface(const AData: TBytes; AStart: Int64; ANumBones, ASize: Integer;
  var APlace: Int64; const AName: AnsiString): TMdrSurface;
var
  LSurface: TMdrFileSurface;
  LVertex: TMdrFileVertex;
  LWeight: TMdrFileWeight;
  LIndex, LWeightIndex, LTotal: Integer;
  LAt: Int64;
begin
  // the result of a record function can be the variable of the call before: its arrays would be shared
  Result := Default(TMdrSurface);
  // simple bounds check of the block of the C, then the source
  if APlace + SurfaceSize > ASize then
    Fail(mleStructure, AName);
  CheckRange(AData, AStart, SizeOf(LSurface), AName);
  Move(AData[NativeInt(AStart)], LSurface, SizeOf(LSurface));
  Result.Name := CopyName(LSurface.Name, MDR_MAX_PATH);
  Result.Shader := CopyName(LSurface.Shader, MDR_MAX_PATH);
  if LSurface.NumVerts >= MDR_SHADER_MAX_VERTEXES then
    Fail(mleVertexes, AName);
  if LSurface.NumTriangles * 3 >= MDR_SHADER_MAX_INDEXES then
    Fail(mleTriangles, AName);
  // lowercase the surface name so skin compares are faster
  Result.Name := LowerAscii(Result.Name);
  Inc(APlace, SurfaceSize);

  LAt := AStart + LSurface.OfsVerts;
  if LSurface.NumVerts > 0 then
  begin
    SetLength(Result.Vertexes, LSurface.NumVerts);
    SetLength(Result.Weights, LSurface.NumVerts);
  end;
  LTotal := 0;
  for LIndex := 0 to LSurface.NumVerts - 1 do
  begin
    CheckRange(AData, LAt, SizeOf(LVertex), AName);
    Move(AData[NativeInt(LAt)], LVertex, SizeOf(LVertex));
    if (LVertex.NumWeights < 0) or (APlace + VertexSize + (Int64(LVertex.NumWeights) - 1) * WeightSize > ASize) then
      Fail(mleStructure, AName);
    Inc(LAt, SizeOf(LVertex));
    CheckRange(AData, LAt, Int64(LVertex.NumWeights) * WeightSize, AName);
    Result.Vertexes[LIndex].Normal := LVertex.Normal;
    Result.Vertexes[LIndex].S := LVertex.TexCoords[0];
    Result.Vertexes[LIndex].T := LVertex.TexCoords[1];
    Result.Vertexes[LIndex].FirstWeight := LTotal;
    Result.Vertexes[LIndex].NumWeights := LVertex.NumWeights;
    if LTotal + LVertex.NumWeights > Length(Result.Weights) then
      SetLength(Result.Weights, (LTotal + LVertex.NumWeights) * 2);
    for LWeightIndex := LTotal to LTotal + LVertex.NumWeights - 1 do
    begin
      Move(AData[NativeInt(LAt)], LWeight, SizeOf(LWeight));
      if (LWeight.BoneIndex < 0) or (LWeight.BoneIndex >= ANumBones) then
        Fail(mleBadIndex, AName);
      Result.Weights[LWeightIndex].BoneIndex := LWeight.BoneIndex;
      Result.Weights[LWeightIndex].BoneWeight := LWeight.BoneWeight;
      Result.Weights[LWeightIndex].Offset := LWeight.Offset;
      Inc(LAt, SizeOf(LWeight));
    end;
    Inc(LTotal, LVertex.NumWeights);
    Inc(APlace, VertexHeaderSize + Int64(LVertex.NumWeights) * WeightSize);
  end;
  SetLength(Result.Weights, LTotal);

  if (LSurface.NumTriangles < 0) or (APlace + Int64(LSurface.NumTriangles) * TriangleSize > ASize) then
    Fail(mleStructure, AName);
  LAt := AStart + LSurface.OfsTriangles;
  CheckRange(AData, LAt, Int64(LSurface.NumTriangles) * TriangleSize, AName);
  SetLength(Result.Triangles, LSurface.NumTriangles * 3);
  if LSurface.NumTriangles > 0 then
    Move(AData[NativeInt(LAt)], Result.Triangles[0], LSurface.NumTriangles * TriangleSize);
  for LIndex := 0 to High(Result.Triangles) do
    if (Result.Triangles[LIndex] < 0) or (Result.Triangles[LIndex] >= LSurface.NumVerts) then
      Fail(mleBadIndex, AName);
  Inc(APlace, Int64(LSurface.NumTriangles) * TriangleSize);
end;

class function TMdrReader.ReadTags(const AData: TBytes; const AHeader: TMdrFileHeader; ASize: Integer;
  APlace: Int64; const AName: AnsiString): TArray<TMdrTag>;
var
  LIndex: Integer;
  LTag: TMdrFileTag;
  LAt: Int64;
begin
  if (AHeader.NumTags < 0) or (APlace + Int64(AHeader.NumTags) * TagSize > ASize) then
    Fail(mleStructure, AName);
  LAt := AHeader.OfsTags;
  CheckRange(AData, LAt, Int64(AHeader.NumTags) * SizeOf(LTag), AName);
  SetLength(Result, AHeader.NumTags);
  for LIndex := 0 to AHeader.NumTags - 1 do
  begin
    Move(AData[NativeInt(LAt)], LTag, SizeOf(LTag));
    if (LTag.BoneIndex < 0) or (LTag.BoneIndex >= AHeader.NumBones) then
      Fail(mleBadIndex, AName);
    Result[LIndex].BoneIndex := LTag.BoneIndex;
    Result[LIndex].Name := CopyName(LTag.Name, MDR_TAG_NAME_SIZE);
    Inc(LAt, SizeOf(LTag));
  end;
end;

function TMdrReader.Read(const AData: TBytes; const AName: AnsiString): IMdrModel;
var
  LHeader: TMdrFileHeader;
  LSize, LLod, LSurface: Integer;
  LNeeded: Cardinal;
  LPlace, LLodStart, LSurfaceStart: Int64;
  LFileLod: TMdrFileLod;
  LFileSurface: TMdrFileSurface;
  LFrames: TArray<TMdrFrame>;
  LLods: TArray<TMdrLod>;
begin
  CheckRange(AData, 0, SizeOf(LHeader), AName);
  Move(AData[0], LHeader, SizeOf(LHeader));
  if LHeader.Version <> MDR_VERSION then
    Fail(mleVersion, AName);
  LSize := LHeader.OfsEnd;
  if LSize > Length(AData) then
    Fail(mleFileSize, AName);
  // the C asks the hunk for a negative size
  if LSize < 0 then
    Fail(mleStructure, AName);
  // compressed bones: the block of the C is larger by the names and the uncompressed bones (size_t arithmetic)
  if LHeader.OfsFrames < 0 then
  begin
    LSize := Integer(Cardinal(LSize) + Cardinal(LHeader.NumFrames) * Cardinal(FrameNameSize));
    LSize := Integer(Cardinal(LSize) + Cardinal(LHeader.NumFrames * LHeader.NumBones) *
      Cardinal(BoneSize - CompressedBoneSize));
  end;
  // simple bounds check: sizeof(*mdr) + numFrames * (sizeof(*frame) + (numBones - 1) * sizeof(*frame->bones)), all
  // of it size_t, against size as unsigned
  LNeeded := Cardinal(HeaderSize) + Cardinal(LHeader.NumFrames) * (Cardinal(FrameSize) +
    Cardinal(LHeader.NumBones - 1) * Cardinal(BoneSize));
  if (LHeader.NumBones < 0) or (LNeeded > Cardinal(LSize)) then
    Fail(mleStructure, AName);
  if LHeader.NumFrames < 1 then
    Fail(mleNoFrames, AName);
  LFrames := ReadFrames(AData, LHeader, AName);

  // the frames end where the levels of detail of the block of the C start
  LPlace := HeaderSize + Int64(LHeader.NumFrames) * (FrameSize - BoneSize + Int64(LHeader.NumBones) * BoneSize);
  if LHeader.NumLods > 0 then
    SetLength(LLods, LHeader.NumLods);
  LLodStart := LHeader.OfsLods;
  for LLod := 0 to LHeader.NumLods - 1 do
  begin
    if LPlace + LodSize > LSize then
      Fail(mleStructure, AName);
    CheckRange(AData, LLodStart, SizeOf(LFileLod), AName);
    Move(AData[NativeInt(LLodStart)], LFileLod, SizeOf(LFileLod));
    Inc(LPlace, LodSize);
    if LFileLod.NumSurfaces > 0 then
      SetLength(LLods[LLod].Surfaces, LFileLod.NumSurfaces);
    LSurfaceStart := LLodStart + LFileLod.OfsSurfaces;
    for LSurface := 0 to LFileLod.NumSurfaces - 1 do
    begin
      LLods[LLod].Surfaces[LSurface] := ReadSurface(AData, LSurfaceStart, LHeader.NumBones, LSize, LPlace, AName);
      Move(AData[NativeInt(LSurfaceStart)], LFileSurface, SizeOf(LFileSurface));
      LSurfaceStart := LSurfaceStart + LFileSurface.OfsEnd;
    end;
    LLodStart := LLodStart + LFileLod.OfsEnd;
  end;
  Result := TMdrModel.Create(CopyName(LHeader.Name, MDR_MAX_PATH), LHeader.NumBones, LHeader.NumLods, LFrames, LLods,
    ReadTags(AData, LHeader, LSize, LPlace, AName));
end;

end.
