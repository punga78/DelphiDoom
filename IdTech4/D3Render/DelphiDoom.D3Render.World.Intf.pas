{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the world of a map (contract)             }
{                                                                              }
{  The loading part of idRenderWorld (RenderWorld.h) and the access to the     }
{  other contracts. Written for the repository.                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.World.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Areas.Intf, DelphiDoom.D3Render.Portals.Intf, DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Views.Intf;

type
  /// <summary>
  ///   A render world: loads the .proc of a map and gives the small contracts of its areas, portals, definitions
  ///   and views (they are the same object and stay valid across loads)
  /// </summary>
  ID3RenderWorld = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A25}']
    /// <summary>
    ///   InitFromMap: reads <c>AName</c> with the extension .proc. An empty name makes a world of one area with no
    ///   map; a file that is not there prints a message, makes the world of one area and returns false; a text that
    ///   is not valid raises EProcFileException. Every definition of the previous map is freed
    /// </summary>
    function InitFromMap(const AName: AnsiString): Boolean;
    /// <summary>The name given to the last InitFromMap that found its file (empty otherwise)</summary>
    function MapName: AnsiString;
    /// <summary>The areas</summary>
    function Areas: ID3RenderAreas;
    /// <summary>The portals</summary>
    function Portals: ID3RenderPortals;
    /// <summary>The entities and lights</summary>
    function Defs: ID3RenderDefs;
    /// <summary>The views</summary>
    function Views: ID3RenderViews;
  end;

implementation

end.
