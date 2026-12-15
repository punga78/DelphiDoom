{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the state of the portals (contract)       }
{                                                                              }
{  The part of idRenderWorld (RenderWorld.h) that the game uses for doors and  }
{  locations. Written for the repository.                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Portals.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds;

type
  /// <summary>The portals between the areas and the bits that close them (D3_PS_BLOCK_*)</summary>
  ID3RenderPortals = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A22}']
    /// <summary>The number of inter-area portals (NumPortals)</summary>
    function NumPortals: Integer;
    /// <summary>The handle of the first portal whose winding bounds touch the box, 0 if none (FindPortal)</summary>
    function FindPortal(const ABounds: TGeoBounds): Integer;
    /// <summary>Sets the blocking bits of a portal; handle 0 does nothing (SetPortalState)</summary>
    procedure SetPortalState(const AHandle, ABlockTypes: Integer);
    /// <summary>The blocking bits of a portal; 0 for handle 0 (GetPortalState)</summary>
    function GetPortalState(const AHandle: Integer): Integer;
    /// <summary>
    ///   No closed portal of that kind (one of D3_PS_BLOCK_VIEW, _LOCATION, _AIR) separates the areas
    ///   (AreasAreConnected); false when either area is -1
    /// </summary>
    function AreasAreConnected(const AAreaNum1, AAreaNum2, AConnection: Integer): Boolean;
  end;

implementation

end.
