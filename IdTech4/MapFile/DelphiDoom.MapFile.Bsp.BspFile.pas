{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - the BSP of Quake III Arena: the model        }
{                                                                              }
{  Written for this library (the original keeps the lumps as pointers into     }
{  the file buffer). Based on the Quake III Arena GPL Source Code (id          }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Bsp.BspFile;

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.MapFile.Bsp.Intf, DelphiDoom.MapFile.Bsp.Types;

type
  /// <summary>
  ///   The lumps of a BSP file, decoded from their bytes. The records are packed with the layout of
  ///   the file (little endian, as every machine the engine runs on); the constructor expects
  ///   lumps that the reader has already checked (a length that is a multiple of the record).
  /// </summary>
  TBspFile = class(TInterfacedObject, IBspFile)
  strict private
    FVersion: Integer;
    FLumps: array[0..HEADER_LUMPS - 1] of TBspLump;
    FLumpData: array[0..HEADER_LUMPS - 1] of TBytes;
    FEntityText: AnsiString;
    FShaders: TArray<TBspShader>;
    FPlanes: TArray<TBspPlane>;
    FNodes: TArray<TBspNode>;
    FLeafs: TArray<TBspLeaf>;
    FLeafSurfaces: TArray<Integer>;
    FLeafBrushes: TArray<Integer>;
    FModels: TArray<TBspModel>;
    FBrushes: TArray<TBspBrush>;
    FBrushSides: TArray<TBspBrushSide>;
    FDrawVerts: TArray<TBspDrawVert>;
    FDrawIndexes: TArray<Integer>;
    FFogs: TArray<TBspFog>;
    FSurfaces: TArray<TBspSurface>;
    FNumClusters: Integer;
    FClusterBytes: Integer;
    FVisibility: TBytes;
    class function Decode<T: record>(const ABytes: TBytes): TArray<T>; static;
    class function NameOf(const AChars: array of AnsiChar): AnsiString; static;
  public
    /// <summary>
    ///   Decodes the lump bytes into the record arrays: the entity text up to its first NUL, the shaders,
    ///   planes, nodes, leafs, models, brushes, sides, vertices, indexes, fogs and surfaces, and the two
    ///   integers of the visibility lump. A lump whose length is not a multiple of its record drops the
    ///   incomplete tail (the reader checks the lengths before).
    /// </summary>
    /// <param name="ALumpData">the bytes of each lump, in the order of the header (17 entries)</param>
    constructor Create(const AHeader: TBspHeader; const ALumpData: array of TBytes);
    /// <summary>
    ///   The version number of the file header (46 for the engine this was made for, <c>BSP_VERSION</c>).
    /// </summary>
    function GetVersion: Integer;
    /// <summary>
    ///   The header entry of one lump (offset and length in the file); <c>AIndex</c> is one of the LUMP_
    ///   constants, which must be in 0..16.
    /// </summary>
    function GetLump(const AIndex: Integer): TBspLump;
    /// <summary>
    ///   The raw bytes of one lump, as read from the file; <c>AIndex</c> is one of the LUMP_ constants, which
    ///   must be in 0..16; an empty array means the lump has length 0.
    /// </summary>
    function GetLumpData(const AIndex: Integer): TBytes;
    /// <summary>The entity text (key/value pairs of the map entities) cut at the first NUL byte.</summary>
    function GetEntityText: AnsiString;
    /// <summary>
    ///   The records of the shaders lump (<c>dshader_t</c>: name, surface flags, content flags); surfaces and
    ///   brushes refer to them by index.
    /// </summary>
    function GetShaders: TArray<TBspShader>;
    /// <summary>
    ///   The records of the planes lump (<c>dplane_t</c>: normal and distance); nodes and brush sides refer
    ///   to them by index.
    /// </summary>
    function GetPlanes: TArray<TBspPlane>;
    /// <summary>
    ///   The records of the nodes lump (<c>dnode_t</c>): a plane, two children (a negative child is -(leaf +
    ///   1)) and an integer box.
    /// </summary>
    function GetNodes: TArray<TBspNode>;
    /// <summary>
    ///   The records of the leafs lump (<c>dleaf_t</c>): cluster, area, integer box and the runs in the leaf
    ///   surface and leaf brush lists.
    /// </summary>
    function GetLeafs: TArray<TBspLeaf>;
    /// <summary>
    ///   The leaf-surface list: surface numbers that the leafs select with <c>FirstLeafSurface</c> and
    ///   <c>NumLeafSurfaces</c>.
    /// </summary>
    function GetLeafSurfaces: TArray<Integer>;
    /// <summary>
    ///   The leaf-brush list: brush numbers that the leafs select with <c>FirstLeafBrush</c> and
    ///   <c>NumLeafBrushes</c>.
    /// </summary>
    function GetLeafBrushes: TArray<Integer>;
    /// <summary>
    ///   The records of the models lump (<c>dmodel_t</c>): the world model (index 0) and the submodels, each
    ///   with a box and runs of surfaces and brushes.
    /// </summary>
    function GetModels: TArray<TBspModel>;
    /// <summary>
    ///   The records of the brushes lump (<c>dbrush_t</c>): a run of brush sides and the shader that gives
    ///   its contents.
    /// </summary>
    function GetBrushes: TArray<TBspBrush>;
    /// <summary>
    ///   The records of the brush sides lump (<c>dbrushside_t</c>): the plane number and the shader number of
    ///   each side.
    /// </summary>
    function GetBrushSides: TArray<TBspBrushSide>;
    /// <summary>
    ///   The vertices of the draw-vertex lump (<c>drawVert_t</c>: position, texture and lightmap coordinates,
    ///   normal, colour).
    /// </summary>
    function GetDrawVerts: TArray<TBspDrawVert>;
    /// <summary>
    ///   The draw-index lump: vertex numbers, relative to the first vertex of a surface, that make up the
    ///   triangles.
    /// </summary>
    function GetDrawIndexes: TArray<Integer>;
    /// <summary>The records of the fogs lump (<c>dfog_t</c>: shader name, brush number and visible side).</summary>
    function GetFogs: TArray<TBspFog>;
    /// <summary>
    ///   The records of the surfaces lump (<c>dsurface_t</c>): type, shader, fog, runs in the vertex and
    ///   index lists, lightmap placement and patch size.
    /// </summary>
    function GetSurfaces: TArray<TBspSurface>;
    /// <summary>
    ///   The lightmap lump as it is in the file: the images one after the other, 128 x 128 x 3 bytes each.
    /// </summary>
    function GetLightmaps: TBytes;
    /// <summary>The light grid lump as it is in the file, 8 bytes per cell; its size is not checked here.</summary>
    function GetLightGrid: TBytes;
    /// <summary>
    ///   The cluster count, the first integer of the visibility lump; 0 if the lump has fewer than 8 bytes.
    /// </summary>
    function GetNumClusters: Integer;
    /// <summary>
    ///   The size in bytes of the visibility row of one cluster, the second integer of the visibility lump; 0
    ///   if the lump is shorter than 8 bytes.
    /// </summary>
    function GetClusterBytes: Integer;
    /// <summary>
    ///   The visibility bit rows that follow the two header integers (<c>NumClusters</c> rows of
    ///   <c>ClusterBytes</c> bytes); empty if the lump is shorter than 8 bytes.
    /// </summary>
    function GetVisibility: TBytes;
    /// <summary>
    ///   The name of a shader record, cut at the first NUL of its 64-character field. <c>AIndex</c> must be a
    ///   valid index into <c>Shaders</c>.
    /// </summary>
    function ShaderName(const AIndex: Integer): AnsiString;
    /// <summary>
    ///   The shader name of a fog record, cut at the first NUL of its 64-character field. <c>AIndex</c> must
    ///   be a valid index into <c>Fogs</c>.
    /// </summary>
    function FogShaderName(const AIndex: Integer): AnsiString;
    /// <summary>
    ///   How many whole lightmaps the lump holds (its length div 49152); a partial image at the end is not
    ///   counted.
    /// </summary>
    function LightmapCount: Integer;
  end;

implementation

{ TBspFile }

constructor TBspFile.Create(const AHeader: TBspHeader; const ALumpData: array of TBytes);
var
  LIndex, LLength: Integer;
  LEntities: TBytes;
begin
  inherited Create;
  FVersion := AHeader.Version;
  for LIndex := 0 to HEADER_LUMPS - 1 do
  begin
    FLumps[LIndex] := AHeader.Lumps[LIndex];
    FLumpData[LIndex] := ALumpData[LIndex];
  end;

  // the entity string of the engine ends at the first NUL
  LEntities := FLumpData[LUMP_ENTITIES];
  LLength := 0;
  while (LLength < Length(LEntities)) and (LEntities[LLength] <> 0) do
    Inc(LLength);
  SetLength(FEntityText, LLength);
  if LLength > 0 then
    Move(LEntities[0], FEntityText[1], LLength);

  FShaders := Decode<TBspShader>(FLumpData[LUMP_SHADERS]);
  FPlanes := Decode<TBspPlane>(FLumpData[LUMP_PLANES]);
  FNodes := Decode<TBspNode>(FLumpData[LUMP_NODES]);
  FLeafs := Decode<TBspLeaf>(FLumpData[LUMP_LEAFS]);
  FLeafSurfaces := Decode<Integer>(FLumpData[LUMP_LEAFSURFACES]);
  FLeafBrushes := Decode<Integer>(FLumpData[LUMP_LEAFBRUSHES]);
  FModels := Decode<TBspModel>(FLumpData[LUMP_MODELS]);
  FBrushes := Decode<TBspBrush>(FLumpData[LUMP_BRUSHES]);
  FBrushSides := Decode<TBspBrushSide>(FLumpData[LUMP_BRUSHSIDES]);
  FDrawVerts := Decode<TBspDrawVert>(FLumpData[LUMP_DRAWVERTS]);
  FDrawIndexes := Decode<Integer>(FLumpData[LUMP_DRAWINDEXES]);
  FFogs := Decode<TBspFog>(FLumpData[LUMP_FOGS]);
  FSurfaces := Decode<TBspSurface>(FLumpData[LUMP_SURFACES]);

  // R_LoadVisibility: two integers and the rows; an empty lump means "no visibility"
  LLength := Length(FLumpData[LUMP_VISIBILITY]);
  if LLength >= 8 then
  begin
    Move(FLumpData[LUMP_VISIBILITY][0], FNumClusters, 4);
    Move(FLumpData[LUMP_VISIBILITY][4], FClusterBytes, 4);
    SetLength(FVisibility, LLength - 8);
    if LLength > 8 then
      Move(FLumpData[LUMP_VISIBILITY][8], FVisibility[0], LLength - 8);
  end;
end;

class function TBspFile.Decode<T>(const ABytes: TBytes): TArray<T>;
var
  LCount: Integer;
begin
  LCount := Length(ABytes) div SizeOf(T);
  SetLength(Result, LCount);
  if LCount > 0 then
    Move(ABytes[0], Result[0], LCount * SizeOf(T));
end;

class function TBspFile.NameOf(const AChars: array of AnsiChar): AnsiString;
var
  LLength: Integer;
begin
  LLength := 0;
  while (LLength < Length(AChars)) and (AChars[LLength] <> #0) do
    Inc(LLength);
  SetLength(Result, LLength);
  if LLength > 0 then
    Move(AChars[0], Result[1], LLength);
end;

function TBspFile.GetVersion: Integer;
begin
  Result := FVersion;
end;

function TBspFile.GetLump(const AIndex: Integer): TBspLump;
begin
  Result := FLumps[AIndex];
end;

function TBspFile.GetLumpData(const AIndex: Integer): TBytes;
begin
  Result := FLumpData[AIndex];
end;

function TBspFile.GetEntityText: AnsiString;
begin
  Result := FEntityText;
end;

function TBspFile.GetShaders: TArray<TBspShader>;
begin
  Result := FShaders;
end;

function TBspFile.GetPlanes: TArray<TBspPlane>;
begin
  Result := FPlanes;
end;

function TBspFile.GetNodes: TArray<TBspNode>;
begin
  Result := FNodes;
end;

function TBspFile.GetLeafs: TArray<TBspLeaf>;
begin
  Result := FLeafs;
end;

function TBspFile.GetLeafSurfaces: TArray<Integer>;
begin
  Result := FLeafSurfaces;
end;

function TBspFile.GetLeafBrushes: TArray<Integer>;
begin
  Result := FLeafBrushes;
end;

function TBspFile.GetModels: TArray<TBspModel>;
begin
  Result := FModels;
end;

function TBspFile.GetBrushes: TArray<TBspBrush>;
begin
  Result := FBrushes;
end;

function TBspFile.GetBrushSides: TArray<TBspBrushSide>;
begin
  Result := FBrushSides;
end;

function TBspFile.GetDrawVerts: TArray<TBspDrawVert>;
begin
  Result := FDrawVerts;
end;

function TBspFile.GetDrawIndexes: TArray<Integer>;
begin
  Result := FDrawIndexes;
end;

function TBspFile.GetFogs: TArray<TBspFog>;
begin
  Result := FFogs;
end;

function TBspFile.GetSurfaces: TArray<TBspSurface>;
begin
  Result := FSurfaces;
end;

function TBspFile.GetLightmaps: TBytes;
begin
  Result := FLumpData[LUMP_LIGHTMAPS];
end;

function TBspFile.GetLightGrid: TBytes;
begin
  Result := FLumpData[LUMP_LIGHTGRID];
end;

function TBspFile.GetNumClusters: Integer;
begin
  Result := FNumClusters;
end;

function TBspFile.GetClusterBytes: Integer;
begin
  Result := FClusterBytes;
end;

function TBspFile.GetVisibility: TBytes;
begin
  Result := FVisibility;
end;

function TBspFile.ShaderName(const AIndex: Integer): AnsiString;
begin
  Result := NameOf(FShaders[AIndex].Shader);
end;

function TBspFile.FogShaderName(const AIndex: Integer): AnsiString;
begin
  Result := NameOf(FFogs[AIndex].Shader);
end;

function TBspFile.LightmapCount: Integer;
begin
  Result := Length(FLumpData[LUMP_LIGHTMAPS]) div BSP_LIGHTMAP_BYTES;
end;

end.
