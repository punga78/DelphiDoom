{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - from the geoscape to the      }
{  battle: the generator, the briefing and the battlescape                     }
{  (ConfirmLandingState::btnYesClick and BriefingState::btnOkClick) Derived    }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.MissionLauncher;

interface

uses
  DelphiDoom.XcomEngine.Ticks,
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomGeoscape.MissionLauncher.Intf, DelphiDoom.XcomGeoscape.MissionLauncher.Types,
  DelphiDoom.XcomBattleStates.Session.Intf,
  DelphiDoom.XcomBattleStates.Screens.Intf,
  DelphiDoom.XcomBattleStates.BattleAudio.Intf;

type
  /// <summary>
  ///   IXcomMissionLauncher of the game: makes the battle of the mission with the generator, stores it in the saved
  ///   game and pushes the briefing; OK of the briefing pushes the battlescape, the screen of the first turn and the
  ///   inventory of the soldiers (or "all aliens were killed in the crash" and the debriefing). A battle that the
  ///   generator cannot make is EXcomBattleException for the caller. The host, the screens and the audio are not
  ///   owned
  /// </summary>
  TXcomMissionLauncher = class(TInterfacedObject, IXcomMissionLauncher)
  strict private
    FHost: TXcomStateHost;
    FScreens: IXcomBattleScreens;
    FAudio: IXcomBattleAudio;
    procedure Generate(const ARequest: TXcomMissionRequest);
    function Describe(const AError: Exception): string;
  public
    /// <summary>Creates the launcher from the state host, the screens and the audio.</summary>
    constructor Create(AHost: TXcomStateHost; const AScreens: IXcomBattleScreens; const AAudio: IXcomBattleAudio);
    /// <summary>Starts the battle described by the request.</summary>
    procedure BeginMission(const ARequest: TXcomMissionRequest);
    /// <summary>
    ///   BriefingState::btnOkClick: the battlescape of the session, the screen of the first turn and the inventory
    ///   (or, with no alien alive, the message of the crash and the debriefing). Also for the next stage of a mission
    /// </summary>
    class procedure StartBattle(AHost: TXcomStateHost; const ASession: IXcomBattleSession;
      const AScreens: IXcomBattleScreens; const AAudio: IXcomBattleAudio); static;
  end;

implementation

uses
  DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomGeoscape.Strategy,
  DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Services.Intf,
  DelphiDoom.XcomBattle.GeneratorTileEngine.Intf, DelphiDoom.XcomBattle.SavedBattleGame,
  DelphiDoom.XcomBattle.TileEngine,
  DelphiDoom.XcomBattle.Generator, DelphiDoom.XcomBattle.LegacyRandom, DelphiDoom.XcomBattleStates.Graphics.Intf,
  DelphiDoom.XcomBattleStates.Factory, DelphiDoom.XcomBattleStates.BattlescapeState,
  DelphiDoom.XcomBattleStates.BriefingState, DelphiDoom.XcomBattleStates.AliensCrashState,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomMenu.ErrorMessageState, DelphiDoom.XcomMenu.OptionsTypes;

constructor TXcomMissionLauncher.Create(AHost: TXcomStateHost; const AScreens: IXcomBattleScreens;
  const AAudio: IXcomBattleAudio);
begin
  inherited Create;
  FHost := AHost;
  FScreens := AScreens;
  FAudio := AAudio;
end;

function TXcomMissionLauncher.Describe(const AError: Exception): string;
var
  LAddress: Pointer;
begin
  LAddress := ExceptAddr;
  Result := AError.Message;
  // a defect of the program, not a mission that the rules cannot make: the address in the terms of the .map of the
  // executable (the image can be relocated) says where
  if (AError is EAccessViolation) and Assigned(LAddress) then
    Result := Result + ' [map ' + IntToHex(NativeUInt(LAddress) - NativeUInt(HInstance) + $400000, 8) + ']';
end;

procedure TXcomMissionLauncher.BeginMission(const ARequest: TXcomMissionRequest);
begin
  try
    Generate(ARequest);
  except
    // a mission that cannot be generated must not end the game: the player reads why
    on E: Exception do
      FHost.PushState(TXcomErrorMessageState.ForOrigin(FHost, ooGeoscape, Describe(E),
        PXcomColors(FHost.Resources.GetPalette('PAL_GEOSCAPE'))));
  end;
end;

procedure TXcomMissionLauncher.Generate(const ARequest: TXcomMissionRequest);
var
  LRuleset: TXcomRuleset;
  LSave: TXcomSavedGame;
  LContext: IXcomBattleContext;
  LGraphics: IXcomBattleGraphics;
  LBattle: TXcomSavedBattleGame;
  LEngine: IXcomGeneratorTileEngine;
  LGenerator: TXcomBattlescapeGenerator;
  LLegacy: TXcomLegacyRandom;
  LSession: IXcomBattleSession;
  LCraft: TXcomCraft;
  LBase: TXcomBase;
  LHost: TXcomStateHost;
  LScreens: IXcomBattleScreens;
  LAudio: IXcomBattleAudio;
