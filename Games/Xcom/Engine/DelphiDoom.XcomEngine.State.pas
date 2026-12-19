{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - State of OpenXcom (a screen of the game   }
{  with the surfaces it manages) and the host it asks things to Derived from   }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.State;

interface

uses
  DelphiDoom.Clock.Intf,
  System.SysUtils, System.Generics.Collections, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Action,
  DelphiDoom.XcomEngine.Widget, DelphiDoom.XcomEngine.InteractiveSurface, DelphiDoom.XcomEngine.Language,
  DelphiDoom.XcomEngine.LocalizedText, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.Screen,
  DelphiDoom.XcomEngine.RuleInterface, DelphiDoom.XcomEngine.Resources.Intf,
  DelphiDoom.XcomEngine.LanguageProvider.Intf, DelphiDoom.XcomEngine.OptionsStore.Intf,
  DelphiDoom.XcomEngine.SaveCatalog.Intf,
  DelphiDoom.XcomEngine.Session.Intf, DelphiDoom.XcomEngine.NewBattleOpener.Intf,
  DelphiDoom.XcomEngine.NewGameStarter.Intf, DelphiDoom.XcomEngine.SavedGameLoader.Intf,
  DelphiDoom.XcomEngine.ModCatalog.Intf, DelphiDoom.XcomEngine.UiSounds.Intf,
  DelphiDoom.XcomEngine.ExtraOptions.Intf, DelphiDoom.XcomSurface.Hd.Intf;

