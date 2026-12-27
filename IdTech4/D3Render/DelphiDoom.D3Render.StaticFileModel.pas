{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a static model read from a file           }
{                                                                              }
{  The idRenderModelStatic of an ASE, LWO or MA file (renderer\Model.cpp,      }
{  InitFromFile and FinishSurfaces) as the frontend sees it: its bounds, its   }
{  surfaces with material, bounds and indexes, and their triangles. Based on   }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3 }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity,}
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.StaticFileModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Models.Static.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf, DelphiDoom.D3Render.DrawVertsCleanup.Types,
  DelphiDoom.D3Render.DrawVertsCleanup.Intf,
  DelphiDoom.D3Render.StaticFileModel.Intf;

type
  /// <summary>
  ///   A static model of a file, made from the finished model of <c>Framework\Formati\Models</c> (the back sides of
  ///   the two sided materials are already there: FinishSurfaces made them). Every surface keeps its material, the
  ///   bounds and the number of its indexes; a surface with indexes has silhouette edges. With a cleanup the
  ///   triangles of a surface are made the first time they are asked, from the finished vertexes and indexes (the
  ///   steps of R_CleanupTriangles run again on triangles the finisher already cleaned: the same triangles, and the
  ///   silhouette indexes the frontend needs). It is not a model of an area and needs no portal sky. A cleanup that is
  ///   also an ID3SurfaceDrawVertsCleanup keeps the finished vertexes whole (normals and tangents of FinishSurfaces)
  ///   for the backend (2026-12-19)
  /// </summary>
  TD3StaticFileModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry,
    ID3StaticFileModel)
  strict private
    FName: AnsiString;
    FBounds: TGeoBounds;
    FDefaultModel: Boolean;
    FSurfaces: TArray<TD3ModelSurface>;
    FVertexes: TArray<TArray<TD3SourceVertex>>;
    FDrawVertexes: TArray<TArray<TD3SourceDrawVertex>>;
    FIndexes: TArray<TArray<Integer>>;
    FGeometries: TArray<ID3TriSurface>;
    FCleanup: ID3SurfaceCleanup;
    FNumVertexes: Integer;
    FNumIndexes: Integer;
  public
    /// <summary>
    ///   The model of a file (<c>AModel</c> finished, never nil); <c>ADefaultModel</c> for the cube of a file that
    ///   could not be read; <c>ACleanup</c> may be nil (no triangles: the frontend decides without geometry)
    /// </summary>
    constructor Create(const AName: AnsiString; const AModel: IStaticModel; const ADefaultModel: Boolean;
      const ACleanup: ID3SurfaceCleanup);
    /// <summary>The name the model was asked with</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the finished model</summary>
    function Bounds: TGeoBounds;
    /// <summary>False: not a model of an area</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The number of surfaces (back sides included)</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The triangles of a surface, nil without a cleanup</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
    /// <summary>The model is the default cube</summary>
    function IsDefaultModel: Boolean;
    /// <summary>The vertexes of all the surfaces</summary>
    function NumVertexes: Integer;
    /// <summary>The indexes of all the surfaces</summary>
    function NumIndexes: Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Triangles;

const
  SNilModel = 'AModel';

function DrawVertexOf(const AVertex: TStaticDrawVert): TD3SourceDrawVertex;
var
  LTangent: Integer;
begin
  Result.Xyz := TIdVec3.Create(AVertex.Xyz.X, AVertex.Xyz.Y, AVertex.Xyz.Z);
  Result.S := AVertex.St.X;
  Result.T := AVertex.St.Y;
  Result.Normal := TIdVec3.Create(AVertex.Normal.X, AVertex.Normal.Y, AVertex.Normal.Z);
  for LTangent := 0 to 1 do
    Result.Tangents[LTangent] := TIdVec3.Create(AVertex.Tangents[LTangent].X, AVertex.Tangents[LTangent].Y,
      AVertex.Tangents[LTangent].Z);
  Result.Color[0] := AVertex.Color.R;
  Result.Color[1] := AVertex.Color.G;
  Result.Color[2] := AVertex.Color.B;
  Result.Color[3] := AVertex.Color.A;
end;

{ TD3StaticFileModel }

