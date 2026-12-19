{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the vertex cache (contract)                    }
{                                                                              }
{  What the passes ask of idVertexCache: where the vertices of a cache handle  }
{  are. Written for the repository.                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.VertexCache.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>The vertex cache as the passes read it (vertexCache.Position)</summary>
  ID3VertexCache = interface
    ['{93E5C07A-4B21-4F6D-8A13-5C2D7E9B0F48}']
    /// <summary>
    ///   idVertexCache::Position: the first vertex of the handle, a client array that stays valid until the end of
    ///   the frame. ED3BackendException for a handle that the cache does not have
    /// </summary>
    function Position(const AHandle: Integer): PD3DrawVert;
  end;

implementation

end.
