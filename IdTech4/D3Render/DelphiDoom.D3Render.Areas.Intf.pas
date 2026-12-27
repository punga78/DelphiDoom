{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the areas of the world (contract)         }
{                                                                              }
{  The part of idRenderWorld (RenderWorld.h) that tells the areas and the      }
{  portals that leave them. Written for the repository.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Areas.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types;

type
  /// <summary>The areas of a render world: where a point or a box is, and the portals of an area</summary>
  ID3RenderAreas = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A21}']
    /// <summary>The number of areas (NumAreas)</summary>
    function NumAreas: Integer;
    /// <summary>The area of a point: 0 .. NumAreas-1, or -1 in solid (PointInArea)</summary>
    function PointInArea(const APoint: TIdVec3): Integer;
    /// <summary>
    ///   Up to <c>AMaxAreas</c> different areas the box touches, in <c>AAreas</c> (grown if shorter); returns how
    ///   many (BoundsInAreas)
    /// </summary>
    function BoundsInAreas(const ABounds: TGeoBounds; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>The number of portals of an area (NumPortalsInArea)</summary>
    function NumPortalsInArea(const AAreaNum: Integer): Integer;
    /// <summary>A portal of an area, in the order of the original (GetPortal)</summary>
    function GetPortal(const AAreaNum, APortalNum: Integer): TD3ExitPortal;
    /// <summary>An entity of the area needs the portal sky (CheckAreaForPortalSky)</summary>
    function CheckAreaForPortalSky(const AAreaNum: Integer): Boolean;
  end;

implementation

end.
