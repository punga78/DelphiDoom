{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - the screens of the battle     }
{  made with the classes of the library Derived from OpenXcom (the OpenXcom    }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Screens;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.Action,
  DelphiDoom.XcomBattleStates.Screens.Intf,
  DelphiDoom.XcomBattleStates.Screens.Types;

type
  /// <summary>Makes the debriefing screen of the battle of a battlescape state (the saved game is changed there)</summary>
  TXcomBattleDebriefing = reference to function(AParent: TXcomState): TXcomState;

  /// <summary>Makes the pause menu of the battle (PauseState(OPT_BATTLESCAPE))</summary>
  TXcomBattleOptionsScreen = reference to function(AParent: TXcomState): TXcomState;

  /// <summary>
  ///   IXcomBattleScreens with the states of this library; AParent is always the TXcomBattlescapeState that asks.
  ///   A screen that is not ported gives nil. The debriefing and the pause menu belong to other libraries: the
  ///   program gives the two functions (nil: no screen)
  /// </summary>
  TXcomBattleScreens = class(TInterfacedObject, IXcomBattleScreens)
  strict private
    FDebriefing: TXcomBattleDebriefing;
    FOptions: TXcomBattleOptionsScreen;
  public
    /// <summary>Creates the screen factory; the debriefing source is optional.</summary>
    constructor Create(const ADebriefing: TXcomBattleDebriefing = nil;
      const AOptions: TXcomBattleOptionsScreen = nil);
    /// <summary>Creates the action menu state.</summary>
    function ActionMenu(AParent: TXcomState; const AAction: TXcomBattleAction; AX, AY: Integer): TXcomState;
    /// <summary>Creates the prime-grenade state.</summary>
    function PrimeGrenade(AParent: TXcomState; const AAction: TXcomBattleAction; AInInventoryView: Boolean;
      const AGrenade: TXcomBattleItem): TXcomState;
    /// <summary>Creates the medikit state.</summary>
    function Medikit(AParent: TXcomState; const ATarget: TXcomBattleUnit; const AAction: TXcomBattleAction)
      : TXcomState;
    /// <summary>Creates the motion scanner state.</summary>
    function Scanner(AParent: TXcomState; const AAction: TXcomBattleAction): TXcomState;
    /// <summary>Creates the unit info state.</summary>
    function UnitInfo(AParent: TXcomState; const AUnit: TXcomBattleUnit; AFromInventory, AMindProbe: Boolean)
      : TXcomState;
    /// <summary>Creates the inventory state.</summary>
    function Inventory(AParent: TXcomState; ATimeUnits: Boolean): TXcomState;
    /// <summary>Creates the minimap state.</summary>
    function MiniMap(AParent: TXcomState): TXcomState;
    /// <summary>Creates the options state.</summary>
    function Options(AParent: TXcomState): TXcomState;
    /// <summary>Creates the abort-mission state.</summary>
    function AbortMission(AParent: TXcomState): TXcomState;
    /// <summary>Creates the next-turn state.</summary>
    function NextTurn(AParent: TXcomState): TXcomState;
    /// <summary>Creates an information box state.</summary>
    function Infobox(AParent: TXcomState; const AMessage: string): TXcomState;
    /// <summary>Creates an information box state with an OK button.</summary>
    function InfoboxOk(AParent: TXcomState; const AMessage: string): TXcomState;
    /// <summary>Creates the debriefing state.</summary>
    function Debriefing(AParent: TXcomState): TXcomState;
    /// <summary>Creates the save-game state of the given kind.</summary>
    function SaveGame(AParent: TXcomState; AKind: TXcomBattleSaveKind): TXcomState;
    /// <summary>Creates the quick-load state.</summary>
    function QuickLoad(AParent: TXcomState): TXcomState;
  end;

implementation

uses
  DelphiDoom.XcomBattleStates.BattlescapeState, DelphiDoom.XcomBattleStates.NextTurnState,
  DelphiDoom.XcomBattleStates.ActionMenuState, DelphiDoom.XcomBattleStates.PrimeGrenadeState,
  DelphiDoom.XcomBattleStates.InfoboxState, DelphiDoom.XcomBattleStates.InfoboxOkState,
  DelphiDoom.XcomBattleStates.UnitInfoState,
  DelphiDoom.XcomBattleStates.MiniMapState, DelphiDoom.XcomBattleStates.AbortMissionState,
  DelphiDoom.XcomBattleStates.InventoryState, DelphiDoom.XcomBattleStates.MedikitState,
  DelphiDoom.XcomBattleStates.ScannerState, DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.XcomMenu.SaveGameState,
  DelphiDoom.XcomMenu.LoadGameState, DelphiDoom.XcomMenu.SaveNames;

constructor TXcomBattleScreens.Create(const ADebriefing: TXcomBattleDebriefing;
  const AOptions: TXcomBattleOptionsScreen);
begin
  inherited Create;
  FDebriefing := ADebriefing;
  FOptions := AOptions;
end;

function TXcomBattleScreens.ActionMenu(AParent: TXcomState; const AAction: TXcomBattleAction; AX,
  AY: Integer): TXcomState;
begin
  Result := TXcomActionMenuState.Create(AParent.Host, AParent as TXcomBattlescapeState, AAction, AX, AY);
end;

function TXcomBattleScreens.PrimeGrenade(AParent: TXcomState; const AAction: TXcomBattleAction;
  AInInventoryView: Boolean; const AGrenade: TXcomBattleItem): TXcomState;
begin
  Result := TXcomPrimeGrenadeState.Create(AParent.Host, AParent as TXcomBattlescapeState, AAction, AInInventoryView,
    AGrenade);
end;

function TXcomBattleScreens.Medikit(AParent: TXcomState; const ATarget: TXcomBattleUnit;
  const AAction: TXcomBattleAction): TXcomState;
begin
  Result := TXcomMedikitState.Create(AParent.Host, (AParent as TXcomBattlescapeState).Session, ATarget, AAction);
end;

function TXcomBattleScreens.Scanner(AParent: TXcomState; const AAction: TXcomBattleAction): TXcomState;
begin
  Result := TXcomScannerState.Create(AParent.Host, (AParent as TXcomBattlescapeState).Session, AAction);
end;

function TXcomBattleScreens.UnitInfo(AParent: TXcomState; const AUnit: TXcomBattleUnit; AFromInventory,
  AMindProbe: Boolean): TXcomState;
begin
  Result := TXcomUnitInfoState.Create(AParent.Host, AParent as TXcomBattlescapeState, AUnit, AFromInventory,
    AMindProbe);
end;

function TXcomBattleScreens.Inventory(AParent: TXcomState; ATimeUnits: Boolean): TXcomState;
begin
  Result := nil;
  if AParent is TXcomBattlescapeState then
    Result := TXcomInventoryState.Create(AParent.Host, TXcomBattlescapeState(AParent), ATimeUnits);
end;

function TXcomBattleScreens.MiniMap(AParent: TXcomState): TXcomState;
begin
  Result := TXcomMiniMapState.Create(AParent.Host, AParent as TXcomBattlescapeState);
end;

function TXcomBattleScreens.Options(AParent: TXcomState): TXcomState;
begin
  Result := nil;
  if Assigned(FOptions) then
    Result := FOptions(AParent);
end;

function TXcomBattleScreens.AbortMission(AParent: TXcomState): TXcomState;
begin
  Result := TXcomAbortMissionState.Create(AParent.Host, AParent as TXcomBattlescapeState);
end;

function TXcomBattleScreens.NextTurn(AParent: TXcomState): TXcomState;
begin
  Result := TXcomNextTurnState.Create(AParent.Host, AParent as TXcomBattlescapeState);
end;

function TXcomBattleScreens.Infobox(AParent: TXcomState; const AMessage: string): TXcomState;
begin
  Result := TXcomInfoboxState.Create(AParent.Host, @AParent.Palette^[0], AMessage);
end;

function TXcomBattleScreens.InfoboxOk(AParent: TXcomState; const AMessage: string): TXcomState;
begin
  Result := TXcomInfoboxOkState.Create(AParent.Host, @AParent.Palette^[0], AMessage);
end;

function TXcomBattleScreens.Debriefing(AParent: TXcomState): TXcomState;
begin
  Result := nil;
  if Assigned(FDebriefing) then
    Result := FDebriefing(AParent);
end;

function TXcomBattleScreens.SaveGame(AParent: TXcomState; AKind: TXcomBattleSaveKind): TXcomState;
const
  SAVE_TYPES: array[TXcomBattleSaveKind] of TXcomSaveType = (stQuick, stAutoBattlescape, stIronman);
begin
  Result := TXcomSaveGameState.Create(AParent.Host, ooBattlescape, SAVE_TYPES[AKind], AParent.Palette);
end;

function TXcomBattleScreens.QuickLoad(AParent: TXcomState): TXcomState;
begin
  Result := nil;
  // LoadGameState::init: a quick load without a quick save does nothing
  if Assigned(AParent.Host.SaveCatalog()) and AParent.Host.SaveCatalog.SaveExists(TXcomSaveNames.QUICKSAVE) then
    Result := TXcomLoadGameState.Create(AParent.Host, ooBattlescape, TXcomSaveNames.QUICKSAVE, AParent.Palette);
end;

end.
