{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - what a view sees                         }
{                                                                              }
{  Port of idRenderWorldLocal::FindViewLightsAndEntities, AddAreaRefs,         }
{  AddAreaEntityRefs, CullEntityByPortals, AddAreaLightRefs and                }
{  CullLightByPortals (RenderWorld_portals.cpp) of the Doom 3 GPL Source       }
{  Code, without models, decals and the debug cvars. Copyright (C) 1999-2011   }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ViewFinder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.AreaTree,
  DelphiDoom.D3Render.PortalGraph, DelphiDoom.D3Render.AreaRefs, DelphiDoom.D3Render.EntityDef,
  DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.ViewSetup, DelphiDoom.D3Render.PortalFog;

type
  /// <summary>
  ///   Finds the areas, entities and lights of a view: the area of the eye, the areas connected to it (for the
  ///   lights behind doors), the flow through the portals with the five planes of the view and, in each area
  ///   reached, the entities whose bounds are not culled by the planes of the stack and the lights whose box has a
  ///   back face visible through it. Every entity or light gets the union of the scissors of the stacks that saw it.
  ///   <para>Cvars at their defaults: r_usePortals 1 (unless the view says <c>NoPortals</c>), r_singleArea 0,
  ///   r_singleEntity and r_singleLight -1, r_skipSuppress 0, r_useEntityCulling 1, r_useCulling 2,
  ///   r_useLightCulling 3. A light behind a closed door is culled when it casts shadows (its parameters and its
  ///   material). The tree, graph and references are not owned.</para>
  /// </summary>
  TD3ViewFinder = class
  strict private
    FTree: TD3AreaTree;
    FGraph: TD3PortalGraph;
    FRefs: TD3AreaReferences;
    FFog: TD3PortalFog;
    FSetup: TD3ViewSetup;
    FConnected: TArray<Boolean>;
    FEntities: TList<TD3ViewDef>;
    FLights: TList<TD3ViewDef>;
    FEntitySlots: TDictionary<TD3RenderEntityLocal, Integer>;
    FLightSlots: TDictionary<TD3RenderLightLocal, Integer>;
    procedure AddAreaRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
    procedure AddAreaEntityRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
    procedure AddAreaLightRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
    function CullLightByPortals(const ALight: TD3RenderLightLocal; const AStack: TD3PortalStack): Boolean;
  public
    /// <summary>A finder over the parts of a world (not owned); without the fog no portal is fogged out</summary>
    constructor Create(const ATree: TD3AreaTree; const AGraph: TD3PortalGraph; const ARefs: TD3AreaReferences;
      const AFog: TD3PortalFog = nil);
    destructor Destroy; override;
    /// <summary>What the view sees</summary>
    function FindView(const AView: TD3RenderView): TD3ViewResult;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.PortalFlood, DelphiDoom.D3Render.RenderModelDecal;

{ TD3ViewFinder }

constructor TD3ViewFinder.Create(const ATree: TD3AreaTree; const AGraph: TD3PortalGraph;
  const ARefs: TD3AreaReferences; const AFog: TD3PortalFog);
begin
  inherited Create;
  FTree := ATree;
  FGraph := AGraph;
  FRefs := ARefs;
  FFog := AFog;
  FEntities := TList<TD3ViewDef>.Create;
  FLights := TList<TD3ViewDef>.Create;
  FEntitySlots := TDictionary<TD3RenderEntityLocal, Integer>.Create;
  FLightSlots := TDictionary<TD3RenderLightLocal, Integer>.Create;
end;

destructor TD3ViewFinder.Destroy;
begin
  FLightSlots.Free;
  FEntitySlots.Free;
  FLights.Free;
  FEntities.Free;
  inherited Destroy;
end;

procedure TD3ViewFinder.AddAreaEntityRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
var
  LEntity: TD3RenderEntityLocal;
  LSlot: Integer;
  LViewDef: TD3ViewDef;
begin
  for LEntity in FRefs.EntitiesOf(AAreaNum) do
  begin
    // remove decals that are completely faded away (R_FreeEntityDefFadedDecals, seventh slice)
    LEntity.Decals := TD3RenderModelDecal.RemoveFadedDecals(LEntity.Decals, FSetup.View.Time);

    // check for completely suppressing the model
    if (LEntity.Parms.SuppressSurfaceInViewId <> 0) and
      (LEntity.Parms.SuppressSurfaceInViewId = FSetup.View.ViewId) then
      Continue;
    if (LEntity.Parms.AllowSurfaceInViewId <> 0) and (LEntity.Parms.AllowSurfaceInViewId <> FSetup.View.ViewId) then
      Continue;

    // cull reference bounds: culled out through this portal chain, but it might still be visible through others
    if TD3Transform.CullLocalBox(LEntity.ReferenceBounds, LEntity.ModelMatrix, AStack.PortalPlanes,
      AStack.NumPortalPlanes) then
      Continue;

    // R_SetEntityDefViewEntity: one view entity per definition, with a cleared scissor
    if not FEntitySlots.TryGetValue(LEntity, LSlot) then
    begin
      LViewDef.Handle := LEntity.Index;
      LViewDef.ScissorRect.Clear;
      LSlot := FEntities.Add(LViewDef);
      FEntitySlots.Add(LEntity, LSlot);
    end;
    // possibly expand the scissor rect
    LViewDef := FEntities[LSlot];
    LViewDef.ScissorRect.Union(AStack.Rect);
    FEntities[LSlot] := LViewDef;
  end;
