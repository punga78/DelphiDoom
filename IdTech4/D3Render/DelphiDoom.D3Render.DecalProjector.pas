{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - putting decals and overlays on entities   }
{                                                                              }
{  Port of idRenderWorldLocal::ProjectDecalOntoWorld, ProjectDecal,            }
{  ProjectOverlay and RemoveDecals (RenderWorld.cpp) of the Doom 3 GPL Source  }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DecalProjector;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.AreaTree,
  DelphiDoom.D3Render.AreaRefs, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.EntityDefs,
  DelphiDoom.D3Render.DynamicModels;

type
  /// <summary>
  ///   Puts decals and overlays on the entities of a world (the decal part of idRenderWorldLocal): the decal goes in
  ///   the chain of each entity (made when there is none), the overlay in its overlay object. Nothing is owned: the
  ///   entities own their decals and overlays
  /// </summary>
  TD3DecalProjector = class
  strict private
    FTree: TD3AreaTree;
    FRefs: TD3AreaReferences;
    FEntities: TD3EntityDefList;
    FMaterials: ID3RenderMaterials;
    FDynamicModels: TD3DynamicModels;
    function DecalInfoOf(const AMaterialName: AnsiString): TD3DecalInfo;
    function CreateInfo(out AInfo: TD3DecalProjectionInfo; const AWinding: array of TGeoTexturedPoint;
      const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
      const AMaterialName: AnsiString; const AStartTime: Integer): Boolean;
    function IsStaticModel(const ADef: TD3RenderEntityLocal): Boolean;
    function AllowsOverlays(const ADef: TD3RenderEntityLocal): Boolean;
    procedure DecalOnEntity(const ADef: TD3RenderEntityLocal; const AInfo: TD3DecalProjectionInfo);
    function CheckedDef(const AEntityHandle: Integer; const AWhat: string): TD3RenderEntityLocal;
  public
    /// <summary>Over the parts of a world (not owned)</summary>
    constructor Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences; const AEntities: TD3EntityDefList;
      const AMaterials: ID3RenderMaterials; const ADynamicModels: TD3DynamicModels);
    /// <summary>ProjectDecalOntoWorld</summary>
    procedure ProjectDecalOntoWorld(const AWinding: array of TGeoTexturedPoint; const AProjectionOrigin: TGeoVec3;
      const AParallel: Boolean; const AFadeDepth: Single; const AMaterialName: AnsiString; const AStartTime: Integer);
    /// <summary>ProjectDecal</summary>
    procedure ProjectDecal(const AEntityHandle: Integer; const AWinding: array of TGeoTexturedPoint;
      const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
      const AMaterialName: AnsiString; const AStartTime: Integer);
    /// <summary>ProjectOverlay</summary>
    procedure ProjectOverlay(const AEntityHandle: Integer; const ALocalTextureAxis: TD3OverlayAxes;
      const AMaterialName: AnsiString);
    /// <summary>RemoveDecals</summary>
    procedure RemoveDecals(const AEntityHandle: Integer);
    /// <summary>The counts of the decals and overlays of an entity</summary>
    function DecalStats(const AEntityHandle: Integer): TD3DecalStats;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TexturedWinding,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.DecalMaterial.Intf,
  DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.DecalProjection, DelphiDoom.D3Render.RenderModelDecal,
  DelphiDoom.D3Render.RenderModelOverlay, DelphiDoom.D3Render.OverlaidModel.Intf;

const
  // the areas the projection volume may touch (areas[10] of the original)
  MAX_DECAL_AREAS = 10;
  SBadHandle = 'idRenderWorld::%s: index = %d';
  SProjectDecal = 'ProjectOverlay';

{ TD3DecalProjector }

constructor TD3DecalProjector.Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences;
  const AEntities: TD3EntityDefList; const AMaterials: ID3RenderMaterials; const ADynamicModels: TD3DynamicModels);
begin
  inherited Create;
  FTree := ATree;
  FRefs := ARefs;
  FEntities := AEntities;
  FMaterials := AMaterials;
  FDynamicModels := ADynamicModels;
end;

