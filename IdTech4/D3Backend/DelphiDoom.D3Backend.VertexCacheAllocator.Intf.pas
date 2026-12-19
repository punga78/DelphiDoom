{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the allocations of the vertex cache (contract) }
{                                                                              }
{  The side of the vertex cache that the frontend writes (vertexCache.Alloc of }
{  R_CreateAmbientCache, here a temporary allocation of the frame). Written    }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.VertexCacheAllocator.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>Puts vertexes in the vertex cache for the frame (the handles stay valid until its end)</summary>
  ID3VertexCacheAllocator = interface
    ['{B0C47E29-1D85-4F3A-A6E2-95D3C70B4E18}']
    /// <summary>
    ///   idVertexCache::AllocFrameTemp: a copy of the vertexes and its handle (from 1); ED3BackendException for no
    ///   vertex
    /// </summary>
    function AllocFrameTemp(const AVertices: array of TD3DrawVert): Integer;
  end;

implementation

end.
