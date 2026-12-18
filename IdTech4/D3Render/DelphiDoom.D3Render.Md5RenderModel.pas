{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - an MD5 model posed by the game            }
{                                                                              }
{  Port of idRenderModelMD5::IsDynamicModel, Bounds and                        }
{  InstantiateDynamicModel, idMD5Mesh::ParseMesh (the deform info) and         }
{  idMD5Mesh::UpdateSurface (Model_md5.cpp) of the Doom 3 GPL Source Code:     }
{  the surfaces of the frontend with their posed triangles. Copyright (C)      }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Md5RenderModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Models.Md5.Intf,
  DelphiDoom.Models.Static.Deform.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.DynamicModel.Intf;

type
  /// <summary>
  ///   An MD5 model as a render model (DM_CACHED): its bounds are those of the reference pose; an entity gets a
  ///   model made from the joints of its parameters (the pose the animator of the game made), with one surface for
  ///   each mesh whose material is drawn or casts shadows (skins are not ported), and the triangles of the pose
  ///   (UpdateSurface: the deform info of the mesh, made once on the reference pose as ParseMesh does, with the
  ///   positions of the pose, scaled by the shader parameter 8 when it is not zero; the whole vertexes with their
  ///   tangents when they are asked, TD3DeformedTriSurface). Without joints, or with a
  ///   different number of joints, the model is not made and a message is printed (the log may be nil)
  /// </summary>
  TD3Md5RenderModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel)
  strict private
    type
      /// <summary>The deform info of a mesh and its silhouette edges as the frontend keeps them</summary>
      TMeshDeform = record
        Info: TStaticDeformInfo;
        SilEdges: TArray<TD3SilEdge>;
        TexCoords: TArray<TIdVec2>;
      end;
    var
      FModel: IMd5Model;
      FMaterials: ID3RenderMaterials;
      FLog: IIdLibLog;
      FDeforms: TArray<TMeshDeform>;
    procedure Printf(const AMessage: string);
    procedure BuildDeforms;
  public
    /// <summary>The model, the materials of its meshes and the log</summary>
    constructor Create(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials; const ALog: IIdLibLog);
    /// <summary>The name of the model</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the reference pose</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>DM_CACHED</summary>
    function DynamicKind: TD3DynamicModelKind;
    /// <summary>The model posed by the joints of the parameters (named _MD5_Snapshot_), nil without them</summary>
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.Models.Md5.SurfaceBuilder, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.SurfaceModel,
  DelphiDoom.D3Render.DeformedSurface;

const
  SNoJoints = 'idRenderModelMD5::InstantiateDynamicModel: NULL joints on renderEntity for ''%s''';
  SBadJoints = 'idRenderModelMD5::InstantiateDynamicModel: renderEntity has different number of joints than model ' +
    'for ''%s''';
  // the name of the snapshot of a posed model (MD5_SnapshotName)
  MD5_SNAPSHOT_NAME = '_MD5_Snapshot_';
  // for scaling vertex offsets on md5 models (SHADERPARM_MD5_SKINSCALE)
  SHADERPARM_MD5_SKINSCALE = 8;

{ TD3Md5RenderModel }

constructor TD3Md5RenderModel.Create(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials;
  const ALog: IIdLibLog);
begin
  inherited Create;
  FModel := AModel;
  FMaterials := AMaterials;
  FLog := ALog;
end;

