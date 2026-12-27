{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - the BSP of Quake III Arena: contracts        }
{                                                                              }
{  Written for this library (the original reads the lumps in tr_bsp.c and      }
{  cm_load.c). Based on the Quake III Arena GPL Source Code (id Software).     }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Bsp.Intf;

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.MathCore.Patch.Intf,
  DelphiDoom.MapFile.Bsp.Types, DelphiDoom.MapFile.Bsp.RenderTypes;

type
  /// <summary>
  ///   A BSP file that was read: the 17 lumps as arrays of records (a lump is empty when its
  ///   length is 0). The arrays are shared with the file: do not change them.
  /// </summary>
  IBspFile = interface
    ['{7A41C0D2-3E58-4B9A-A6F1-0D52E8B7C913}']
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
    /// <summary>The name in a shader or fog record (up to the first NUL)</summary>
    function ShaderName(const AIndex: Integer): AnsiString;
    /// <summary>
    ///   The name in a fog record (up to the first NUL); <c>AIndex</c> must be a valid index into <c>Fogs</c>.
    /// </summary>
    function FogShaderName(const AIndex: Integer): AnsiString;
    /// <summary>The number of lightmaps (the lump length divided by 128 x 128 x 3)</summary>
    function LightmapCount: Integer;
    /// <summary>
    ///   The version number of the file header (46 for the Quake 3 Arena files this reader accepts, see
    ///   <c>BSP_VERSION</c>).
    /// </summary>
    property Version: Integer read GetVersion;
    /// <summary>The header entry of lump AIndex (LUMP_ENTITIES ... LUMP_VISIBILITY)</summary>
    property Lumps[const AIndex: Integer]: TBspLump read GetLump;
    /// <summary>The bytes of lump AIndex as they are in the file</summary>
    property LumpData[const AIndex: Integer]: TBytes read GetLumpData;
    /// <summary>The entities lump up to the first NUL: key/value text, see TBspEntityReader</summary>
    property EntityText: AnsiString read GetEntityText;
    /// <summary>
    ///   The shader records (name, surface flags, content flags); brushes, brush sides and surfaces refer to
    ///   them by index.
    /// </summary>
    property Shaders: TArray<TBspShader> read GetShaders;
    /// <summary>The plane records (normal and distance); nodes and brush sides refer to them by index.</summary>
    property Planes: TArray<TBspPlane> read GetPlanes;
    /// <summary>
    ///   The inner nodes of the tree: a plane, two children (a negative child is -(leaf + 1)) and an integer
    ///   box.
    /// </summary>
    property Nodes: TArray<TBspNode> read GetNodes;
    /// <summary>
    ///   The leafs of the tree: cluster, area, integer box and the runs they select in <c>LeafSurfaces</c>
    ///   and <c>LeafBrushes</c>.
    /// </summary>
    property Leafs: TArray<TBspLeaf> read GetLeafs;
    /// <summary>
    ///   The list of surface numbers that the leafs select with <c>FirstLeafSurface</c> and
    ///   <c>NumLeafSurfaces</c>.
    /// </summary>
    property LeafSurfaces: TArray<Integer> read GetLeafSurfaces;
    /// <summary>
    ///   The list of brush numbers that the leafs select with <c>FirstLeafBrush</c> and <c>NumLeafBrushes</c>.
    /// </summary>
    property LeafBrushes: TArray<Integer> read GetLeafBrushes;
    /// <summary>
    ///   The models: index 0 is the world, the others are the submodels (doors, platforms); each has a box
    ///   and runs of surfaces and brushes.
    /// </summary>
    property Models: TArray<TBspModel> read GetModels;
    /// <summary>
    ///   The brushes: a run in <c>BrushSides</c> and the shader that gives the contents of the brush.
    /// </summary>
    property Brushes: TArray<TBspBrush> read GetBrushes;
    /// <summary>The brush sides: for each the plane number and the shader number.</summary>
    property BrushSides: TArray<TBspBrushSide> read GetBrushSides;
    /// <summary>
    ///   The vertices of the drawn surfaces: position, texture and lightmap coordinates, normal and colour.
    /// </summary>
    property DrawVerts: TArray<TBspDrawVert> read GetDrawVerts;
    /// <summary>
    ///   The triangle indexes of the drawn surfaces, relative to the first vertex of the surface that uses
    ///   them.
    /// </summary>
    property DrawIndexes: TArray<Integer> read GetDrawIndexes;
    /// <summary>The fog volumes: shader name, brush number and visible side.</summary>
    property Fogs: TArray<TBspFog> read GetFogs;
    /// <summary>
    ///   The drawn surfaces: type (planar, patch, triangle soup, flare), shader, fog, runs in
    ///   <c>DrawVerts</c> and <c>DrawIndexes</c>, lightmap placement and the patch size.
    /// </summary>
    property Surfaces: TArray<TBspSurface> read GetSurfaces;
    /// <summary>The lightmaps, 49152 bytes each, one after the other</summary>
    property Lightmaps: TBytes read GetLightmaps;
    /// <summary>The light grid, 8 bytes per cell (the size is not checked here: the renderer does it)</summary>
    property LightGrid: TBytes read GetLightGrid;
    /// <summary>The first integer of the visibility lump (0 if the lump is empty)</summary>
    property NumClusters: Integer read GetNumClusters;
    /// <summary>The second integer of the visibility lump: the bytes of the row of a cluster</summary>
    property ClusterBytes: Integer read GetClusterBytes;
    /// <summary>The bit rows that follow the two integers (empty if the lump is empty)</summary>
    property Visibility: TBytes read GetVisibility;
  end;

  /// <summary>Turns the bytes of a .bsp file into the model</summary>
  IBspReader = interface
    ['{2C93E6B8-5D07-4F1A-8B34-9E0A71D5C246}']
    /// <summary>
    ///   Reads a file through the file system of the reader; nil if there is no such file.
    ///   A file that is not valid raises EBspFileException
    /// </summary>
    function Parse(const AFileName: AnsiString): IBspFile;
    /// <summary>Reads a file that is already in memory; the name is only used in the messages</summary>
    function ParseBytes(const AData: TBytes; const AName: AnsiString): IBspFile;
  end;

  /// <summary>
  ///   Checks that the references between the lumps stay inside them (the checks the engine
  ///   does here and there while it loads, and those whose absence makes it read out of its
  ///   arrays). The messages name the lump and the index.
  /// </summary>
  IBspValidator = interface
    ['{91D5B3F0-6A2C-4E78-A1D4-3B8F07C5E912}']
    /// <summary>Empty when the file is consistent</summary>
    function Validate(const AFile: IBspFile): TArray<string>;
  end;

  /// <summary>R_StitchAllPatches and R_StitchPatches of tr_bsp.c</summary>
  IBspPatchStitcher = interface
    ['{5E08A7C1-B49D-4D36-8F52-C1A6D3E07B84}']
    /// <summary>
    ///   Stitches the grids of the same LOD group until no more cracks are found (a grid in a
    ///   slot is replaced by the grid with the column or row added; nil slots are not grids).
    ///   Returns the number of stitches
    /// </summary>
    function StitchAll(var AGrids: TArray<IPatchGrid>): Integer;
    /// <summary>
    ///   R_StitchPatches: looks for a missing vertex on the edge of the second grid that the
    ///   first one has, and adds it to the second (replacing it in its slot); True if it did
    /// </summary>
    function StitchPair(var AGrids: TArray<IPatchGrid>; const AFirst, ASecond: Integer): Boolean;
  end;

  /// <summary>R_FixSharedVertexLodError of tr_bsp.c</summary>
  IBspLodFixer = interface
    ['{B3F714D9-0C85-4A2E-96D1-7E4A2058C3B6}']
    /// <summary>
    ///   Gives the vertices that two grids of a group share the same LOD error (the errors of
    ///   the grids are changed in place)
    /// </summary>
    procedure Fix(const AGrids: TArray<IPatchGrid>);
  end;

  /// <summary>
  ///   The patch part of R_LoadSurfaces: ParseMesh for every patch surface, then the
  ///   stitching and the LOD fix
  /// </summary>
  IBspPatchLoader = interface
    ['{D8A25E63-4F17-4B90-A3C8-26E1B7F5094D}']
    /// <summary>
    ///   One entry per surface: the grid for a patch that is drawn, nil for any other surface
    ///   and for a patch with SURF_NODRAW
    /// </summary>
    function LoadGrids(const AFile: IBspFile): TArray<IPatchGrid>;
    /// <summary>The stitches done by the last LoadGrids</summary>
    function GetStitchCount: Integer;
    /// <summary>The number of stitches the last <c>LoadGrids</c> made; 0 before any call.</summary>
    property StitchCount: Integer read GetStitchCount;
  end;

  /// <summary>R_LoadLightmaps of tr_bsp.c, without OpenGL: the images as bytes</summary>
  IBspLightmapLoader = interface
    ['{6F2A93B4-1D7E-4C58-B0A6-8E35D4C1F7A2}']
    /// <summary>
    ///   The number of lightmaps the renderer makes for a lump of this length: the length over
    ///   128 x 128 x 3, and 2 if that is 1 (the "maps with only one lightmap turn up
    ///   fullbright" hack of the original)
    /// </summary>
    function LightmapCount(const ALumpLength: Integer): Integer;
    /// <summary>
    ///   The lightmaps as RGBA images of 128 x 128 (65536 bytes each): every texel is shifted
    ///   by <c>AShift</c> bits (r_mapOverBrightBits - overbrightBits, see TBspColorShift) and has
    ///   alpha 255. The original reads the second lightmap of the one-lightmap hack from
    ///   beyond the lump; here it comes from zero bytes. A partial lightmap at the end of the
    ///   lump is ignored. An empty lump gives no image
    /// </summary>
    function Load(const ALightmaps: TBytes; const AShift: Integer): TArray<TBytes>;
  end;

  /// <summary>R_LoadLightGrid of tr_bsp.c</summary>
  IBspLightGridLoader = interface
    ['{0C84E5A7-93B2-4F1D-A6D8-5B3E7092C4F1}']
    /// <summary>
    ///   Works out the cells of the grid from the bounds of model 0 and the size of a cell
    ///   (the "gridsize" of the worldspawn, 64 64 128 if there is none) and takes the lump if
    ///   it has 8 bytes for each cell, with the colours shifted; otherwise <c>Data</c> is empty
    ///   and the log gets "WARNING: light grid mismatch". A size that is not positive is an
    ///   EBspFileException (the original divides by it)
    /// </summary>
    function Load(const AWorldBounds: TGeoBounds; const AGridSize: TIdVec3; const ALump: TBytes;
      const AShift: Integer): TBspLightGrid;
  end;

  /// <summary>R_LoadNodesAndLeafs and R_SetParent of tr_bsp.c</summary>
  IBspTreeLoader = interface
    ['{A7D3F091-5E26-4B84-9C1A-30E8B6D2F457}']
    /// <summary>
    ///   Builds the array of nodes and leafs and chains the parents. A child that is not a node
    ///   (a positive number past the nodes) or not a leaf (past the leafs), a plane past
    ///   <c>APlaneCount</c> and a node with two parents are EBspFileException
    /// </summary>
    function Load(const ANodes: TArray<TBspNode>; const ALeafs: TArray<TBspLeaf>;
      const APlaneCount: Integer): TBspRenderTree;
  end;

  /// <summary>ParseFace of tr_bsp.c: a planar surface</summary>
  IBspFaceLoader = interface
    ['{4D1B7E92-A06C-4F35-8E21-C9B3D70A5F18}']
    /// <summary>
    ///   The face of a surface of type MST_PLANAR: the vertices at FirstVert (the first 64 only,
    ///   with a warning and the default shader if there are more) with the colour shifted, the
    ///   indexes at FirstIndex, and the plane taken from the third lightmap vector. A shader
    ///   number outside AShaderCount, or vertices or indexes outside the arrays, are an
    ///   EBspFileException
    /// </summary>
    function Parse(const ASurface: TBspSurface; const AVerts: TArray<TBspDrawVert>;
      const AIndexes: TArray<Integer>; const AShaderCount: Integer): TBspFaceSurface;
  end;

  /// <summary>ParseTriSurf of tr_bsp.c: a triangle soup</summary>
  IBspTriangleLoader = interface
    ['{8F36C0A4-1B97-4D5E-92A8-6E47B1D3C025}']
    /// <summary>
    ///   The vertices with the colour shifted, their bounds and the indexes; an index outside
    ///   the vertices is an EBspFileException ("Bad index in triangle surface")
    /// </summary>
    function Parse(const ASurface: TBspSurface; const AVerts: TArray<TBspDrawVert>;
      const AIndexes: TArray<Integer>; const AShaderCount: Integer): TBspTriangleSurface;
  end;

  /// <summary>ParseFlare of tr_bsp.c: a flare</summary>
  IBspFlareLoader = interface
    ['{2E84A5D7-C3F1-4096-B7DA-50E9F18C6B32}']
    /// <summary>The origin, the colour and the normal, taken from the lightmap fields of the surface</summary>
    function Parse(const ASurface: TBspSurface; const AShaderCount: Integer): TBspFlareSurface;
  end;

  /// <summary>R_LoadVisibility of tr_bsp.c</summary>
  IBspVisibilityLoader = interface
    ['{B1C7F530-6A82-4E9D-A04B-D3752E96F8C1}']
    /// <summary>
    ///   The "no visibility" row for the clusters the tree has, then, if the lump is not empty,
    ///   the cluster count and row size of the lump and its rows. The result is the same as
    ///   the visibility of IBspFile (and of the collision model of the engine, which the
    ///   renderer shares as tr.externalVisData). A lump of 1 to 7 bytes is an EBspFileException
    /// </summary>
    function Load(const ALump: TBytes; const ATreeClusters: Integer): TBspVisibility;
    /// <summary>
    ///   The same from a file that was read: the cluster count, the row size and the rows are those of
    ///   <c>IBspFile</c> (the array is shared, not copied: it is what the collision model of the engine keeps too),
    ///   only the "novis" row is new
    /// </summary>
    function LoadFromFile(const AFile: IBspFile; const ATreeClusters: Integer): TBspVisibility;
  end;

  /// <summary>Turns the model back into the bytes of a .bsp file</summary>
  IBspWriter = interface
    ['{3B90D6C2-E4A1-4875-8F27-D1C5A09E6B38}']
    /// <summary>
    ///   The file the way the compilers write it: the header with the identifier and version
    ///   46, the 17 lumps in order each padded to 4 bytes. The entities lump is the text with
    ///   its NUL; the visibility lump is the two integers and the rows (empty if the file has
    ///   no clusters). The lump lengths are those of the arrays, not those of the header of
    ///   the file that was read
    /// </summary>
    function ToBytes(const AFile: IBspFile): TBytes;
    /// <summary>Writes the bytes into the file system; False if it cannot</summary>
    function Write(const AFile: IBspFile; const AFileName: AnsiString): Boolean;
  end;

implementation

end.
