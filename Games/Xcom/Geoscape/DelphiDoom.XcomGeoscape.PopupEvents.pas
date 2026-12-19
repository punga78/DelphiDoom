{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the popups of GeoscapeState (the        }
{  events of the strategic simulation shown as the states of OpenXcom)         }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.PopupEvents;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.MissionSite,
  DelphiDoom.XcomSave.AlienBase, DelphiDoom.XcomSave.Waypoint, DelphiDoom.XcomSave.BaseFacility,
  DelphiDoom.XcomStrategy.Types, DelphiDoom.XcomStrategy.NullEvents, DelphiDoom.XcomGeoscape.Control.Intf,
  DelphiDoom.XcomGeoscape.DogfightControl.Intf, DelphiDoom.XcomGeoscape.GeoscapeAware.Intf,
  DelphiDoom.XcomGeoscape.MissionControl.Intf,
  DelphiDoom.XcomGeoscape.MissionLauncher.Intf, DelphiDoom.XcomGeoscape.MissionLauncher.Types,
  DelphiDoom.XcomStrategy.BaseDefense.Intf,
  System.Generics.Collections, DelphiDoom.XcomSave.Soldier, DelphiDoom.XcomGeoscape.Events.Types,
  DelphiDoom.XcomGeoscape.Events.Intf;

