{******************************************************************************}
{                                                                              }
{  DelphiDoom: AAS library - TAasFile, an AAS file that was read               }
{                                                                              }
{  Replaces the arrays of aasworld (be_aas_def.h). Based on the Quake III      }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Aas.AasFile;

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Aas.Types, DelphiDoom.Aas.Intf, DelphiDoom.Aas.Editor.Intf,
  DelphiDoom.Aas.Reach.Intf;

type
  /// <summary>The lumps of an AAS file; made by TAasReader, or by a test that builds a world</summary>
  TAasFile = class(TInterfacedObject, IAasFile, IAasFileEditor, IAasReachabilityEditor)
  strict private
    FData: TAasFileData;
    class function Raw(const ASource: Pointer; const ASize: Integer): TBytes; static;
  public
    /// <summary>Wraps the lumps already read (header and the 14 arrays); the arrays are kept, not copied</summary>
    constructor Create(const AData: TAasFileData);
    /// <summary>The version of the file (4 or 5) taken from the header</summary>
    function GetVersion: Integer;
    /// <summary>The checksum of the BSP the file was built for, taken from the header</summary>
    function GetBspChecksum: Integer;
    /// <summary>The header as stored, with the version 5 scrambling already undone</summary>
    function GetHeader: TAasFileHeader;
    /// <summary>The bounding box lump (one entry per presence type); the array is shared with the file</summary>
    function GetBBoxes: TArray<TAasBBox>;
    /// <summary>The vertex lump; the array is shared with the file</summary>
    function GetVertexes: TArray<TVec3>;
    /// <summary>The plane lump; the array is shared with the file</summary>
    function GetPlanes: TArray<TAasPlane>;
    /// <summary>The edge lump (index 0 is a dummy); the array is shared with the file</summary>
    function GetEdges: TArray<TAasEdge>;
    /// <summary>
    ///   The edge index lump (signed edge numbers used by the faces); the array is shared with the file
    /// </summary>
    function GetEdgeIndex: TArray<Integer>;
    /// <summary>The face lump (index 0 is a dummy); the array is shared with the file</summary>
    function GetFaces: TArray<TAasFace>;
    /// <summary>
    ///   The face index lump (signed face numbers used by the areas); the array is shared with the file
    /// </summary>
    function GetFaceIndex: TArray<Integer>;
    /// <summary>The area lump (index 0 is a dummy); the array is shared with the file</summary>
    function GetAreas: TArray<TAasArea>;
    /// <summary>
    ///   The area settings lump (contents, flags, cluster, presence type); the array is shared with the
    ///   file
    /// </summary>
    function GetAreaSettings: TArray<TAasAreaSettings>;
    /// <summary>The reachability lump; the array is shared with the file</summary>
    function GetReachability: TArray<TAasReachability>;
    /// <summary>
    ///   The node lump of the tree that locates points (index 0 is a dummy); the array is shared with the
    ///   file
    /// </summary>
    function GetNodes: TArray<TAasNode>;
    /// <summary>The cluster portal lump; the array is shared with the file</summary>
    function GetPortals: TArray<TAasPortal>;
    /// <summary>The portal index lump (portal numbers of each cluster); the array is shared with the file</summary>
    function GetPortalIndex: TArray<Integer>;
    /// <summary>The cluster lump; the array is shared with the file</summary>
    function GetClusters: TArray<TAasCluster>;
    /// <summary>
    ///   The bytes of lump AIndex (AASLUMP_*) as a copy: record count times record size; nil for an
    ///   unknown lump
    /// </summary>
    function LumpBytes(const AIndex: Integer): TBytes;
    /// <summary>
    ///   Replaces the cluster, portal and portal index lumps with the ones the clustering made
    ///   (IAasFileEditor)
    /// </summary>
    procedure ReplaceClusterData(const AClusters: TArray<TAasCluster>; const APortals: TArray<TAasPortal>;
      const APortalIndex: TArray<Integer>);
    /// <summary>
    ///   Replaces the reachability lump with the table that the calculation stored
    ///   (IAasReachabilityEditor)
    /// </summary>
    procedure ReplaceReachability(const AReachability: TArray<TAasReachability>);
    /// <summary>
    ///   Replaces vertexes, edges, edge index, faces, face index and areas with the optimized tables
    ///   (IAasFileEditor)
    /// </summary>
    procedure ReplaceGeometry(const AVertexes: TArray<TVec3>; const AEdges: TArray<TAasEdge>;
      const AEdgeIndex: TArray<Integer>; const AFaces: TArray<TAasFace>; const AFaceIndex: TArray<Integer>;
      const AAreas: TArray<TAasArea>);
  end;

implementation

{ TAasFile }

constructor TAasFile.Create(const AData: TAasFileData);
begin
  inherited Create;
  FData := AData;
end;

class function TAasFile.Raw(const ASource: Pointer; const ASize: Integer): TBytes;
begin
  SetLength(Result, ASize);
  if ASize > 0 then
    Move(ASource^, Result[0], ASize);
end;

function TAasFile.GetVersion: Integer;
begin
  Result := FData.Header.Version;
end;