type
  TXcomState = class;

  /// <summary>
  ///   What a state needs from the game that runs it (the static Game pointer of the C++ State): the screen, the
  ///   cursor, the language, the data, the options and the stack of states. The game derives from it; a state never
  ///   owns the host
  /// </summary>
  TXcomStateHost = class abstract
  public
    /// <summary>Returns the screen the states draw on.</summary>
    function Screen: TXcomScreen; virtual; abstract;
    /// <summary>Returns the mouse cursor surface.</summary>
    function Cursor: TXcomInteractiveSurface; virtual; abstract;
    /// <summary>Returns the frames per second counter surface.</summary>
    function FpsCounter: TXcomInteractiveSurface; virtual; abstract;
    /// <summary>Returns the language in use.</summary>
    function Language: TXcomLanguage; virtual; abstract;
    /// <summary>Returns the game resources.</summary>
    function Resources: IXcomResources; virtual; abstract;
    /// <summary>Returns the game options.</summary>
    function Options: TXcomOptions; virtual; abstract;
    /// <summary>Returns the clock of the game.</summary>
    function Clock: IClock; virtual; abstract;
    /// <summary>Game::pushState: the state is owned by the game from now on</summary>
    procedure PushState(AState: TXcomState); virtual; abstract;
    /// <summary>Removes the current state from the stack.</summary>
    procedure PopState; virtual; abstract;
    /// <summary>Game::setState: all the states go away and this one takes their place</summary>
    procedure SetState(AState: TXcomState); virtual; abstract;
    /// <summary>Requests the game to quit.</summary>
    procedure Quit; virtual; abstract;
    /// <summary>Game::loadMods and loadLanguages ended: the game takes the data and the language (and frees the old ones)</summary>
    procedure AdoptData(const AResources: IXcomResources; ALanguage: TXcomLanguage); virtual; abstract;
    /// <summary>Game::isState: the state is the one on top</summary>
    function IsState(AState: TXcomState): Boolean; virtual; abstract;
    /// <summary>How many states the game has (0 for a host that does not tell): the options use it to go back safely</summary>
    function StateCount: Integer; virtual;
    /// <summary>The languages that can be chosen and loaded (nil when the host has none)</summary>
    function LanguageProvider: IXcomLanguageProvider; virtual;
    /// <summary>The full screen modes of the display (nil when the host cannot list them)</summary>
    function DisplayModes: IXcomDisplayModes; virtual;
    /// <summary>The OpenGL shaders that the video options list (nil when the host has none)</summary>
    function ShaderCatalog: IXcomShaderCatalog; virtual;
    /// <summary>The settings the program adds to the ones of OpenXcom (nil when the host has none)</summary>
    function ExtraOptions: IXcomExtraOptions; virtual;
    /// <summary>
    ///   The options were confirmed: the fonts chosen in them are laid over the fonts of the game (not in
    ///   OpenXcom). Gives what the player has to be told about the fonts that could not be used; empty when the host
    ///   has no fonts to change
    /// </summary>
    function ReloadFonts: TArray<string>; virtual;
    /// <summary>Where the options are kept (nil: Options::save and load do nothing)</summary>
    function OptionsStore: IXcomOptionsStore; virtual;
    /// <summary>Game::loadLanguages: loads the language of Options::language and replaces the current one</summary>
    procedure LoadLanguages; virtual;
    /// <summary>Game::setVolume: the volumes of the sounds, the music and the interface</summary>
    procedure SetVolume(ASound, AMusic, AUi: Integer); virtual;
    /// <summary>The name of the format of the music that plays (Mix_GetMusicType; with no audio device it is the first, Adlib)</summary>
    function CurrentMusicFormat: string; virtual;
    /// <summary>The mods installed in the data folders (nil when the host does not know them)</summary>
    function ModCatalog: IXcomModCatalog; virtual;
    /// <summary>Mod::playMusic: starts the music unless it already plays (does nothing without a music player)</summary>
    procedure PlayMusic(const AName: string; AId: Integer = 0); virtual;
    /// <summary>Music::stop</summary>
    procedure StopMusic; virtual;
    /// <summary>The saved games of the user (nil when the host has no folder of saves)</summary>
    function SaveCatalog: IXcomSaveCatalog; virtual;
    /// <summary>CrossPlatform::openExplorer: shows a folder (does nothing when the host has no opener)</summary>
    procedure OpenFolder(const APath: string); virtual;
    /// <summary>
    ///   Sound::play of Mod::getSound(set, index): plays the sound of the set (GEO.CAT...) at the volume of the sounds
    ///   or, when AInterface, of the interface; does nothing without audio device or when the set has no such sound
    /// </summary>
    procedure PlaySound(const ASet: string; AIndex: Integer; AInterface: Boolean = False); virtual;
    /// <summary>
    ///   Sound::play on a channel followed by Mix_Volume(channel, AVolume): the sound of the set at a mixer volume
    ///   (0..128) that the caller chose. False when the set has no such sound (Mod::getSound gives none)
    /// </summary>
    function PlaySoundAt(const ASet: string; AIndex, AVolume: Integer): Boolean; virtual;
    /// <summary>What starts a new game when the difficulty is chosen (nil: the menu does nothing)</summary>
    function NewGameStarter: IXcomNewGameStarter; virtual;
    /// <summary>What opens the New Battle screen (nil: the button of the menu does nothing)</summary>
    function NewBattleOpener: IXcomNewBattleOpener; virtual;
    /// <summary>SDL_WarpMouse (window pixels; does nothing when the host has no event source)</summary>
    procedure WarpMouse(AX, AY: Integer); virtual;
    /// <summary>What loads a saved game that was chosen in the Load Game screen (nil: the load is unsuccessful)</summary>
    function SavedGameLoader: IXcomSavedGameLoader; virtual;
    /// <summary>What saves and abandons the saved game in progress, for the pause menu (nil: the save is unsuccessful)</summary>
    function SavedGameSaver: IXcomSavedGameSaver; virtual;
    /// <summary>
    ///   The saved game and what the strategy screens share (Game::getSavedGame): an object of the geoscape
    ///   library that the game keeps alive (nil before a game starts)
    /// </summary>
    function Session: IInterface; virtual;
    /// <summary>The sounds of the widgets: the click of a button, a window that opens (nil: the widgets are silent)</summary>
    function UiSounds: IXcomUiSounds; virtual;
    /// <summary>
    ///   The HD pack of sprites (issue 217): the pictures that take the place of sprites when the frame is composed
    ///   in true color. Nil when the host has none (the sprites of the game are drawn)
    /// </summary>
    function HdSprites: IXcomHdCatalog; virtual;
    /// <summary>Stores the session object shared by the states.</summary>
    procedure SetSession(const ASession: IInterface); virtual;
    /// <summary>
    ///   The 256 colors of the battle in progress (what SavedBattleGame::setPaletteByDepth gives to a state of the
    ///   menus opened over a battle); nil when no battle is on the screen
    /// </summary>
    function BattlePalette: PXcomColor; virtual;
    /// <summary>
    ///   The battlescape gives (or, with nil, takes back) the colors of its depth. Only the owner that gave the
    ///   colors last can take them back: a battle that replaces another is made before the old one is freed
    /// </summary>
    procedure SetBattlePalette(AOwner: TObject; AColors: PXcomColor); virtual;
  end;

  /// <summary>
  ///   A screen or a window of the game: it owns the surfaces it adds (in order of drawing), the palette they use,
  ///   and passes them the events and the think calls. The states of the game derive from this class
  /// </summary>
  // stile-ok: S05 State.cpp of OpenXcom: the host the state needs and the state live together (to split apart)
  TXcomState = class
  strict private
    FSurfaces: TObjectList<TXcomWidget>;
    FPalette: TXcomColors;
    FScreen: Boolean;
    FModal: TXcomInteractiveSurface;
    FRuleInterface: TXcomRuleInterface;
    FRuleInterfaceParent: TXcomRuleInterface;
    FCursorColor: Integer;
    FHost: TXcomStateHost;
  protected
    /// <summary>State::_ruleInterface: the interface set by SetInterface (nil if the ruleset has none)</summary>
    property RuleInterface: TXcomRuleInterface read FRuleInterface;
    property Surfaces: TObjectList<TXcomWidget> read FSurfaces;
  public
    /// <summary>Creates the state for the given host.</summary>
    constructor Create(AHost: TXcomStateHost);
    destructor Destroy; override;
    /// <summary>The game that runs the state (the static Game pointer of the C++)</summary>
    property Host: TXcomStateHost read FHost;
    /// <summary>State::setInterface: takes the interface of the ruleset and sets the palette of the state</summary>
    /// <param name="ABattle">
    ///   The battleGame argument of the C++: with a battle in progress (Host.BattlePalette) the state takes the
    ///   colors of the battle and the cursor color of the battlescape instead of the palette of the interface
    /// </param>
    procedure SetInterface(const ACategory: string; AAlterPalette: Boolean = False; ABattle: Boolean = False);
    /// <summary>Calls the visitor for every surface of the state, in the order they were added</summary>
    procedure VisitSurfaces(const AVisitor: TProc<TXcomWidget>);
    /// <summary>State::add(surface): the state owns the surface from now on</summary>
    procedure Add(ASurface: TXcomWidget); overload;
    /// <summary>
    ///   State::add(surface, id, category, parent): the element of the interface gives size, position (relative to
    ///   the parent), colors and mode
    /// </summary>
    procedure Add(ASurface: TXcomWidget; const AId, ACategory: string; AParent: TXcomSurface = nil); overload;
    /// <summary>Tells whether the state is a full screen state.</summary>
    function IsScreen: Boolean;
    /// <summary>Switches between full screen and window state.</summary>
    procedure ToggleScreen;
    /// <summary>State::init: every time the state comes to the front</summary>
    procedure Init; virtual;
    /// <summary>Runs one step of the logic of the state.</summary>
    procedure Think; virtual;
    /// <summary>Handles an input action.</summary>
    procedure Handle(AAction: TXcomAction); virtual;
    /// <summary>Draws the state on the screen.</summary>
    procedure Blit; virtual;
    /// <summary>Hides every surface of the state.</summary>
    procedure HideAll;
    /// <summary>Shows every surface of the state.</summary>
    procedure ShowAll;
    /// <summary>Resets every surface of the state.</summary>
    procedure ResetAll;
    /// <summary>Returns the translated string with the given id.</summary>
    function Tr(const AId: string): TXcomLocalizedText; overload;
    /// <summary>Returns the translated string for the given id and number, choosing the plural form.</summary>
    function Tr(const AId: string; ANumber: Cardinal): TXcomLocalizedText; overload;
    /// <summary>Centers all the surfaces on the screen.</summary>
    procedure CenterAllSurfaces;
    /// <summary>Moves all the surfaces to the back.</summary>
    procedure LowerAllSurfaces;
    /// <summary>Redraws the text of all the surfaces.</summary>
    procedure RedrawText;
    /// <summary>Makes the given surface modal, so it alone receives the input.</summary>
    procedure SetModal(ASurface: TXcomInteractiveSurface);
    /// <summary>State::setPalette(colors...): replaces colors of the palette of the state</summary>
    procedure SetPalette(AColors: PXcomColor; AFirst: Integer; ACount: Integer; AImmediately: Boolean = True); overload;
    /// <summary>State::setPalette(name, backpals): a palette of the game, with the BACKPALS block when not -1</summary>
    procedure SetPalette(const APalette: string; ABackPalette: Integer); overload;
    /// <summary>Returns the palette of the state.</summary>
    function Palette: PXcomColors;
    /// <summary>State::resize</summary>
    procedure Resize(var ADX, ADY: Integer); virtual;
    /// <summary>Moves the surfaces of the state by the given offset.</summary>
    procedure Recenter(ADX, ADY: Integer);
  end;

