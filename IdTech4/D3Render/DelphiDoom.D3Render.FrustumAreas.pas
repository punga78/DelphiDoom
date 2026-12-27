{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the areas a frustum touches               }
{                                                                              }
{  Port of idRenderWorldLocal::FloodFrustumAreas and FloodFrustumAreas_r       }
{  (RenderWorld_portals.cpp) of the Doom 3 GPL Source Code. Copyright (C)      }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.FrustumAreas;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Frustum,
  DelphiDoom.D3Render.PortalGraph;

type
  /// <summary>
  ///   Floods a frustum from areas through the portals it crosses (every portal, whatever its state, as in the
  ///   original), narrowing the projection bounds at every portal. The list of areas is a list linked at the
  ///   head: index 0 is the head; a new area goes before it. The graph is not owned
  /// </summary>
  TD3FrustumAreaFlood = class
  strict private
    FGraph: TD3PortalGraph;
    procedure FloodArea(const AFrustum: TGeoFrustum; const AAreaNum: Integer; const ABounds: TGeoBounds;
      const AAreas: TList<Integer>);
  public
    /// <summary>A flood over the portals of the graph</summary>
    constructor Create(const AGraph: TD3PortalGraph);
    /// <summary>
    ///   FloodFrustumAreas: the areas reached from each area of the list (head first), put at the head of the
    ///   list; the areas already there are not reached again
    /// </summary>
    function FloodFrustumAreas(const AFrustum: TGeoFrustum; const AAreas: TArray<Integer>): TArray<Integer>;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Types, DelphiDoom.D3Render.Portal;

{ TD3FrustumAreaFlood }

constructor TD3FrustumAreaFlood.Create(const AGraph: TD3PortalGraph);
begin
  inherited Create;
  FGraph := AGraph;
end;

procedure TD3FrustumAreaFlood.FloodArea(const AFrustum: TGeoFrustum; const AAreaNum: Integer;
  const ABounds: TGeoBounds; const AAreas: TList<Integer>);
var
  LPortal: TD3Portal;
  LNewBounds: TGeoBounds;
begin
  // go through all the portals
  for LPortal in FGraph.PortalsOfArea(AAreaNum) do
  begin
    // check if we already visited the area the portal leads to
    if AAreas.Contains(LPortal.IntoArea) then
      Continue;

    // the frustum origin must be at the front of the portal plane
    if LPortal.Plane.Side(AFrustum.Origin, 0.1) = PLANESIDE_BACK then
      Continue;

    // the frustum must cross the portal plane
    if AFrustum.PlaneSide(LPortal.Plane, 0.0) <> PLANESIDE_CROSS then
      Continue;

    // get the bounds for the portal winding projected in the frustum
    AFrustum.ProjectionBounds(LPortal.Winding, LNewBounds);
    LNewBounds.IntersectSelf(ABounds);
    if (LNewBounds.Mins.X > LNewBounds.Maxs.X) or (LNewBounds.Mins.Y > LNewBounds.Maxs.Y) or
      (LNewBounds.Mins.Z > LNewBounds.Maxs.Z) then
      Continue;

    LNewBounds.Maxs.X := AFrustum.DFar;
    // at the head of the list (the list is kept backwards: the head is the last item)
    AAreas.Add(LPortal.IntoArea);
    FloodArea(AFrustum, LPortal.IntoArea, LNewBounds, AAreas);
  end;
end;

function TD3FrustumAreaFlood.FloodFrustumAreas(const AFrustum: TGeoFrustum;
  const AAreas: TArray<Integer>): TArray<Integer>;
var
  LAreas: TList<Integer>;
  LBounds: TGeoBounds;
  LIndex: Integer;
begin
  // bounds that cover the whole frustum
  LBounds := TGeoBounds.Make(TIdVec3.Create(AFrustum.DNear, -1.0, -1.0), TIdVec3.Create(AFrustum.DFar, 1.0, 1.0));
  LAreas := TList<Integer>.Create;
  try
    // the list is kept backwards (the head is the last item) so that the areas added go at the head
    for LIndex := High(AAreas) downto 0 do
      LAreas.Add(AAreas[LIndex]);
    // the areas of the list given, from its head; the ones added in the flood are before them
    for LIndex := 0 to High(AAreas) do
      FloodArea(AFrustum, AAreas[LIndex], LBounds, LAreas);
    SetLength(Result, LAreas.Count);
    for LIndex := 0 to LAreas.Count - 1 do
      Result[LIndex] := LAreas[LAreas.Count - 1 - LIndex];
  finally
    LAreas.Free;
  end;
end;

end.