type
  /// <summary>
  ///   What GeoscapeState does with the things that the simulation reports: it creates the popup of each one (as the
  ///   C++ does when it notices the event) and gives it to the geoscape, which shows it and stops the time. Before a
  ///   geoscape is attached (AttachGeoscape) the events go nowhere. With a policy (Policy) the informational events
  ///   can leave the time running: their popup is made all the same (some constructors write into the saved game)
  ///   and thrown away, and the events are kept for the summary
  /// </summary>
  TXcomPopupGeoscapeEvents = class(TXcomNullGeoscapeEvents, IXcomGeoscapeAware, IXcomBaseDefenseEvents,
    IXcomGeoSummarySource)
  strict private
    FPolicy: IXcomGeoEventPolicy;
    function Announce(AKind: TXcomGeoEventKind; const ADetail: TFunc<string>): Boolean;
    procedure Deliver(AState: TXcomState; AStops: Boolean);
    function Stamp: string;
  strict private
    FHost: TXcomStateHost;
    FControl: IXcomGeoscapeControl;
    FLauncher: IXcomMissionLauncher;
    FOnMedals: TProc<TList<TXcomSoldier>>;
    FArticleOpener: TProc<TArray<string>>;
    function ReportOf(const AArticleIds: TArray<string>): TProc;
    procedure Show(AState: TXcomState);
    function Attached: Boolean;
    procedure HandleBaseDefense(const ABase: TXcomBase; const AUfo: TXcomUfo);
  public
    /// <summary>The listener of the events of a game; without a geoscape attached it shows nothing</summary>
    /// <param name="AHost">The game that runs the states (not owned)</param>
    /// <param name="ALauncher">What "Yes" of the landing confirmation starts: the battle (the Battlescape's; nil: nothing)</param>
    /// <param name="AArticleOpener">What "View reports" of a finished research opens: the Ufopaedia articles with these ids, in order (nil: nothing)</param>
    constructor Create(AHost: TXcomStateHost; const ALauncher: IXcomMissionLauncher = nil;
      const AArticleOpener: TProc<TArray<string>> = nil);
    /// <summary>What starts the battle of a mission (nil: no battle)</summary>
    property Launcher: IXcomMissionLauncher read FLauncher write FLauncher;
    /// <summary>What the player chose about the events (issue 214); nil: every event stops the time</summary>
    property Policy: IXcomGeoEventPolicy read FPolicy write FPolicy;
    /// <summary>The screen of the summary when AKey is its key and the policy keeps one, else nil</summary>
    function SummaryFor(AKey: Integer): TXcomState;
    /// <summary>
    ///   Shows the soldiers that the month of service gave a medal to (CommendationState, of another library); nil:
    ///   the medals of the end of the month are not awarded
    /// </summary>
    property OnMedals: TProc<TList<TXcomSoldier>> read FOnMedals write FOnMedals;
    /// <summary>The geoscape that shows the popups and stops the time</summary>
    procedure AttachGeoscape(const AControl: IXcomGeoscapeControl);
    procedure UfoDetected(const AUfo: TXcomUfo; AHyperDetected: Boolean); override;
    procedure UfoLost(const AUfo: TXcomUfo); override;
    /// <summary>
    ///   The UFO loop of GeoscapeState::time5Seconds for a UFO that reached a base: BaseDefenseState when the base
    ///   has defenses (True), else handleBaseDefense at once (False). Without a geoscape the UFO is destroyed and
    ///   nothing else happens
    /// </summary>
    function BaseDefense(const ABase: TXcomBase; const AUfo: TXcomUfo): Boolean;
    procedure MissionDetected(const ASite: TXcomMissionSite); override;
    procedure CraftNeedsOrders(const ACraft: TXcomCraft; const AWaypoint: TXcomWaypoint); override;
    procedure DogfightRequested(const ACraft: TXcomCraft; const AUfo: TXcomUfo); override;
    procedure DogfightImpossible(const ACraft: TXcomCraft; const AReason: string); override;
    function ActiveDogfights: Integer; override;
    procedure UfoRemoving(const AUfo: TXcomUfo); override;
    procedure CraftPatrolling(const ACraft: TXcomCraft); override;
    procedure LowFuel(const ACraft: TXcomCraft); override;
    procedure CraftShortage(const ABase: TXcomBase; const ACraft: TXcomCraft; const AItem: string;
      ARearming: Boolean); override;
    procedure AlienBaseDiscovered(const ABase: TXcomAlienBase); override;
    procedure LandingPossible(const ACraft: TXcomCraft; const ATarget: TXcomTarget); override;
    procedure ItemsArriving; override;
    procedure ProductionFinished(const ABase: TXcomBase; const AProductionName: string;
      AProgress: TXcomProductionProgress); override;
    procedure FacilityBuilt(const ABase: TXcomBase; const AFacility: TXcomBaseFacility); override;
    procedure ResearchFinished(const ABase: TXcomBase; const AResearchName: string); override;
    procedure ResearchCompleted(const ABase: TXcomBase; const AOutcome: TXcomResearchOutcome); override;
    procedure StorageExceeded(const ABase: TXcomBase); override;
    procedure MonthlyReport(APsiTraining: Boolean); override;
    /// <summary>
    ///   GeoscapeState::time1Day, the autosave of the days 10 and 20: the "Saving game" screen (the ironman game is
    ///   saved in its own file). A host that cannot save has no autosave
    /// </summary>
    procedure AutosaveDue(AIronman: Boolean); override;
  end;

implementation

uses
  DelphiDoom.XcomGeoscape.Globe, DelphiDoom.XcomGeoscape.UfoDetectedState, DelphiDoom.XcomGeoscape.UfoLostState,
  DelphiDoom.XcomGeoscape.MissionDetectedState, DelphiDoom.XcomGeoscape.DogfightErrorState,
  DelphiDoom.XcomGeoscape.CraftPatrolState, DelphiDoom.XcomGeoscape.LowFuelState,
  DelphiDoom.XcomGeoscape.CraftErrorState, DelphiDoom.XcomGeoscape.AlienBaseState,
  DelphiDoom.XcomGeoscape.TargetNames, DelphiDoom.XcomGeoscape.GeoscapeCraftState,
  DelphiDoom.XcomGeoscape.ConfirmLandingState,
  DelphiDoom.XcomGeoscape.ItemsArrivingState, DelphiDoom.XcomGeoscape.ProductionCompleteState,
  DelphiDoom.XcomGeoscape.ResearchCompleteState, DelphiDoom.XcomGeoscape.NewPossibleResearchState,
  DelphiDoom.XcomGeoscape.NewPossibleManufactureState, DelphiDoom.XcomGeoscape.ResearchRequiredState,
  DelphiDoom.XcomGeoscape.Strategy, DelphiDoom.XcomGeoscape.MonthlyReportState,
  DelphiDoom.XcomStrategy.MonthlyReport, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.RuleResearch,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomSave.RulesetDiaryRules, DelphiDoom.XcomMenu.ErrorMessageState,
  DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.XcomMod.RuleBaseFacility, DelphiDoom.XcomGeoscape.BaseDefenseState,
  DelphiDoom.XcomGeoscape.BaseDestroyedState, DelphiDoom.XcomMenu.SaveGameState,
  DelphiDoom.XcomEngine.Session.Intf, DelphiDoom.XcomSave.SavedGameHolder.Intf,
  DelphiDoom.XcomGeoscape.EventSummaryState;

