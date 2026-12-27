{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the model of an area of a .proc file      }
{                                                                              }
{  The bounds, the surfaces and the portal sky of a model of a .proc file      }
{  ("_areaN" and the inline models), as idRenderModelStatic answers them to    }
{  AddWorldModelEntities (RenderWorld_load.cpp) and to the frontend, of the    }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ProcAreaModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Proc.Types, DelphiDoom.MapFile.Proc.Model,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf, DelphiDoom.D3Render.DrawVertsCleanup.Intf,
  DelphiDoom.D3Render.Materials.Intf;

type
  /// <summary>
  ///   A model of a .proc file seen by the render world: its name, the bounds of the vertices of its surfaces
  ///   (cleared for a model with no vertices), whether a surface has the material of the portal sky (the name is
  ///   compared with the case, as <c>idStr ==</c>) and, for the frontend, its surfaces in the order of the file
  ///   (material, bounds of the vertices, indexes; every surface with indexes has silhouette edges, as the cleanup
  ///   of the static surfaces builds them). With the materials, every surface whose material ShouldCreateBackSides
  ///   gets a copy with the triangles reversed, after all the surfaces of the file and in their order
  ///   (idRenderModelStatic::FinishSurfaces). With a cleanup the surfaces also have their triangles, cleaned the
  ///   first time they are asked. The model of the file is not kept: only its vertex and index arrays. A cleanup that
  ///   is also an ID3SurfaceDrawVertsCleanup keeps the whole vertexes (the normals of the file, reversed for a back
  ///   side as R_ReverseTriangles does, and the tangents of R_CleanupTriangles) for the backend (2026-12-19)
  /// </summary>
  TD3ProcAreaModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry)
  strict private
    FName: AnsiString;
    FBounds: TGeoBounds;
    FNeedsPortalSky: Boolean;
    FIsArea: Boolean;
    FSurfaces: TArray<TD3ModelSurface>;
    FCleanup: ID3SurfaceCleanup;
    FVertices: TArray<TArray<TProcVertex>>;
    FIndexes: TArray<TArray<Integer>>;
    FGeometries: TArray<ID3TriSurface>;
    FMaterials: ID3RenderMaterials;
    FBackSides: TArray<Boolean>;
    procedure AddBackSides(const AMaterials: ID3RenderMaterials);
    function CleanupDrawVerts(const ACleanup: ID3SurfaceDrawVertsCleanup; const AIndex: Integer): ID3TriSurface;
  public
    /// <summary>
    ///   The model of the file; <c>AIsArea</c> for the models _areaN; <c>ACleanup</c> may be nil (no triangles),
    ///   <c>AMaterials</c> may be nil (no back sides)
    /// </summary>
    constructor Create(const AModel: TProcModel; const AIsArea: Boolean; const ACleanup: ID3SurfaceCleanup = nil;
      const AMaterials: ID3RenderMaterials = nil);
    /// <summary>R_ReverseTriangles on the indexes: the first two of every triangle are swapped (a new array)</summary>
    class function ReverseTriangles(const AIndexes: TArray<Integer>): TArray<Integer>; static;
    /// <summary>The name of the model</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the vertices</summary>
    function Bounds: TGeoBounds;
    /// <summary>A model of an area</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>A surface uses textures/smf/portal_sky</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The number of surfaces</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface of the file</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The cleaned triangles of a surface, nil without a cleanup</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MapFile.Proc.Surface,
  DelphiDoom.D3Render.DrawVertsCleanup.Types;

const
  // vec3_origin: a typed constant lives in memory, so the subtraction from it is not folded into a negation
  VEC3_ORIGIN: TIdVec3 = (X: 0; Y: 0; Z: 0);

{ TD3ProcAreaModel }

constructor TD3ProcAreaModel.Create(const AModel: TProcModel; const AIsArea: Boolean;
  const ACleanup: ID3SurfaceCleanup; const AMaterials: ID3RenderMaterials);
var
  LSurface: TProcSurface;
  LIndex, LCount: Integer;
begin
  inherited Create;
  FName := AModel.Name;
  FIsArea := AIsArea;
  FCleanup := ACleanup;
  FBounds.Clear;
  SetLength(FSurfaces, AModel.Surfaces.Count);
  SetLength(FVertices, AModel.Surfaces.Count);
  SetLength(FIndexes, AModel.Surfaces.Count);
  LCount := 0;
  for LSurface in AModel.Surfaces do
  begin
    if LSurface.Material = D3_PORTAL_SKY_MATERIAL then
      FNeedsPortalSky := True;
    FSurfaces[LCount].MaterialName := LSurface.Material;
    FSurfaces[LCount].Bounds.Clear;
    FSurfaces[LCount].NumIndexes := LSurface.NumIndexes;
    FSurfaces[LCount].HasSilEdges := LSurface.NumIndexes > 0;
    for LIndex := 0 to LSurface.NumVertices - 1 do
    begin
      FBounds.AddPoint(LSurface.Vertices[LIndex].Position);
      FSurfaces[LCount].Bounds.AddPoint(LSurface.Vertices[LIndex].Position);
    end;
    FVertices[LCount] := LSurface.Vertices;
    FIndexes[LCount] := LSurface.Indexes;
    Inc(LCount);
  end;
  SetLength(FBackSides, Length(FSurfaces));
  FMaterials := AMaterials;
  if Assigned(AMaterials) then
    AddBackSides(AMaterials);
  if Assigned(FCleanup) then
    SetLength(FGeometries, Length(FSurfaces))
  else
  begin
    // without a cleanup the arrays are not needed
    FVertices := nil;
    FIndexes := nil;
  end;
