{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the surface of the volume of a light      }
{                                                                              }
{  Port of R_PolytopeSurface (tr_polytope.cpp) and of R_BoundTriSurf for its   }
{  result, of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software  }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightPolytope;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding, DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>R_PolytopeSurface: the faces of the volume bounded by at most six planes</summary>
  TD3LightPolytope = class sealed
  public
    /// <summary>
    ///   The surface of the polytope bounded by the planes (positive sides out, so they are seen from outside).
    ///   <c>AWindings</c> receives, for every plane, its face as a new winding (owned by the caller), or nil when the
    ///   other planes clip it away; it must have room for every plane. More than six planes is an
    ///   <c>ED3RenderException</c>
    /// </summary>
    class function Make(const APlanes: array of TGeoPlane; var AWindings: array of TGeoWinding): TD3PolytopeSurface;
      static;
  end;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.D3Render.Types;

const
  MAX_POLYTOPE_PLANES = 6;
  SMorePlanes = 'R_PolytopeSurface: more than %d planes';

{ TD3LightPolytope }

class function TD3LightPolytope.Make(const APlanes: array of TGeoPlane;
  var AWindings: array of TGeoWinding): TD3PolytopeSurface;
var
  LPlaneWindings: array[0..MAX_POLYTOPE_PLANES - 1] of TGeoWinding;
  LPlane, LOther, LPoint, LNumVerts, LNumIndexes, LBase: Integer;
  LWinding: TGeoWinding;
begin
  if Length(APlanes) > MAX_POLYTOPE_PLANES then
    raise ED3RenderException.CreateFmt(SMorePlanes, [MAX_POLYTOPE_PLANES]);
  Result := Default(TD3PolytopeSurface);
  for LPlane := 0 to MAX_POLYTOPE_PLANES - 1 do
    LPlaneWindings[LPlane] := nil;
  try
    LNumVerts := 0;
    LNumIndexes := 0;
    for LPlane := 0 to High(APlanes) do
    begin
      LWinding := TGeoWinding.Create;
      LPlaneWindings[LPlane] := LWinding;
      LWinding.BaseForPlane(APlanes[LPlane]);
      for LOther := 0 to High(APlanes) do
      begin
        if LOther = LPlane then
          Continue;
        if not LWinding.ClipInPlace(-APlanes[LOther], ON_EPSILON) then
          Break;
      end;
      if LWinding.NumPoints <= 2 then
        Continue;
      Inc(LNumVerts, LWinding.NumPoints);
      Inc(LNumIndexes, (LWinding.NumPoints - 2) * 3);
    end;

    SetLength(Result.Verts, LNumVerts);
    SetLength(Result.Indexes, LNumIndexes);
    LNumVerts := 0;
    LNumIndexes := 0;
    // copy the data from the windings; a face clipped away has no points (the original skips only those)
    for LPlane := 0 to High(APlanes) do
    begin
      LWinding := LPlaneWindings[LPlane];
      if LWinding.NumPoints = 0 then
        Continue;
      // one or two points are not counted above: the original writes them past the end, here they are left out
      if LWinding.NumPoints > 2 then
      begin
        LBase := LNumVerts;
        for LPoint := 0 to LWinding.NumPoints - 1 do
          Result.Verts[LBase + LPoint] := LWinding[LPoint];
        for LPoint := 1 to LWinding.NumPoints - 2 do
        begin
          Result.Indexes[LNumIndexes] := LBase;
          Result.Indexes[LNumIndexes + 1] := LBase + LPoint;
          Result.Indexes[LNumIndexes + 2] := LBase + LPoint + 1;
          Inc(LNumIndexes, 3);
        end;
        Inc(LNumVerts, LWinding.NumPoints);
      end;
      // the winding of the face goes to the caller
      AWindings[LPlane] := LWinding;
      LPlaneWindings[LPlane] := nil;
    end;
  finally
    for LPlane := 0 to MAX_POLYTOPE_PLANES - 1 do
      LPlaneWindings[LPlane].Free;
  end;

  // R_BoundTriSurf
  Result.Bounds.Clear;
  for LPoint := 0 to High(Result.Verts) do
    Result.Bounds.AddPoint(Result.Verts[LPoint]);
end;

end.