end;

function TD3ViewFinder.CullLightByPortals(const ALight: TD3RenderLightLocal; const AStack: TD3PortalStack): Boolean;
var
  LSide, LIndex: Integer;
  LWinding: TGeoWinding;
  LVisible: Boolean;
begin
  // r_useLightCulling >= 2: exact clip of the light faces against all the planes but the last (lights are not near
  // clipped)
  for LSide := 0 to 5 do
  begin
    // the planes of the light face out from it, so the ones with the view origin on the negative side are the back
    // faces, which must have some fragment inside the portal stack to be visible
    // projected lights may have one of the frustums degenerated
    if not Assigned(ALight.FrustumWindings[LSide]) then
      Continue;
    if ALight.FrustumPlanes[LSide].Distance(FSetup.View.ViewOrigin) >= 0 then
      Continue;
    LWinding := ALight.FrustumWindings[LSide].Copy;
    try
      for LIndex := 0 to AStack.NumPortalPlanes - 2 do
        if not LWinding.ClipInPlace(-AStack.PortalPlanes[LIndex]) then
          Break;
      LVisible := LWinding.NumPoints > 0;
    finally
      LWinding.Free;
    end;
    // part of the winding is visible through the stack, so the light is not culled
    if LVisible then
      Exit(False);
  end;
  // none of the light surfaces were visible
  Result := True;
end;

procedure TD3ViewFinder.AddAreaLightRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
var
  LLight: TD3RenderLightLocal;
  LSlot: Integer;
  LViewDef: TD3ViewDef;
begin
  for LLight in FRefs.LightsOf(AAreaNum) do
  begin
    // check for being closed off behind a door; a light that doesn't cast shadows will still light even if it is
    // behind a door
    if not LLight.Parms.NoShadows and LLight.LightCastsShadows and (LLight.AreaNum <> -1) and
      not FConnected[LLight.AreaNum] then
      Continue;

    // cull frustum: culled out through this portal chain, but it might still be visible through others
    if CullLightByPortals(LLight, AStack) then
      Continue;

    if not FLightSlots.TryGetValue(LLight, LSlot) then
    begin
      LViewDef.Handle := LLight.Index;
      LViewDef.ScissorRect.Clear;
      LSlot := FLights.Add(LViewDef);
      FLightSlots.Add(LLight, LSlot);
    end;
    // expand the scissor rect
    LViewDef := FLights[LSlot];
    LViewDef.ScissorRect.Union(AStack.Rect);
    FLights[LSlot] := LViewDef;
  end;
end;

procedure TD3ViewFinder.AddAreaRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
begin
  // add the models and lights, using more precise culling to the planes
  AddAreaEntityRefs(AAreaNum, AStack);
  AddAreaLightRefs(AAreaNum, AStack);
end;

function TD3ViewFinder.FindView(const AView: TD3RenderView): TD3ViewResult;
var
  LFlood: TD3PortalFlood;
  LSelf: TD3ViewFinder;
  LIndex: Integer;
begin
  FEntities.Clear;
  FLights.Clear;
  FEntitySlots.Clear;
  FLightSlots.Clear;
  FSetup := TD3ViewSetup.Create(AView);
  LFlood := TD3PortalFlood.Create(FGraph, FFog);
  try
    // find the area to start the portal flooding in
    if AView.NoPortals then
      Result.AreaNum := -1
    else
      Result.AreaNum := FTree.PointInArea(AView.InitialViewAreaOrigin);

    // determine all possible connected areas for light-behind-door culling
    FConnected := FGraph.BuildConnectedAreas(Result.AreaNum);

    // the center of projection for flowing through portals may be a different point than initialViewAreaOrigin
    LSelf := Self;
    LFlood.FlowViewThroughPortals(AView.ViewOrigin, FSetup.FrustumPlaneArray, 5, Result.AreaNum, FSetup,
      procedure(const AAreaNum: Integer; const AStack: TD3PortalStack)
      begin
        LSelf.AddAreaRefs(AAreaNum, AStack);
      end);

    Result.Areas := LFlood.ReachedAreas;
    SetLength(Result.AreaScreenRects, FGraph.NumAreas);
    for LIndex := 0 to FGraph.NumAreas - 1 do
      Result.AreaScreenRects[LIndex] := LFlood.AreaScreenRect(LIndex);
    Result.ConnectedAreas := FConnected;
    Result.Entities := FEntities.ToArray;
    Result.Lights := FLights.ToArray;
  finally
    LFlood.Free;
    FSetup.Free;
    FSetup := nil;
  end;
end;

end.
