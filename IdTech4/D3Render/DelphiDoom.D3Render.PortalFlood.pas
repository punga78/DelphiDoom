{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the flow of a view through the portals    }
{                                                                              }
{  Port of idRenderWorldLocal::FloodViewThroughArea_r and                      }
{  FlowViewThroughPortals (RenderWorld_portals.cpp) of the Doom 3 GPL Source   }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.PortalFlood;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Portal, DelphiDoom.D3Render.PortalGraph,
  DelphiDoom.D3Render.ViewSetup, DelphiDoom.D3Render.PortalFog;

type
  /// <summary>
  ///   Flows a view from its area through the portals that are open and face away from the eye, clipping every
  ///   portal winding to the planes of the stack and narrowing the stack with the planes from the eye through the
  ///   edges of what is left. For every area reached it calls the procedure of the references (an area can be
  ///   reached more than once, through different stacks) and widens the screen rectangle of the area.
  ///   <para>The rectangles come from the projection of <c>TD3ViewSetup</c>; they do not stop the flow (as in the
  ///   original). A portal that a fog light closes for this view is not crossed (PortalIsFoggedOut, with the fog of
  ///   the world; without it no portal is fogged out).</para>
  /// </summary>
  TD3PortalFlood = class
  strict private
    FGraph: TD3PortalGraph;
    FFog: TD3PortalFog;
    FSetup: TD3ViewSetup;
    FAddAreaRefs: TD3AreaRefsProc;
    FAreaScreenRect: TArray<TD3ScreenRect>;
    FReached: TArray<Boolean>;
    FPath: TList<TD3Portal>;
    procedure AddAreaRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
    procedure FloodViewThroughArea(const AOrigin: TGeoVec3; const AAreaNum: Integer; const AStack: TD3PortalStack);
  public
    /// <summary>
    ///   A flood over the portals of the graph, with the fog of its portals (neither owned; the fog may be nil)
    /// </summary>
    constructor Create(const AGraph: TD3PortalGraph; const AFog: TD3PortalFog = nil);
    destructor Destroy; override;
    /// <summary>
    ///   FlowViewThroughPortals: from <c>AOrigin</c>, with the planes of the volume (positive side out; zero planes
    ///   is an unbounded volume), starting in <c>AAreaNum</c>. With an area of -1 (outside the world) every area is
    ///   reached once with the scissor of the view. <c>AAddAreaRefs</c> may be nil
    /// </summary>
    procedure FlowViewThroughPortals(const AOrigin: TGeoVec3; const APlanes: array of TGeoPlane;
      const ANumPlanes, AAreaNum: Integer; const ASetup: TD3ViewSetup; const AAddAreaRefs: TD3AreaRefsProc);
    /// <summary>The screen rectangle of an area after the last flow (areaScreenRect); empty if not reached</summary>
    function AreaScreenRect(const AAreaNum: Integer): TD3ScreenRect;
    /// <summary>The area was reached by the last flow (its viewCount is the one of the view)</summary>
    function AreaReached(const AAreaNum: Integer): Boolean;
    /// <summary>The areas reached by the last flow, in increasing order</summary>
    function ReachedAreas: TArray<Integer>;
  end;

implementation

uses
  DelphiDoom.Geometry.Winding;

{ TD3PortalFlood }

constructor TD3PortalFlood.Create(const AGraph: TD3PortalGraph; const AFog: TD3PortalFog);
begin
  inherited Create;
  FGraph := AGraph;
  FFog := AFog;
  FPath := TList<TD3Portal>.Create;
end;

destructor TD3PortalFlood.Destroy;
begin
  FPath.Free;
  inherited Destroy;
end;

procedure TD3PortalFlood.AddAreaRefs(const AAreaNum: Integer; const AStack: TD3PortalStack);
begin
  // mark the viewCount, so r_showPortals can display the considered portals
  FReached[AAreaNum] := True;
  if Assigned(FAddAreaRefs) then
    FAddAreaRefs(AAreaNum, AStack);
end;

procedure TD3PortalFlood.FloodViewThroughArea(const AOrigin: TGeoVec3; const AAreaNum: Integer;
  const AStack: TD3PortalStack);
var
  LPortal: TD3Portal;
  LDistance: Single;
  LNewStack: TD3PortalStack;
  LWinding: TGeoWinding;
  LIndex, LNext, LAddPlanes: Integer;
  LV1, LV2: TGeoVec3;
