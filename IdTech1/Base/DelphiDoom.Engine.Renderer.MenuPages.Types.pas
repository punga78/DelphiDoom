{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the items of the display menus that a renderer gives   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuPages.Types;

{$I Doom32.inc}

interface

const
  /// <summary>The largest number of items that a renderer adds to the page of the advanced options</summary>
  MAX_RENDERER_ADVANCED_ITEMS = 8;

type
  /// <summary>What an item of a renderer does</summary>
  TRendererMenuItemKind = (
    /// <summary>Nothing: the row of a slider or an empty one, the cursor skips it</summary>
    rmkGap,
    /// <summary>Yes/No: a console variable and its value</summary>
    rmkSwitch,
    /// <summary>Enter goes to the next value (Change)</summary>
    rmkChange,
    /// <summary>The arrows move a slider, drawn on the next row (Change, Slider)</summary>
    rmkSlider,
    /// <summary>Opens the page Target of the renderer</summary>
    rmkPage,
    /// <summary>Opens the page of the video mode, which is of the menu</summary>
    rmkVideoMode
  );

  /// <summary>An item of a menu as the renderer describes it, without the types of m_menu</summary>
  TRendererMenuItem = record
    /// <summary>What it does</summary>
    Kind: TRendererMenuItemKind;
    /// <summary>The name of the item in the table of the menu ("!text" for the small font)</summary>
    Name: string;
    /// <summary>The console variable of a switch</summary>
    Command: string;
    /// <summary>The value of a switch</summary>
    Flag: PBoolean;
    /// <summary>The hot key</summary>
    AlphaKey: Char;
    /// <summary>The page that rmkPage opens</summary>
    Target: Integer;
    /// <summary>The number of the item for Change, ValueText and Slider</summary>
    Id: Integer;
    /// <summary>The page writes "name: value" with ValueText</summary>
    HasValue: Boolean;
    /// <summary>The status of the item in the table of the menu: -1 skipped, 1 enter, 2 arrows</summary>
    function Status: SmallInt;
    /// <summary>An empty row</summary>
    class function Gap: TRendererMenuItem; static;
    /// <summary>A Yes/No item</summary>
    class function Switch(const AName, ACommand: string; const AFlag: PBoolean;
      const AAlphaKey: Char): TRendererMenuItem; static;
    /// <summary>An item whose value goes on with enter</summary>
    class function Change(const AName: string; const AAlphaKey: Char; const AId: Integer;
      const AHasValue: Boolean): TRendererMenuItem; static;
    /// <summary>An item with a slider on the next row</summary>
    class function SliderOf(const AName: string; const AAlphaKey: Char; const AId: Integer;
      const AHasValue: Boolean): TRendererMenuItem; static;
    /// <summary>An item that opens a page of the renderer</summary>
    class function PageOf(const AName: string; const AAlphaKey: Char; const ATarget: Integer): TRendererMenuItem; static;
    /// <summary>The item that opens the page of the video mode</summary>
    class function VideoMode(const AName: string; const AAlphaKey: Char): TRendererMenuItem; static;
  end;

  /// <summary>Items in the order of the menu</summary>
  TRendererMenuItems = TArray<TRendererMenuItem>;

  /// <summary>Where a page of the renderer hangs</summary>
  TRendererMenuOwner = (
    /// <summary>
    ///   The main page of the renderer: the first item of the display options opens it and it is in the ring of their
    ///   pages (left the 32 bit options, right the automap)
    /// </summary>
    rmoDisplay,
    /// <summary>A page of the advanced options (back only)</summary>
    rmoAdvanced,
    /// <summary>A page of the main page of the renderer (back and left)</summary>
    rmoMainPage
  );

  /// <summary>A page of the renderer</summary>
  TRendererMenuPage = record
    /// <summary>Where it hangs</summary>
    Owner: TRendererMenuOwner;
    /// <summary>Position of the first item</summary>
    X: SmallInt;
    /// <summary>Position of the first item</summary>
    Y: SmallInt;
    /// <summary>The patch under the title of the display options ('' = none)</summary>
    TitlePatch: string;
    /// <summary>The items</summary>
    Items: TRendererMenuItems;
  end;

  /// <summary>Pages of a renderer: rmkPage names them by index</summary>
  TRendererMenuPages = TArray<TRendererMenuPage>;

  /// <summary>The three places of the page of the advanced options where a renderer adds items</summary>
  TRendererMenuGroup = (
    /// <summary>After the camera</summary>
    rmgAfterCamera,
    /// <summary>After the uncapped framerate and, in Doom, the transparent sprites</summary>
    rmgBeforeCommon,
    /// <summary>At the end</summary>
    rmgLast
  );

  /// <summary>A slider: as many positions as Count, Width tiles</summary>
  TRendererMenuSlider = record
    /// <summary>Tiles of the bar</summary>
    Width: Integer;
    /// <summary>The position of the dot, from 0</summary>
    Position: Integer;
    /// <summary>Number of positions</summary>
    Count: Integer;
  end;

  /// <summary>What the texts of a game change in the items of the renderers (TRendererMenuProfiles)</summary>
  TRendererMenuProfile = record
    /// <summary>The first item of the display options with the software renderer</summary>
    SoftwareItemName: string;
    /// <summary>The first item of the display options with the OpenGL renderer</summary>
    OpenGlItemName: string;
    /// <summary>The patch over the page of the light effects ('' = none)</summary>
    LightmapTitlePatch: string;
    /// <summary>The name of the item of precisescalefromglobalangle</summary>
    PreciseScaleName: string;
    /// <summary>The game shows the item of diher8bittransparency</summary>
    HasDither: Boolean;
    /// <summary>The game shows the item of r_fakecontrast</summary>
    HasFakeContrast: Boolean;
  end;

implementation

{ TRendererMenuItem }

function TRendererMenuItem.Status: SmallInt;
begin
  case Kind of
    rmkGap:
      Result := -1;
    rmkSlider:
      Result := 2;
  else
    Result := 1;
  end;
end;

class function TRendererMenuItem.Gap: TRendererMenuItem;
begin
  Result := Default(TRendererMenuItem);
end;

class function TRendererMenuItem.Switch(const AName, ACommand: string; const AFlag: PBoolean;
  const AAlphaKey: Char): TRendererMenuItem;
begin
  Result := Default(TRendererMenuItem);
  Result.Kind := rmkSwitch;
  Result.Name := AName;
  Result.Command := ACommand;
  Result.Flag := AFlag;
  Result.AlphaKey := AAlphaKey;
end;

class function TRendererMenuItem.Change(const AName: string; const AAlphaKey: Char; const AId: Integer;
  const AHasValue: Boolean): TRendererMenuItem;
begin
  Result := Default(TRendererMenuItem);
  Result.Kind := rmkChange;
  Result.Name := AName;
  Result.AlphaKey := AAlphaKey;
  Result.Id := AId;
  Result.HasValue := AHasValue;
end;

class function TRendererMenuItem.SliderOf(const AName: string; const AAlphaKey: Char; const AId: Integer;
  const AHasValue: Boolean): TRendererMenuItem;
begin
  Result := Change(AName, AAlphaKey, AId, AHasValue);
  Result.Kind := rmkSlider;
end;

class function TRendererMenuItem.PageOf(const AName: string; const AAlphaKey: Char;
  const ATarget: Integer): TRendererMenuItem;
begin
  Result := Default(TRendererMenuItem);
  Result.Kind := rmkPage;
  Result.Name := AName;
  Result.AlphaKey := AAlphaKey;
  Result.Target := ATarget;
end;

class function TRendererMenuItem.VideoMode(const AName: string; const AAlphaKey: Char): TRendererMenuItem;
begin
  Result := Default(TRendererMenuItem);
  Result.Kind := rmkVideoMode;
  Result.Name := AName;
  Result.AlphaKey := AAlphaKey;
end;

end.
