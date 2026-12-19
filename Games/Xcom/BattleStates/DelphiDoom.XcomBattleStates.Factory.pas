{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - the one place of the library  }
{  that knows its classes: the battle of a saved game and its screen Derived   }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Factory;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomBattle.SavedBattleGame,
  DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattleStates.Graphics.Intf, DelphiDoom.XcomBattleStates.Session.Intf,
  DelphiDoom.XcomBattleStates.Screens.Intf, DelphiDoom.XcomBattleStates.BattleAudio.Intf,
  DelphiDoom.XcomBattleStates.Screens;

type
  /// <summary>Assembles the battle of the game of a host (its saved game, its rules, its files)</summary>
  TXcomBattleFactory = class
  public
    /// <summary>The pictures of the battle on the files of the mod of the host</summary>
    class function CreateGraphics(AHost: TXcomStateHost): IXcomBattleGraphics; static;
    /// <summary>The context of a battle of the host: its generator and the damage ranges of its rules</summary>
    class function CreateContext(AHost: TXcomStateHost): IXcomBattleContext; static;
    /// <summary>
    ///   LoadGameState with a battle in the saved game: SavedBattleGame::load, loadMapResources, the engines, the
    ///   light and the field of view. Nil when the saved game of the host has no battle
    /// </summary>
    class function LoadSession(AHost: TXcomStateHost): IXcomBattleSession; static;
    /// <summary>A session around a battle that the generator has just made (owned by the session from now on)</summary>
    class function CreateSession(AHost: TXcomStateHost; ABattle: TXcomSavedBattleGame;
      const AContext: IXcomBattleContext; const AGraphics: IXcomBattleGraphics = nil): IXcomBattleSession; static;
    /// <summary>
    ///   The screens of the battle with the classes of the library and the debriefing of LibsXcomDebriefing on the
    ///   saved game of the host; the pause menu comes from the program (nil: the options button does nothing)
    /// </summary>
    /// <param name="AMainMenu">Makes the main menu that follows the debriefing of a battle outside a campaign; nil: nothing replaces the states</param>
    /// <param name="ACutscene">Makes the cutscene of that id (winCutscene, loseCutscene, abortCutscene of the deployment), shown over the debriefing; nil: no cutscene</param>
    /// <param name="AAudio">The sounds of the battlescape of the next stage of a mission in more parts (nil: silent)</param>
    class function CreateScreens(AHost: TXcomStateHost; const AOptions: TXcomBattleOptionsScreen = nil;
      const AMainMenu: TFunc<TXcomState> = nil; const AAudio: IXcomBattleAudio = nil;
      const ACutscene: TFunc<string, TXcomState> = nil): IXcomBattleScreens; static;
    /// <summary>new BattlescapeState: the caller pushes it</summary>
    class function CreateBattlescape(AHost: TXcomStateHost; const ASession: IXcomBattleSession;
      const AScreens: IXcomBattleScreens; const AAudio: IXcomBattleAudio): TXcomState; static;
  end;

implementation

uses
  DelphiDoom.XcomEngine.Rules.Intf, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomGeoscape.Strategy, DelphiDoom.XcomBattle.Context, DelphiDoom.XcomBattle.SaveLink,
  DelphiDoom.XcomBattlescape.ModSprites, DelphiDoom.XcomBattleStates.Graphics, DelphiDoom.XcomBattleStates.Session,
  DelphiDoom.XcomBattleStates.BattlescapeState, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomGeoscape.TargetNames,
  DelphiDoom.XcomDebriefing.Types, DelphiDoom.XcomDebriefing.Debriefer.Intf, DelphiDoom.XcomDebriefing.Debriefer,
  DelphiDoom.XcomBattleStates.StageLauncher, DelphiDoom.XcomDebriefing.DebriefingState, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.UnitConverter, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomMenu.ErrorMessageState,
  DelphiDoom.XcomMenu.OptionsTypes;

const
  /// <summary>GameEnding END_WIN and END_LOSE of the saved game</summary>
  GAME_END_WIN = 1;
  GAME_END_LOSE = 2;
  /// <summary>CutsceneState::WIN_GAME and LOSE_GAME</summary>
  XCOM_CUTSCENE_WIN_GAME = 'winGame';
  XCOM_CUTSCENE_LOSE_GAME = 'loseGame';

class function TXcomBattleFactory.CreateGraphics(AHost: TXcomStateHost): IXcomBattleGraphics;
var
  LRules: IXcomGameRules;
begin
  LRules := TXcomStrategy.Rules(AHost);
  Result := TXcomBattleGraphics.Create(LRules.ModFiles, LRules, TXcomModSprites.Create(LRules.ModFiles),
    AHost.Resources.GetPalette('PAL_BATTLESCAPE'));
end;

class function TXcomBattleFactory.CreateContext(AHost: TXcomStateHost): IXcomBattleContext;
var
  LRuleset: TXcomRuleset;
begin
  LRuleset := TXcomStrategy.Ruleset(AHost);
  Result := TXcomBattleContext.Create(TXcomStrategy.Random(AHost), AHost.Options.GetBool('alienBleeding'),
    AHost.Options.GetBool('allowPsionicCapture'), LRuleset.Constants.FireDamageRange[0],
    LRuleset.Constants.FireDamageRange[1], LRuleset.Constants.DamageRange, LRuleset.Constants.ExplosiveDamageRange,
    AHost.Options.GetValue('battleExplosionHeight'));
end;

class function TXcomBattleFactory.LoadSession(AHost: TXcomStateHost): IXcomBattleSession;
var
  LSave: TXcomSavedGame;
  LContext: IXcomBattleContext;
  LBattle: TXcomSavedBattleGame;
  LGraphics: IXcomBattleGraphics;