begin
  LRuleset := TXcomStrategy.Ruleset(FHost);
  LSave := TXcomStrategy.SavedGame(FHost);
  LContext := TXcomBattleFactory.CreateContext(FHost);
  LGraphics := TXcomBattleFactory.CreateGraphics(FHost);
  LBattle := TXcomSavedBattleGame.Create(LContext);
  try
    LBattle.MissionType := ARequest.MissionType;
    // NewBattleState: a depth that was chosen stays (the generator only works out one that is 0)
    if ARequest.Depth > 0 then
      LBattle.Depth := ARequest.Depth;
    // the engine of the generator: the session makes its own once the map has its size
    LEngine := TXcomTileEngine.Create(LBattle, LContext, LGraphics.VoxelData);
    // the colors of the units come from the rand() of the C library: any seed does
    LLegacy := TXcomLegacyRandom.Create(Cardinal(TXcomTicks.Now(FHost.Clock)));
    try
      LGenerator := TXcomBattlescapeGenerator.Create(LRuleset, LBattle, LSave, LContext, LEngine, LLegacy);
      try
        if ARequest.WorldTexture >= 0 then
          LGenerator.SetWorldTexture(LRuleset.Globe.GetTexture(ARequest.WorldTexture));
        LGenerator.SetWorldShade(ARequest.WorldShade);
        if Assigned(ARequest.Craft) then
          LGenerator.SetCraft(ARequest.Craft);
        if Assigned(ARequest.Base) then
          LGenerator.SetBase(ARequest.Base);
        if Assigned(ARequest.Ufo) then
          LGenerator.SetUfo(ARequest.Ufo)
        else if Assigned(ARequest.Site) then
          LGenerator.SetMissionSite(ARequest.Site)
        else if Assigned(ARequest.AlienBase) then
          LGenerator.SetAlienBase(ARequest.AlienBase);
        LGenerator.SetAlienRace(ARequest.AlienRace);
        LGenerator.SetAlienItemLevel(ARequest.AlienItemLevel);
        if ARequest.Terrain <> '' then
          LGenerator.SetTerrain(LRuleset.Terrains.Find(ARequest.Terrain));
        LGenerator.Run;
      finally
        LGenerator.Free;
      end;
    finally
      LLegacy.Free;
    end;
    LBattle.TileEngine := nil;
    LEngine := nil;
  except
    LBattle.Free;
    raise;
  end;
  // the session owns the battle from here
  LSession := TXcomBattleFactory.CreateSession(FHost, LBattle, LContext, LGraphics);
  LSession.StoreInSavedGame;
  LCraft := ARequest.Craft;
  LBase := ARequest.Base;
  // the briefing can outlive the launcher: its closure keeps what it needs, not Self
  LHost := FHost;
  LScreens := FScreens;
  LAudio := FAudio;
  FHost.PushState(TXcomBriefingState.Create(FHost, LRuleset, ARequest.MissionType, LCraft, LBase,
    procedure
    begin
      StartBattle(LHost, LSession, LScreens, LAudio);
    end));
end;

class procedure TXcomMissionLauncher.StartBattle(AHost: TXcomStateHost; const ASession: IXcomBattleSession;
  const AScreens: IXcomBattleScreens; const AAudio: IXcomBattleAudio);
var
  LBattlescape: TXcomBattlescapeState;
  LLiveAliens: Integer;
  LLiveSoldiers: Integer;
  LDebriefing: TXcomState;
  LNext: TXcomState;
  LCrash: TXcomAliensCrashState;
begin
  LBattlescape := TXcomBattleFactory.CreateBattlescape(AHost, ASession, AScreens, AAudio) as TXcomBattlescapeState;
  LBattlescape.Game.TallyUnits(LLiveAliens, LLiveSoldiers);
  if LLiveAliens > 0 then
  begin
    AHost.PushState(LBattlescape);
    if Assigned(AScreens) then
    begin
      LNext := AScreens.NextTurn(LBattlescape);
      if Assigned(LNext) then
        AHost.PushState(LNext);
      // the soldiers are equipped before the first turn, without spending time units
      LNext := AScreens.Inventory(LBattlescape, False);
      if Assigned(LNext) then
        AHost.PushState(LNext);
    end;
  end
  else
  begin
    // the debriefing reads the battle now: the battlescape is freed right after, and the session (the battle, its
    // pictures) goes with the briefing that holds this closure; the message keeps the pictures it draws
    LDebriefing := nil;
    if Assigned(AScreens) then
      LDebriefing := AScreens.Debriefing(LBattlescape);
    LBattlescape.Free;
    // the message owns the debriefing until OK pushes it (a closure would leave it behind if the game closes here)
    LCrash := TXcomAliensCrashState.Create(AHost, ASession.Graphics, nil);
    LCrash.SetNext(LDebriefing);
    AHost.PushState(LCrash);
  end;
end;

end.
