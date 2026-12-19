{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - the options screens that the main menu      }
{  opens Derived from OpenXcom (the OpenXcom Developers), available under the  }
{  GNU General Public License, version 3 or (at your option) any later         }
{  version; see Games\Xcom\Formats\README.md for the license of this unit      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.MenuOptionsNavigator;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomMenu.OptionsTypes,
  DelphiDoom.XcomMenu.OptionsNavigator.Intf;

type
  /// <summary>
  ///   IXcomOptionsNavigator of the options opened from the main menu: it makes the screens of the categories that
  ///   are ported (all seven), and going back means a new main menu. The geoscape and the battlescape are not ported, so the
  ///   other origins do nothing
  /// </summary>
  TXcomMenuOptionsNavigator = class(TInterfacedObject, IXcomOptionsNavigator)
  strict private
    FVersionText: string;
  public
    /// <summary>Creates the navigator that opens the options screens of the menu.</summary>
    constructor Create(const AVersionText: string);
    /// <summary>Creates the options screen of the given category.</summary>
    function CreateCategory(ACategory: TXcomOptionsCategory; AOrigin: TXcomOptionsOrigin;
      AHost: TXcomStateHost): TXcomState;
    /// <summary>Restarts the options flow from its first screen.</summary>
    procedure Restart(AOrigin: TXcomOptionsOrigin; AHost: TXcomStateHost);
  end;

implementation

uses
  DelphiDoom.XcomMenu.MainMenuState, DelphiDoom.XcomMenu.OptionsVideoState, DelphiDoom.XcomMenu.OptionsAudioState,
  DelphiDoom.XcomMenu.OptionsControlsState, DelphiDoom.XcomMenu.OptionsGeoscapeState,
  DelphiDoom.XcomMenu.OptionsBattlescapeState, DelphiDoom.XcomMenu.OptionsAdvancedState,
  DelphiDoom.XcomMenu.OptionsFoldersState, DelphiDoom.XcomMenu.OptionsNoAudioState;

constructor TXcomMenuOptionsNavigator.Create(const AVersionText: string);
begin
  inherited Create;
  FVersionText := AVersionText;
end;

function TXcomMenuOptionsNavigator.CreateCategory(ACategory: TXcomOptionsCategory; AOrigin: TXcomOptionsOrigin;
  AHost: TXcomStateHost): TXcomState;
begin
  case ACategory of
    ocVideo:
      Result := TXcomOptionsVideoState.Create(AHost, AOrigin, Self);
    ocAudio:
      // OptionsBaseState::btnGroupPress: without audio (Options::mute) the screen only says so
      if AHost.Options.Mute then
        Result := TXcomOptionsNoAudioState.Create(AHost, AOrigin, Self)
      else
        Result := TXcomOptionsAudioState.Create(AHost, AOrigin, Self);
    ocControls:
      Result := TXcomOptionsControlsState.Create(AHost, AOrigin, Self);
    ocGeoscape:
      Result := TXcomOptionsGeoscapeState.Create(AHost, AOrigin, Self);
    ocBattlescape:
      Result := TXcomOptionsBattlescapeState.Create(AHost, AOrigin, Self);
    ocAdvanced:
      Result := TXcomOptionsAdvancedState.Create(AHost, AOrigin, Self);
    ocFolders:
      Result := TXcomOptionsFoldersState.Create(AHost, AOrigin, Self);
  else
    Result := nil;
  end;
end;

procedure TXcomMenuOptionsNavigator.Restart(AOrigin: TXcomOptionsOrigin; AHost: TXcomStateHost);
var
  LIndex: Integer;
begin
  if AOrigin = ooMenu then
    AHost.SetState(TXcomMainMenuState.Create(AHost, FVersionText))
  else
  begin
    // from the geoscape or a battle the options sit over the pause window (Origin, Pause, Options): both go and the
    // state that opened them is on top again (it takes its Init). OpenXcom builds a new GeoscapeState (and
    // BattlescapeState) here; the states of this port keep their game and are only shown again
    for LIndex := 1 to 2 do
      if AHost.StateCount > 1 then
        AHost.PopState;
  end;
end;

end.
