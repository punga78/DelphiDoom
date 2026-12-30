{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the menus of a renderer in the tables of the menu      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuTables;

{$I Doom32.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Engine.Menu.Types,
  DelphiDoom.Engine.Renderer.MenuPages.Intf,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuTables.Intf,
  DelphiDoom.Engine.Renderer.MenuTables.Types;

type
  /// <summary>IEngineRendererMenuTables over the description of a renderer (IEngineRendererMenuPages)</summary>
  TEngineRendererMenuTables = class(TInterfacedObject, IEngineRendererMenuTables)
  strict private
    FSource: IEngineRendererMenuPages;
    FRoutines: TRendererMenuRoutines;
    FPages: TRendererMenuPages;
    // one array for each page, never resized: the menus keep the addresses
    FItems: TArray<TArray<TEngineMenuItem>>;
    FMenus: TArray<TEngineMenu>;
    FMainMenu: PEngineMenu;
    // every item written, by address
    FDescriptions: TDictionary<Pointer, TRendererMenuItem>;
    procedure WriteItem(const AItem: PEngineMenuItem; const ADescription: TRendererMenuItem);
    procedure BuildPage(const AIndex: Integer);
    procedure LinkPage(const AIndex: Integer; const ALinks: TRendererMenuLinks);
    function PageOfMenu(const AMenu: PEngineMenu): Integer;
  public
    /// <summary>ASource: the pages of the renderer; EArgumentNilException when nil</summary>
    constructor Create(const ASource: IEngineRendererMenuPages);
    /// <summary>Releases the tables: no menu may point to them any more</summary>
    destructor Destroy; override;
    /// <summary>Makes the pages of the renderer; before every other call</summary>
    procedure Build(const ARoutines: TRendererMenuRoutines);
    /// <summary>Writes the first item of the display options</summary>
    procedure WriteMainItem(const AItem: PEngineMenuItem; const ARoutine: TEngineMenuRoutine);
    /// <summary>Writes a group of items after ALast and gives the new last item</summary>
    function AddAdvancedItems(const ALast: PEngineMenuItem; const AGroup: TRendererMenuGroup): PEngineMenuItem;
    /// <summary>The value of the item "Auto fix memory stall"</summary>
    function FixStallHack: PBoolean;
    /// <summary>Links the pages of the renderer and the menus</summary>
    procedure Link(const ALinks: TRendererMenuLinks);
    /// <summary>The menu that the first item of the display options opens</summary>
    function MainMenu: PEngineMenu;
    /// <summary>The console commands that open MainMenu</summary>
    function MainMenuCommands: string;
    /// <summary>The page that an item opens</summary>
    function TargetOf(const AItem: PEngineMenuItem): PEngineMenu;
    /// <summary>Changes the value of an item</summary>
    procedure Change(const AItem: PEngineMenuItem; const AChoice: Integer);
    /// <summary>Draws a page of the renderer</summary>
    procedure Draw(const AMenu: PEngineMenu; const APaint: TRendererMenuPaint);
  end;

implementation

uses
  System.SysUtils;

const
  TITLE_PATCH_X = 20;
  TITLE_PATCH_Y = 48;

{ TEngineRendererMenuTables }

constructor TEngineRendererMenuTables.Create(const ASource: IEngineRendererMenuPages);
begin
  inherited Create;
  if not Assigned(ASource) then
    raise EArgumentNilException.Create('ASource');
  FSource := ASource;
  FDescriptions := TDictionary<Pointer, TRendererMenuItem>.Create;
end;

destructor TEngineRendererMenuTables.Destroy;
begin
  FDescriptions.Free;
  inherited Destroy;
end;

procedure TEngineRendererMenuTables.Build(const ARoutines: TRendererMenuRoutines);
var
  LIndex: Integer;
begin
  FRoutines := ARoutines;
  FDescriptions.Clear;
  FPages := FSource.Pages;
  SetLength(FItems, Length(FPages));
  SetLength(FMenus, Length(FPages));
  for LIndex := 0 to High(FPages) do
    BuildPage(LIndex);
end;

procedure TEngineRendererMenuTables.BuildPage(const AIndex: Integer);
var
  LIndex: Integer;
begin
  SetLength(FItems[AIndex], Length(FPages[AIndex].Items));
  for LIndex := 0 to High(FItems[AIndex]) do
    WriteItem(@FItems[AIndex][LIndex], FPages[AIndex].Items[LIndex]);
  FMenus[AIndex] := Default(TEngineMenu);
  FMenus[AIndex].numitems := Length(FItems[AIndex]);
  FMenus[AIndex].menuitems := PEngineMenuItemArray(@FItems[AIndex][0]);
  FMenus[AIndex].drawproc := FRoutines.Draw;
  FMenus[AIndex].x := FPages[AIndex].X;
  FMenus[AIndex].y := FPages[AIndex].Y;
  FMenus[AIndex].itemheight := FRoutines.RowHeight;
  FMenus[AIndex].texturebk := True;
end;

procedure TEngineRendererMenuTables.WriteItem(const AItem: PEngineMenuItem; const ADescription: TRendererMenuItem);
begin
  AItem.status := ADescription.Status;
  AItem.name := ADescription.Name;
  AItem.cmd := ADescription.Command;
  AItem.pBoolVal := ADescription.Flag;
  AItem.alphaKey := ADescription.AlphaKey;
  case ADescription.Kind of
    rmkSwitch:
      AItem.routine := FRoutines.Switch;
    rmkChange,
    rmkSlider:
      AItem.routine := FRoutines.Change;
    rmkPage:
      AItem.routine := FRoutines.OpenPage;
    rmkVideoMode:
      AItem.routine := FRoutines.VideoMode;
  else
    AItem.routine := nil;
  end;
  FDescriptions.AddOrSetValue(AItem, ADescription);
end;

procedure TEngineRendererMenuTables.WriteMainItem(const AItem: PEngineMenuItem; const ARoutine: TEngineMenuRoutine);
begin
  AItem.status := 1;
  AItem.name := FSource.MainItemName;
  AItem.cmd := '';
  AItem.routine := ARoutine;
  AItem.pBoolVal := nil;
  AItem.alphaKey := FSource.MainItemKey;
end;

function TEngineRendererMenuTables.AddAdvancedItems(const ALast: PEngineMenuItem;
  const AGroup: TRendererMenuGroup): PEngineMenuItem;
var
  LDescription: TRendererMenuItem;
begin
  Result := ALast;
  for LDescription in FSource.AdvancedItems(AGroup) do
  begin
    Inc(Result);
    WriteItem(Result, LDescription);
  end;
end;

function TEngineRendererMenuTables.FixStallHack: PBoolean;
begin
  Result := FSource.FixStallHack;
end;

procedure TEngineRendererMenuTables.Link(const ALinks: TRendererMenuLinks);
var
  LIndex: Integer;
begin
  FMainMenu := ALinks.Detail;
  for LIndex := 0 to High(FPages) do
    if FPages[LIndex].Owner = rmoDisplay then
      FMainMenu := @FMenus[LIndex];
  for LIndex := 0 to High(FPages) do
    LinkPage(LIndex, ALinks);
  ALinks.VideoMode.prevMenu := FMainMenu;
  ALinks.VideoMode.leftMenu := FMainMenu;
  ALinks.Automap.leftMenu := FMainMenu;
  ALinks.TrueColor.rightMenu := FMainMenu;
end;

procedure TEngineRendererMenuTables.LinkPage(const AIndex: Integer; const ALinks: TRendererMenuLinks);
begin
  case FPages[AIndex].Owner of
    rmoDisplay:
      begin
        FMenus[AIndex].prevMenu := ALinks.Display;
        FMenus[AIndex].leftMenu := ALinks.TrueColor;
        FMenus[AIndex].rightMenu := ALinks.Automap;
      end;
    rmoAdvanced:
      FMenus[AIndex].prevMenu := ALinks.Advanced;
    rmoMainPage:
      begin
        FMenus[AIndex].prevMenu := FMainMenu;
        FMenus[AIndex].leftMenu := FMainMenu;
      end;
  end;
end;

function TEngineRendererMenuTables.MainMenu: PEngineMenu;
begin
  Result := FMainMenu;
end;

function TEngineRendererMenuTables.MainMenuCommands: string;
begin
  Result := FSource.MainPageCommands;
end;

function TEngineRendererMenuTables.TargetOf(const AItem: PEngineMenuItem): PEngineMenu;
var
  LDescription: TRendererMenuItem;
begin
  Result := nil;
  if FDescriptions.TryGetValue(AItem, LDescription) and (LDescription.Kind = rmkPage) then
    Result := @FMenus[LDescription.Target];
end;

procedure TEngineRendererMenuTables.Change(const AItem: PEngineMenuItem; const AChoice: Integer);
var
  LDescription: TRendererMenuItem;
begin
  if FDescriptions.TryGetValue(AItem, LDescription) and (LDescription.Kind in [rmkChange, rmkSlider]) then
    FSource.Change(LDescription.Id, AChoice);
end;

function TEngineRendererMenuTables.PageOfMenu(const AMenu: PEngineMenu): Integer;
var
  LIndex: Integer;
begin
  Result := -1;
  for LIndex := 0 to High(FMenus) do
    if AMenu = @FMenus[LIndex] then
      Exit(LIndex);
end;

procedure TEngineRendererMenuTables.Draw(const AMenu: PEngineMenu; const APaint: TRendererMenuPaint);
var
  LPage: Integer;
  LIndex: Integer;
  LItem: TRendererMenuItem;
  LSlider: TRendererMenuSlider;
begin
  APaint.Title;
  LPage := PageOfMenu(AMenu);
  if LPage < 0 then
    Exit;
  if FPages[LPage].TitlePatch <> '' then
    APaint.Patch(TITLE_PATCH_X, TITLE_PATCH_Y, FPages[LPage].TitlePatch);
  for LIndex := 0 to High(FPages[LPage].Items) do
  begin
    LItem := FPages[LPage].Items[LIndex];
    // the name without the "!" of the small font
    if LItem.HasValue then
      APaint.Value(AMenu.x, AMenu.y + AMenu.itemheight * LIndex, Copy(LItem.Name, 2, MaxInt) + ': ',
        FSource.ValueText(LItem.Id));
    if LItem.Kind = rmkSlider then
    begin
      LSlider := FSource.Slider(LItem.Id);
      APaint.Slider(AMenu.x, AMenu.y + AMenu.itemheight * (LIndex + 1), LSlider.Width, LSlider.Position,
        LSlider.Count);
    end;
  end;
end;

end.