{ TXcomPopupGeoscapeEvents }

constructor TXcomPopupGeoscapeEvents.Create(AHost: TXcomStateHost; const ALauncher: IXcomMissionLauncher;
  const AArticleOpener: TProc<TArray<string>>);
begin
  inherited Create;
  FHost := AHost;
  FLauncher := ALauncher;
  FArticleOpener := AArticleOpener;
end;

function TXcomPopupGeoscapeEvents.ReportOf(const AArticleIds: TArray<string>): TProc;
var
  LOpener: TProc<TArray<string>>;
  LIds: TArray<string>;
begin
  Result := nil;
  if not Assigned(FArticleOpener) then
    Exit;
  // the popup can outlive these events: it holds the opener and the ids, not Self
  LOpener := FArticleOpener;
  LIds := AArticleIds;
  Result :=
    procedure
    begin
      LOpener(LIds);
    end;
end;

procedure TXcomPopupGeoscapeEvents.AttachGeoscape(const AControl: IXcomGeoscapeControl);
var
  LMission: IXcomMissionControl;
begin
  FControl := AControl;
  // the screens over the globe start the last mission with the same launcher
  if Supports(AControl, IXcomMissionControl, LMission) then
    LMission.SetMissionLauncher(FLauncher);
end;

function TXcomPopupGeoscapeEvents.BaseDefense(const ABase: TXcomBase; const AUfo: TXcomUfo): Boolean;
var
  LRuleset: TXcomRuleset;
  LFacility: TXcomBaseFacility;
  LRule: TXcomRuleBaseFacility;
  LDefenses: TArray<TXcomRuleBaseFacility>;
  LGravShields: Integer;
begin
  Result := False;
  if not Attached then
  begin
    AUfo.Status := TXcomUfo.STATUS_DESTROYED;
    Exit;
  end;
  // Base::setupDefenses and getGravShields: the facilities that are built
  LRuleset := TXcomStrategy.Ruleset(FHost);
  LDefenses := nil;
  LGravShields := 0;
  for LFacility in ABase.Facilities do
  begin
    LRule := LRuleset.Facilities.Find(LFacility.Rules.FacilityType);
    if (LFacility.BuildTime <> 0) or not Assigned(LRule) then
      Continue;
    if LRule.DefenseValue <> 0 then
      LDefenses := LDefenses + [LRule];
    if LRule.IsGravShield then
      Inc(LGravShields);
  end;
  FControl.TimerReset;
  if Length(LDefenses) > 0 then
  begin
    Show(TXcomBaseDefenseState.Create(FHost, ABase, AUfo, LDefenses, LGravShields, TXcomStrategy.Random(FHost),
      procedure
      begin
        HandleBaseDefense(ABase, AUfo);
      end));
    Result := True;
  end
  else
    HandleBaseDefense(ABase, AUfo);
end;

procedure TXcomPopupGeoscapeEvents.HandleBaseDefense(const ABase: TXcomBase; const AUfo: TXcomUfo);
var
  LRequest: TXcomMissionRequest;
  LCraft: TXcomCraft;
  LVehicles: Boolean;
  LControl: IXcomDogfightControl;
