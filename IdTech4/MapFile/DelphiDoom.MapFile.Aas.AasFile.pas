{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - the model of an .aas file                    }
{                                                                              }
{  Model of the data of idAASFile / idAASFileLocal (AASFile.h,                 }
{  AASFile_local.h) Doom 3 GPL Source Code. Based on the Doom 3 GPL Source     }
{  Code (id Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax      }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Aas.AasFile;

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane,
  DelphiDoom.MapFile.Aas.Types, DelphiDoom.MapFile.Aas.Area, DelphiDoom.MapFile.Aas.Settings;

type
  /// <summary>
  ///   The navigation file of the AI: planes, vertices, edges, faces and areas (the polygons that
  ///   bound the areas, through the edge index and the face index), the BSP tree of the areas,
  ///   the portals and clusters, and the settings it was built with. Index 0 of the lists is a
  ///   dummy in a file written by the compiler (edge 0, face 0, ...): the model keeps the lists
  ///   as the file has them. The areas and the settings belong to the file
  /// </summary>
  TAasFile = class
  strict private
    FName: AnsiString;
    FCrc: Cardinal;
    FPlanes: TArray<TGeoPlane>;
    FVertices: TArray<TGeoVec3>;
    FEdges: TArray<TAasEdge>;
    FEdgeIndex: TArray<Integer>;
    FFaces: TArray<TAasFace>;
    FFaceIndex: TArray<Integer>;
    FAreas: TObjectList<TAasArea>;
    FNodes: TArray<TAasNode>;
    FPortals: TArray<TAasPortal>;
    FPortalIndex: TArray<Integer>;
    FClusters: TArray<TAasCluster>;
    FSettings: TAasSettings;
  public
    /// <summary>
    ///   Creates an empty file model with no planes, vertices or areas and default settings; the file owns
    ///   the areas list and the settings object.
    /// </summary>
    /// @
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   The name the file was read from or written to (the path given to the reader or writer), empty for a
    ///   model that was built in memory.
    /// </summary>
    /// @
    property Name: AnsiString read FName write FName;
    /// <summary>The CRC of the map file the AAS was built from (GetCRC)</summary>
    property Crc: Cardinal read FCrc write FCrc;
    /// <summary>
    ///   The planes of the file (<c>aasPlane_t</c>); faces and tree nodes refer to them by index.
    /// </summary>
    /// @
    property Planes: TArray<TGeoPlane> read FPlanes write FPlanes;
    /// <summary>
    ///   The vertex positions in world units; edges refer to them by index (a negative edge number uses the
    ///   edge reversed).
    /// </summary>
    /// @
    property Vertices: TArray<TGeoVec3> read FVertices write FVertices;
    /// <summary>
    ///   The edges (<c>aasEdge_t</c>), each a pair of indices into <c>Vertices</c>.
    /// </summary>
    /// @
    property Edges: TArray<TAasEdge> read FEdges write FEdges;
    /// <summary>
    ///   The edge index: the ordered edge numbers that bound each face (<c>FirstEdge</c> and <c>NumEdges</c>
    ///   of a face select a run). A negative value means the edge is walked in reverse.
    /// </summary>
    /// @
    property EdgeIndex: TArray<Integer> read FEdgeIndex write FEdgeIndex;
    /// <summary>
    ///   The faces (<c>aasFace_t</c>), each with a plane, flags and a run of the edge index.
    /// </summary>
    /// @
    property Faces: TArray<TAasFace> read FFaces write FFaces;
    /// <summary>
    ///   The face index: the ordered face numbers that bound each area (<c>FirstFace</c> and <c>NumFaces</c>
    ///   of an area select a run). A negative value means the face is used flipped.
    /// </summary>
    /// @
    property FaceIndex: TArray<Integer> read FFaceIndex write FFaceIndex;
    /// <summary>
    ///   The areas of the file; the list owns them. Read-only: fill it with <c>Areas.Add</c>.
    /// </summary>
    /// @
    property Areas: TObjectList<TAasArea> read FAreas;
    /// <summary>
    ///   The nodes of the BSP tree that partitions the areas (<c>aasNode_t</c>); a negative child is an area,
    ///   0 means solid.
    /// </summary>
    /// @
    property Nodes: TArray<TAasNode> read FNodes write FNodes;
    /// <summary>
    ///   The portals that connect two clusters (<c>aasPortal_t</c>).
    /// </summary>
    /// @
    property Portals: TArray<TAasPortal> read FPortals write FPortals;
    /// <summary>
    ///   The portal index: the portal numbers that belong to each cluster (a run selected by
    ///   <c>FirstPortal</c> and <c>NumPortals</c> of the cluster).
    /// </summary>
    /// @
    property PortalIndex: TArray<Integer> read FPortalIndex write FPortalIndex;
    /// <summary>
    ///   The clusters, groups of areas separated by portals (<c>aasCluster_t</c>).
    /// </summary>
    /// @
    property Clusters: TArray<TAasCluster> read FClusters write FClusters;
    /// <summary>
    ///   The settings the file was built with (<c>idAASSettings</c>); owned by the file and never nil.
    /// </summary>
    /// @
    property Settings: TAasSettings read FSettings;
    /// <summary>
    ///   Number of planes (<c>Length(Planes)</c>).
    /// </summary>
    /// @
    function NumPlanes: Integer;
    /// <summary>
    ///   Number of vertices (<c>Length(Vertices)</c>).
    /// </summary>
    /// @
    function NumVertices: Integer;
    /// <summary>
    ///   Number of edges, including the dummy edge 0 of a compiled file.
    /// </summary>
    /// @
    function NumEdges: Integer;
    /// <summary>
    ///   Number of faces, including the dummy face 0 of a compiled file.
    /// </summary>
    /// @
    function NumFaces: Integer;
    /// <summary>
    ///   Number of areas (<c>Areas.Count</c>).
    /// </summary>
    /// @
    function NumAreas: Integer;
    /// <summary>
    ///   Number of tree nodes (<c>Length(Nodes)</c>).
    /// </summary>
    /// @
    function NumNodes: Integer;
    /// <summary>
    ///   Number of portals (<c>Length(Portals)</c>).
    /// </summary>
    /// @
    function NumPortals: Integer;
    /// <summary>
    ///   Number of clusters (<c>Length(Clusters)</c>).
    /// </summary>
    /// @
    function NumClusters: Integer;
    /// <summary>The reachabilities of all the areas (NumReachabilities)</summary>
    function NumReachabilities: Integer;
  end;

implementation

{ TAasFile }

constructor TAasFile.Create;
begin
  inherited Create;
  FAreas := TObjectList<TAasArea>.Create(True);
  FSettings := TAasSettings.Create;
end;

destructor TAasFile.Destroy;
begin
  FSettings.Free;
  FAreas.Free;
  inherited Destroy;
end;

function TAasFile.NumPlanes: Integer;
begin
  Result := Length(FPlanes);
end;

function TAasFile.NumVertices: Integer;
begin
  Result := Length(FVertices);
end;

function TAasFile.NumEdges: Integer;
begin
  Result := Length(FEdges);
end;

function TAasFile.NumFaces: Integer;
begin
  Result := Length(FFaces);
end;

function TAasFile.NumAreas: Integer;
begin
  Result := FAreas.Count;
end;

function TAasFile.NumNodes: Integer;
begin
  Result := Length(FNodes);
end;

function TAasFile.NumPortals: Integer;
begin
  Result := Length(FPortals);
end;

function TAasFile.NumClusters: Integer;
begin
  Result := Length(FClusters);
end;

function TAasFile.NumReachabilities: Integer;
var
  LArea: TAasArea;
begin
  Result := 0;
  for LArea in FAreas do
    Inc(Result, LArea.Reach.Count);
end;

end.
