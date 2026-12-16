{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - an MD5 model posed by the game            }
{                                                                              }
{  Port of idRenderModelMD5::IsDynamicModel, Bounds and                        }
{  InstantiateDynamicModel (Model_md5.cpp) of the Doom 3 GPL Source Code,      }
{  making the surfaces of the frontend (material, bounds of the posed          }
{  vertices) and not the triangles. Copyright (C) 1999-2011 id Software LLC, a }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Md5RenderModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Core.Intf, DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.DynamicModel.Intf;

type
  /// <summary>
  ///   An MD5 model as a render model (DM_CACHED): its bounds are those of the reference pose; an entity gets a
  ///   model made from the joints of its parameters (the pose the animator of the game made), with one surface for
  ///   each mesh whose material is drawn or casts shadows (skins are not ported), the bounds of the posed vertices
  ///   and silhouette edges. Without joints, or with a different number of joints, the model is not made and a
  ///   message is printed (the log may be nil)
  /// </summary>
  TD3Md5RenderModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel)
  strict private
    FModel: IMd5Model;
    FMaterials: ID3RenderMaterials;
    FLog: IIdLibLog;
    procedure Printf(const AMessage: string);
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
  System.SysUtils, DelphiDoom.Models.Md5.JointMat, DelphiDoom.D3Render.SurfaceModel;

const
  SNoJoints = 'idRenderModelMD5::InstantiateDynamicModel: NULL joints on renderEntity for ''%s''';
  SBadJoints = 'idRenderModelMD5::InstantiateDynamicModel: renderEntity has different number of joints than model ' +
    'for ''%s''';
  // the name of the snapshot of a posed model (MD5_SnapshotName)
  MD5_SNAPSHOT_NAME = '_MD5_Snapshot_';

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
  LIndex, LElement, LCount: Integer;
  LMesh: IMd5Mesh;
  LInfo: TD3MaterialInfo;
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

  SetLength(LJoints, Length(AParms.Joints));
  for LIndex := 0 to High(LJoints) do
    for LElement := 0 to 11 do
      LJoints[LIndex].M[LElement] := AParms.Joints[LIndex][LElement];

  // create all the surfaces
  SetLength(LSurfaces, FModel.NumMeshes);
  LCount := 0;
  for LIndex := 0 to FModel.NumMeshes - 1 do
  begin
    LMesh := FModel.Meshes[LIndex];
    // avoid deforming the surface if it will be a nodraw
    LInfo := FMaterials.FindMaterial(LMesh.ShaderName).Info;
    if not LInfo.IsDrawn and not LInfo.SurfaceCastsShadow then
      Continue;
    LSurfaces[LCount].MaterialName := LMesh.ShaderName;
    LSurfaces[LCount].Bounds := LMesh.CalcBounds(LJoints);
    LSurfaces[LCount].NumIndexes := LMesh.NumTris * 3;
    LSurfaces[LCount].HasSilEdges := LMesh.NumTris > 0;
    Inc(LCount);
  end;
  SetLength(LSurfaces, LCount);
  Result := TD3SurfaceModel.Create(MD5_SNAPSHOT_NAME, LSurfaces);
end;

end.
