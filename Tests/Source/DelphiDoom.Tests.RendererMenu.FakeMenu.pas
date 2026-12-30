{******************************************************************************}
{                                                                              }
{  DelphiDoom: a menu of the display options for the tests of the renderers    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.FakeMenu;

{$I Doom32.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Engine.Menu.Types,
  DelphiDoom.Engine.Renderer.MenuTables.Types;

type
  /// <summary>The menus of m_menu that hold the pages of the renderer, without their items</summary>
  TFakeDisplayMenu = class sealed
  strict private
    FNames: TDictionary<Pointer, string>;
  public
    /// <summary>The display options</summary>
    Display: TEngineMenu;
    /// <summary>The detail</summary>
    Detail: TEngineMenu;
    /// <summary>The video mode</summary>
    VideoMode: TEngineMenu;
    /// <summary>The automap options</summary>
    Automap: TEngineMenu;
    /// <summary>The advanced options</summary>
    Advanced: TEngineMenu;
    /// <summary>The options of the 32 bit rendering</summary>
    TrueColor: TEngineMenu;
    /// <summary>Names the menus as m_menu does</summary>
    constructor Create;
    /// <summary>Releases the names</summary>
    destructor Destroy; override;
    /// <summary>The links of the menus</summary>
    function Links: TRendererMenuLinks;
    /// <summary>Gives a name to another menu</summary>
    procedure AddName(const AMenu: PEngineMenu; const AName: string);
    /// <summary>The name of a menu; '' when nil, '?' when unknown</summary>
    function NameOf(const AMenu: PEngineMenu): string;
    /// <summary>The routines and the row height of a menu, all of them different</summary>
    class function Routines(const ARowHeight: Integer): TRendererMenuRoutines; static;
    /// <summary>The name of a routine of Routines</summary>
    class function RoutineName(const ARoutine: TEngineMenuRoutine): string; static;
    /// <summary>The routine of the first item</summary>
    class function OpenMain(AItem: Integer): Pointer; static;
    /// <summary>The routine of the switches</summary>
    class function Switch(AItem: Integer): Pointer; static;
    /// <summary>The routine of the video mode</summary>
    class function OpenVideoMode(AItem: Integer): Pointer; static;
    /// <summary>The routine that opens a page</summary>
    class function OpenPage(AItem: Integer): Pointer; static;
    /// <summary>The routine that changes a value</summary>
    class function Change(AItem: Integer): Pointer; static;
    /// <summary>The routine that draws a page</summary>
    class procedure Draw; static;
  end;

implementation

{ TFakeDisplayMenu }

constructor TFakeDisplayMenu.Create;
begin
  inherited Create;
  FNames := TDictionary<Pointer, string>.Create;
  AddName(@Display, 'OptionsDisplayDef');
  AddName(@Detail, 'OptionsDisplayDetailDef');
  AddName(@VideoMode, 'OptionsDisplayVideoModeDef');
  AddName(@Automap, 'OptionsDisplayAutomapDef');
  AddName(@Advanced, 'OptionsDisplayAdvancedDef');
  AddName(@TrueColor, 'OptionsDisplay32bitDef');
end;

destructor TFakeDisplayMenu.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TFakeDisplayMenu.AddName(const AMenu: PEngineMenu; const AName: string);
begin
  FNames.Add(AMenu, AName);
end;

function TFakeDisplayMenu.NameOf(const AMenu: PEngineMenu): string;
begin
  Result := '';
  if Assigned(AMenu) and not FNames.TryGetValue(AMenu, Result) then
    Result := '?';
end;

function TFakeDisplayMenu.Links: TRendererMenuLinks;
begin
  Result.Display := @Display;
  Result.Detail := @Detail;
  Result.VideoMode := @VideoMode;
  Result.Automap := @Automap;
  Result.Advanced := @Advanced;
  Result.TrueColor := @TrueColor;
end;

class function TFakeDisplayMenu.Routines(const ARowHeight: Integer): TRendererMenuRoutines;
begin
  Result.Switch := Switch;
  Result.VideoMode := OpenVideoMode;
  Result.OpenPage := OpenPage;
  Result.Change := Change;
  Result.Draw := Draw;
  Result.RowHeight := ARowHeight;
end;

class function TFakeDisplayMenu.RoutineName(const ARoutine: TEngineMenuRoutine): string;
begin
  Result := '';
  // the routines give their own name, so an identical code folded by the linker would not confuse them
  if Assigned(ARoutine) then
    Result := string(PChar(ARoutine(0)));
end;

class function TFakeDisplayMenu.OpenMain(AItem: Integer): Pointer;
begin
  Result := PChar('OpenMain');
end;

class function TFakeDisplayMenu.Switch(AItem: Integer): Pointer;
begin
  Result := PChar('Switch');
end;

class function TFakeDisplayMenu.OpenVideoMode(AItem: Integer): Pointer;
begin
  Result := PChar('VideoMode');
end;

class function TFakeDisplayMenu.OpenPage(AItem: Integer): Pointer;
begin
  Result := PChar('OpenPage');
end;

class function TFakeDisplayMenu.Change(AItem: Integer): Pointer;
begin
  Result := PChar('Change');
end;

class procedure TFakeDisplayMenu.Draw;
begin
  // only its address is used
end;

end.
