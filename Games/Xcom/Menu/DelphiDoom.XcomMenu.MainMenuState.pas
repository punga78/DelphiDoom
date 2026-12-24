{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - MainMenuState of OpenXcom Derived from      }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.MainMenuState;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Action, DelphiDoom.XcomEngine.State, DelphiDoom.XcomUi.Types,
  DelphiDoom.XcomUi.Window, DelphiDoom.XcomUi.Text, DelphiDoom.XcomUi.TextButton;

type
  /// <summary>
  ///   The main menu: a popup window with the title and the buttons New Game, New Battle, Load, Options, Mods and
  ///   Quit. Quit, New Game, Load Game, Options and Mods work; New Battle opens a screen that is not ported yet, and does nothing
  /// </summary>
  TXcomMainMenuState = class(TXcomState)
  strict private
    FWindow: TXcomWindow;
    FNewGame: TXcomTextButton;
    FNewBattle: TXcomTextButton;
    FLoad: TXcomTextButton;
    FOptions: TXcomTextButton;
    FMods: TXcomTextButton;
    FQuit: TXcomTextButton;
    FTitle: TXcomText;
    FVersionText: string;
    procedure NewGameClick(AAction: TXcomAction);
    procedure NewBattleClick(AAction: TXcomAction);
    procedure OptionsClick(AAction: TXcomAction);
    procedure LoadClick(AAction: TXcomAction);
    procedure ModsClick(AAction: TXcomAction);
    procedure QuitClick(AAction: TXcomAction);
  public
    /// <summary>Creates the main menu showing the version text.</summary>
    constructor Create(AHost: TXcomStateHost; const AVersionText: string);
  end;

implementation

uses
  DelphiDoom.XcomMenu.NewGameState, DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.XcomMenu.OptionsVideoState,
  DelphiDoom.XcomMenu.MenuOptionsNavigator, DelphiDoom.XcomMenu.ListLoadState, DelphiDoom.XcomMenu.ModListState;


constructor TXcomMainMenuState.Create(AHost: TXcomStateHost; const AVersionText: string);
begin
  inherited Create(AHost);
  FVersionText := AVersionText;
  FWindow := TXcomWindow.Create(Self, 256, 160, 32, 20, wpBoth);
  FNewGame := TXcomTextButton.Create(92, 20, 64, 90);
  FNewBattle := TXcomTextButton.Create(92, 20, 164, 90);
  FLoad := TXcomTextButton.Create(92, 20, 64, 118);
  FOptions := TXcomTextButton.Create(92, 20, 164, 118);
  FMods := TXcomTextButton.Create(92, 20, 64, 146);
  FQuit := TXcomTextButton.Create(92, 20, 164, 146);
  FTitle := TXcomText.Create(256, 30, 32, 45);
  SetInterface('mainMenu');
  Add(FWindow, 'window', 'mainMenu');
  Add(FNewGame, 'button', 'mainMenu');
  Add(FNewBattle, 'button', 'mainMenu');
  Add(FLoad, 'button', 'mainMenu');
  Add(FOptions, 'button', 'mainMenu');
  Add(FMods, 'button', 'mainMenu');
  Add(FQuit, 'button', 'mainMenu');
  Add(FTitle, 'text', 'mainMenu');
  CenterAllSurfaces;
  FWindow.SetBackground(Host.Resources.GetSurface('BACK01.SCR'));
  FNewGame.SetText(Tr('STR_NEW_GAME'));
  FNewGame.OnMouseClick(NewGameClick);
  FNewBattle.OnMouseClick(NewBattleClick);
  FNewBattle.SetText(Tr('STR_NEW_BATTLE'));
  FLoad.SetText(Tr('STR_LOAD_SAVED_GAME'));
  FLoad.OnMouseClick(LoadClick);
  FOptions.SetText(Tr('STR_OPTIONS'));
  FOptions.OnMouseClick(OptionsClick);
  FMods.SetText(Tr('STR_MODS'));
  FMods.OnMouseClick(ModsClick);
  FQuit.SetText(Tr('STR_QUIT'));
  FQuit.OnMouseClick(QuitClick);
  FTitle.SetAlign(haCenter);
  FTitle.SetBig;
  FTitle.SetText(Tr('STR_OPENXCOM').Text + #2 + FVersionText);
end;

procedure TXcomMainMenuState.NewGameClick(AAction: TXcomAction);
begin
  Host.PushState(TXcomNewGameState.Create(Host));
end;

procedure TXcomMainMenuState.NewBattleClick(AAction: TXcomAction);
begin
  // the mission generator is not of this library: the program opens it
  if Assigned(Host.NewBattleOpener()) then
    Host.NewBattleOpener.OpenNewBattle;
end;

procedure TXcomMainMenuState.LoadClick(AAction: TXcomAction);
begin
  Host.PushState(TXcomListLoadState.Create(Host, ooMenu));
end;

procedure TXcomMainMenuState.OptionsClick(AAction: TXcomAction);
begin
  // Options::backupDisplay: the new display values (the ones that OK swaps with the current ones) start from the
  // current ones (without it a video option that is not touched takes the value of the previous change back), and
  // the options are copied so that Cancel undoes what the screens change and nothing else
  Host.Options.BeginEdit;
  Host.PushState(TXcomOptionsVideoState.Create(Host, ooMenu, TXcomMenuOptionsNavigator.Create(FVersionText)));
end;

procedure TXcomMainMenuState.ModsClick(AAction: TXcomAction);
begin
  // without a catalog of the mods there is nothing to show
  if Assigned(Host.ModCatalog()) then
    Host.PushState(TXcomModListState.Create(Host));
end;

procedure TXcomMainMenuState.QuitClick(AAction: TXcomAction);
begin
  Host.Quit;
end;

end.
