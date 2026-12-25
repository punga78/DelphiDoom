{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore - patches of Quake III Arena: interfaces               }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MathCore.Patch.Intf;

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Patch.Types;

type
  /// <summary>
  ///   A subdivided patch (srfGridMesh_t): a grid of Width x Height vertices, row by row
  ///   (index = Row * Width + Column), with the LOD error of every column and row and the
  ///   bounds the renderer culls with.
  /// </summary>
  IPatchGrid = interface
    ['{6B1D8C2E-4A57-4F0B-9C3A-17E5D0A2B4C1}']
    /// <summary>Returns the number of columns of the grid.</summary>
    function GetWidth: Integer;
    /// <summary>Returns the number of rows of the grid.</summary>
    function GetHeight: Integer;
    /// <summary>Returns the vertex at AIndex, counted row by row (Row * Width + Column).</summary>
    function GetVertex(const AIndex: Integer): TPatchVertex;
    /// <summary>Returns the LOD error of the column AIndex.</summary>
    function GetWidthLodError(const AIndex: Integer): Single;
    /// <summary>Returns the LOD error of the row AIndex.</summary>
    function GetHeightLodError(const AIndex: Integer): Single;
    /// <summary>Returns the minimum corner of the bounding box of the grid vertices.</summary>
    function GetBoundsMin: TIdVec3;
    /// <summary>Returns the maximum corner of the bounding box of the grid vertices.</summary>
    function GetBoundsMax: TIdVec3;
    /// <summary>Returns the center of the bounding box, used as the local origin of the grid.</summary>
    function GetLocalOrigin: TIdVec3;
    /// <summary>Returns the distance from the local origin to the minimum corner of the bounds.</summary>
    function GetMeshRadius: Single;
    /// <summary>Returns the point the LOD distance is measured from.</summary>
    function GetLodOrigin: TIdVec3;
    /// <summary>Returns the radius used for the LOD.</summary>
    function GetLodRadius: Single;
    /// <summary>Sets the point the LOD distance is measured from.</summary>
    procedure SetLodOrigin(const AValue: TIdVec3);
    /// <summary>Sets the radius used for the LOD.</summary>
    procedure SetLodRadius(const AValue: Single);
    /// <summary>Changes the error of a column (R_FixSharedVertexLodError of tr_bsp.c does)</summary>
    procedure SetWidthLodError(const AIndex: Integer; const AValue: Single);
    /// <summary>Changes the error of a row</summary>
    procedure SetHeightLodError(const AIndex: Integer; const AValue: Single);
    /// <summary>The number of columns</summary>
    property Width: Integer read GetWidth;
    /// <summary>The number of rows</summary>
    property Height: Integer read GetHeight;
    /// <summary>The vertex at Row * Width + Column</summary>
    property Vertices[const AIndex: Integer]: TPatchVertex read GetVertex;
    /// <summary>The error of each column (widthLodError)</summary>
    property WidthLodError[const AIndex: Integer]: Single read GetWidthLodError;
    /// <summary>The error of each row (heightLodError)</summary>
    property HeightLodError[const AIndex: Integer]: Single read GetHeightLodError;
    /// <summary>Minimum corner of the bounding box of the vertices.</summary>
    property BoundsMin: TIdVec3 read GetBoundsMin;
    /// <summary>Maximum corner of the bounding box of the vertices.</summary>
    property BoundsMax: TIdVec3 read GetBoundsMax;
    /// <summary>Center of the bounding box of the vertices.</summary>
    property LocalOrigin: TIdVec3 read GetLocalOrigin;
    /// <summary>Distance from the local origin to the corners of the bounding box.</summary>
    property MeshRadius: Single read GetMeshRadius;
    /// <summary>
    /// Center that the LOD is measured from; it starts equal to the local origin and the renderer
    /// can change it.
    /// </summary>
    property LodOrigin: TIdVec3 read GetLodOrigin write SetLodOrigin;
    /// <summary>
    /// Radius used for the LOD; it starts equal to the mesh radius and can be changed.
    /// </summary>
    property LodRadius: Single read GetLodRadius write SetLodRadius;
  end;

  /// <summary>R_SubdividePatchToGrid: turns the control points of a patch into a grid</summary>
  IPatchSubdivider = interface
    ['{0F3A92D7-5C18-4E6B-8D41-B2A76C9E3F05}']
    /// <summary>
    ///   Subdivides a biquadratic patch (AWidth x AHeight control points, both odd, from 3 to
    ///   MAX_PATCH_SIZE, row by row) according to the maximum error of the subdivider
    /// </summary>
    function SubdividePatchToGrid(const AWidth, AHeight: Integer;
      const APoints: TArray<TPatchVertex>): IPatchGrid;
  end;

  /// <summary>R_GridInsertColumn and R_GridInsertRow: add a column or a row to a grid</summary>
  IPatchGridEditor = interface
    ['{C4E8157A-93B2-4D06-A7F9-5E0B1D2C8A36}']
    /// <summary>
    ///   Inserts a column before AColumn (1 to Width - 1) with the interpolated vertices and the
    ///   position APoint in row ARow; nil when the grid has MAX_GRID_SIZE columns already
    /// </summary>
    function InsertColumn(const AGrid: IPatchGrid; const AColumn, ARow: Integer;
      const APoint: TIdVec3; const ALodError: Single): IPatchGrid;
    /// <summary>Same for a row: before ARow (1 to Height - 1), position APoint in column AColumn</summary>
    function InsertRow(const AGrid: IPatchGrid; const ARow, AColumn: Integer;
      const APoint: TIdVec3; const ALodError: Single): IPatchGrid;
  end;

implementation

end.
