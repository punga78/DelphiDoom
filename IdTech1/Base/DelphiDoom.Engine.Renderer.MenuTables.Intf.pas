{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the menus of a renderer in the tables of the menu      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuTables.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Menu.Types,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuTables.Types;

type
  /// <summary>
  ///   The pages of the renderer as tables of the menu, for the four m_menu.pas (issue #252, slice 3). The tables are
  ///   made once by Build and never move: the menus are linked by address. An item is named by its address too
  /// </summary>
  IEngineRendererMenuTables = interface
    ['{E27C1F48-0D3B-4C95-B6A1-7F58D2039C6E}']
    /// <summary>Makes the pages of the renderer; before every other call</summary>
    procedure Build(const ARoutines: TRendererMenuRoutines);
    /// <summary>Writes the first item of the display options; its routine opens MainMenu</summary>
    procedure WriteMainItem(const AItem: PEngineMenuItem; const ARoutine: TEngineMenuRoutine);
    /// <summary>
    ///   Writes the items of a group of the advanced options after ALast, the last item written; gives the new last one
    /// </summary>
    function AddAdvancedItems(const ALast: PEngineMenuItem; const AGroup: TRendererMenuGroup): PEngineMenuItem;
    /// <summary>The value of the item "Auto fix memory stall"</summary>
    function FixStallHack: PBoolean;
    /// <summary>Links the pages of the renderer and the menus; after the menus are written</summary>
    procedure Link(const ALinks: TRendererMenuLinks);
    /// <summary>The menu that the first item of the display options opens; after Link</summary>
    function MainMenu: PEngineMenu;
    /// <summary>The console commands that open MainMenu</summary>
    function MainMenuCommands: string;
    /// <summary>The page that an item opens; nil when it opens none</summary>
    function TargetOf(const AItem: PEngineMenuItem): PEngineMenu;
    /// <summary>Changes the value of an item: AChoice is 0 for the left arrow, 1 for the right one (sliders)</summary>
    procedure Change(const AItem: PEngineMenuItem; const AChoice: Integer);
    /// <summary>Draws the title, the values and the sliders of a page of the renderer</summary>
    procedure Draw(const AMenu: PEngineMenu; const APaint: TRendererMenuPaint);
  end;

implementation

end.
