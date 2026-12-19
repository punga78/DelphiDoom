{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - a battle in progress with     }
{  its engines (SavedBattleGame::initUtilities and what BattlescapeState       }
{  makes) Derived from OpenXcom (the OpenXcom Developers), available under     }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version; see Games\Xcom\Formats\README.md for the license of this unit      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Session;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.Random, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Services.Intf,
  DelphiDoom.XcomBattle.BattleTileEngine.Intf, DelphiDoom.XcomBattle.SavedBattleGame,
  DelphiDoom.XcomBattle.TileEngine, DelphiDoom.XcomBattle.Pathfinding, DelphiDoom.XcomBattle.View.Intf,
  DelphiDoom.XcomBattle.Options, DelphiDoom.XcomBattle.BattlescapeGame, DelphiDoom.XcomBattle.AIThinker,
  DelphiDoom.XcomBattleStates.Graphics.Intf, DelphiDoom.XcomBattleStates.Session.Intf;

type
  /// <summary>
  ///   IXcomBattleSession: owns the saved battle it is given, makes the engine of the tiles and the pathfinding and
  ///   ties them to the battle. The saved game, the rules and the pictures are not owned
  /// </summary>
  TXcomBattleSession = class(TInterfacedObject, IXcomBattleSession)
  strict private
    FSavedGame: TXcomSavedGame;
    FBattle: TXcomSavedBattleGame;
    FRuleset: TXcomRuleset;
    FRandom: IXcomRandom;
    FGraphics: IXcomBattleGraphics;
    FEngine: TXcomTileEngine;
    FEngineRef: IXcomBattleTileEngine;
    FPathfinding: TXcomPathfinding;
    FPathfindingRef: IXcomBattlePathfinder;
    FThinker: TXcomAIThinker;
    FBattleReleased: Boolean;
  public
    /// <param name="ABattle">The battle, loaded or generated, with the data of its map: owned from now on</param>
    /// <param name="AContext">The context the battle was made with (the generator, the damage ranges)</param>
    /// <param name="ALight">
    ///   The end of SavedBattleGame::loadMapResources: the light and the field of view are computed (a battle just
    ///   loaded from a file; the generator has already done it for a new one)
    /// </param>
    /// <summary>Creates the session from the saved game, the battle and the ruleset.</summary>
    constructor Create(ASavedGame: TXcomSavedGame; ABattle: TXcomSavedBattleGame; ARuleset: TXcomRuleset;
      const ARandom: IXcomRandom; const AContext: IXcomBattleContext; const AGraphics: IXcomBattleGraphics;
      ALight: Boolean);
    destructor Destroy; override;
    /// <summary>Returns the saved battle game.</summary>
    function Battle: TXcomSavedBattleGame;
    /// <summary>Returns the tile engine of the battle.</summary>
    function TileEngine: TXcomTileEngine;
    /// <summary>Returns the pathfinding of the battle.</summary>
    function Pathfinding: TXcomPathfinding;
    /// <summary>Returns the ruleset.</summary>
    function Ruleset: TXcomRuleset;
    /// <summary>Returns the random generator.</summary>
    function Random: IXcomRandom;
    /// <summary>Returns the battle graphics.</summary>
    function Graphics: IXcomBattleGraphics;
    /// <summary>Returns the saved game that owns the battle.</summary>
    function SavedGame: TXcomSavedGame;
    /// <summary>Creates the battlescape game bound to the given view and options.</summary>
    function CreateGame(const AView: IXcomBattleView; const AOptions: TXcomBattleOptions): TXcomBattlescapeGame;
    /// <summary>Stores the battle back into the saved game.</summary>
    procedure StoreInSavedGame;
    /// <summary>
    ///   The battle goes on in another session (the next stage of a mission: a new map needs new engines). This
    ///   session takes its engines off the battle and does not free it any more; Battle still gives it to the
    ///   screens that are closing, so the new owner must live longer than this session
    /// </summary>
    function ReleaseBattle: TXcomSavedBattleGame;
  end;

implementation

uses
  DelphiDoom.XcomBattle.ReactionFire, DelphiDoom.XcomBattle.SaveLink;