implementation

const
  PALETTE_GEOSCAPE = 'PAL_GEOSCAPE';
  PALETTE_BATTLESCAPE = 'PAL_BATTLESCAPE';
  PALETTE_BACKPALS = 'BACKPALS.DAT';

{ TXcomStateHost }

function TXcomStateHost.StateCount: Integer;
begin
  Result := 0;
end;

function TXcomStateHost.LanguageProvider: IXcomLanguageProvider;
begin
  Result := nil;
end;

function TXcomStateHost.DisplayModes: IXcomDisplayModes;
begin
  Result := nil;
end;

function TXcomStateHost.ShaderCatalog: IXcomShaderCatalog;
begin
  Result := nil;
end;

function TXcomStateHost.ExtraOptions: IXcomExtraOptions;
begin
  Result := nil;
end;

function TXcomStateHost.ReloadFonts: TArray<string>;
begin
  Result := nil;
end;

function TXcomStateHost.OptionsStore: IXcomOptionsStore;
begin
  Result := nil;
end;

procedure TXcomStateHost.LoadLanguages;
begin
end;

procedure TXcomStateHost.SetVolume(ASound, AMusic, AUi: Integer);
begin
end;

procedure TXcomStateHost.OpenFolder(const APath: string);
begin
end;

procedure TXcomStateHost.PlaySound(const ASet: string; AIndex: Integer; AInterface: Boolean);
begin
end;

