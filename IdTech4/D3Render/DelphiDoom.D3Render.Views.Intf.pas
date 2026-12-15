{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - what a view sees (contract)               }
{                                                                              }
{  The visibility part of idRenderWorld::RenderScene, without drawing.         }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Views.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>The areas, entities and lights a view reaches through the open portals</summary>
  ID3RenderViews = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A24}']
    /// <summary>What the view sees (FindViewLightsAndEntities)</summary>
    function FindView(const AView: TD3RenderView): TD3ViewResult;
  end;

implementation

end.