constructor TXcomBattleSession.Create(ASavedGame: TXcomSavedGame; ABattle: TXcomSavedBattleGame;
  ARuleset: TXcomRuleset; const ARandom: IXcomRandom; const AContext: IXcomBattleContext;
  const AGraphics: IXcomBattleGraphics; ALight: Boolean);
var
  LConfig: TXcomAIConfig;
begin
  inherited Create;
  FSavedGame := ASavedGame;
  FBattle := ABattle;
  FRuleset := ARuleset;
  FRandom := ARandom;
  FGraphics := AGraphics;
  FEngine := TXcomTileEngine.Create(ABattle, AContext, AGraphics.VoxelData);
  FEngineRef := FEngine;
  FBattle.TileEngine := FEngineRef;
  FPathfinding := TXcomPathfinding.Create(ABattle);
  FPathfindingRef := FPathfinding;
  FBattle.Pathfinder := FPathfindingRef;
  if ALight then
  begin
    FEngine.CalculateSunShading;
    FEngine.CalculateTerrainLighting;
    FEngine.CalculateUnitLighting;
    FEngine.RecalculateFov;
  end;
  LConfig.DifficultyCoefficient := ARuleset.Settings.DifficultyCoefficient[ASavedGame.Difficulty];
  LConfig.TurnUseGrenade := ARuleset.Settings.TurnAIUseGrenade;
  LConfig.TurnUseBlaster := ARuleset.Settings.TurnAIUseBlaster;
  LConfig.ExplosionHeight := 0;
  FThinker := TXcomAIThinker.Create(ABattle, FEngine, FPathfinding, LConfig);
end;

destructor TXcomBattleSession.Destroy;
begin
  FThinker.Free;
  // the battle refers to its engines: it lets them go first (a battle that was released has other engines now)
  if Assigned(FBattle) and not FBattleReleased then
  begin
    FBattle.TileEngine := nil;
    FBattle.Pathfinder := nil;
  end;
  FPathfindingRef := nil;
  FEngineRef := nil;
  if not FBattleReleased then
    FBattle.Free;
  inherited Destroy;
end;

function TXcomBattleSession.Battle: TXcomSavedBattleGame;
begin
  Result := FBattle;
end;

function TXcomBattleSession.TileEngine: TXcomTileEngine;
begin
  Result := FEngine;
end;

function TXcomBattleSession.Pathfinding: TXcomPathfinding;
begin
  Result := FPathfinding;
end;

function TXcomBattleSession.Ruleset: TXcomRuleset;
begin
  Result := FRuleset;
end;

function TXcomBattleSession.Random: IXcomRandom;
begin
  Result := FRandom;
end;

function TXcomBattleSession.Graphics: IXcomBattleGraphics;
begin
  Result := FGraphics;
end;

function TXcomBattleSession.SavedGame: TXcomSavedGame;
begin
  Result := FSavedGame;
end;

function TXcomBattleSession.CreateGame(const AView: IXcomBattleView;
  const AOptions: TXcomBattleOptions): TXcomBattlescapeGame;
var
  LNames: TArray<string>;
  LIndex: Integer;
begin
  Result := TXcomBattlescapeGame.Create(FBattle, FEngine, FPathfinding, FRuleset, AOptions, AView,
    FSavedGame.Difficulty);
  try
    SetLength(LNames, FSavedGame.Discovered.Count);
    for LIndex := 0 to FSavedGame.Discovered.Count - 1 do
      LNames[LIndex] := FSavedGame.Discovered[LIndex].Name;
    Result.ReactionFire := TXcomReactionFire.Create(Result, FThinker, TXcomReactionFire.ResearchOf(LNames));
    Result.MissionCount := FSavedGame.MissionStatistics.Count;
    Result.AIThinker := FThinker;
  except
    Result.Free;
    raise;
  end;
end;

function TXcomBattleSession.ReleaseBattle: TXcomSavedBattleGame;
begin
  Result := FBattle;
  if FBattleReleased then
    Exit;
  FBattle.TileEngine := nil;
  FBattle.Pathfinder := nil;
  FBattleReleased := True;
end;

procedure TXcomBattleSession.StoreInSavedGame;
begin
  TXcomBattleSaveLink.StoreBattle(FSavedGame, FBattle);
end;

end.