begin
  // whatever happens in the base defense, the UFO has finished its duty
  AUfo.Status := TXcomUfo.STATUS_DESTROYED;
  // Base::getVehicles of the C++ after setupDefenses: here the vehicles of the crafts that are in the base
  LVehicles := False;
  for LCraft in ABase.Crafts do
    if (LCraft.Status <> 'STR_OUT') and (LCraft.NumVehicles > 0) then
      LVehicles := True;
  if (ABase.AvailableSoldiers(True) > 0) or LVehicles then
  begin
    // without a launcher (the battle is another library's) the attack ends here and the base stays
    if not Assigned(FLauncher) then
      Exit;
    LRequest := Default(TXcomMissionRequest);
    LRequest.MissionType := 'STR_BASE_DEFENSE';
    LRequest.Base := ABase;
    LRequest.AlienRace := AUfo.AlienRace;
    LRequest.WorldTexture := -1;
    FLauncher.BeginMission(LRequest);
  end
  else if Attached then
  begin
    // please garrison your bases in future
    Supports(FControl, IXcomDogfightControl, LControl);
    Show(TXcomBaseDestroyedState.Create(FHost, TXcomStrategy.SavedGame(FHost), ABase,
      procedure(AUfoToRemove: TXcomUfo)
      begin
        if Assigned(LControl) then
          LControl.UfoRemoving(AUfoToRemove);
      end));
  end;
end;

function TXcomPopupGeoscapeEvents.Attached: Boolean;
begin
  Result := Assigned(FControl);
end;

procedure TXcomPopupGeoscapeEvents.Show(AState: TXcomState);
begin
  FControl.Popup(AState);
end;

function TXcomPopupGeoscapeEvents.Stamp: string;
var
  LHolder: IXcomSavedGameHolder;
begin
  Result := '';
  if Supports(FHost.Session, IXcomSavedGameHolder, LHolder) and Assigned(LHolder.SavedGame) then
    Result := Format('%d/%d %.2d:%.2d', [LHolder.SavedGame.Time.Day, LHolder.SavedGame.Time.Month,
      LHolder.SavedGame.Time.Hour, LHolder.SavedGame.Time.Minute]);
end;

function TXcomPopupGeoscapeEvents.Announce(AKind: TXcomGeoEventKind; const ADetail: TFunc<string>): Boolean;
begin
  if not Assigned(FPolicy) then
    Exit(True);
  FPolicy.Notice(AKind, Stamp, ADetail());
  Result := FPolicy.Stops(AKind);
end;

procedure TXcomPopupGeoscapeEvents.Deliver(AState: TXcomState; AStops: Boolean);
begin
  if AStops then
    Show(AState)
  else
    AState.Free;
end;

function TXcomPopupGeoscapeEvents.SummaryFor(AKey: Integer): TXcomState;
begin
  if Assigned(FPolicy) and FPolicy.IsSummaryKey(AKey) then
    Result := TXcomEventSummaryState.Create(FHost, FPolicy.TakeSummary)
  else
    Result := nil;
end;

procedure TXcomPopupGeoscapeEvents.UfoDetected(const AUfo: TXcomUfo; AHyperDetected: Boolean);
var
  LState: TXcomState;
begin
  if not Attached then
    Exit;
  // the state gives the UFO its number, which the name in the summary needs
  LState := FControl.Screens.MakeUfoDetected(AUfo, True, AHyperDetected);
  Deliver(LState, Announce(gekUfoDetected,
    function: string
    begin
      Result := TXcomTargetNames.Name(AUfo, FHost.Language);
    end));
end;

procedure TXcomPopupGeoscapeEvents.UfoLost(const AUfo: TXcomUfo);
begin
  if Attached then
    Deliver(TXcomUfoLostState.Create(FHost, TXcomTargetNames.Name(AUfo, FHost.Language)), Announce(gekUfoLost,
      function: string
      begin
        Result := TXcomTargetNames.Name(AUfo, FHost.Language);
      end));
end;

procedure TXcomPopupGeoscapeEvents.MissionDetected(const ASite: TXcomMissionSite);
var
  LState: TXcomState;
