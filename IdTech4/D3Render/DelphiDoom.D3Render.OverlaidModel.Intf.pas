{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a snapshot with overlays (contract)        }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.OverlaidModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>What a decorated snapshot says of itself: the model under it and its overlay surfaces</summary>
  ID3OverlaidModel = interface
    ['{9A1E40C7-3B52-4D86-B0F4-61C2E7D85A93}']
    /// <summary>The snapshot without the overlays (what CreateOverlay works on: NumBaseSurfaces)</summary>
    function BaseModel: ID3RenderModel;
    /// <summary>The number of overlay surfaces (overlaysAdded)</summary>
    function NumOverlaySurfaces: Integer;
    /// <summary>An overlay surface, 0 .. NumOverlaySurfaces - 1 (the model surface NumBaseSurfaces + index)</summary>
    function OverlaySurface(const AIndex: Integer): TD3OverlayGeometry;
  end;

implementation

end.