function TD3DecalProjector.DecalInfoOf(const AMaterialName: AnsiString): TD3DecalInfo;
var
  LDecalMaterial: ID3RenderDecalMaterial;
begin
  if Supports(FMaterials.FindMaterial(AMaterialName), ID3RenderDecalMaterial, LDecalMaterial) then
    Result := LDecalMaterial.DecalInfo
  else
    Result := TD3DecalInfo.Standard;
end;

function TD3DecalProjector.CreateInfo(out AInfo: TD3DecalProjectionInfo; const AWinding: array of TGeoTexturedPoint;
  const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
  const AMaterialName: AnsiString; const AStartTime: Integer): Boolean;
var
  LWinding: TGeoTexturedWinding;
  LIndex: Integer;
begin
  LWinding := TGeoTexturedWinding.Create;
  try
    for LIndex := 0 to High(AWinding) do
      LWinding.AddPoint(AWinding[LIndex]);
    Result := TD3DecalProjection.CreateProjectionInfo(AInfo, LWinding, AProjectionOrigin, AParallel, AFadeDepth,
      AMaterialName, DecalInfoOf(AMaterialName), AStartTime);
  finally
    LWinding.Free;
  end;
end;

function TD3DecalProjector.IsStaticModel(const ADef: TD3RenderEntityLocal): Boolean;
var
  LDynamic: ID3DynamicRenderModel;
begin
  // completely ignore any dynamic or callback models
  if not Assigned(ADef.Parms.Model) or ADef.Parms.HasCallback then
    Exit(False);
  Result := not Supports(ADef.Parms.Model, ID3DynamicRenderModel, LDynamic) or
    (LDynamic.DynamicKind = TD3DynamicModelKind.StaticModel);
end;

function TD3DecalProjector.AllowsOverlays(const ADef: TD3RenderEntityLocal): Boolean;
var
  LMaterial: ID3RenderMaterial;
begin
  if ADef.Parms.CustomShader = '' then
    Exit(True);
  LMaterial := FMaterials.FindMaterial(ADef.Parms.CustomShader);
  Result := not Assigned(LMaterial) or LMaterial.Info.AllowOverlays;
end;

procedure TD3DecalProjector.DecalOnEntity(const ADef: TD3RenderEntityLocal; const AInfo: TD3DecalProjectionInfo);
var
  LBounds: TGeoBounds;
  LLocalInfo: TD3DecalProjectionInfo;
begin
  LBounds.FromTransformedBounds(ADef.Parms.Model.Bounds, ADef.Parms.Origin, ADef.Parms.Axis);
  // if the model bounds do not overlap with the projection bounds
  if not AInfo.ProjectionBounds.IntersectsBounds(LBounds) then
    Exit;
  // transform the bounding planes, fade planes and texture axis into local space
  LLocalInfo := TD3DecalProjection.GlobalProjectionInfoToLocal(AInfo, ADef.Parms.Origin, ADef.Parms.Axis);
  LLocalInfo.Force := ADef.Parms.CustomShader <> '';
  if not Assigned(ADef.Decals) then
    ADef.Decals := TD3RenderModelDecal.Create;
  ADef.Decals.CreateDecal(ADef.Parms.Model, FMaterials, LLocalInfo);
end;

procedure TD3DecalProjector.ProjectDecalOntoWorld(const AWinding: array of TGeoTexturedPoint;
  const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
  const AMaterialName: AnsiString; const AStartTime: Integer);
var
  LInfo: TD3DecalProjectionInfo;
  LAreas: TArray<Integer>;
  LNumAreas, LIndex: Integer;
  LDef: TD3RenderEntityLocal;
begin
  if not CreateInfo(LInfo, AWinding, AProjectionOrigin, AParallel, AFadeDepth, AMaterialName, AStartTime) then
    Exit;
  // get the world areas touched by the projection volume
  SetLength(LAreas, MAX_DECAL_AREAS);
  LNumAreas := FTree.BoundsInAreas(LInfo.ProjectionBounds, LAreas, MAX_DECAL_AREAS);
  // check all areas for models
  for LIndex := 0 to LNumAreas - 1 do
    for LDef in FRefs.EntitiesOf(LAreas[LIndex]) do
    begin
      if not IsStaticModel(LDef) or not AllowsOverlays(LDef) then
        Continue;
      DecalOnEntity(LDef, LInfo);
    end;