function TAasFile.GetBspChecksum: Integer;
begin
  Result := FData.Header.BspChecksum;
end;

function TAasFile.GetHeader: TAasFileHeader;
begin
  Result := FData.Header;
end;

function TAasFile.GetBBoxes: TArray<TAasBBox>;
begin
  Result := FData.BBoxes;
end;

function TAasFile.GetVertexes: TArray<TVec3>;
begin
  Result := FData.Vertexes;
end;

function TAasFile.GetPlanes: TArray<TAasPlane>;
begin
  Result := FData.Planes;
end;

function TAasFile.GetEdges: TArray<TAasEdge>;
begin
  Result := FData.Edges;
end;

function TAasFile.GetEdgeIndex: TArray<Integer>;
begin
  Result := FData.EdgeIndex;
end;

function TAasFile.GetFaces: TArray<TAasFace>;
begin
  Result := FData.Faces;
end;

function TAasFile.GetFaceIndex: TArray<Integer>;
begin
  Result := FData.FaceIndex;
end;

function TAasFile.GetAreas: TArray<TAasArea>;
begin
  Result := FData.Areas;
end;

function TAasFile.GetAreaSettings: TArray<TAasAreaSettings>;
begin
  Result := FData.AreaSettings;
end;

function TAasFile.GetReachability: TArray<TAasReachability>;
begin
  Result := FData.Reachability;
end;

function TAasFile.GetNodes: TArray<TAasNode>;
begin
  Result := FData.Nodes;
end;

function TAasFile.GetPortals: TArray<TAasPortal>;
begin
  Result := FData.Portals;
end;

function TAasFile.GetPortalIndex: TArray<Integer>;
begin
  Result := FData.PortalIndex;
end;

function TAasFile.GetClusters: TArray<TAasCluster>;
begin
  Result := FData.Clusters;
end;

function TAasFile.LumpBytes(const AIndex: Integer): TBytes;
begin
  case AIndex of
    AASLUMP_BBOXES: Result := Raw(Pointer(FData.BBoxes), Length(FData.BBoxes) * SizeOf(TAasBBox));
    AASLUMP_VERTEXES: Result := Raw(Pointer(FData.Vertexes), Length(FData.Vertexes) * SizeOf(TVec3));
    AASLUMP_PLANES: Result := Raw(Pointer(FData.Planes), Length(FData.Planes) * SizeOf(TAasPlane));
    AASLUMP_EDGES: Result := Raw(Pointer(FData.Edges), Length(FData.Edges) * SizeOf(TAasEdge));
    AASLUMP_EDGEINDEX: Result := Raw(Pointer(FData.EdgeIndex), Length(FData.EdgeIndex) * SizeOf(Integer));
    AASLUMP_FACES: Result := Raw(Pointer(FData.Faces), Length(FData.Faces) * SizeOf(TAasFace));
    AASLUMP_FACEINDEX: Result := Raw(Pointer(FData.FaceIndex), Length(FData.FaceIndex) * SizeOf(Integer));
    AASLUMP_AREAS: Result := Raw(Pointer(FData.Areas), Length(FData.Areas) * SizeOf(TAasArea));
    AASLUMP_AREASETTINGS: Result := Raw(Pointer(FData.AreaSettings), Length(FData.AreaSettings) * SizeOf(TAasAreaSettings));
    AASLUMP_REACHABILITY: Result := Raw(Pointer(FData.Reachability), Length(FData.Reachability) * SizeOf(TAasReachability));
    AASLUMP_NODES: Result := Raw(Pointer(FData.Nodes), Length(FData.Nodes) * SizeOf(TAasNode));
    AASLUMP_PORTALS: Result := Raw(Pointer(FData.Portals), Length(FData.Portals) * SizeOf(TAasPortal));
    AASLUMP_PORTALINDEX: Result := Raw(Pointer(FData.PortalIndex), Length(FData.PortalIndex) * SizeOf(Integer));
    AASLUMP_CLUSTERS: Result := Raw(Pointer(FData.Clusters), Length(FData.Clusters) * SizeOf(TAasCluster));
  else
    Result := nil;
  end;
end;

procedure TAasFile.ReplaceClusterData(const AClusters: TArray<TAasCluster>; const APortals: TArray<TAasPortal>;
  const APortalIndex: TArray<Integer>);
begin
  FData.Clusters := AClusters;
  FData.Portals := APortals;
  FData.PortalIndex := APortalIndex;
end;

procedure TAasFile.ReplaceReachability(const AReachability: TArray<TAasReachability>);
begin
  FData.Reachability := AReachability;
end;

procedure TAasFile.ReplaceGeometry(const AVertexes: TArray<TVec3>; const AEdges: TArray<TAasEdge>;
  const AEdgeIndex: TArray<Integer>; const AFaces: TArray<TAasFace>; const AFaceIndex: TArray<Integer>;
  const AAreas: TArray<TAasArea>);
begin
  FData.Vertexes := AVertexes;
  FData.Edges := AEdges;
  FData.EdgeIndex := AEdgeIndex;
  FData.Faces := AFaces;
  FData.FaceIndex := AFaceIndex;
  FData.Areas := AAreas;
end;

end.