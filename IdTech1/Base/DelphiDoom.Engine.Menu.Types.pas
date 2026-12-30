{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the tables of the menus                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Menu.Types;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   What an item does: AItem is the index of the item, or 0 (left arrow) and 1 (right arrow, enter) for an item
  ///   of status 2. The result is not used (the historical type of m_menu)
  /// </summary>
  TEngineMenuRoutine = function(AItem: Integer): Pointer;

  /// <summary>Draws what is under the items of a menu</summary>
  TEngineMenuDrawRoutine = procedure;

  /// <summary>
  ///   An item of a menu: menuitem_t of the four m_menu.pas (issue #252, slice 3), with the fields of every game.
  ///   The names of the fields are the historical ones
  /// </summary>
  TEngineMenuItem = record
    /// <summary>-1 = no cursor here, 0 = nothing on enter, 1 = ok, 2 = arrows ok</summary>
    status: SmallInt;
    /// <summary>A patch, "!text" or, not in Doom, "/text" of the big font</summary>
    name: string;
    /// <summary>The console variable of a Yes/No item</summary>
    cmd: string;
    /// <summary>What the item does</summary>
    routine: TEngineMenuRoutine;
    /// <summary>The value of a Yes/No item</summary>
    pBoolVal: PBoolean;
    /// <summary>The hot key in the menu</summary>
    alphaKey: Char;
    /// <summary>The text when the patch is missing (Doom and Heretic)</summary>
    alttext: string[30];
  end;
  PEngineMenuItem = ^TEngineMenuItem;

  /// <summary>The items of a menu</summary>
  TEngineMenuItemArray = packed array[0..$FFFF] of TEngineMenuItem;
  PEngineMenuItemArray = ^TEngineMenuItemArray;

  PEngineMenu = ^TEngineMenu;

  /// <summary>
  ///   A menu: menu_t of the four m_menu.pas, with the fields of every game. The menus are linked by address: a menu
  ///   never moves once another one points to it
  /// </summary>
  TEngineMenu = record
    /// <summary>Number of items</summary>
    numitems: SmallInt;
    /// <summary>The menu of backspace</summary>
    prevMenu: PEngineMenu;
    /// <summary>The menu of the left arrow</summary>
    leftMenu: PEngineMenu;
    /// <summary>The text beside the arrow of leftMenu (not Doom)</summary>
    lefttext: string[20];
    /// <summary>The menu of the right arrow</summary>
    rightMenu: PEngineMenu;
    /// <summary>The text beside the arrow of rightMenu (not Doom)</summary>
    righttext: string[20];
    /// <summary>The items</summary>
    menuitems: PEngineMenuItemArray;
    /// <summary>Draws what is under the items</summary>
    drawproc: TEngineMenuDrawRoutine;
    /// <summary>Position of the first item</summary>
    x: SmallInt;
    /// <summary>Position of the first item</summary>
    y: SmallInt;
    /// <summary>The last item the player was on</summary>
    lastOn: SmallInt;
    /// <summary>Pixels between two items</summary>
    itemheight: Integer;
    /// <summary>The menu may have a texture as background</summary>
    texturebk: Boolean;
    /// <summary>The hot key of an item also runs it</summary>
    runonselect: Boolean;
  end;

implementation

end.