end;

class function TD3ProcAreaModel.ReverseTriangles(const AIndexes: TArray<Integer>): TArray<Integer>;
var
  LIndex: Integer;
begin
  Result := Copy(AIndexes);
  // flip the index order to make them back sided
  LIndex := 0;
  while LIndex + 2 < Length(Result) do
  begin
    Result[LIndex] := AIndexes[LIndex + 1];
    Result[LIndex + 1] := AIndexes[LIndex];
    Inc(LIndex, 3);
  end;
end;

procedure TD3ProcAreaModel.AddBackSides(const AMaterials: ID3RenderMaterials);
var
  LIndex, LOriginals, LNew: Integer;
begin
  // duplicate and reverse triangles for two sided bump mapped surfaces: new surfaces, after the originals
  LOriginals := Length(FSurfaces);
  for LIndex := 0 to LOriginals - 1 do
  begin
    if not AMaterials.FindMaterial(FSurfaces[LIndex].MaterialName).Info.ShouldCreateBackSides then
      Continue;
    LNew := Length(FSurfaces);
    SetLength(FSurfaces, LNew + 1);
    SetLength(FVertices, LNew + 1);
    SetLength(FIndexes, LNew + 1);
    SetLength(FBackSides, LNew + 1);
    FBackSides[LNew] := True;
    FSurfaces[LNew] := FSurfaces[LIndex];
    FVertices[LNew] := FVertices[LIndex];
    FIndexes[LNew] := ReverseTriangles(FIndexes[LIndex]);
  end;
end;

function TD3ProcAreaModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3ProcAreaModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ProcAreaModel.IsStaticWorldModel: Boolean;
begin
  Result := FIsArea;
end;

function TD3ProcAreaModel.NeedsPortalSky: Boolean;
begin
  Result := FNeedsPortalSky;
end;

function TD3ProcAreaModel.NumSurfaces: Integer;
begin
  Result := Length(FSurfaces);
end;

function TD3ProcAreaModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

function TD3ProcAreaModel.CleanupDrawVerts(const ACleanup: ID3SurfaceDrawVertsCleanup;
  const AIndex: Integer): ID3TriSurface;
var
  LVerts: TArray<TD3SourceDrawVertex>;
  LSource: TProcVertex;
  LIndex: Integer;
  LTangents: TD3SurfaceTangents;
begin
  SetLength(LVerts, Length(FVertices[AIndex]));
  for LIndex := 0 to High(LVerts) do
  begin
    LSource := FVertices[AIndex][LIndex];
    LVerts[LIndex] := Default(TD3SourceDrawVertex);
    LVerts[LIndex].Xyz := LSource.Position;
    LVerts[LIndex].S := LSource.S;
    LVerts[LIndex].T := LSource.T;
    if FBackSides[AIndex] then
      // R_ReverseTriangles: vec3_origin - normal (0 - 0 is +0, not -0; the zero is a typed constant: dcc64 folds a
      // literal 0 - x into -x)
      LVerts[LIndex].Normal := TIdVec3.Create(VEC3_ORIGIN.X - LSource.Normal.X, VEC3_ORIGIN.Y - LSource.Normal.Y,
        VEC3_ORIGIN.Z - LSource.Normal.Z)
    else
      LVerts[LIndex].Normal := LSource.Normal;
  end;
  // the surfaces of a .proc are not generateNormals: the tangents are derived keeping the normals of the file
  LTangents := TD3SurfaceTangents.WithoutNormals;
  if Assigned(FMaterials) and FMaterials.FindMaterial(FSurfaces[AIndex].MaterialName).Info.UseUnsmoothedTangents then
    LTangents := TD3SurfaceTangents.Unsmoothed;
  Result := ACleanup.CleanupDrawVerts(LVerts, FIndexes[AIndex], LTangents);
end;

function TD3ProcAreaModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
var
  LVerts: TArray<TD3SourceVertex>;
  LIndex: Integer;
  LDrawVertsCleanup: ID3SurfaceDrawVertsCleanup;
begin
  if not Assigned(FCleanup) then
    Exit(nil);
  if not Assigned(FGeometries[AIndex]) and Supports(FCleanup, ID3SurfaceDrawVertsCleanup, LDrawVertsCleanup) then
    FGeometries[AIndex] := CleanupDrawVerts(LDrawVertsCleanup, AIndex)
  else if not Assigned(FGeometries[AIndex]) then
  begin
    SetLength(LVerts, Length(FVertices[AIndex]));
    for LIndex := 0 to High(LVerts) do
    begin
      LVerts[LIndex].Xyz := FVertices[AIndex][LIndex].Position;
      LVerts[LIndex].S := FVertices[AIndex][LIndex].S;
      LVerts[LIndex].T := FVertices[AIndex][LIndex].T;
    end;
    FGeometries[AIndex] := FCleanup.Cleanup(LVerts, FIndexes[AIndex]);
  end;
  Result := FGeometries[AIndex];
end;

end.