begin
  if not Attached then
    Exit;
  LState := FControl.Screens.MakeMissionDetected(ASite);
  Deliver(LState, Announce(gekMissionDetected,
    function: string
    begin
      Result := TXcomTargetNames.Name(ASite, FHost.Language);
    end));
end;

procedure TXcomPopupGeoscapeEvents.CraftNeedsOrders(const ACraft: TXcomCraft; const AWaypoint: TXcomWaypoint);
begin
  if Attached then
    // the state owns the waypoint until an order takes it
    Show(FControl.Screens.MakeGeoscapeCraft(ACraft, AWaypoint))
  else
    inherited CraftNeedsOrders(ACraft, AWaypoint);
end;

procedure TXcomPopupGeoscapeEvents.DogfightRequested(const ACraft: TXcomCraft; const AUfo: TXcomUfo);
var
  LControl: IXcomDogfightControl;
begin
  if Attached and Supports(FControl, IXcomDogfightControl, LControl) then
    LControl.StartDogfight(ACraft, AUfo);
end;

function TXcomPopupGeoscapeEvents.ActiveDogfights: Integer;
var
  LControl: IXcomDogfightControl;
begin
  if Attached and Supports(FControl, IXcomDogfightControl, LControl) then
    Result := LControl.DogfightCount
  else
    Result := -1;
end;

procedure TXcomPopupGeoscapeEvents.UfoRemoving(const AUfo: TXcomUfo);
var
  LControl: IXcomDogfightControl;
begin
  if Attached and Supports(FControl, IXcomDogfightControl, LControl) then
    LControl.UfoRemoving(AUfo);
end;

procedure TXcomPopupGeoscapeEvents.DogfightImpossible(const ACraft: TXcomCraft; const AReason: string);
var
  LControl: IXcomDogfightControl;
begin
  if Attached and Supports(FControl, IXcomDogfightControl, LControl) then
    LControl.DogfightImpossible(ACraft, AReason);
  if Attached then
    Show(TXcomDogfightErrorState.Create(FHost, ACraft, TXcomTargetNames.Name(ACraft, FHost.Language),
      FHost.Language.GetString(AReason).Text));
end;

procedure TXcomPopupGeoscapeEvents.CraftPatrolling(const ACraft: TXcomCraft);
var
  LState: TXcomState;
begin
  if not Attached then
    Exit;
  LState := FControl.Screens.MakeCraftPatrol(ACraft);
  Deliver(LState, Announce(gekCraftPatrol,
    function: string
    begin
      Result := TXcomTargetNames.Name(ACraft, FHost.Language);
    end));
end;

procedure TXcomPopupGeoscapeEvents.LowFuel(const ACraft: TXcomCraft);
begin
  if Attached then
    Deliver(TXcomLowFuelState.Create(FHost, TXcomTargetNames.Name(ACraft, FHost.Language), FControl),
      Announce(gekLowFuel,
      function: string
      begin
        Result := TXcomTargetNames.Name(ACraft, FHost.Language);
      end));
end;

procedure TXcomPopupGeoscapeEvents.CraftShortage(const ABase: TXcomBase; const ACraft: TXcomCraft;
  const AItem: string; ARearming: Boolean);
var
  LKey: string;
begin
  if not Attached then
    Exit;
  if ARearming then
    LKey := 'STR_NOT_ENOUGH_ITEM_TO_REARM_CRAFT_AT_BASE'
  else
    LKey := 'STR_NOT_ENOUGH_ITEM_TO_REFUEL_CRAFT_AT_BASE';
  Deliver(TXcomCraftErrorState.Create(FHost, FControl, FHost.Language.GetString(LKey)
    .Arg(FHost.Language.GetString(AItem).Text).Arg(TXcomTargetNames.Name(ACraft, FHost.Language)).Arg(ABase.Name)
    .Text), Announce(gekCraftShortage,
    function: string
    begin
      Result := ABase.Name + ': ' + FHost.Language.GetString(AItem).Text;
    end));
end;

