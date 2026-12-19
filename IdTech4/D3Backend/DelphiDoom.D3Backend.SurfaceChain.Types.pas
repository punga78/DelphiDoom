{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a link of a chain of surfaces of a light       }
{                                                                              }
{  What RB_RenderDrawSurfChainWithFunction reads of a drawSurf_t of the chain  }
{  (the space and the scissor), whatever the surface draws. Written for the    }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SurfaceChain.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.ScreenRect;

type
  /// <summary>What the chain reads of a surface: its space (an index of View.Spaces) and its scissor</summary>
  TD3SurfaceChainLink = record
    Space: Integer;
    ScissorRect: TD3ScreenRect;
    /// <summary>A link of the space and the scissor</summary>
    class function Make(const ASpace: Integer; const AScissorRect: TD3ScreenRect): TD3SurfaceChainLink; static;
  end;

implementation

{ TD3SurfaceChainLink }

class function TD3SurfaceChainLink.Make(const ASpace: Integer; const AScissorRect: TD3ScreenRect): TD3SurfaceChainLink;
begin
  Result.Space := ASpace;
  Result.ScissorRect := AScissorRect;
end;

end.