begin
  Result := nil;
  LSave := TXcomStrategy.SavedGame(AHost);
  if not Assigned(LSave.BattleGame) then
    Exit;
  LContext := CreateContext(AHost);
  // the pictures first: once the battle exists nothing may fail before the session owns it
  LGraphics := CreateGraphics(AHost);
  LBattle := TXcomBattleSaveLink.LoadBattle(LSave, TXcomStrategy.Ruleset(AHost), LContext);
  if not Assigned(LBattle) then
    Exit;
  Result := TXcomBattleSession.Create(LSave, LBattle, TXcomStrategy.Ruleset(AHost), TXcomStrategy.Random(AHost),
    LContext, LGraphics, True);
end;

class function TXcomBattleFactory.CreateSession(AHost: TXcomStateHost; ABattle: TXcomSavedBattleGame;
  const AContext: IXcomBattleContext; const AGraphics: IXcomBattleGraphics): IXcomBattleSession;
var
  LGraphics: IXcomBattleGraphics;
begin
  LGraphics := AGraphics;
  if not Assigned(LGraphics) then
    LGraphics := CreateGraphics(AHost);
  Result := TXcomBattleSession.Create(TXcomStrategy.SavedGame(AHost), ABattle, TXcomStrategy.Ruleset(AHost),
    TXcomStrategy.Random(AHost), AContext, LGraphics, False);
end;

class function TXcomBattleFactory.CreateScreens(AHost: TXcomStateHost;
  const AOptions: TXcomBattleOptionsScreen; const AMainMenu: TFunc<TXcomState>;
  const AAudio: IXcomBattleAudio; const ACutscene: TFunc<string, TXcomState>): IXcomBattleScreens;
begin
  Result := TXcomBattleScreens.Create(
    function(AParent: TXcomState): TXcomState
    var
      LDebriefer: IXcomMissionDebriefer;
      LOptions: TXcomDebriefingOptions;
      LSession: IXcomBattleSession;
      LCutsceneId: string;
      LSave: TXcomSavedGame;
    begin
      // BattlescapeState::finishBattle: a mission in more parts goes on with its next stage, and the debriefing
      // comes at the end of the last one
      try
        Result := TXcomStageLauncher.TryNextStage(AHost, AParent, AAudio);
      except
        on E: Exception do
        begin
          // the battle cannot go on and cannot be debriefed (its map is gone): the player reads why
          TXcomStrategy.SavedGame(AHost).BattleGame := nil;
          Exit(TXcomErrorMessageState.ForOrigin(AHost, ooGeoscape, E.Message,
            PXcomColors(AHost.Resources.GetPalette('PAL_GEOSCAPE'))));
        end;
      end;
      if Assigned(Result) then
        Exit;
      // the options of the game as they are when the battle ends (the player can change them in the pause menu)
      LOptions := TXcomDebriefingOptions.Default;
      LOptions.StorageLimitsEnforced := AHost.Options.GetBool('storageLimitsEnforced');
      LOptions.FieldPromotions := AHost.Options.GetBool('fieldPromotions');
      LOptions.PsiStrengthEval := AHost.Options.GetBool('psiStrengthEval');
      LOptions.CraftName :=
        function(ACraft: TXcomCraft): string
        begin
          Result := TXcomTargetNames.Name(ACraft, AHost.Language);
        end;
      // the screen that the debriefer makes keeps what it needs, the debriefer itself can go. After OK the screens
      // of TXcomDebriefingFollowUp follow (medals, promotions, missing items, containment, sale, autosave)
      // DebriefingState::recoverAlien: a zombie that psi-capture took is not recovered, it becomes what it turns
      // into (SavedBattleGame::convertUnit), with the engines of the battle that is ending
      LSession := (AParent as TXcomBattlescapeState).Session;
      LDebriefer := TXcomMissionDebriefer.Create(AHost, LOptions, nil,
        function(AUnit: TXcomBattleUnit): TXcomBattleUnit
        var
          LConverter: TXcomUnitConverter;
        begin
          LConverter := TXcomUnitConverter.Create(LSession.Battle, LSession.TileEngine, LSession.Ruleset,
            LSession.SavedGame.Difficulty);
          try
            Result := LConverter.Convert(AUnit);
          finally
            LConverter.Free;
          end;
        end, AMainMenu);
      // BattlescapeState::finishBattle: the cutscene of the deployment, read before the debriefing changes the game
      LCutsceneId := '';
      LSave := TXcomStrategy.SavedGame(AHost);
      if Assigned(ACutscene) and (AParent as TXcomBattlescapeState).Finished then
        LCutsceneId := TXcomStageLauncher.EndCutsceneOf(TXcomStrategy.Ruleset(AHost), LSave, LSession.Battle,
          TXcomStageLauncher.SoldiersLeft(AParent));
      Result := LDebriefer.Debrief(LSession.Battle);
      if LCutsceneId <> '' then
      begin
        if LCutsceneId = XCOM_CUTSCENE_WIN_GAME then
          LSave.EndingKind := GAME_END_WIN
        else if LCutsceneId = XCOM_CUTSCENE_LOSE_GAME then
          LSave.EndingKind := GAME_END_LOSE;
        (Result as TXcomDebriefingState).Cutscene :=
          procedure
          begin
            AHost.PushState(ACutscene(LCutsceneId));
          end;
      end;
    end, AOptions);
end;

class function TXcomBattleFactory.CreateBattlescape(AHost: TXcomStateHost; const ASession: IXcomBattleSession;
  const AScreens: IXcomBattleScreens; const AAudio: IXcomBattleAudio): TXcomState;
begin
  Result := TXcomBattlescapeState.Create(AHost, ASession, AScreens, AAudio);
end;

end.