procedure TXcomPopupGeoscapeEvents.AlienBaseDiscovered(const ABase: TXcomAlienBase);
begin
  if Attached then
    Deliver(TXcomAlienBaseState.Create(FHost, ABase, FControl), Announce(gekAlienBase,
      function: string
      begin
        Result := TXcomTargetNames.Name(ABase, FHost.Language);
      end));
end;

procedure TXcomPopupGeoscapeEvents.LandingPossible(const ACraft: TXcomCraft; const ATarget: TXcomTarget);
var
  LTexture, LShade: Integer;
  LGlobe: TXcomGlobe;
begin
  if not Attached then
    Exit;
  // GeoscapeState::handle: the texture of the polygon under the target (a site can ask for its own), the shade there
  LTexture := -1;
  LShade := 0;
  // a control without a globe (the fakes of the tests) has no texture to look up
  LGlobe := FControl.Globe;
  if Assigned(ATarget) and Assigned(LGlobe) then
  begin
    LGlobe.GetPolygonTextureAndShade(ATarget.Longitude, ATarget.Latitude, LTexture, LShade);
    if (ATarget is TXcomMissionSite) and LGlobe.HasTexture(TXcomMissionSite(ATarget).Texture) then
      LTexture := TXcomMissionSite(ATarget).Texture;
    if not LGlobe.HasTexture(LTexture) then
      LTexture := -1;
  end;
  // timerReset first, as the C++ does; the battle itself is the Battlescape's (the launcher)
  FControl.TimerReset;
  if Attached then
    Show(TXcomConfirmLandingState.Create(FHost, ACraft, FLauncher, LTexture, LShade));
end;

procedure TXcomPopupGeoscapeEvents.ItemsArriving;
begin
  if Attached then
    Deliver(TXcomItemsArrivingState.Create(FHost, FControl), Announce(gekItemsArriving,
      function: string
      begin
        Result := '';
      end));
end;

procedure TXcomPopupGeoscapeEvents.ProductionFinished(const ABase: TXcomBase; const AProductionName: string;
  AProgress: TXcomProductionProgress);
const
  ENDS: array[TXcomProductionProgress] of TXcomProductionEnd = (peComplete, peComplete, peNotEnoughMoney,
    peNotEnoughMaterials);
begin
  if Attached then
    Deliver(TXcomProductionCompleteState.Create(FHost, ABase, FHost.Language.GetString(AProductionName).Text,
      FControl, ENDS[AProgress]), Announce(gekProduction,
      function: string
      begin
        Result := ABase.Name + ': ' + FHost.Language.GetString(AProductionName).Text;
      end));
end;

procedure TXcomPopupGeoscapeEvents.FacilityBuilt(const ABase: TXcomBase; const AFacility: TXcomBaseFacility);
begin
  if Attached then
    Deliver(TXcomProductionCompleteState.Create(FHost, ABase,
      FHost.Language.GetString(AFacility.Rules.FacilityType).Text, FControl, peConstruction), Announce(gekProduction,
      function: string
      begin
        Result := ABase.Name + ': ' + FHost.Language.GetString(AFacility.Rules.FacilityType).Text;
      end));
end;

procedure TXcomPopupGeoscapeEvents.ResearchFinished(const ABase: TXcomBase; const AResearchName: string);
begin
  if Attached then
    Deliver(TXcomResearchCompleteState.Create(FHost, AResearchName, ReportOf([AResearchName])), Announce(gekResearch,
      function: string
      begin
        Result := FHost.Language.GetString(AResearchName).Text;
      end));
end;

procedure TXcomPopupGeoscapeEvents.ResearchCompleted(const ABase: TXcomBase; const AOutcome: TXcomResearchOutcome);
var
  LRuleset: TXcomRuleset;
  LNames: TArray<string>;
  LIndex: Integer;
  LPossible: TList<TXcomRuleResearch>;
  LResearch: TXcomRuleResearch;
  LRule: TXcomRuleItem;
  LStops: Boolean;
