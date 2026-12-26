{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the trace of the clip against the render  }
{  models of the entities (the combat models)                                  }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\RenderWorld.cpp                      }
{  (idRenderWorldLocal::ModelTrace), over the contracts of IdTech4\D3Render.   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderModelTrace;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Intf, DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Render.World.Intf,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Game.ClipRenderModels.Intf;

type
  /// <summary>
  ///   idRenderWorldLocal::ModelTrace over the render world of the game: the model of the entity definition (made
  ///   from its joints for an MD5) is traced surface by surface in model space; with surfaces of a collision material
  ///   only those count, otherwise the drawn opaque or perforated ones; the material is the one of the skin of the
  ///   entity. The joint is the one of idRenderModelMD5::NearestJoint, read from the MD5 mesh of the entity that owns
  ///   the clip model (an animated entity).
  ///   <para>Differences: the model is made again at every trace (the original keeps it for the frame); the joint of
  ///   an entity that is not animated, or has no MD5 model, is 0 (the original asks the render model, which for a
  ///   static model answers 0 as well).</para>
  /// </summary>
  TD3RenderModelTrace = class(TInterfacedObject, ID3ClipRenderModels)
  strict private
    FWorld: ID3RenderWorld;
    FMaterials: ID3RenderMaterials;
    FCatalog: ICollisionMaterialCatalog;
    class function MeshModelOf(const AEntity: TObject): IMd5Model; static;
  public
    /// <summary>Over the render world, the materials of the renderer and the materials of the collision</summary>
    constructor Create(const AWorld: ID3RenderWorld; const AMaterials: ID3RenderMaterials;
      const ACatalog: ICollisionMaterialCatalog);
    /// <inheritdoc/>
    function ModelTrace(const AHandle: Integer; const AEntity: TObject; const AStart, AEnd: TGeoVec3;
      const ARadius: Single; out AHit: TD3RenderModelHit): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.SkinRemap,
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.LocalTrace, DelphiDoom.D3Game.Md5SurfaceMeshes,
  DelphiDoom.Models.Anim.Intf, DelphiDoom.D3Game.AnimatedEntity;

constructor TD3RenderModelTrace.Create(const AWorld: ID3RenderWorld; const AMaterials: ID3RenderMaterials;
  const ACatalog: ICollisionMaterialCatalog);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AMaterials) then
    raise EArgumentNilException.Create('AMaterials');
  if not Assigned(ACatalog) then
    raise EArgumentNilException.Create('ACatalog');
  FWorld := AWorld;
  FMaterials := AMaterials;
  FCatalog := ACatalog;
end;

class function TD3RenderModelTrace.MeshModelOf(const AEntity: TObject): IMd5Model;
var
  LModelDef: IModelDef;
begin
  Result := nil;
  if not (AEntity is TD3AnimatedEntity) then
    Exit;
  LModelDef := TD3AnimatedEntity(AEntity).Animator.ModelDef;
  if Assigned(LModelDef) then
    Result := LModelDef.Model;
end;

function TD3RenderModelTrace.ModelTrace(const AHandle: Integer; const AEntity: TObject; const AStart,
  AEnd: TGeoVec3; const ARadius: Single; out AHit: TD3RenderModelHit): Boolean;
var
  LParms: TD3RenderEntityParms;
  LModel: ID3RenderModel;
  LDynamic: ID3DynamicRenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LShaders: TArray<ID3RenderMaterial>;
  LNames: TArray<AnsiString>;
  LShader: ID3RenderMaterial;
  LCollisionSurface: Boolean;
  LMatrix: TD3Matrix4;
  LLocalStart, LLocalEnd: TGeoVec3;
  LLocal: TD3LocalTraceResult;
  LIndex, LMesh: Integer;
  LMeshModel: IMd5Model;
begin
  AHit := Default(TD3RenderModelHit);
  AHit.Fraction := 1.0;

  if not FWorld.Defs.GetRenderEntity(AHandle, LParms) or not Assigned(LParms.Model) then
    Exit(False);

  // R_EntityDefDynamicModel
  LModel := LParms.Model;
  if Supports(LModel, ID3DynamicRenderModel, LDynamic) and
    (LDynamic.DynamicKind <> TD3DynamicModelKind.StaticModel) then
    LModel := LDynamic.InstantiateDynamicModel(LParms);
  if not Assigned(LModel) or not Supports(LModel, ID3RenderModelSurfaces, LSurfaces) or
    not Supports(LModel, ID3RenderModelGeometry, LGeometry) then
    Exit(False);

  // transform the points into local space
  LMatrix := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin);
  LLocalStart := TD3Transform.GlobalPointToLocal(LMatrix, AStart);
  LLocalEnd := TD3Transform.GlobalPointToLocal(LMatrix, AEnd);

  // if we have explicit collision surfaces, only collide against them
  SetLength(LShaders, LSurfaces.NumSurfaces);
  SetLength(LNames, LSurfaces.NumSurfaces);
  LCollisionSurface := False;
  for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LNames[LIndex] := LSurfaces.Surface(LIndex).MaterialName;
    LShaders[LIndex] := TD3SkinRemap.ShaderFor(FMaterials, LNames[LIndex], LParms);
    if Assigned(LShaders[LIndex]) and FCatalog.FindMaterial(string(LShaders[LIndex].Info.Name)).CollisionSurface then
      LCollisionSurface := True;
  end;

  // only use baseSurfaces, not any overlays
  for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LShader := LShaders[LIndex];
    LTri := LGeometry.SurfaceGeometry(LIndex);
    if not Assigned(LTri) or not Assigned(LShader) then
      Continue;

    if LCollisionSurface then
    begin
      // only trace vs collision surfaces
      if not FCatalog.FindMaterial(string(LShader.Info.Name)).CollisionSurface then
        Continue;
    end
    else if not LShader.Info.IsDrawn or ((LShader.Info.Coverage <> TD3MaterialCoverage.Opaque) and
      (LShader.Info.Coverage <> TD3MaterialCoverage.Perforated)) then
      // skip if not drawn or translucent
      Continue;

    LLocal := TD3LocalTrace.Trace(LLocalStart, LLocalEnd, ARadius, LTri);

    if LLocal.Fraction < AHit.Fraction then
    begin
      AHit.Fraction := LLocal.Fraction;
      AHit.Point := TD3Transform.LocalPointToGlobal(LMatrix, LLocal.Point);
      AHit.Normal := TD3Transform.LocalVectorToGlobal(LMatrix, LLocal.Normal);
      AHit.Material := FCatalog.FindMaterial(string(LShader.Info.Name));
      // refEnt->hModel->NearestJoint( i, ... ): the mesh of the surface of the MD5 of the entity
      LMeshModel := MeshModelOf(AEntity);
      LMesh := TD3Md5SurfaceMeshes.MeshOfSurface(LMeshModel, LNames, LIndex);
      if LMesh >= 0 then
        AHit.JointNumber := LMeshModel.NearestJoint(LMesh, LLocal.Indexes[0], LLocal.Indexes[1], LLocal.Indexes[2])
      else
        AHit.JointNumber := 0;
    end;
  end;

  Result := AHit.Fraction < 1.0;
end;

end.