function TXcomStateHost.PlaySoundAt(const ASet: string; AIndex, AVolume: Integer): Boolean;
begin
  Result := False;
end;

function TXcomStateHost.SaveCatalog: IXcomSaveCatalog;
begin
  Result := nil;
end;

function TXcomStateHost.ModCatalog: IXcomModCatalog;
begin
  Result := nil;
end;

procedure TXcomStateHost.PlayMusic(const AName: string; AId: Integer);
begin
end;

procedure TXcomStateHost.StopMusic;
begin
end;

function TXcomStateHost.CurrentMusicFormat: string;
begin
  Result := 'Adlib';
end;

function TXcomStateHost.NewBattleOpener: IXcomNewBattleOpener;
begin
  Result := nil;
end;

function TXcomStateHost.NewGameStarter: IXcomNewGameStarter;
begin
  Result := nil;
end;

procedure TXcomStateHost.WarpMouse(AX, AY: Integer);
begin
end;

function TXcomStateHost.SavedGameLoader: IXcomSavedGameLoader;
begin
  Result := nil;
end;

function TXcomStateHost.SavedGameSaver: IXcomSavedGameSaver;
begin
  Result := nil;
end;

function TXcomStateHost.UiSounds: IXcomUiSounds;
begin
  Result := nil;
end;

function TXcomStateHost.HdSprites: IXcomHdCatalog;
begin
  Result := nil;
end;

function TXcomStateHost.Session: IInterface;
begin
  Result := nil;
end;

procedure TXcomStateHost.SetSession(const ASession: IInterface);
begin
end;

function TXcomStateHost.BattlePalette: PXcomColor;
begin
  Result := nil;
end;

procedure TXcomStateHost.SetBattlePalette(AOwner: TObject; AColors: PXcomColor);
begin
end;

{ TXcomState }

constructor TXcomState.Create(AHost: TXcomStateHost);
begin
  inherited Create;
  FHost := AHost;
  FSurfaces := TObjectList<TXcomWidget>.Create(True);
  FScreen := True;
  FillChar(FPalette, SizeOf(FPalette), 0);
  FCursorColor := Host.Cursor.GetColor;
end;

destructor TXcomState.Destroy;
begin
  FSurfaces.Free;
  inherited Destroy;
end;

procedure TXcomState.SetInterface(const ACategory: string; AAlterPalette: Boolean; ABattle: Boolean);
var
  LBackPalette: Integer;
  LPalette: string;
  LElement: TXcomInterfaceElement;
  LHasElement: Boolean;
  LColor: Integer;