begin
  // cull models and lights to the current collection of planes
  AddAreaRefs(AAreaNum, AStack);

  if FAreaScreenRect[AAreaNum].IsEmpty then
    FAreaScreenRect[AAreaNum] := AStack.Rect
  else
    FAreaScreenRect[AAreaNum].Union(AStack.Rect);

  // go through all the portals
  for LPortal in FGraph.PortalsOfArea(AAreaNum) do
  begin
    // an enclosing door may have sealed the portal off
    if FGraph.BlockingBitsOf(LPortal.DoublePortal) and D3_PS_BLOCK_VIEW <> 0 then
      Continue;

    // make sure this portal is facing away from the view
    LDistance := LPortal.Plane.Distance(AOrigin);
    if LDistance < -0.1 then
      Continue;

    // make sure the portal isn't in our stack trace, which would cause an infinite loop
    if FPath.Contains(LPortal) then
      Continue;

    // if we are very close to the portal surface, don't bother clipping it, which tends to give epsilon problems
    // that make the area vanish
    if LDistance < 1.0 then
    begin
      // go through this portal
      FPath.Add(LPortal);
      try
        FloodViewThroughArea(AOrigin, LPortal.IntoArea, AStack);
      finally
        FPath.Delete(FPath.Count - 1);
      end;
      Continue;
    end;

    // clip the portal winding to all of the planes
    LWinding := LPortal.Winding.Copy;
    try
      for LIndex := 0 to AStack.NumPortalPlanes - 1 do
        if not LWinding.ClipInPlace(-AStack.PortalPlanes[LIndex], 0) then
          Break;
      if LWinding.NumPoints = 0 then
        Continue; // portal not visible

      // see if it is fogged out
      if Assigned(FFog) and FFog.PortalIsFoggedOut(LPortal, FSetup.ModelViewMatrix, FSetup.View.Time * 0.001) then
        Continue;

      // find the screen pixel bounding box of the remaining portal so we can scissor things outside it
      LNewStack.Rect := FSetup.ScreenRectFromWinding(LWinding);
      // slop might have spread it a pixel outside, so trim it back
      LNewStack.Rect.Intersect(AStack.Rect);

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
        LV1 := AOrigin - LWinding[LIndex];
        LV2 := AOrigin - LWinding[LNext];
        LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].Zero;
        LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].SetNormal(LV2.Cross(LV1));
        // if it is degenerate, skip the plane
        if LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].NormalizeSelf < 0.01 then
          Continue;
        LNewStack.PortalPlanes[LNewStack.NumPortalPlanes].FitThroughPoint(AOrigin);
        Inc(LNewStack.NumPortalPlanes);
      end;
    finally
      LWinding.Free;
    end;

    // the last stack plane is the portal plane
    LNewStack.PortalPlanes[LNewStack.NumPortalPlanes] := LPortal.Plane;
    Inc(LNewStack.NumPortalPlanes);

    FPath.Add(LPortal);
    try
      FloodViewThroughArea(AOrigin, LPortal.IntoArea, LNewStack);
    finally
      FPath.Delete(FPath.Count - 1);
    end;
  end;
end;

procedure TD3PortalFlood.FlowViewThroughPortals(const AOrigin: TGeoVec3; const APlanes: array of TGeoPlane;
  const ANumPlanes, AAreaNum: Integer; const ASetup: TD3ViewSetup; const AAddAreaRefs: TD3AreaRefsProc);
var
  LStack: TD3PortalStack;
  LIndex: Integer;
begin
  FSetup := ASetup;
  FAddAreaRefs := AAddAreaRefs;
  FPath.Clear;
  SetLength(FAreaScreenRect, FGraph.NumAreas);
  FReached := nil;
  SetLength(FReached, FGraph.NumAreas);

  for LIndex := 0 to ANumPlanes - 1 do
    LStack.PortalPlanes[LIndex] := APlanes[LIndex];
  LStack.NumPortalPlanes := ANumPlanes;
  LStack.Rect := FSetup.Scissor;

  try
    if AAreaNum < 0 then
    begin
      for LIndex := 0 to FGraph.NumAreas - 1 do
        FAreaScreenRect[LIndex] := FSetup.Scissor;
      // if outside the world, mark everything
      for LIndex := 0 to FGraph.NumAreas - 1 do
        AddAreaRefs(LIndex, LStack);
    end
    else
    begin
      for LIndex := 0 to FGraph.NumAreas - 1 do
        FAreaScreenRect[LIndex].Clear;
      // flood out through portals, setting area viewCount
      FloodViewThroughArea(AOrigin, AAreaNum, LStack);
    end;
  finally
    FAddAreaRefs := nil;
    FSetup := nil;
  end;
end;

function TD3PortalFlood.AreaScreenRect(const AAreaNum: Integer): TD3ScreenRect;
begin
  Result := FAreaScreenRect[AAreaNum];
end;

function TD3PortalFlood.AreaReached(const AAreaNum: Integer): Boolean;
begin
  Result := (AAreaNum >= 0) and (AAreaNum < Length(FReached)) and FReached[AAreaNum];
end;

function TD3PortalFlood.ReachedAreas: TArray<Integer>;
var
  LIndex, LCount: Integer;
begin
  SetLength(Result, Length(FReached));
  LCount := 0;
  for LIndex := 0 to High(FReached) do
    if FReached[LIndex] then
    begin
      Result[LCount] := LIndex;
      Inc(LCount);
    end;
  SetLength(Result, LCount);
end;

end.
