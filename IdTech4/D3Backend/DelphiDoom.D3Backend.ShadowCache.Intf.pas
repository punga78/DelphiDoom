{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shadow cache as the passes read it         }
{                                                                              }
{  The vertices of the shadow volumes (shadowCache_t, an idVec4 each) that     }
{  RB_T_Shadow gives to glVertexPointer. Written for the repository.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShadowCache.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Shadow.Types;

type
  /// <summary>The shadow cache as the passes read it (vertexCache.Position of a shadowCache)</summary>
  ID3ShadowCache = interface
    ['{5B8E2D17-A3C4-4F69-9E01-7D6C4B23A85F}']
    /// <summary>
    ///   The first vertex of the handle (x, y, z, w), a client array that stays valid until the end of the frame.
    ///   ED3BackendException for a handle that the cache does not have
    /// </summary>
    function Position(const AHandle: Integer): PD3ShadowCacheVertex;
  end;

implementation

end.