begin
  LBackPalette := -1;
  LPalette := PALETTE_GEOSCAPE;
  FRuleInterface := Host.Resources.GetInterface(ACategory);
  if Assigned(FRuleInterface) then
  begin
    FRuleInterfaceParent := Host.Resources.GetInterface(FRuleInterface.Parent);
    LPalette := FRuleInterface.Palette;
    LHasElement := FRuleInterface.TryGetElement('palette', LElement);
    if Assigned(FRuleInterfaceParent) then
    begin
      if not LHasElement then
        LHasElement := FRuleInterfaceParent.TryGetElement('palette', LElement);
      if LPalette = '' then
        LPalette := FRuleInterfaceParent.Palette;
    end;
    if LHasElement then
    begin
      if AAlterPalette then
        LColor := LElement.Color2
      else
        LColor := LElement.Color;
      if LColor <> XCOM_UNSET then
        LBackPalette := LColor;
    end;
  end;
  // stile-ok: S14 risultato di una funzione
  if ABattle and (Host.BattlePalette <> nil) then
  begin
    // SavedBattleGame::setPaletteByDepth: the cursor color of the battlescape, then the colors of the depth
    SetPalette(PALETTE_BATTLESCAPE, -1);
    SetPalette(Host.BattlePalette, 0, 256);
    Exit;
  end;
  if LPalette = '' then
    LPalette := PALETTE_GEOSCAPE;
  SetPalette(LPalette, LBackPalette);
end;

procedure TXcomState.VisitSurfaces(const AVisitor: TProc<TXcomWidget>);
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    AVisitor(LSurface);
end;

procedure TXcomState.Add(ASurface: TXcomWidget);
begin
  ASurface.SetPalette(@FPalette[0], 0, 256);
  ASurface.SetUiSounds(Host.UiSounds);
  // stile-ok: S14 risultato di una funzione
  if (Host.Language <> nil) and (Host.Resources <> nil) then
    ASurface.InitText(Host.Resources.GetFont('FONT_BIG'), Host.Resources.GetFont('FONT_SMALL'), Host.Language);
  FSurfaces.Add(ASurface);
end;

procedure TXcomState.Add(ASurface: TXcomWidget; const AId, ACategory: string; AParent: TXcomSurface);
var
  LInterface: TXcomRuleInterface;
  LElement: TXcomInterfaceElement;
begin
  ASurface.SetPalette(@FPalette[0], 0, 256);
  ASurface.SetUiSounds(Host.UiSounds);
  LInterface := Host.Resources.GetInterface(ACategory);
  if Assigned(LInterface) and LInterface.TryGetElement(AId, LElement) then
  begin
    if Assigned(AParent) and (LElement.W <> XCOM_UNSET) and (LElement.H <> XCOM_UNSET) then
    begin
      ASurface.SetWidth(LElement.W);
      ASurface.SetHeight(LElement.H);
    end;
    if Assigned(AParent) and (LElement.X <> XCOM_UNSET) and (LElement.Y <> XCOM_UNSET) then
    begin
      ASurface.X := AParent.X + LElement.X;
      ASurface.Y := AParent.Y + LElement.Y;
    end;
    ASurface.TftdMode := LElement.TftdMode;
    // a color of the rules can be -1 (messageWindowBorder): it wraps to 8 bits as the Uint8 of the C++
    if LElement.Color <> XCOM_UNSET then
      ASurface.SetColor(Byte(LElement.Color and $FF));
    if LElement.Color2 <> XCOM_UNSET then
      ASurface.SetSecondaryColor(Byte(LElement.Color2 and $FF));
    if LElement.Border <> XCOM_UNSET then
      ASurface.SetBorderColor(Byte(LElement.Border and $FF));
  end;
  // stile-ok: S14 risultato di una funzione
  if Host.Language <> nil then
    ASurface.InitText(Host.Resources.GetFont('FONT_BIG'), Host.Resources.GetFont('FONT_SMALL'), Host.Language);
  FSurfaces.Add(ASurface);
end;

function TXcomState.IsScreen: Boolean;
begin
  Result := FScreen;
end;

procedure TXcomState.ToggleScreen;
begin
  FScreen := not FScreen;
end;

procedure TXcomState.Init;
var
  LSurface: TXcomWidget;
begin
  Host.Screen.SetPalette(@FPalette[0], 0, 256);
  Host.Cursor.SetPalette(@FPalette[0], 0, 256);
  Host.Cursor.SetColor(FCursorColor);
  Host.Cursor.Draw;
  Host.FpsCounter.SetPalette(@FPalette[0], 0, 256);
  Host.FpsCounter.SetColor(FCursorColor);
  Host.FpsCounter.Draw;
  // stile-ok: S14 risultato di una funzione
  if Host.Resources <> nil then
    Host.Resources.SetPalette(@FPalette[0], 0, 256);
  for LSurface in FSurfaces do
    LSurface.StateInitialized;
  if Assigned(FRuleInterface) and (FRuleInterface.Music <> '') then
    Host.PlayMusic(FRuleInterface.Music);
