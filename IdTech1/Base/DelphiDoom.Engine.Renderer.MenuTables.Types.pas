{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the types of the menus of a renderer                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuTables.Types;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Menu.Types;

type
  /// <summary>What the items and the pages of a renderer take from the menu</summary>
  TRendererMenuRoutines = record
    /// <summary>Changes the console variable of a Yes/No item</summary>
    Switch: TEngineMenuRoutine;
    /// <summary>Opens the page of the video mode</summary>
    VideoMode: TEngineMenuRoutine;
    /// <summary>Opens the page of the item under the cursor (IEngineRendererMenuTables.TargetOf)</summary>
    OpenPage: TEngineMenuRoutine;
    /// <summary>Changes the value of the item under the cursor (IEngineRendererMenuTables.Change)</summary>
    Change: TEngineMenuRoutine;
    /// <summary>Draws the current page (IEngineRendererMenuTables.Draw)</summary>
    Draw: TEngineMenuDrawRoutine;
    /// <summary>Pixels between two rows of the small font</summary>
    RowHeight: Integer;
  end;

  /// <summary>The menus that hold the links to the pages of the renderer</summary>
  TRendererMenuLinks = record
    /// <summary>The display options</summary>
    Display: PEngineMenu;
    /// <summary>The detail: the main page of a renderer without one of its own</summary>
    Detail: PEngineMenu;
    /// <summary>The video mode</summary>
    VideoMode: PEngineMenu;
    /// <summary>The automap options</summary>
    Automap: PEngineMenu;
    /// <summary>The advanced options</summary>
    Advanced: PEngineMenu;
    /// <summary>The options of the 32 bit rendering</summary>
    TrueColor: PEngineMenu;
  end;

  /// <summary>Draws a patch of the menu</summary>
  TRendererMenuDrawPatch = procedure(const AX, AY: Integer; const AName: string);
  /// <summary>Writes a name with the font of the menu and the value after it in white</summary>
  TRendererMenuDrawValue = procedure(const AX, AY: Integer; const AName, AValue: string);
  /// <summary>Draws a slider</summary>
  TRendererMenuDrawSlider = procedure(AX, AY, AWidth, APosition: Integer; ACount: Integer);

  /// <summary>How a game draws the pages of the renderer</summary>
  TRendererMenuPaint = record
    /// <summary>The title of the display options</summary>
    Title: TEngineMenuDrawRoutine;
    /// <summary>A patch</summary>
    Patch: TRendererMenuDrawPatch;
    /// <summary>"name: value"</summary>
    Value: TRendererMenuDrawValue;
    /// <summary>A slider</summary>
    Slider: TRendererMenuDrawSlider;
  end;

implementation

end.