begin
  if not Attached then
    Exit;
  LStops := Announce(gekResearch,
    function: string
    begin
      Result := FHost.Language.GetString(AOutcome.Research.Name).Text;
    end);
  LRuleset := TXcomStrategy.Ruleset(FHost);
  // the cutscenes (research and bonus) are not ported
  // ResearchCompleteState::btnReportClick: the article of the bonus, then the one of the research over it
  LNames := [AOutcome.Research.Name];
  if AOutcome.Research.Lookup <> '' then
    LNames := [AOutcome.Research.Lookup];
  if Assigned(AOutcome.Bonus) and (AOutcome.Bonus.Lookup <> '') then
    LNames := [AOutcome.Bonus.Lookup] + LNames
  else if Assigned(AOutcome.Bonus) then
    LNames := [AOutcome.Bonus.Name] + LNames;
  Deliver(TXcomResearchCompleteState.Create(FHost, AOutcome.Research.Name, ReportOf(LNames)), LStops);
  if LStops then
    FControl.TimerReset;
  if AOutcome.WeaponNeedingAmmo <> '' then
  begin
    LRule := LRuleset.Items.Find(AOutcome.WeaponNeedingAmmo);
    Deliver(TXcomResearchRequiredState.Create(FHost, LRule.ItemType, LRule.CompatibleAmmo[0]), LStops);
  end;
  LPossible := TList<TXcomRuleResearch>.Create;
  try
    for LResearch in AOutcome.NewPossibleResearch do
      LPossible.Add(LResearch);
    Deliver(TXcomNewPossibleResearchState.Create(FHost, ABase, LPossible, FControl), LStops);
  finally
    LPossible.Free;
  end;
  if Length(AOutcome.NewPossibleManufacture) > 0 then
  begin
    SetLength(LNames, Length(AOutcome.NewPossibleManufacture));
    for LIndex := 0 to High(LNames) do
      LNames[LIndex] := AOutcome.NewPossibleManufacture[LIndex].Name;
    Deliver(TXcomNewPossibleManufactureState.Create(FHost, ABase, LNames, FControl), LStops);
  end;
end;

procedure TXcomPopupGeoscapeEvents.MonthlyReport(APsiTraining: Boolean);
var
  LReport: TXcomMonthlyReport;
  LState: TXcomMonthlyReportState;
begin
  if not Attached then
    Exit;
  // GeoscapeState::time1Month: timerReset before the funding and the report (the month starts at 5 seconds)
  FControl.TimerReset;
  // the state of the C++ calculates the month when it is made: the funding of the countries changes now, before
  // the next random number of the month is drawn
  LReport := TXcomMonthlyReport.Create(TXcomStrategy.SavedGame(FHost), TXcomStrategy.Ruleset(FHost),
    TXcomStrategy.Random(FHost));
  try
    LState := TXcomMonthlyReportState.Create(FHost, LReport.Calculate, APsiTraining, FControl);
    if Assigned(FOnMedals) then
      LState.SetMedals(TXcomRulesetDiaryRules.Create(TXcomStrategy.Ruleset(FHost)), FOnMedals);
    Show(LState);
  finally
    LReport.Free;
  end;
end;

procedure TXcomPopupGeoscapeEvents.AutosaveDue(AIronman: Boolean);
var
  LType: TXcomSaveType;
  LSaver: IXcomSavedGameSaver;
begin
  LSaver := FHost.SavedGameSaver;
  if not Attached or not Assigned(LSaver) then
    Exit;
  if AIronman then
    LType := stIronman
  else
    LType := stAutoGeoscape;
  Show(TXcomSaveGameState.Create(FHost, ooGeoscape, LType, FControl.Palette));
end;

procedure TXcomPopupGeoscapeEvents.StorageExceeded(const ABase: TXcomBase);
begin
  if Attached then
    Show(TXcomErrorMessageState.ForOrigin(FHost, ooGeoscape,
      FHost.Language.GetString('STR_STORAGE_EXCEEDED').Arg(ABase.Name).Text, FControl.Palette));
end;

end.
