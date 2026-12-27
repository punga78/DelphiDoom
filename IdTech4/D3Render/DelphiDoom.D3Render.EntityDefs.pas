{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the entity definitions                   }
{                                                                              }
{  Port of idRenderWorldLocal::AddEntityDef, UpdateEntityDef, FreeEntityDef,   }
{  GetRenderEntity (RenderWorld.cpp), AddWorldModelEntities, FreeDefs          }
{  (RenderWorld_load.cpp) and R_CreateEntityRefs (tr_lightrun.cpp) of the      }
{  Doom 3 GPL Source Code, without decals and demos (the interactions are      }
{  freed with the derived data).                                               }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.EntityDefs;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.AreaTree, DelphiDoom.D3Render.AreaRefs,
  DelphiDoom.D3Render.Interactions;

type
  /// <summary>
  ///   The entities of a render world by handle (entityDefs). A handle is reused once it is free (FindNull); the
  ///   first handles are the models of the areas, put straight into their area at load time. Updating a
  ///   definition takes its references out of the areas and pushes the corners of its bounds down the tree again.
  ///   Changing or freeing a definition frees its interactions and its dynamic model (R_FreeEntityDefDerivedData).
  ///   <para>The list owns the definitions; the tree, the references and the interactions are the world's.</para>
  /// </summary>
  TD3EntityDefList = class
  strict private
    FDefs: TList<TD3RenderEntityLocal>;
    FTree: TD3AreaTree;
    FRefs: TD3AreaReferences;
    FInteractions: TD3InteractionTable;
    FLog: IIdLibLog;
    procedure Printf(const AMessage: string);
    function FindNull: Integer;
    procedure CreateEntityRefs(const ADef: TD3RenderEntityLocal);
    procedure FreeDerivedData(const ADef: TD3RenderEntityLocal; const AKeepDecals: Boolean);
    function SameParms(const AOld, ANew: TD3RenderEntityParms): Boolean;
  public
    /// <summary>
    ///   A list over the tree, the references and the interactions of the world (not owned); the log may be nil
    /// </summary>
    constructor Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences;
      const AInteractions: TD3InteractionTable; const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>The number of handles, free ones included</summary>
    function Count: Integer;
    /// <summary>The definition of a handle, nil if free or out of range</summary>
    function Find(const AHandle: Integer): TD3RenderEntityLocal;
    /// <summary>AddEntityDef: the first free handle, or a new one; then UpdateEntityDef</summary>
    function Add(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>
    ///   UpdateEntityDef: a handle out of 0..D3_LUDICROUS_INDEX, or no model and no callback, is an error; a new
    ///   handle grows the list. Nothing changes if the parameters are the same (and there is no ForceUpdate); with a
    ///   callback and the same bounds, origin, axis and model only the parameters are kept
    /// </summary>
    procedure Update(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>FreeEntityDef: a bad or free handle only prints a message</summary>
    procedure FreeDef(const AHandle: Integer);
    /// <summary>GetRenderEntity: false (and a message) for a bad or free handle</summary>
    function GetParms(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    /// <summary>
    ///   AddWorldModelEntities for one area: a definition with the model of the area (identity axis, shader
    ///   parameters 0..3 at 1) put straight into its area, not by its bounds
    /// </summary>
    function AddWorldArea(const AAreaNum: Integer; const AModel: ID3RenderModel): Integer;
    /// <summary>FreeDefs: frees every entity</summary>
    procedure FreeAll;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.EntityBoundsModel.Intf;

const
  SNullModel = 'idRenderWorld::UpdateEntityDef: NULL hModel';
  SBadIndex = 'idRenderWorld::UpdateEntityDef: index = %d';
  SFreeOutOfRange = 'idRenderWorld::FreeEntityDef: handle %d > %d';
  SFreeNull = 'idRenderWorld::FreeEntityDef: handle %d is NULL';
  SGetOutOfRange = 'idRenderWorld::GetRenderEntity: invalid handle %d [0, %d]';
  SGetNull = 'idRenderWorld::GetRenderEntity: handle %d is NULL';
  SBadAreaModel = 'idRenderWorldLocal::InitFromMap: bad area model lookup';

{ TD3EntityDefList }

constructor TD3EntityDefList.Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences;
  const AInteractions: TD3InteractionTable; const ALog: IIdLibLog);
begin
  inherited Create;
  FDefs := TList<TD3RenderEntityLocal>.Create;
  FTree := ATree;
  FRefs := ARefs;
  FInteractions := AInteractions;
  FLog := ALog;
end;

procedure TD3EntityDefList.FreeDerivedData(const ADef: TD3RenderEntityLocal; const AKeepDecals: Boolean);
begin
  // free all the interactions
  FInteractions.FreeEntityInteractions(ADef);
  // clear the dynamic model if present
  ADef.DynamicModel := nil;
  if not AKeepDecals then
    ADef.FreeDecalsAndOverlay;
  // free the entityRefs from the areas
  FRefs.RemoveEntityRefs(ADef);
end;

destructor TD3EntityDefList.Destroy;
begin
  FreeAll;
  FDefs.Free;
  inherited Destroy;
end;

procedure TD3EntityDefList.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Printf(AMessage + #10);
end;

function TD3EntityDefList.Count: Integer;
begin
  Result := FDefs.Count;
end;

function TD3EntityDefList.Find(const AHandle: Integer): TD3RenderEntityLocal;
begin
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
    Exit(nil);
  Result := FDefs[AHandle];
end;

function TD3EntityDefList.FindNull: Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FDefs.Count - 1 do
    if not Assigned(FDefs[LIndex]) then
      Exit(LIndex);
  Result := -1;
end;

function TD3EntityDefList.Add(const AParms: TD3RenderEntityParms): Integer;
begin
  // try and reuse a free spot
  Result := FindNull;
  if Result = -1 then
    Result := FDefs.Add(nil);
  Update(Result, AParms);
end;

function TD3EntityDefList.SameParms(const AOld, ANew: TD3RenderEntityParms): Boolean;
var
  LIndex: Integer;
begin
  // an entity with joints is never the same (the original checks !re->joints first)
  Result := (Length(ANew.Joints) = 0) and (Length(AOld.Joints) = 0) and (AOld.Model = ANew.Model) and
    (AOld.HasCallback = ANew.HasCallback) and AOld.Bounds.Compare(ANew.Bounds) and AOld.Origin.Compare(ANew.Origin) and
    AOld.Axis.Compare(ANew.Axis) and (AOld.SuppressSurfaceInViewId = ANew.SuppressSurfaceInViewId) and
    (AOld.AllowSurfaceInViewId = ANew.AllowSurfaceInViewId) and (AOld.ForceUpdate = ANew.ForceUpdate) and
    (AOld.NoShadow = ANew.NoShadow) and (AOld.SuppressShadowInViewId = ANew.SuppressShadowInViewId) and
    (AOld.SuppressShadowInLightId = ANew.SuppressShadowInLightId) and (AOld.CustomSkin = ANew.CustomSkin) and
    (AOld.CustomShader = ANew.CustomShader) and (AOld.XrayIndex = ANew.XrayIndex) and
    (AOld.ReferenceShader = ANew.ReferenceShader) and
    // the original compares the pointer to the camera's renderView, which stays the same while it moves
    (AOld.HasRemoteView = ANew.HasRemoteView);
  if not Result then
    Exit;
  for LIndex := 0 to D3_MAX_ENTITY_SHADER_PARMS - 1 do
    if AOld.ShaderParms[LIndex] <> ANew.ShaderParms[LIndex] then
      Exit(False);
  for LIndex := 0 to D3_MAX_RENDERENTITY_GUI - 1 do
    if AOld.Guis[LIndex] <> ANew.Guis[LIndex] then
      Exit(False);
end;

procedure TD3EntityDefList.Update(const AHandle: Integer; const AParms: TD3RenderEntityParms);
var
  LDef: TD3RenderEntityLocal;
  LParms: TD3RenderEntityParms;
begin
  if not Assigned(AParms.Model) and not AParms.HasCallback then
    raise ED3RenderException.Create(SNullModel);
  // create new slots if needed
  if (AHandle < 0) or (AHandle > D3_LUDICROUS_INDEX) then
    raise ED3RenderException.CreateFmt(SBadIndex, [AHandle]);
  while AHandle >= FDefs.Count do
    FDefs.Add(nil);

  LDef := FDefs[AHandle];
  if Assigned(LDef) then
  begin
    if not AParms.ForceUpdate then
    begin
      // check for exact match
      if not Assigned(LDef.DynamicModel) and SameParms(LDef.Parms, AParms) then
      begin
        // the camera the original points to has moved all the same
        LParms := LDef.Parms;
        LParms.RemoteView := AParms.RemoteView;
        LDef.Parms := LParms;
        Exit;
      end;
      // with a callback, the same bounds, origin, axis and model leave the references as they are
      if AParms.HasCallback and AParms.Axis.Compare(LDef.Parms.Axis) and AParms.Origin.Compare(LDef.Parms.Origin) and
        AParms.Bounds.Compare(LDef.ReferenceBounds) and (AParms.Model = LDef.Parms.Model) then
      begin
        // only clear the dynamic model and interaction surfaces if they exist (R_ClearEntityDefDynamicModel)
        FInteractions.ClearEntitySurfaces(LDef);
        LDef.DynamicModel := nil;
        LDef.Parms := AParms;
        Exit;
      end;
    end;
    // save any decals if the model is the same, allowing marks to move with entities
    FreeDerivedData(LDef, LDef.Parms.Model = AParms.Model);
  end
  else
  begin
    // creating a new one
    LDef := TD3RenderEntityLocal.Create(AHandle);
    FDefs[AHandle] := LDef;
  end;

  LDef.Parms := AParms;
  LDef.ModelMatrix := TD3Transform.AxisToModelMatrix(AParms.Axis, AParms.Origin);
  // based on the model bounds, add references in each area that may contain the updated surface
  CreateEntityRefs(LDef);
end;

procedure TD3EntityDefList.CreateEntityRefs(const ADef: TD3RenderEntityLocal);
var
  LCorners: array[0..7] of TIdVec3;
  LAreas: TList<Integer>;
  LArea: Integer;
  LBoundsModel: ID3EntityBoundsRenderModel;
begin
  // if the entity hasn't been fully specified due to expensive animation calcs for md5 and particles, use the
  // provided conservative bounds
  if ADef.Parms.HasCallback then
    ADef.ReferenceBounds := ADef.Parms.Bounds
  else if Supports(ADef.Parms.Model, ID3EntityBoundsRenderModel, LBoundsModel) then
    // hModel->Bounds( &parms ): a beam is bounded by its end point
    ADef.ReferenceBounds := LBoundsModel.EntityBounds(ADef.Parms)
  else
    ADef.ReferenceBounds := ADef.Parms.Model.Bounds;

  // some models, like empty particles, may not need to be added at all
  if ADef.ReferenceBounds.IsCleared then
    Exit;

  TD3Transform.BoxCorners(ADef.ReferenceBounds, ADef.ModelMatrix, LCorners);
  LAreas := TList<Integer>.Create;
  try
    // push these points down the BSP tree into areas
    FTree.PushVolumeIntoTree(LCorners, 8, LAreas);
    for LArea in LAreas do
      FRefs.AddEntityRef(ADef, LArea);
  finally
    LAreas.Free;
  end;
end;

procedure TD3EntityDefList.FreeDef(const AHandle: Integer);
var
  LDef: TD3RenderEntityLocal;
begin
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
  begin
    Printf(Format(SFreeOutOfRange, [AHandle, FDefs.Count]));
    Exit;
  end;
  LDef := FDefs[AHandle];
  if not Assigned(LDef) then
  begin
    Printf(Format(SFreeNull, [AHandle]));
    Exit;
  end;
  FreeDerivedData(LDef, False);
  FDefs[AHandle] := nil;
  LDef.Free;
end;

function TD3EntityDefList.GetParms(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  AParms := Default(TD3RenderEntityParms);
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
  begin
    Printf(Format(SGetOutOfRange, [AHandle, FDefs.Count]));
    Exit(False);
  end;
  if not Assigned(FDefs[AHandle]) then
  begin
    Printf(Format(SGetNull, [AHandle]));
    Exit(False);
  end;
  AParms := FDefs[AHandle].Parms;
  Result := True;
end;

function TD3EntityDefList.AddWorldArea(const AAreaNum: Integer; const AModel: ID3RenderModel): Integer;
var
  LDef: TD3RenderEntityLocal;
  LParms: TD3RenderEntityParms;
begin
  if not Assigned(AModel) or not AModel.IsStaticWorldModel then
    raise ED3RenderException.Create(SBadAreaModel);
  // try and reuse a free spot
  Result := FindNull;
  if Result = -1 then
    Result := FDefs.Add(nil);
  LDef := TD3RenderEntityLocal.Create(Result);
  FDefs[Result] := LDef;

  LParms := Default(TD3RenderEntityParms);
  LParms.Model := AModel;
  LParms.Axis := TIdMat3.Identity;
  // in case an explicit shader is used on the world, we don't want it to have a 0 alpha or color
  LParms.ShaderParms[0] := 1;
  LParms.ShaderParms[1] := 1;
  LParms.ShaderParms[2] := 1;
  LParms.ShaderParms[3] := 1;
  LDef.Parms := LParms;
  LDef.IsWorldArea := True;
  LDef.NeedsPortalSky := AModel.NeedsPortalSky;
  LDef.ReferenceBounds := AModel.Bounds;
  LDef.ModelMatrix := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin);
  FRefs.AddEntityRef(LDef, AAreaNum);
end;

procedure TD3EntityDefList.FreeAll;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FDefs.Count - 1 do
    if Assigned(FDefs[LIndex]) then
      FreeDef(LIndex);
end;

end.
