{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what NewGameState does when OK is       }
{  clicked (Mod::newSave, the geoscape and the screen of the first base)       }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.NewGameStarter;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State, DelphiDoom.XcomEngine.Session.Intf,
  DelphiDoom.XcomEngine.NewGameStarter.Intf, DelphiDoom.XcomMod.Random,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomStrategy.Simulation.Intf,
  DelphiDoom.XcomGeoscape.Navigator.Intf;

type
  /// <summary>Makes the simulation of a game that starts (it needs the saved game and the rules of that game)</summary>
  TXcomSimulationFactory = reference to function(AHost: TXcomStateHost; ASave: TXcomSavedGame;
    ARuleset: TXcomRuleset; const ARandom: IXcomRandom): IXcomGeoscapeSimulation;

  /// <summary>Makes the navigator of the geoscape (the screens of its buttons)</summary>
  TXcomNavigatorFactory = reference to function(AHost: TXcomStateHost): IXcomGeoscapeNavigator;

  /// <summary>
  ///   NewGameState::btnOkClick: a new saved game (Mod::newSave) with the difficulty and the ironman flag, the
  ///   geoscape as the only state and, over it, the choice of the site of the first base. The generator of random
  ///   numbers is given the seed of the game: a fixed one makes a game that can be repeated
  /// </summary>
  TXcomNewGameStarter = class(TInterfacedObject, IXcomNewGameStarter)
  strict private
    FHost: TXcomStateHost;
    FSeed: UInt64;
    FSimulationFactory: TXcomSimulationFactory;
    FNavigatorFactory: TXcomNavigatorFactory;
  public
    /// <param name="AHost">Not owned: the game</param>
    /// <param name="ASeed">The seed of the generator of the game; 0: taken from the clock</param>
    /// <param name="ASimulationFactory">nil: the time goes on and nothing happens</param>
    /// <param name="ANavigatorFactory">nil: the buttons of the geoscape do nothing</param>
    /// <summary>Creates the starter from the host, the random seed and the simulation factory.</summary>
    constructor Create(AHost: TXcomStateHost; ASeed: UInt64; const ASimulationFactory: TXcomSimulationFactory;
      const ANavigatorFactory: TXcomNavigatorFactory);
    /// <summary>Starts a new game with the given difficulty and ironman mode.</summary>
    procedure StartNewGame(ADifficulty: Integer; AIronman: Boolean);
  end;

implementation

uses
  System.Diagnostics, DelphiDoom.XcomSave.NewGame, DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomSave.DefaultSettings, DelphiDoom.XcomSave.Settings.Intf,
  DelphiDoom.XcomSave.SavedGameHolder, DelphiDoom.XcomGeoscape.Strategy, DelphiDoom.XcomGeoscape.GeoscapeState,
  DelphiDoom.XcomGeoscape.BuildNewBaseState;

constructor TXcomNewGameStarter.Create(AHost: TXcomStateHost; ASeed: UInt64;
  const ASimulationFactory: TXcomSimulationFactory; const ANavigatorFactory: TXcomNavigatorFactory);
begin
  inherited Create;
  FHost := AHost;
  FSeed := ASeed;
  FSimulationFactory := ASimulationFactory;
  FNavigatorFactory := ANavigatorFactory;
end;

procedure TXcomNewGameStarter.StartNewGame(ADifficulty: Integer; AIronman: Boolean);
var
  LRuleset: TXcomRuleset;
  LRules: TXcomRulesetRules;
  LRandom: IXcomRandom;
  LSettings: IXcomSaveSettings;
  LSave: TXcomSavedGame;
  LSeed: UInt64;
  LSimulation: IXcomGeoscapeSimulation;
  LNavigator: IXcomGeoscapeNavigator;
  LGeoscape: TXcomGeoscapeState;
  LMaker: TXcomNewGame;
begin
  LRuleset := TXcomStrategy.Ruleset(FHost);
  LSeed := FSeed;
  if LSeed = 0 then
    LSeed := UInt64(TStopwatch.GetTimeStamp);
  LRandom := TXcomRandom.Create(LSeed);
  // held in a variable: an object made in the call of a const interface parameter is never released
  LSettings := TXcomDefaultSaveSettings.Create;
  LRules := TXcomRulesetRules.Create(LRuleset);
  try
    LMaker := TXcomNewGame.Create(LRuleset, LRules, LSettings, LRandom);
    try
      // Options::customInitialBase: the first base has no facilities, the player places them
      LMaker.CustomInitialBase := FHost.Options.GetBool('customInitialBase');
      LSave := LMaker.NewSave;
    finally
      LMaker.Free;
    end;
  except
    LRules.Free;
    raise;
  end;
  LSave.Difficulty := ADifficulty;
  LSave.Ironman := AIronman;
  // the saved game is the game's from now on
  FHost.SetSession(TXcomSavedGameHolder.Create(LSave, LRules, LRandom));
  LSimulation := nil;
  if Assigned(FSimulationFactory) then
    LSimulation := FSimulationFactory(FHost, LSave, LRuleset, LRandom);
  LNavigator := nil;
  if Assigned(FNavigatorFactory) then
    LNavigator := FNavigatorFactory(FHost);
  LGeoscape := TXcomGeoscapeState.Create(FHost, LSimulation, LNavigator);
  FHost.SetState(LGeoscape);
  LGeoscape.Init;
  // the control of the geoscape: with customInitialBase the name of the base is followed by the access lift
  FHost.PushState(TXcomBuildNewBaseState.Create(FHost, LSave.Bases.Last, LGeoscape.Globe, True, LGeoscape.Control));
end;

end.