constructor TD3StaticFileModel.Create(const AName: AnsiString; const AModel: IStaticModel;
  const ADefaultModel: Boolean; const ACleanup: ID3SurfaceCleanup);
var
  LSource: TStaticSurface;
  LVertex: TStaticDrawVert;
  LSurfaceIndex, LIndex: Integer;
begin
  inherited Create;
  if not Assigned(AModel) then
    raise EArgumentNilException.Create(SNilModel);
  FName := AName;
  FDefaultModel := ADefaultModel;
  FCleanup := ACleanup;
  FBounds := AModel.Bounds;
  SetLength(FSurfaces, AModel.NumSurfaces);
  SetLength(FVertexes, AModel.NumSurfaces);
  SetLength(FIndexes, AModel.NumSurfaces);
  SetLength(FDrawVertexes, AModel.NumSurfaces);
  for LSurfaceIndex := 0 to AModel.NumSurfaces - 1 do
  begin
    LSource := AModel.Surfaces[LSurfaceIndex];
    FSurfaces[LSurfaceIndex].MaterialName := LSource.MaterialName;
    FSurfaces[LSurfaceIndex].Bounds := LSource.Triangles.CalcBounds;
    FSurfaces[LSurfaceIndex].NumIndexes := LSource.Triangles.NumIndexes;
    FSurfaces[LSurfaceIndex].HasSilEdges := LSource.Triangles.NumIndexes > 0;
    Inc(FNumVertexes, LSource.Triangles.NumVerts);
    Inc(FNumIndexes, LSource.Triangles.NumIndexes);
    if not Assigned(FCleanup) then
      Continue;
    SetLength(FVertexes[LSurfaceIndex], LSource.Triangles.NumVerts);
    SetLength(FDrawVertexes[LSurfaceIndex], LSource.Triangles.NumVerts);
    for LIndex := 0 to LSource.Triangles.NumVerts - 1 do
    begin
      LVertex := LSource.Triangles.Verts[LIndex];
      FVertexes[LSurfaceIndex][LIndex].Xyz := TIdVec3.Create(LVertex.Xyz.X, LVertex.Xyz.Y, LVertex.Xyz.Z);
      FVertexes[LSurfaceIndex][LIndex].S := LVertex.St.X;
      FVertexes[LSurfaceIndex][LIndex].T := LVertex.St.Y;
      FDrawVertexes[LSurfaceIndex][LIndex] := DrawVertexOf(LVertex);
    end;
    FIndexes[LSurfaceIndex] := LSource.Triangles.Indexes;
  end;
  if Assigned(FCleanup) then
    SetLength(FGeometries, Length(FSurfaces))
  else
  begin
    // without a cleanup the arrays are not needed
    FVertexes := nil;
    FDrawVertexes := nil;
    FIndexes := nil;
  end;
end;

function TD3StaticFileModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3StaticFileModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3StaticFileModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3StaticFileModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3StaticFileModel.NumSurfaces: Integer;
begin
  Result := Length(FSurfaces);
end;

function TD3StaticFileModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

function TD3StaticFileModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
var
  LDrawVertsCleanup: ID3SurfaceDrawVertsCleanup;
begin
  if not Assigned(FCleanup) then
    Exit(nil);
  if not Assigned(FGeometries[AIndex]) and Supports(FCleanup, ID3SurfaceDrawVertsCleanup, LDrawVertsCleanup) then
    // the vertexes are finished: their normals and tangents are those of FinishSurfaces
    FGeometries[AIndex] := LDrawVertsCleanup.CleanupDrawVerts(FDrawVertexes[AIndex], FIndexes[AIndex],
      TD3SurfaceTangents.Keep)
  else if not Assigned(FGeometries[AIndex]) then
    FGeometries[AIndex] := FCleanup.Cleanup(FVertexes[AIndex], FIndexes[AIndex]);
  Result := FGeometries[AIndex];
end;

function TD3StaticFileModel.IsDefaultModel: Boolean;
begin
  Result := FDefaultModel;
end;

function TD3StaticFileModel.NumVertexes: Integer;
begin
  Result := FNumVertexes;
end;

function TD3StaticFileModel.NumIndexes: Integer;
begin
  Result := FNumIndexes;
end;

end.
