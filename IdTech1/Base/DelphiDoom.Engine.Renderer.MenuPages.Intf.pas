{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the pages of the display menus of a renderer           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuPages.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.MenuPages.Types;

type
  /// <summary>
  ///   The pages and the items of the display options that only one renderer has (issue #252, slice 3): the four
  ///   m_menu.pas had them under the define OPENGL. The renderer describes them, TEngineMenuRendererPages puts them in
  ///   the tables of the menu. Cold: it runs at the start and while the player looks at one of these pages
  /// </summary>
  IEngineRendererMenuPages = interface
    ['{5B0D7E94-61C2-4F3A-9A77-2C84E1B6D035}']
    /// <summary>The name of the first item of the display options, which opens the main page of the renderer</summary>
    function MainItemName: string;
    /// <summary>The hot key of that item</summary>
    function MainItemKey: Char;
    /// <summary>The console commands that open the main page of the renderer</summary>
    function MainPageCommands: string;
    /// <summary>
    ///   The pages of the renderer; one with the owner rmoDisplay, if there is one, is its main page (index 0), else
    ///   the main page is the one of the detail, which belongs to the menu
    /// </summary>
    function Pages: TRendererMenuPages;
    /// <summary>The items to add in a place of the page of the advanced options</summary>
    function AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
    /// <summary>The value of the item "Auto fix memory stall" (fixstallhack, a variable for each renderer)</summary>
    function FixStallHack: PBoolean;
    /// <summary>Changes the value of an item: AChoice is 0 for the left arrow, 1 for the right one (sliders)</summary>
    procedure Change(const AId, AChoice: Integer);
    /// <summary>The text of the value of an item; first brings the value back into its limits</summary>
    function ValueText(const AId: Integer): string;
    /// <summary>The slider of an item</summary>
    function Slider(const AId: Integer): TRendererMenuSlider;
  end;

implementation

end.