end;

function TD3DecalProjector.CheckedDef(const AEntityHandle: Integer; const AWhat: string): TD3RenderEntityLocal;
begin
  if (AEntityHandle < 0) or (AEntityHandle >= FEntities.Count) then
    raise ED3RenderException.CreateFmt(SBadHandle, [AWhat, AEntityHandle]);
  Result := FEntities.Find(AEntityHandle);
end;

procedure TD3DecalProjector.ProjectDecal(const AEntityHandle: Integer; const AWinding: array of TGeoTexturedPoint;
  const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
  const AMaterialName: AnsiString; const AStartTime: Integer);
var
  LDef: TD3RenderEntityLocal;
  LInfo: TD3DecalProjectionInfo;
begin
  // the original names ProjectOverlay in the message of all three
  LDef := CheckedDef(AEntityHandle, SProjectDecal);
  if not Assigned(LDef) or not IsStaticModel(LDef) then
    Exit;
  if not CreateInfo(LInfo, AWinding, AProjectionOrigin, AParallel, AFadeDepth, AMaterialName, AStartTime) then
    Exit;
  // the custom shader is not checked here (ProjectDecalOntoWorld does)
  DecalOnEntity(LDef, LInfo);
end;

procedure TD3DecalProjector.ProjectOverlay(const AEntityHandle: Integer; const ALocalTextureAxis: TD3OverlayAxes;
  const AMaterialName: AnsiString);
var
  LDef: TD3RenderEntityLocal;
  LDynamic: ID3DynamicRenderModel;
  LModel: ID3RenderModel;
  LOverlaid: ID3OverlaidModel;
begin
  LDef := CheckedDef(AEntityHandle, SProjectDecal);
  if not Assigned(LDef) then
    Exit;
  // FIXME of the original: probably should be MD5 only
  if not Supports(LDef.Parms.Model, ID3DynamicRenderModel, LDynamic) or
    (LDynamic.DynamicKind <> TD3DynamicModelKind.CachedModel) then
    Exit;
  LModel := FDynamicModels.EntityDefDynamicModel(LDef);
  // the overlays work on the surfaces of the snapshot, not on the overlay surfaces already added (NumBaseSurfaces)
  if Supports(LModel, ID3OverlaidModel, LOverlaid) then
    LModel := LOverlaid.BaseModel;
  if not Assigned(LModel) then
    Exit;
  if not Assigned(LDef.Overlay) then
    LDef.Overlay := TD3RenderModelOverlay.Create;
  LDef.Overlay.CreateOverlay(LModel, FMaterials, ALocalTextureAxis, AMaterialName);
end;

procedure TD3DecalProjector.RemoveDecals(const AEntityHandle: Integer);
var
  LDef: TD3RenderEntityLocal;
begin
  LDef := CheckedDef(AEntityHandle, SProjectDecal);
  if Assigned(LDef) then
    LDef.FreeDecalsAndOverlay;
end;

function TD3DecalProjector.DecalStats(const AEntityHandle: Integer): TD3DecalStats;
var
  LDef: TD3RenderEntityLocal;
  LDecal: TD3RenderModelDecal;
  LMaterial: Integer;
begin
  Result := Default(TD3DecalStats);
  LDef := FEntities.Find(AEntityHandle);
  if not Assigned(LDef) then
    Exit;
  LDecal := LDef.Decals;
  while Assigned(LDecal) do
  begin
    Inc(Result.Blocks);
    Inc(Result.Vertexes, LDecal.NumVerts);
    Inc(Result.Indexes, LDecal.NumIndexes);
    LDecal := LDecal.Next;
  end;
  if Assigned(LDef.Overlay) then
  begin
    Result.OverlayMaterials := LDef.Overlay.MaterialCount;
    for LMaterial := 0 to LDef.Overlay.MaterialCount - 1 do
      Inc(Result.OverlaySurfaces, Length(LDef.Overlay.Surfaces[LMaterial]));
  end;
end;

end.
