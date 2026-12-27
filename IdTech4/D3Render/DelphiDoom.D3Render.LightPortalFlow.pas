{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the flow of a light through the portals   }
{                                                                              }
{  Port of idRenderWorldLocal::FloodLightThroughArea_r and                     }
{  FlowLightThroughPortals (RenderWorld_portals.cpp) of the Doom 3 GPL Source  }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightPortalFlow;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Portal,
  DelphiDoom.D3Render.PortalGraph, DelphiDoom.D3Render.AreaRefs, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   Flows a light from the area of its origin through the portals that face away from the light center
  ///   (FlowLightThroughPortals, <c>r_useLightPortalFlow</c> 1), clipping every portal winding to the planes of the
  ///   stack and then to the six planes of the light, and narrowing the stack with the planes from the light center
  ///   through the edges of what is left. Every visit of an area adds a reference (AddLightRefToArea): an area reached
  ///   through two chains of portals has <b>two</b> references, as in the original.
  ///   <para>Unlike the flow of a view, the state of the portals (closed doors), the fog and the screen do not matter,
  ///   and the plane of the portal is not added to the stack. A light whose origin is in no area gets no reference.
  ///   The world uses it only for shadow casting lights with a prelight model (R_CreateLightRefs). Neither the graph
  ///   nor the references are owned.</para>
  /// </summary>
  TD3LightPortalFlow = class
  strict private
    FGraph: TD3PortalGraph;
    FRefs: TD3AreaReferences;
    FPath: TList<TD3Portal>;
    FRoot: TD3PortalStack;
    procedure FloodLightThroughArea(const ALight: TD3RenderLightLocal; const AAreaNum: Integer;
      const AStack: TD3PortalStack);
  public
    /// <summary>A flow over the portals of the graph that adds the references to these lists (neither owned)</summary>
    constructor Create(const AGraph: TD3PortalGraph; const ARefs: TD3AreaReferences);
    destructor Destroy; override;
    /// <summary>
    ///   FlowLightThroughPortals: a reference in each area that the light center flows into, from <c>AreaNum</c>
    ///   of the light with its six frustum planes; nothing when <c>AreaNum</c> is -1
    /// </summary>
    procedure FlowLightThroughPortals(const ALight: TD3RenderLightLocal);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Winding;

{ TD3LightPortalFlow }

constructor TD3LightPortalFlow.Create(const AGraph: TD3PortalGraph; const ARefs: TD3AreaReferences);
begin
  inherited Create;
  FGraph := AGraph;
  FRefs := ARefs;
  FPath := TList<TD3Portal>.Create;
end;

destructor TD3LightPortalFlow.Destroy;
begin
  FPath.Free;
  inherited Destroy;
end;

procedure TD3LightPortalFlow.FloodLightThroughArea(const ALight: TD3RenderLightLocal; const AAreaNum: Integer;
  const AStack: TD3PortalStack);
var
  LPortal: TD3Portal;
  LDistance: Single;
  LNewStack: TD3PortalStack;
  LWinding: TGeoWinding;
  LIndex, LNext, LAddPlanes: Integer;
  LOrigin, LV1, LV2: TIdVec3;
  LVisible: Boolean;
begin
  // add an areaRef
  FRefs.AddLightRef(ALight, AAreaNum);

  LOrigin := ALight.GlobalLightOrigin;
  // go through all the portals
  for LPortal in FGraph.PortalsOfArea(AAreaNum) do
  begin
    // make sure this portal is facing away from the view
    LDistance := LPortal.Plane.Distance(LOrigin);
    if LDistance < -0.1 then
      Continue;

    // make sure the portal isn't in our stack trace, which would cause an infinite loop
    if FPath.Contains(LPortal) then
      Continue;

    // if we are very close to the portal surface, don't bother clipping it, which tends to give epsilon problems
    // that make the area vanish
    if LDistance < 1.0 then
    begin
      // go through this portal with the planes of the stack
      FPath.Add(LPortal);
      try
        FloodLightThroughArea(ALight, LPortal.IntoArea, AStack);
      finally
        FPath.Delete(FPath.Count - 1);
      end;
      Continue;
    end;

    LWinding := LPortal.Winding.Copy;
    try
      // clip the portal winding to all of the planes
      for LIndex := 0 to AStack.NumPortalPlanes - 1 do
        if not LWinding.ClipInPlace(-AStack.PortalPlanes[LIndex], 0) then
          Break;
      if LWinding.NumPoints = 0 then
        Continue; // portal not visible
      // also always clip to the original light planes, because they aren't necessarily extending to infinity like a
      // view frustum
      for LIndex := 0 to FRoot.NumPortalPlanes - 1 do
        if not LWinding.ClipInPlace(-FRoot.PortalPlanes[LIndex], 0) then
          Break;
      LVisible := LWinding.NumPoints > 0;
      if LVisible then
      begin
        // generate a set of clipping planes that will further restrict the visible view beyond just the scissor rect
        LAddPlanes := LWinding.NumPoints;
        if LAddPlanes > D3_MAX_PORTAL_PLANES then
          LAddPlanes := D3_MAX_PORTAL_PLANES;

        LNewStack.NumPortalPlanes := 0;
        for LIndex := 0 to LAddPlanes - 1 do
        begin
          LNext := LIndex + 1;
          if LNext = LWinding.NumPoints then
            LNext := 0;
          LV1 := LOrigin - LWinding[LIndex];
          LV2 := LOrigin - LWinding[LNext];
          LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].Zero;
          LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].SetNormal(LV2.Cross(LV1));
          // if it is degenerate, skip the plane
          if LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].NormalizeSelf < 0.01 then
            Continue;
          LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].FitThroughPoint(LOrigin);
          Inc(LNewStack.NumPortalPlanes);
        end;
      end;
    finally
      LWinding.Free;
    end;
    if not LVisible then
      Continue; // portal not visible

    // go through this portal
    FPath.Add(LPortal);
    try
      FloodLightThroughArea(ALight, LPortal.IntoArea, LNewStack);
    finally
      FPath.Delete(FPath.Count - 1);
    end;
  end;
end;

procedure TD3LightPortalFlow.FlowLightThroughPortals(const ALight: TD3RenderLightLocal);
var
  LIndex: Integer;
begin
  // if the light origin areaNum is not in a valid area, the light won't have any area refs
  if ALight.AreaNum = -1 then
    Exit;

  FRoot := Default(TD3PortalStack);
  FRoot.NumPortalPlanes := 6;
  for LIndex := 0 to 5 do
    FRoot.PortalPlanes[LIndex] := ALight.FrustumPlanes[LIndex];
  FPath.Clear;
  FloodLightThroughArea(ALight, ALight.AreaNum, FRoot);
end;

end.