procedure TD3Md5RenderModel.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Printf(AMessage + #10);
end;

procedure TD3Md5RenderModel.BuildDeforms;
var
  LIndex, LVertex: Integer;
  LBuilder: TMd5SurfaceBuilder;
  LMesh: IMd5Mesh;
begin
  // ParseMesh: the deform info of every mesh, on the vertexes of the reference pose, with the dominant triangles
  // when the material asks for unsmoothed tangents; the texture coordinates of the mesh for the tangents
  SetLength(FDeforms, FModel.NumMeshes);
  for LIndex := 0 to FModel.NumMeshes - 1 do
  begin
    LMesh := FModel.Meshes[LIndex];
    LBuilder := TMd5SurfaceBuilder.Create(LMesh, FModel.ReferenceMatrices,
      FMaterials.FindMaterial(LMesh.ShaderName).Info.UseUnsmoothedTangents);
    try
      FDeforms[LIndex].Info := LBuilder.DeformInfo;
    finally
      LBuilder.Free;
    end;
    FDeforms[LIndex].SilEdges := TD3DeformedSurface.SilEdges(FDeforms[LIndex].Info);
    SetLength(FDeforms[LIndex].TexCoords, LMesh.NumVerts);
    for LVertex := 0 to LMesh.NumVerts - 1 do
      FDeforms[LIndex].TexCoords[LVertex] := LMesh.TexCoords[LVertex];
  end;
end;

function TD3Md5RenderModel.Name: AnsiString;
begin
  Result := FModel.Name;
end;

function TD3Md5RenderModel.Bounds: TGeoBounds;
begin
  Result := FModel.Bounds;
end;

function TD3Md5RenderModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3Md5RenderModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3Md5RenderModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.CachedModel;
end;

function TD3Md5RenderModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
var
  LJoints: TArray<TMd5JointMat>;
  LSurfaces: TArray<TD3ModelSurface>;
  LGeometries: TArray<ID3TriSurface>;
  LIndex, LElement, LCount: Integer;
  LMesh: IMd5Mesh;
  LInfo: TD3MaterialInfo;
  LPosed: TArray<TIdVec3>;
  LPositions: TArray<TGeoVec3>;
  LSkinScale: Single;
  LTri: ID3TriSurface;
begin
  if Length(AParms.Joints) = 0 then
  begin
    Printf(Format(SNoJoints, [string(Name)]));
    Exit(nil);
  end;
  if Length(AParms.Joints) <> FModel.NumJoints then
  begin
    Printf(Format(SBadJoints, [string(Name)]));
    Exit(nil);
  end;
  if Length(FDeforms) <> FModel.NumMeshes then
    BuildDeforms;

  SetLength(LJoints, Length(AParms.Joints));
  for LIndex := 0 to High(LJoints) do
    for LElement := 0 to 11 do
      LJoints[LIndex].M[LElement] := AParms.Joints[LIndex][LElement];
  LSkinScale := AParms.ShaderParms[SHADERPARM_MD5_SKINSCALE];

  // create all the surfaces
  SetLength(LSurfaces, FModel.NumMeshes);
  SetLength(LGeometries, FModel.NumMeshes);
  LCount := 0;
  for LIndex := 0 to FModel.NumMeshes - 1 do
  begin
    LMesh := FModel.Meshes[LIndex];
    // avoid deforming the surface if it will be a nodraw
    LInfo := FMaterials.FindMaterial(LMesh.ShaderName).Info;
    if not LInfo.IsDrawn and not LInfo.SurfaceCastsShadow then
      Continue;
    // UpdateSurface: the positions of the pose, the mirror seam replicated, the bounds of all the vertexes
    if LSkinScale <> 0 then
      LPosed := LMesh.TransformScaledVerts(LJoints, LSkinScale)
    else
      LPosed := LMesh.TransformVerts(LJoints);
    SetLength(LPositions, Length(LPosed));
    for LElement := 0 to High(LPosed) do
      LPositions[LElement] := TGeoVec3.Make(LPosed[LElement].X, LPosed[LElement].Y, LPosed[LElement].Z);
    LTri := TD3DeformedSurface.Make(FDeforms[LIndex].Info, FDeforms[LIndex].SilEdges, LPositions,
      FDeforms[LIndex].TexCoords);
    LSurfaces[LCount].MaterialName := LMesh.ShaderName;
    LSurfaces[LCount].Bounds := LTri.Bounds;
    LSurfaces[LCount].NumIndexes := LTri.NumIndexes;
    LSurfaces[LCount].HasSilEdges := Length(LTri.SilEdges) > 0;
    LGeometries[LCount] := LTri;
    Inc(LCount);
  end;
  SetLength(LSurfaces, LCount);
  SetLength(LGeometries, LCount);
  Result := TD3SurfaceModel.Create(MD5_SNAPSHOT_NAME, LSurfaces, LGeometries);
end;

end.
