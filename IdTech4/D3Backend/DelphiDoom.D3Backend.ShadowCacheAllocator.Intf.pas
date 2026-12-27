{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the allocations of the shadow cache (contract) }
{                                                                              }
{  The side of the shadow cache that the frontend writes                       }
{  (R_CreateVertexProgramShadowCache and R_CreatePrivateShadowCache of         }
{  R_AddLightSurfaces, here temporary allocations of the frame). Written for   }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShadowCacheAllocator.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>Puts the vertexes of the shadow volumes in the shadow cache for the frame (2026-12-20, slice 5)</summary>
  ID3ShadowCacheAllocator = interface
    ['{8A1F6C35-D2E9-4B07-9C4A-36E5F1B8D720}']
    /// <summary>
    ///   R_CreateVertexProgramShadowCache: every position twice (W 1 and W 0), the handle the turbo shadows of the
    ///   surface share; D3_NO_SHADOW_CACHE for no position
    /// </summary>
    function CreateVertexProgramShadowCache(const APositions: array of TIdVec3): Integer;
    /// <summary>
    ///   R_CreatePrivateShadowCache: the shadow vertexes of a volume as they are; D3_NO_SHADOW_CACHE for no vertex
    /// </summary>
    function CreatePrivateShadowCache(const AVertexes: array of TD3ShadowVertex): Integer;
  end;

implementation

end.
