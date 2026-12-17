{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - a battle in         }
{  progress built from a saved battle of Tests\Data\XcomBattle (real rules of   }
{  TFTD from Reference\_dati; without them the scene is nil and the tests skip) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.Scene;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.ZLib, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomMod.Random, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModFiles.Intf,
  System.Generics.Collections, DelphiDoom.XcomBattle.Services.Intf, DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.RulesetRules,
  DelphiDoom.XcomBattle.Context, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.SavedBattleGame,
  DelphiDoom.XcomBattle.SaveLink, DelphiDoom.XcomBattle.TileEngine, DelphiDoom.XcomBattle.Pathfinding,
  DelphiDoom.XcomBattle.Options, DelphiDoom.XcomBattle.View.Null, DelphiDoom.XcomBattle.BattlescapeGame,
  DelphiDoom.XcomBattle.AIThinker, DelphiDoom.XcomBattle.ReactionFire, DelphiDoom.XcomBattle.Types,
  DelphiDoom.Tests.XcomMod.RealData, DelphiDoom.Tests.XcomBattle.RealBattle;

type
  /// <summary>
  ///   A real battlescape game (null view, AI, reaction fire) over the battle that a scenario of
  ///   Tests\Data\XcomBattle\bg saved at its start. Owns everything it creates
  /// </summary>
  TXcomBattleScene = class
  strict private
    class var FData: TXcomRealData;
    class var FRuleset: TXcomRuleset;
    class var FRules: TXcomRulesetRules;
    class var FVoxels: TArray<Word>;
    class var FLooked: Boolean;
    class procedure Look; static;
    class function ReadGzip(const APath: string): TBytes; static;
  strict private
    FGame: TXcomSavedGame;
    FRandom: IXcomRandom;
    FBattle: TXcomSavedBattleGame;
    FEngine: TXcomTileEngine;
    FEngineRef: IInterface;
    FPathfinding: TXcomPathfinding;
    FPathfindingRef: IInterface;
    FView: TXcomBattleNullView;
    FViewRef: IInterface;
    FBattlescape: TXcomBattlescapeGame;
    FThinker: TXcomAIThinker;
    FMadeRules: TObjectList<TXcomRuleItem>;
    FOffsets: TXcomModOffsets;
  public
    /// <summary>Frees the ruleset and the data of the game that the scenes share.</summary>
    class destructor Destroy;
    /// <summary>nil when the data of TFTD are not on this machine</summary>
    class function TryCreate(const AScenario: string): TXcomBattleScene; overload; static;
    /// <summary>The same with the options of the battle given</summary>
    class function TryCreate(const AScenario: string; const AOptions: TXcomBattleOptions): TXcomBattleScene;
      overload; static;
    /// <summary>Frees the battlescape game, the thinker and the battle.</summary>
    destructor Destroy; override;
    /// <summary>The ruleset of TFTD</summary>
    class function Ruleset: TXcomRuleset; static;
    /// <summary>The files of the mods of TFTD (the sprites of the battlescape are read from them); nil without the data</summary>
    class function ModFiles: IXcomModFiles; static;
    /// <summary>The saved battle.</summary>
    property Battle: TXcomSavedBattleGame read FBattle;
    /// <summary>The tile engine.</summary>
    property Engine: TXcomTileEngine read FEngine;
    /// <summary>The pathfinding.</summary>
    property Pathfinding: TXcomPathfinding read FPathfinding;
    /// <summary>The view that records what the game asks of the screen.</summary>
    property View: TXcomBattleNullView read FView;
    /// <summary>The game in progress.</summary>
    property Battlescape: TXcomBattlescapeGame read FBattlescape;
    /// <summary>The thinking of the AI.</summary>
    property Thinker: TXcomAIThinker read FThinker;
    /// <summary>The random numbers of the battle.</summary>
    property Random: IXcomRandom read FRandom;
    /// <summary>The first unit of the faction that is alive, of size 1 and walks, or nil</summary>
    function FindWalker(AFaction: Integer): TXcomBattleUnit;
    /// <summary>The item rules of the battle type with the highest attraction (or any of them if none has one)</summary>
    function BestRules(ABattleType: Integer): TXcomRuleItem;
    /// <summary>A new item of the rules on the ground of the tile, dropped on the turn of the aliens</summary>
    function DropOnGround(const ARules: TXcomRuleItem; const APosition: TXcomPosition): TXcomBattleItem;
    /// <summary>A new item of the rules in the inventory of the unit, in the slot</summary>
    function Give(const ARules: TXcomRuleItem; const AUnit: TXcomBattleUnit; const ASlot: string): TXcomBattleItem;
    /// <summary>Item rules made by hand from a YAML flow mapping (the scene owns them)</summary>
    function MakeRules(const AText: string): TXcomRuleItem;
    /// <summary>The unit with the identifier, or nil</summary>
    function FindUnit(AId: Integer): TXcomBattleUnit;
    /// <summary>Runs the steps until none is left (a guard avoids an endless loop); false when the guard ended it</summary>
    function RunStates(AGuard: Integer = 3000): Boolean;
  end;

implementation

type
  /// <summary>The sizes of the shared sets that the rules of the tests ask for</summary>
  TSceneSharedResources = class(TInterfacedObject, IXcomSharedResources)
  public
    /// <summary>The number of sounds of a shared set.</summary>
    function MaxSharedSounds(const ASet: string): Integer;
    /// <summary>The number of frames of a shared set.</summary>
    function MaxSharedFrames(const ASet: string): Integer;
  end;

class destructor TXcomBattleScene.Destroy;
begin
  FRules.Free;
  FRuleset.Free;
  FData.Free;
end;

class function TXcomBattleScene.ReadGzip(const APath: string): TBytes;
var
  LSource: TFileStream;
  LDecompress: TZDecompressionStream;
  LTarget: TBytesStream;
begin
  LSource := TFileStream.Create(APath, fmOpenRead or fmShareDenyWrite);
  try
    LDecompress := TZDecompressionStream.Create(LSource, 15 + 16);
    try
      LTarget := TBytesStream.Create;
      try
        LTarget.CopyFrom(LDecompress, 0);
        Result := Copy(LTarget.Bytes, 0, LTarget.Size);
      finally
        LTarget.Free;
      end;
    finally
      LDecompress.Free;
    end;
  finally
    LSource.Free;
  end;
end;

class procedure TXcomBattleScene.Look;
var
  LPath: string;
  LBytes: TBytes;
  LIndex: Integer;
begin
  if FLooked then
    Exit;
  FLooked := True;
  FData := TXcomRealData.Create('tftd.xcom2.golden.txt');
  if FData.DataFolder = '' then
    Exit;
  FRuleset := FData.Load;
  FRules := TXcomRulesetRules.Create(FRuleset);
  LPath := TTestFiles.FindUp('Reference\_dati\xcom_tftd\TFTD\TERRAIN\LOFTEMPS.DAT', False);
  if LPath = '' then
    Exit;
  LBytes := TFile.ReadAllBytes(LPath);
  SetLength(FVoxels, Length(LBytes) div 2);
  for LIndex := 0 to High(FVoxels) do
    FVoxels[LIndex] := Word(LBytes[LIndex * 2]) or (Word(LBytes[LIndex * 2 + 1]) shl 8);
end;

class function TXcomBattleScene.ModFiles: IXcomModFiles;
begin
  Look;
  if Assigned(FRuleset) then
    Result := FData.CreateFiles
  else
    Result := nil;
end;

class function TXcomBattleScene.Ruleset: TXcomRuleset;
begin
  Look;
  Result := FRuleset;
end;

class function TXcomBattleScene.TryCreate(const AScenario: string): TXcomBattleScene;
begin
  Result := TryCreate(AScenario, TXcomBattleOptions.Default);
end;

class function TXcomBattleScene.TryCreate(const AScenario: string; const AOptions: TXcomBattleOptions): TXcomBattleScene;
var
  LFolder: string;
  LBytes: TBytes;
  LText: TYamlText;
  LContext: TXcomBattleContext;
  LConfig: TXcomAIConfig;
  LNames: TArray<string>;
  LIndex: Integer;
begin
  Result := nil;
  Look;
  if (not Assigned(FRuleset)) or (Length(FVoxels) = 0) then
    Exit;
  LFolder := TTestFiles.FindUp('Tests\Data\XcomBattle\bg\' + AScenario, True);
  if LFolder = '' then
    Exit;
  LBytes := ReadGzip(IncludeTrailingPathDelimiter(LFolder) + 'start.sav.gz');
  SetLength(LText, Length(LBytes));
  Move(LBytes[0], LText[1], Length(LBytes));
  Result := TXcomBattleScene.Create;
  try
    Result.FRandom := TXcomRandom.Create(1);
    Result.FGame := TXcomSavedGame.Create;
    Result.FGame.Load(TYamlFactory.CreateParser.LoadAll(LText), FRuleset, FRules, TXcomBattleDefaultSettings.Create,
      False, Result.FRandom);
    LContext := TXcomBattleContext.Create(Result.FRandom, False, False, FRuleset.Constants.FireDamageRange[0],
      FRuleset.Constants.FireDamageRange[1], FRuleset.Constants.DamageRange, FRuleset.Constants.ExplosiveDamageRange, 0);
    Result.FBattle := TXcomBattleSaveLink.LoadBattle(Result.FGame, FRuleset, LContext);
    Result.FEngine := TXcomTileEngine.Create(Result.FBattle, LContext, FVoxels);
    Result.FEngineRef := Result.FEngine;
    Result.FBattle.TileEngine := Result.FEngine;
    Result.FPathfinding := TXcomPathfinding.Create(Result.FBattle);
    Result.FPathfindingRef := Result.FPathfinding;
    Result.FBattle.Pathfinder := Result.FPathfinding;
    Result.FEngine.CalculateSunShading;
    Result.FEngine.CalculateTerrainLighting;
    Result.FEngine.CalculateUnitLighting;
    Result.FEngine.RecalculateFov;
    Result.FView := TXcomBattleNullView.Create;
    Result.FViewRef := Result.FView;
    Result.FBattlescape := TXcomBattlescapeGame.Create(Result.FBattle, Result.FEngine, Result.FPathfinding, FRuleset,
      AOptions, Result.FView, Result.FGame.Difficulty);
    LConfig.DifficultyCoefficient := FRuleset.Settings.DifficultyCoefficient[Result.FGame.Difficulty];
    LConfig.TurnUseGrenade := FRuleset.Settings.TurnAIUseGrenade;
    LConfig.TurnUseBlaster := FRuleset.Settings.TurnAIUseBlaster;
    LConfig.ExplosionHeight := 0;
    Result.FThinker := TXcomAIThinker.Create(Result.FBattle, Result.FEngine, Result.FPathfinding, LConfig);
    SetLength(LNames, Result.FGame.Discovered.Count);
    for LIndex := 0 to Result.FGame.Discovered.Count - 1 do
      LNames[LIndex] := Result.FGame.Discovered[LIndex].Name;
    Result.FBattlescape.ReactionFire := TXcomReactionFire.Create(Result.FBattlescape, Result.FThinker,
      TXcomReactionFire.ResearchOf(LNames));
    Result.FBattlescape.MissionCount := Result.FGame.MissionStatistics.Count;
    Result.FBattlescape.AIThinker := Result.FThinker;
  except
    Result.Free;
    raise;
  end;
end;

destructor TXcomBattleScene.Destroy;
begin
  FOffsets.Free;
  FBattlescape.Free;
  FThinker.Free;
  FViewRef := nil;
  FBattle.Free;
  FGame.Free;
  FMadeRules.Free;
  inherited Destroy;
end;

function TSceneSharedResources.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TSceneSharedResources.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

function TXcomBattleScene.MakeRules(const AText: string): TXcomRuleItem;
var
  LNode: IYamlNode;
begin
  if not Assigned(FMadeRules) then
  begin
    FMadeRules := TObjectList<TXcomRuleItem>.Create(True);
    FOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TSceneSharedResources.Create);
  end;
  LNode := TYamlFactory.CreateParser.Load(YamlStringToText(AText));
  Result := TXcomRuleItem.Create(YamlTextToString(LNode.Find(YamlStringToText('type')).AsString));
  Result.Load(LNode, FOffsets, 1);
  FMadeRules.Add(Result);
end;

function TXcomBattleScene.FindWalker(AFaction: Integer): TXcomBattleUnit;
var
  LUnit: TXcomBattleUnit;
begin
  Result := nil;
  for LUnit in FBattle.Units do
    if (LUnit.Faction = AFaction) and (LUnit.Armor.Size = 1) and (not LUnit.IsOut) and
      (LUnit.MovementType = MT_WALK) then
      Exit(LUnit);
end;

function TXcomBattleScene.BestRules(ABattleType: Integer): TXcomRuleItem;
var
  LIndex: Integer;
  LRules: TXcomRuleItem;
begin
  Result := nil;
  for LIndex := 0 to FRuleset.Items.Count - 1 do
  begin
    LRules := FRuleset.Items.Rule(LIndex);
    if LRules.BattleType <> ABattleType then
      Continue;
    if (not Assigned(Result)) or (LRules.Attraction > Result.Attraction) then
      Result := LRules;
  end;
end;

function TXcomBattleScene.DropOnGround(const ARules: TXcomRuleItem; const APosition: TXcomPosition): TXcomBattleItem;
begin
  Result := FBattle.NewItem(ARules);
  FBattle.Items.Add(Result);
  Result.TurnFlag := True;
  FBattle.TileAt(APosition).AddItem(Result, FRuleset.Inventories.Find('STR_GROUND'));
end;

function TXcomBattleScene.Give(const ARules: TXcomRuleItem; const AUnit: TXcomBattleUnit; const ASlot: string)
  : TXcomBattleItem;
begin
  Result := FBattle.NewItem(ARules);
  FBattle.Items.Add(Result);
  Result.MoveToOwner(AUnit);
  Result.Slot := FRuleset.Inventories.Find(ASlot);
end;

function TXcomBattleScene.FindUnit(AId: Integer): TXcomBattleUnit;
var
  LUnit: TXcomBattleUnit;
begin
  Result := nil;
  for LUnit in FBattle.Units do
    if LUnit.Id = AId then
      Exit(LUnit);
end;

function TXcomBattleScene.RunStates(AGuard: Integer): Boolean;
var
  LTicks: Integer;
begin
  LTicks := 0;
  while FBattlescape.IsBusy and (AGuard > 0) do
  begin
    FBattlescape.HandleState;
    Inc(LTicks);
    if LTicks mod 3 = 0 then
      FBattlescape.AnimateTiles;
    Dec(AGuard);
  end;
  Result := AGuard > 0;
end;

end.