end;

procedure TXcomState.Think;
var
  LIndex: Integer;
begin
  // a copy of the count: a think can add surfaces but never removes them
  for LIndex := 0 to FSurfaces.Count - 1 do
    FSurfaces[LIndex].Think;
end;

procedure TXcomState.Handle(AAction: TXcomAction);
var
  LIndex: Integer;
  LSurface: TXcomWidget;
begin
  if not Assigned(FModal) then
  begin
    for LIndex := FSurfaces.Count - 1 downto 0 do
    begin
      LSurface := FSurfaces[LIndex];
      if LSurface is TXcomInteractiveSurface then
        TXcomInteractiveSurface(LSurface).Handle(AAction);
      // a handler can pop this state; the surfaces are freed later by the game, so the loop is safe
      if LIndex > FSurfaces.Count then
        Break;
    end;
  end
  else
    FModal.Handle(AAction);
end;

procedure TXcomState.Blit;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    LSurface.Blit(Host.Screen.GetSurface);
end;

procedure TXcomState.HideAll;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    LSurface.Hidden := True;
end;

procedure TXcomState.ShowAll;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    LSurface.Hidden := False;
end;

procedure TXcomState.ResetAll;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    if LSurface is TXcomInteractiveSurface then
      TXcomInteractiveSurface(LSurface).Unpress;
end;

function TXcomState.Tr(const AId: string): TXcomLocalizedText;
begin
  Result := Host.Language.GetString(AId);
end;

function TXcomState.Tr(const AId: string; ANumber: Cardinal): TXcomLocalizedText;
begin
  Result := Host.Language.GetString(AId, ANumber);
end;

procedure TXcomState.CenterAllSurfaces;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
  begin
    LSurface.X := LSurface.X + Host.Screen.DX;
    LSurface.Y := LSurface.Y + Host.Screen.DY;
  end;
end;

procedure TXcomState.LowerAllSurfaces;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    LSurface.Y := LSurface.Y + Host.Screen.DY div 2;
end;

procedure TXcomState.RedrawText;
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
    LSurface.RedrawText;
end;

procedure TXcomState.SetModal(ASurface: TXcomInteractiveSurface);
begin
  FModal := ASurface;
end;

procedure TXcomState.SetPalette(AColors: PXcomColor; AFirst, ACount: Integer; AImmediately: Boolean);
begin
  if Assigned(AColors) then
    Move(AColors^, FPalette[AFirst], ACount * SizeOf(TXcomColor));
  if AImmediately then
  begin
    Host.Cursor.SetPalette(@FPalette[0], 0, 256);
    Host.Cursor.Draw;
    Host.FpsCounter.SetPalette(@FPalette[0], 0, 256);
    Host.FpsCounter.Draw;
    // stile-ok: S14 risultato di una funzione
    if Host.Resources <> nil then
      Host.Resources.SetPalette(@FPalette[0], 0, 256);
  end;
end;

procedure TXcomState.SetPalette(const APalette: string; ABackPalette: Integer);
var
  LBack: PXcomColor;
begin
  SetPalette(Host.Resources.GetPalette(APalette), 0, 256, False);
  FCursorColor := Host.Resources.CursorColor(APalette);
  if ABackPalette <> -1 then
  begin
    LBack := Host.Resources.GetPalette(PALETTE_BACKPALS);
    // Palette::blockOffset: blocks of 16 colors
    Inc(LBack, ABackPalette * 16);
    SetPalette(LBack, XCOM_BACKPOS, 16, False);
  end;
  // the update of the cursor and of the data waits for Init
  SetPalette(nil, 0, 0, True);
end;

function TXcomState.Palette: PXcomColors;
begin
  Result := @FPalette;
end;

procedure TXcomState.Resize(var ADX, ADY: Integer);
begin
  Recenter(ADX, ADY);
end;

procedure TXcomState.Recenter(ADX, ADY: Integer);
var
  LSurface: TXcomWidget;
begin
  for LSurface in FSurfaces do
  begin
    LSurface.X := LSurface.X + ADX div 2;
    LSurface.Y := LSurface.Y + ADY div 2;
  end;
end;

end.
