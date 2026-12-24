{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the map of the game as a scene                    }
{                                                                              }
{  Port of war1 (acoto87/war1), war_map.c (wmap_enterMap, wmap_updateMap,       }
{  wmap_renderMap, wmap_leaveMap) and war_map_ui.c (wmui_renderMapUI),          }
{  (c) 2019 Alejandro Coto Gutierrez, zlib License (see                         }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.Scene;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Level.Intf,
  DelphiDoom.War.Campaign.Intf, DelphiDoom.War.Census.Intf, DelphiDoom.War.Campaign.Types,
  DelphiDoom.War.Sound.Intf, DelphiDoom.War.Map.Intf,
  DelphiDoom.War.Map.Types, DelphiDoom.War.Map.Builder, DelphiDoom.War.Map.Game, DelphiDoom.War.Text.Types,
  DelphiDoom.War.Model.Intf, DelphiDoom.War.Model.Construction.Intf, DelphiDoom.War.Model.MapBinding,
  DelphiDoom.War.Model.Rescue.Types, DelphiDoom.War.Model.Rescue.Intf, DelphiDoom.War.Model.Rescue,
  DelphiDoom.War.Model.MissionGoals.Types, DelphiDoom.War.Model.MissionGoals, DelphiDoom.War.MapUi.SceneSetup,
  DelphiDoom.War.Ai.Players, DelphiDoom.War.Ui.Types, DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Types, DelphiDoom.War.MapUi.Camera, DelphiDoom.War.MapUi.Sprites,
  DelphiDoom.War.MapUi.Renderer, DelphiDoom.War.MapUi.Hud, DelphiDoom.War.MapUi.Host, DelphiDoom.War.MapUi.Census,
  DelphiDoom.War.MapUi.Picker, DelphiDoom.War.MapUi.Intf, DelphiDoom.War.MapCheatTarget.Intf,
  DelphiDoom.War.MapMenuHost.Intf, DelphiDoom.War.MapMenuSessions.Intf, DelphiDoom.War.MapUi.Selecting,
  DelphiDoom.War.MapUi.CommandPanel, DelphiDoom.War.MapUi.CommandState, DelphiDoom.War.MapUi.CommandRunner,
  DelphiDoom.War.MapUi.CommandPreview, DelphiDoom.War.MapUi.Menu, DelphiDoom.War.MapUi.MenuView,
  DelphiDoom.War.Ui.CheatsPanel, DelphiDoom.War.MapUi.CheatEffects, DelphiDoom.War.MapUi.DebugView, DelphiDoom.War.MapUi.Editing;

type
  /// <summary>
  ///   The map in play, as a scene that the game runs: Enter is wmap_enterMap (the map, the model, the computer player,
  ///   the camera and the images), Update is wmap_updateMap and Render is wmap_renderMap. The order of Update is the one of
  ///   the original: the camera, what the player asks for, the model (the computer player, every state, the actions, the
  ///   projectiles, the spells and the fog), then the panel of the commands, the status bar and the objectives
  /// </summary>
  TWarMapScene = class(TInterfacedObject, IWarScene, IWarPausableScene, IWarScriptedScene, IWarMapMenuHost,
    IWarMapCheatTarget, IWarMapMenuSessions, IWarSnapshotScene)
  strict private
    FSetup: TWarMapSceneSetup;
    FHost: IWarMapHost;
    FMap: TWarGameMap;
    FBinding: TWarMapBinding;
    /// <summary>The rescue rule of the map the port adds (human mission 4); nil on every other map</summary>
    FRescue: TWarRescue;
    /// <summary>The goals the port gives the maps the table of the C has none for; nil on the others</summary>
    FGoals: TWarMissionGoals;
    FAi: TWarComputerPlayers;
    FCamera: TWarMapCamera;
    FSprites: TWarMapSprites;
    FRenderer: TWarMapRenderer;
    FDebugView: TWarMapDebugView;
    FHud: TWarMapHud;
    FPicker: TWarMapPicker;
    FSelecting: TWarMapSelecting;
    FCommandBuilder: TWarMapCommandPanel;
    FCommandState: TWarMapCommandState;
    FCommandRunner: TWarMapCommandRunner;
    FCommandPreview: TWarMapCommandPreview;
    FAudio: IWarMapAudio;
    /// <summary>The output of the sounds when it knows places: it is told which part of the map is on screen</summary>
    FPositional: IWarPositionalAudio;
    FCensus: IWarCensus;
    FPanels: TWarMapPanels;
    FCommandPanel: TWarCommandPanel;
    FStatus: TWarStatusLine;
    FMenu: TWarMapMenu;
    FMenuView: TWarMapMenuView;
    FCheats: TWarCheatsPanel;
    FEffects: IWarCheatEffects;
    FEditing: TWarMapEditing;
    FResult: TWarLevelResult;
    FObjectivesTime: Single;
    function GetGameSpeed: Integer;
    procedure SetGameSpeed(AValue: Integer);
    function GetPlaying: Boolean;
    function WindowScale: Single;
    function ObjectivesText: AnsiString;
    function CheatsOpen: Boolean;
    procedure UpdateDebugShortcuts;
    procedure UpdateDebugText;
    procedure UpdateObjectives;
    procedure UpdateStatus;
    procedure RenderMapUi;
    procedure UpdateMapCursor;
    procedure UpdateRightClick;
    procedure FillSelection(var AView: TWarHudView);
    procedure UpdateCamera;
    procedure StatusOfBuilding(ASlot: Integer);
    function CursorOnMap: Integer;
    procedure ApplyPortRace;
    procedure StartPortRules;
    function IsEndOfDemo: Boolean;
    function MapSpeedScale: Single;
    function GameDelta: Single;
    function DebugDrawing: Boolean;
    procedure SaveLines(const AStream: TStream);
    procedure LoadLines(const AStream: TStream);
    procedure SaveHost(const AStream: TStream);
    procedure LoadHost(const AStream: TStream);
  public
    /// <summary>The scene of a map; nothing is made before Enter</summary>
    constructor Create(const ASetup: TWarMapSceneSetup);
    destructor Destroy; override;
    /// <summary>IWarScene: wstMap</summary>
    function GetSceneType: TWarSceneType;
    /// <summary>wmap_enterMap</summary>
    procedure Enter;
    /// <summary>wmap_updateMap</summary>
    procedure Update;
    /// <summary>wmap_updateMapPaused: the camera and the status, nothing else moves</summary>
    procedure UpdatePaused;
    /// <summary>wmap_renderMap</summary>
    procedure Render;
    /// <summary>wmap_leaveMap: frees what Enter made</summary>
    procedure Leave;
    /// <summary>The characters typed, for the cheat line</summary>
    procedure HandleTextInput(const AText: AnsiString);
    /// <summary>
    ///   The commands of the scripts of the harness that change the map: unit TYPE X Y PLAYER (a unit at rest on the tile under
    ///   the point of the screen), upgrade INDEX ALLOWED LEVEL, feature INDEX VALUE, gold GOLD WOOD (of the player 0)
    /// </summary>
    function ScriptCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
    /// <summary>
    ///   The map is over with that result (what the objectives, the menu of the game and the cheats of victory and defeat
    ///   say): the next update stops it
    /// </summary>
    procedure Conclude(AResult: TWarLevelResult);
    /// <summary>The speed of the game (WarMapSpeed 0..4, 2 is normal): it scales the time of the game of every frame</summary>
    property GameSpeed: Integer read GetGameSpeed write SetGameSpeed;
    /// <summary>wmm_handleRestartRestart: the same map again, after a second of black</summary>
    procedure RestartMap;
    /// <summary>wmm_handleGameOverContinue: the next briefing after a win, the same one after a defeat, the main menu for the others</summary>
    procedure ContinueAfterGameOver;
    /// <summary>wmm_handleQuitMenu and wmm_handleDemoEndMenu</summary>
    procedure ReturnToMainMenu;
    /// <summary>wmm_handleQuitQuit</summary>
    procedure QuitGame;
    /// <summary>The Save button: asks the program (if it saves games) to save at the end of the frame</summary>
    procedure SaveGame;
    /// <summary>The Load button: asks the program (if it loads games) to load at the end of the frame</summary>
    procedure LoadGame;
    /// <summary>
    ///   IWarSnapshotScene: a campaign map that has entered, whose generator keeps its state, with no drawing of debug on
    ///   (the views of debug keep what they draw and the snapshot does not hold it)
    /// </summary>
    function CanSaveState: Boolean;
    /// <summary>IWarSnapshotScene: the map type of the setup</summary>
    function SnapshotMapType: Integer;
    /// <summary>
    ///   IWarSnapshotScene: the end and the objectives, the panel of the commands and the status line of the last update,
    ///   the menus, the camera, the drag, the command that waits, the cheat line, the editing, the flash and the time of
    ///   the host, the audio, the rescue, the tiles of the map, then the model (TWarModelSnapshot, generator included)
    /// </summary>
    procedure SaveState(const AStream: TStream);
    /// <summary>IWarSnapshotScene: what SaveState wrote, then the units of the map are those of the model again</summary>
    procedure LoadState(const AStream: TStream);
    /// <summary>The menus of the map (map->menuState, map->playing, map->settings)</summary>
    property Menu: TWarMapMenu read FMenu;
    /// <summary>The cheat line of the map (map->status.cheatStatus)</summary>
    property Cheats: TWarCheatsPanel read FCheats;
    /// <summary>IWarMapCheatTarget: the map is over with a victory or a defeat (the same as Conclude)</summary>
    procedure ConcludeMap(AResult: TWarLevelResult);
    /// <summary>IWarMapCheatTarget: wcheat_applyEndCheat</summary>
    procedure ShowDemoEnd;
    /// <summary>IWarMapCheatTarget: wcheat_applyFogOfWarCheat</summary>
    procedure ToggleFog;
    /// <summary>IWarMapCheatTarget: wcheat_applySkipHumanCheat and wcheat_applySkipOrcCheat</summary>
    procedure SkipToBriefing(ARace: TWarRace; AMapType: Integer);
    /// <summary>IWarMapCheatTarget: map->editing</summary>
    procedure SetEditing(AMode: TWarMapEditMode; AUnitType: Integer);
    /// <summary>IWarMapCheatTarget: the mode of map->editing</summary>
    function GetEditMode: TWarMapEditMode;
    /// <summary>The line of the status bar of this frame (the message, what the selection says), without the tooltip</summary>
    property StatusText: AnsiString read FStatus.Text;
    /// <summary>The window on the map</summary>
    property Camera: TWarMapCamera read FCamera;
    /// <summary>The map in play</summary>
    property Map: TWarGameMap read FMap;
    /// <summary>The model of the map in play</summary>
    property Binding: TWarMapBinding read FBinding;
    /// <summary>The rescue rule the port adds to the map (human mission 4); nil on every other map</summary>
    property Rescue: TWarRescue read FRescue;
    /// <summary>False with a menu open and after the end of the map</summary>
    property Playing: Boolean read GetPlaying;
    /// <summary>Victory or defeat, wlrNone while the map goes on</summary>
    property Result: TWarLevelResult read FResult;
  end;

implementation

uses
  DelphiDoom.War.Model.Factory, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.Commands.Types,
  DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.State.Types, DelphiDoom.War.MapUi.CommandCatalog,
  DelphiDoom.War.MapUi.CommandCursor, DelphiDoom.War.Model.Combat.Intf, DelphiDoom.War.CombatEvents.Intf,
  DelphiDoom.War.Sound.Factory,
  DelphiDoom.War.MapUi.Audio, DelphiDoom.War.Ui.Imui, System.Math, DelphiDoom.War.Render.Types,
  DelphiDoom.War.Model.Snapshot, DelphiDoom.War.StreamFields;

const
  SEntityPoolFull = 'The pool of entities is full';
  SBuildingNotCreated = 'The building could not be created';
  SEndMenuOpen = 'The menu of the end is open and the result is %d';
  SSnapshotOtherMap = 'The saved state is of the map %d, not of the map %d';
  SSnapshotNotSaved = 'This moment of the map cannot be saved as a snapshot';
  // 'WMP1': the state of a scene of the map
  SCENE_SIGNATURE: Cardinal = $31504D57;
  // the lines of the panel and of the status are short: far shorter than this
  MAX_SAVED_TEXT = 4096;
  // the model is far smaller than this (about 100 KB on a full map)
  MAX_SAVED_MODEL = 64 * 1024 * 1024;

{ TWarMapScene }

constructor TWarMapScene.Create(const ASetup: TWarMapSceneSetup);
begin
  inherited Create;
  FSetup := ASetup;
  FPanels := TWarMapPanels.Standard;
end;

destructor TWarMapScene.Destroy;
begin
  Leave;
  inherited Destroy;
end;

function TWarMapScene.GetSceneType: TWarSceneType;
begin
  Result := wstMap;
end;

function TWarMapScene.GetGameSpeed: Integer;
begin
  Result := FMenu.Settings.GameSpeed;
end;

procedure TWarMapScene.SetGameSpeed(AValue: Integer);
var
  LSettings: TWarMapSettings;
begin
  LSettings := FMenu.Settings;
  LSettings.GameSpeed := AValue;
  FMenu.Settings := LSettings;
end;

function TWarMapScene.GetPlaying: Boolean;
begin
  Result := Assigned(FMenu) and FMenu.Playing;
end;

function TWarMapScene.WindowScale: Single;
begin
  // the window is the size of the game times the scale of the settings (three at the start of the game)
  Result := 3;
  if Assigned(FSetup.Services.Settings) then
    Result := FSetup.Services.Settings.GlobalScale;
end;

function TWarMapScene.GameDelta: Single;
var
  LScale: Single;
begin
  // wg_beginFrame: the time of the frame times the speed of the game and the one of the map
  LScale := FSetup.Services.Host.GlobalSpeed;
  LScale := LScale * MapSpeedScale;
  Result := FSetup.Services.Host.RealDeltaTime * LScale;
end;

function TWarMapScene.MapSpeedScale: Single;
var
  LSpeed: Integer;
begin
  // wg_beginFrame: the speed of the map scales the time of the game
  Result := 1;
  LSpeed := FMenu.Settings.GameSpeed;
  if LSpeed < WAR_SPEED_NORMAL then
    Result := 1.0 - (WAR_SPEED_NORMAL - LSpeed) * Single(0.25)
  else if LSpeed > WAR_SPEED_NORMAL then
    Result := 1.0 + (LSpeed - WAR_SPEED_NORMAL) * Single(0.5);
end;

procedure TWarMapScene.Enter;
var
  LBuilder: TWarMapBuilder;
  LHost: TWarMapHost;
begin
  // wmap_enterMap: the map plays, nothing is open and every speed is normal
  FMenu := TWarMapMenu.Create(Self, FSetup.Services.Settings);
  FMenuView := TWarMapMenuView.Create(FSetup.Services.Imui, FPanels, FMenu);
  FResult := wlrNone;
  FObjectivesTime := 1;
  LHost := TWarMapHost.Create(FSetup.Units);
  FHost := LHost;
  LBuilder := TWarMapBuilder.Create(FSetup.Units);
  try
    // the C stops on an assert when it draws a dungeon (renderForest), so no golden file has one: the rock of the cave is
    // never a forest in the scene, with or without the rules of the port (issue 253)
    LBuilder.DungeonRockAsForests := False;
    FMap := LBuilder.Build(FSetup.Level, FSetup.TilesetPixels, FSetup.HasCameraStart, FSetup.CameraCenterX,
      FSetup.CameraCenterY);
  finally
    LBuilder.Free;
  end;
  ApplyPortRace;
  FSprites := TWarMapSprites.Create(FSetup.Services.Sprites, FSetup.TilesetPixels);
  FHost.Attach(nil, FMap.Fog, FSprites);
  FBinding := TWarModelFactory.CreateMapBinding(FMap, FSetup.Random, FHost as IWarModelEvents,
    FHost as IWarConstructionHost, FSetup.UnsignedDirections);
  FHost.Attach(FBinding.World.Context.Selection, FMap.Fog, FSprites);
  // with the rules of the port the player is told why a purchase or a building is refused (the original says nothing:
  // issue 253); without them (the golden files) the scene stays the C's
  FBinding.Commands.Construction.ExplainRefusals := Assigned(FSetup.PortMissions);
  // and a unit does not stay for ever on a building or a pixel out of the distance of what it follows
  FBinding.World.Context.PortMovement := Assigned(FSetup.PortMissions);
  StartPortRules;
  // the blows, the impacts and the spells tell the host, which makes their sounds (entities of the pool and numbers drawn)
  FBinding.World.Context.CombatEvents := FHost as IWarCombatEvents;
  FBinding.World.Context.SpellEvents := FHost as IWarSpellEvents;
  // wai_initAIPlayers: for now the player 1 is the only computer player
  FAi := TWarModelFactory.AttachComputerPlayers(FBinding.World, [1]);
  FCamera := TWarMapCamera.Create(FPanels, FMap.Viewport.X, FMap.Viewport.Y);
  FRenderer := TWarMapRenderer.Create(FSetup.Services.Canvas.Transform, FMap, FBinding.World.Context,
    FBinding.World.Machine, FSprites, FCamera);
  if Assigned(FSetup.Services.DebugRender) then
  begin
    FDebugView := TWarMapDebugView.Create(FSetup.Services.Canvas.Transform, FMap.Grid, FSetup.Services.DebugRender,
      FBinding.World.Context, FBinding.World.Machine, FCamera, FSetup.Services.Canvas);
    FRenderer.DebugView := FDebugView;
  end;
  FHud := TWarMapHud.Create(FSetup.Services.Imui, FPanels);
  FPicker := TWarMapPicker.Create(FMap, FBinding.World.Context, FBinding.World.Machine);
  // the sounds that the model asks for and that the player's choices make: entities of the pool and numbers drawn
  FAudio := TWarMapAudio.Create(FBinding.World.Context, TWarSoundFactory.CreatePicker(FSetup.Random), FSetup.Random,
    FSetup.Services.Audio);
  FHost.AttachAudio(FAudio);
  if not Supports(FSetup.Services.Audio, IWarPositionalAudio, FPositional) then
    FPositional := nil;
  FSelecting := TWarMapSelecting.Create(FMap, FBinding.World.Context, FBinding.World.Machine, FCamera, FPicker,
    FBinding.Commands.Selecting, FAudio);
  FCommandState := TWarMapCommandState.Create;
  FSelecting.CommandState := FCommandState;
  FCommandRunner := TWarMapCommandRunner.Create(FBinding.World.Context, FBinding.Commands, FCamera, FCommandState);
  FCommandPreview := TWarMapCommandPreview.Create(FSetup.Services.Canvas.Transform, FCamera, FBinding.World.Context,
    FBinding.Commands, FCommandState);
  FCommandBuilder := TWarMapCommandPanel.Create(FBinding.World.Context);
  // with the rules of the port a worker offers only the buildings that the level allows (issue 253)
  FCommandBuilder.PortRules := Assigned(FSetup.PortMissions);
  // the cheats of the map; the ones of the settings (music, sound, scale, speed) are the next effects, as before the map.
  // wmui_createMapUI also makes the cheat line: enabled, closed, empty
  FEditing := TWarMapEditing.Create(FBinding.World, FMap, FCamera);
  if Assigned(FDebugView) then
    FEditing.NearUnits := FDebugView.NearUnits;
  FEffects := TWarMapCheatEffects.Create(FBinding.World.Context, FBinding.World.Economy, Self,
    FSetup.Services.Settings, FSetup.Services.DebugRender, FSetup.Services.Effects);
  FCheats := TWarCheatsPanel.Create(FSetup.Services.Host, FSetup.Services.Input, FSetup.Services.Imui,
    FSetup.Services.Canvas, FEffects);
  FCheats.Enable;
  // wmui_createMapUI makes the entity of the minimap; then the music, which is an entity too (not in the demo)
  FBinding.World.Context.Pool.CreateEntity(WAR_ENTITY_MINIMAP, True);
  if not FSetup.Services.Host.IsDemo then
    FAudio.PlaySound(0);
  FCensus := TWarMapCensus.Create(FBinding.World.Context);
  FCommandPanel.Clear;
  FStatus.HighlightIndex := WAR_NO_HIGHLIGHT;
  // the tooltip is drawn where the bottom panel starts
  FSetup.Services.Imui.SetMapPanel(True, FPanels.BottomPanel.X, FPanels.BottomPanel.Y);
end;

procedure TWarMapScene.ApplyPortRace;
var
  LRace: TWarRace;
  LPlayers: array[0..WAR_MAX_PLAYERS_COUNT - 1] of TWarPlayerInfo;
  LIndex: Integer;
begin
  // before the model copies the players: the panel of the commands is empty for the units of another race
  if not (Assigned(FSetup.PortMissions) and FSetup.PortMissions.TryGetPlayerRace(FSetup.MapType, LRace)) then
    Exit;
  for LIndex := 0 to High(LPlayers) do
    LPlayers[LIndex] := FMap.Players[LIndex];
  LPlayers[0].Race := LRace;
  FMap.SetPlayers(LPlayers);
end;

procedure TWarMapScene.StartPortRules;
var
  LRescueRules: TWarRescueRules;
  LGoalRules: TWarGoalRules;
begin
  // the rules of the port (nothing on the maps that have none): before the first tic, no random numbers drawn
  if not Assigned(FSetup.PortMissions) then
    Exit;
  if FSetup.PortMissions.TryGetRescueRules(FSetup.MapType, LRescueRules) then
  begin
    FRescue := TWarRescue.Create(FBinding.World.Context, LRescueRules);
    FRescue.Start;
  end;
  if FSetup.PortMissions.TryGetGoalRules(FSetup.MapType, LGoalRules) then
    FGoals := TWarMissionGoals.Create(FBinding.World.Context, LGoalRules);
end;

function TWarMapScene.IsEndOfDemo: Boolean;
begin
  // the C ends the demo after the second mission whatever the data; a game with the rules of the port goes on unless its
  // data are the ones of the demo
  Result := Assigned(FSetup.Services.Campaigns) and FSetup.Services.Campaigns.IsDemoLastLevel(FSetup.MapType) and
    (FSetup.Services.Host.IsDemo or not Assigned(FSetup.PortMissions));
end;

procedure TWarMapScene.Leave;
begin
  if Assigned(FSetup.Services.Imui) then
    FSetup.Services.Imui.SetMapPanel(False, 0, 0);
  FreeAndNil(FRenderer);
  FreeAndNil(FDebugView);
  FreeAndNil(FHud);
  FreeAndNil(FMenuView);
  FreeAndNil(FMenu);
  FreeAndNil(FCheats);
  FreeAndNil(FEditing);
  FEffects := nil;
  FreeAndNil(FSelecting);
  FreeAndNil(FCommandPreview);
  FreeAndNil(FCommandRunner);
  FreeAndNil(FCommandState);
  FreeAndNil(FCommandBuilder);
  FAudio := nil;
  FreeAndNil(FPicker);
  FreeAndNil(FCamera);
  FCensus := nil;
  if Assigned(FHost) then
    FHost.Detach;
  FreeAndNil(FRescue);
  FreeAndNil(FGoals);
  FreeAndNil(FBinding);
  FreeAndNil(FSprites);
  FreeAndNil(FMap);
  FHost := nil;
end;

procedure TWarMapScene.HandleTextInput(const AText: AnsiString);
begin
  // appendCheatTextInput: the characters go to the cheat line if it is open
  if Assigned(FCheats) then
    FCheats.AppendTextInput(AText);
end;

function TWarMapScene.CheatsOpen: Boolean;
begin
  Result := Assigned(FCheats) and FCheats.Enabled and FCheats.Visible;
end;

procedure TWarMapScene.Conclude(AResult: TWarLevelResult);
begin
  FResult := AResult;
end;

procedure TWarMapScene.ConcludeMap(AResult: TWarLevelResult);
begin
  Conclude(AResult);
end;

procedure TWarMapScene.ShowDemoEnd;
begin
  // wcheat_applyEndCheat
  FMenu.Playing := False;
  FMenu.ShowDemoEnd(True);
end;

procedure TWarMapScene.ToggleFog;
begin
  FMap.Fog.Enabled := not FMap.Fog.Enabled;
end;

procedure TWarMapScene.SkipToBriefing(ARace: TWarRace; AMapType: Integer);
begin
  FSetup.Services.Host.SetNextScene(FSetup.Services.Scenes.CreateBriefing(ARace, AMapType), 1.0);
end;

procedure TWarMapScene.SetEditing(AMode: TWarMapEditMode; AUnitType: Integer);
begin
  FEditing.SetMode(AMode, AUnitType);
end;

function TWarMapScene.GetEditMode: TWarMapEditMode;
begin
  Result := FEditing.Mode;
end;

function TWarMapScene.ScriptCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
var
  LMapX: Single;
  LMapY: Single;
  LTileX: Single;
  LTileY: Single;
  LSlot: Integer;
  LPlayer: PWarPlayerInfo;
begin
  Result := True;
  if not Assigned(FBinding) then
    Exit(False);
  LPlayer := FBinding.World.Context.Players[0];
  if ACommand = 'unit' then
  begin
    FCamera.ScreenToMap(StrToFloat(AArguments[1], TFormatSettings.Invariant),
      StrToFloat(AArguments[2], TFormatSettings.Invariant), LMapX, LMapY);
    TWarMapCamera.MapToTile(LMapX, LMapY, LTileX, LTileY);
    LSlot := FBinding.World.Entities.CreateUnit(StrToInt(AArguments[0]), Trunc(LTileX), Trunc(LTileY),
      StrToInt(AArguments[3]), wrkNone, 0, True);
    if LSlot = 0 then
      raise EWarException.Create(SEntityPoolFull);
    FBinding.World.Entities.SetInitialIdle(LSlot);
  end
  else if ACommand = 'building' then
  begin
    FCamera.ScreenToMap(StrToFloat(AArguments[1], TFormatSettings.Invariant),
      StrToFloat(AArguments[2], TFormatSettings.Invariant), LMapX, LMapY);
    TWarMapCamera.MapToTile(LMapX, LMapY, LTileX, LTileY);
    LSlot := FBinding.World.Entities.CreateBuilding(StrToInt(AArguments[0]), Trunc(LTileX), Trunc(LTileY),
      StrToInt(AArguments[3]), False);
    if LSlot = 0 then
      raise EWarException.Create(SBuildingNotCreated);
  end
  else if ACommand = 'upgrade' then
  begin
    LPlayer^.Upgrades[StrToInt(AArguments[0]) div 2].Allowed := StrToInt(AArguments[1]);
    LPlayer^.Upgrades[StrToInt(AArguments[0]) div 2].Level := StrToInt(AArguments[2]);
  end
  else if ACommand = 'feature' then
    LPlayer^.Features[StrToInt(AArguments[0]) div 2] := StrToInt(AArguments[1])
  else if ACommand = 'gold' then
  begin
    LPlayer^.Gold := StrToInt(AArguments[0]);
    LPlayer^.Wood := StrToInt(AArguments[1]);
  end
  else
    Result := False;
end;

procedure TWarMapScene.StatusOfBuilding(ASlot: Integer);
var
  LMachine: TWarStateMachine;
  LEntity: PWarEntity;
  LState: PWarStateBase;
  LCost: Single;
begin
  // updateStatus for a selected building: what it trains or researches, or what the repair would cost
  LMachine := FBinding.World.Machine;
  LEntity := FBinding.World.Context.Pool.Slots[ASlot];
  if LMachine.Contains(ASlot, WAR_STATE_TRAIN) or LMachine.HasPending(ASlot, WAR_STATE_TRAIN) then
  begin
    // wst_getTrainState looks in the stack only: the original stops on a request that did not start yet, here the line stays
    LState := LMachine.FindState(ASlot, WAR_STATE_TRAIN);
    if Assigned(LState) then
      FStatus.Text := TWarCommandCatalog.Base(TWarCommandCatalog.CommandOfUnit(PWarStateTrain(LState)^.UnitToBuild)).Tooltip2;
  end
  else if LMachine.Contains(ASlot, WAR_STATE_UPGRADE) or LMachine.HasPending(ASlot, WAR_STATE_UPGRADE) then
  begin
    LState := LMachine.FindState(ASlot, WAR_STATE_UPGRADE);
    if Assigned(LState) then
      FStatus.Text := TWarCommandCatalog.Base(
        TWarCommandCatalog.CommandOfUpgrade(PWarStateUpgrade(LState)^.UpgradeToBuild)).Tooltip2;
  end
  else if LEntity^.UnitData.Hp < LEntity^.UnitData.MaxHp then
  begin
    // 12% of the damage, in gold and lumber
    LCost := (LEntity^.UnitData.MaxHp - LEntity^.UnitData.Hp) * Single(0.12);
    FStatus.Text := AnsiString(Format('FULL REPAIRS WILL COST %d GOLD & LUMBER', [Ceil(LCost)]));
  end;
end;

procedure TWarMapScene.UpdateStatus;
var
  LFlash: TWarFlashStatus;
  LContext: TWarModelContext;
  LIndex: Integer;
  LSlot: Integer;
  LEntity: PWarEntity;
  LCheatLine: AnsiString;
begin
  // updateStatus: the status line is cleared, then the cheat line (which takes the status line if it is open), then the
  // message that flashes, if it still lasts
  FStatus.Text := '';
  FStatus.HighlightIndex := WAR_NO_HIGHLIGHT;
  FStatus.HighlightCount := 0;
  FStatus.Gold := 0;
  FStatus.Wood := 0;
  if FCheats.UpdateOnMap(LCheatLine) then
  begin
    FStatus.Text := LCheatLine;
    Exit;
  end;
  LFlash := FHost.GetFlash;
  if LFlash.Enabled then
  begin
    if FSetup.Services.Host.RealTime <= LFlash.EndRealTime then
    begin
      FStatus.Text := Copy(LFlash.Text, 1, 255);
      Exit;
    end;
    LFlash.Enabled := False;
    FHost.SetFlash(LFlash);
  end;
  // what the selection says: the cost to repair a building that is hurt, what a worker carries (the line of a building
  // that trains or researches is not ported). Each selected entity may replace the line, the last one stays
  LContext := FBinding.World.Context;
  for LIndex := 0 to LContext.Selection.Count - 1 do
  begin
    LSlot := LContext.Pool.FindSlot(LContext.Selection[LIndex]);
    if LSlot = 0 then
      Continue;
    LEntity := LContext.Pool.Slots[LSlot];
    if TWarUnitClassifier.IsBuilding(LEntity^.UnitData.UnitType) then
      StatusOfBuilding(LSlot)
    else if TWarUnitClassifier.IsWorker(LEntity^.UnitData.UnitType) and
      (((LEntity^.UnitData.ResourceKind = wrkGold) or (LEntity^.UnitData.ResourceKind = wrkWood)) and
      (LEntity^.UnitData.Amount = WAR_MODEL_MAX_CARRY)) then
    begin
      if LEntity^.UnitData.ResourceKind = wrkGold then
        FStatus.Text := 'CARRYING GOLD'
      else
        FStatus.Text := 'CARRYING LUMBER';
    end;
  end;
end;

procedure TWarMapScene.UpdateObjectives;
var
  LResult: TWarLevelResult;
begin
  // updateObjectives and checkObjectives: once the first second has passed the rule of the map is asked every tic
  if FResult = wlrNone then
  begin
    FObjectivesTime := FObjectivesTime - FSetup.Services.Host.RealDeltaTime;
    LResult := wlrNone;
    if FObjectivesTime <= 0 then
    begin
      LResult := FSetup.Objectives.Check(FSetup.MapType, FCensus);
      // the rules the port adds are asked when the table of the C has none for the map (the missions 3 to 12)
      if (LResult = wlrNone) and Assigned(FRescue) then
        LResult := FRescue.Check;
      if (LResult = wlrNone) and Assigned(FGoals) then
        LResult := FGoals.Check;
    end;
    FResult := LResult;
    Exit;
  end;
  // the map is over: nothing plays and the menu of the end opens (the one of the demo after the last map of the demo)
  FMenu.Playing := False;
  if (FResult = wlrWin) and IsEndOfDemo then
    FMenu.ShowDemoEnd(True)
  else
    FMenu.ShowGameOver(True);
end;

procedure TWarMapScene.UpdateCamera;
var
  LContext: TWarCameraContext;
  LHost: IWarSceneHost;
  LSuppress: Boolean;
begin
  // updateViewport: what the camera reads of the map besides the mouse (the drag, the command that waits, the flag of the minimap)
  LHost := FSetup.Services.Host;
  LContext.Dragging := FSelecting.IsDragging;
  LContext.CommandActive := FCommandState.Pending;
  LContext.CheatsOpen := CheatsOpen;
  LContext.ScreenWidth := LHost.OriginalWidth;
  LContext.ScreenHeight := LHost.OriginalHeight;
  LContext.RealDeltaTime := LHost.RealDeltaTime;
  LContext.MouseScrollSpeed := FMenu.Settings.MouseScrollSpeed;
  LContext.KeyScrollSpeed := FMenu.Settings.KeyScrollSpeed;
  LSuppress := FCommandState.SuppressMinimapViewportOnRelease;
  FCamera.Update(FSetup.Services.Input, LContext, LSuppress);
  FCommandState.SuppressMinimapViewportOnRelease := LSuppress;
  // map->camera.viewport, which audioDataCallback reads to give a sound with a place its volume
  if Assigned(FPositional) then
    FPositional.SetViewport(FCamera.X, FCamera.Y, FMap.Viewport.Width, FMap.Viewport.Height);
end;

procedure TWarMapScene.UpdatePaused;
var
  LHost: IWarSceneHost;
begin
  // wmap_updateMapPaused: updateViewport and updateStatus (the debug shortcuts are not ported)
  LHost := FSetup.Services.Host;
  if (not Assigned(FCamera)) or (not FMenu.Playing) then
    Exit;
  UpdateCamera;
  UpdateDebugShortcuts;
  FHost.SetRealTime(LHost.RealTime);
  UpdateStatus;
  UpdateDebugText;
end;

procedure TWarMapScene.UpdateDebugText;
var
  LText: AnsiString;
begin
  // wstdbg_updateDebugText: the text of the state machine of the selected unit, or nothing
  LText := '';
  if Assigned(FDebugView) then
    LText := FDebugView.StateText;
  FCheats.SetDebugText(LText);
end;

procedure TWarMapScene.UpdateDebugShortcuts;
begin
  // updateDebugRenderShortcuts: only with the cheats on
  if Assigned(FSetup.Services.DebugRender) and ((not Assigned(FSetup.Services.Settings)) or
    FSetup.Services.Settings.CheatsEnabled) then
    FSetup.Services.DebugRender.UpdateShortcuts(FSetup.Services.Input);
end;

procedure TWarMapScene.Update;
var
  LHost: IWarSceneHost;
  LDelta: Single;
begin
  LHost := FSetup.Services.Host;
  if not FMenu.Playing then
  begin
    // a menu is open (or the map is over): the drag of the mouse is forgotten and nothing else moves; but the time of the
    // game goes on (wg_beginFrame adds it whatever the map does), so what waits for a time has it passed when the map plays
    FSelecting.ResetDrag;
    FBinding.World.AdvanceClock(GameDelta);
    Exit;
  end;
  // the real time of this frame, before anything can ask for a message of the status line (the command of a click does)
  FHost.SetRealTime(LHost.RealTime);
  FBinding.World.Context.RealTime := LHost.RealTime;
  // clearNearUnitsDebug: before everything else of the update
  if Assigned(FDebugView) then
    FDebugView.BeginUpdate;
  UpdateCamera;
  FSelecting.UpdateDragRect(FSetup.Services.Input);
  // only the clicks that no command takes select: some commands run with the click that selects
  if not FCommandRunner.Execute(FSetup.Services.Input) then
    FSelecting.UpdateSelection(FSetup.Services.Input);
  FSelecting.UpdateGroups(FSetup.Services.Input, CheatsOpen);
  FBinding.World.Context.ViewportTop := FCamera.Y;
  // the real time of the game and the length of this tic of the game (wg_beginFrame)
  FHost.SetRealTime(LHost.RealTime);
  FBinding.World.Context.RealTime := LHost.RealTime;
  LDelta := GameDelta;
  FBinding.World.Context.Clock^.GlobalSpeed := LHost.GlobalSpeed;
  FBinding.World.Context.Clock^.GameSpeed := FMenu.Settings.GameSpeed;
  // a tic of the model, with the clicks of the cheats of editing between the states and the rest (updateAddUnit is there)
  FBinding.World.AdvanceClock(LDelta);
  FBinding.World.Update;
  FEditing.Update(FSetup.Services.Input);
  FBinding.World.FinishTic;
  if Assigned(FRescue) then
    FRescue.Update;
  if Assigned(FGoals) then
    FGoals.Update;
  FBinding.SyncUnits;
  FCommandBuilder.Update(FCommandPanel, FCommandState.CommandType);
  UpdateRightClick;
  UpdateStatus;
  UpdateDebugText;
  // refreshSelectedUnitNearUnitsDebug, after the status line and before the shortcuts
  if Assigned(FDebugView) then
    FDebugView.EndUpdate(FEditing.Mode in [wemRainOfFire, wemPoisonCloud, wemRaiseDead]);
  UpdateDebugShortcuts;
  // updateFlowFieldDebug (the map that is paused does not have it)
  if Assigned(FDebugView) then
    FDebugView.UpdateClicks(FSetup.Services.Input);
  UpdateObjectives;
end;

procedure TWarMapScene.UpdateRightClick;
var
  LInput: IWarUiInput;
  LMapX: Single;
  LMapY: Single;
  LTarget: TWarVec2;
  LTileX: Single;
  LTileY: Single;
begin
  // updateCommandFromRightClick with no command waiting: an order to what is selected
  LInput := FSetup.Services.Input;
  if not LInput.IsButtonJustPressed(wmbRight) then
    Exit;
  // with a command waiting the right click cancels it
  if FCommandState.Pending then
  begin
    FCommandRunner.CancelWithRightClick;
    Exit;
  end;
  if FBinding.World.Context.Selection.Count = 0 then
    Exit;
  if WarRectContains(FPanels.MapPanel, LInput.PositionX, LInput.PositionY) then
  begin
    FCamera.ScreenToMap(LInput.PositionX, LInput.PositionY, LMapX, LMapY);
    LTarget.X := LMapX;
    LTarget.Y := LMapY;
    FBinding.Commands.RightClick(LTarget);
  end
  else if WarRectContains(FPanels.MinimapPanel, LInput.PositionX, LInput.PositionY) then
  begin
    // on the minimap: the tile, in the middle
    LTileX := LInput.PositionX - FPanels.MinimapPanel.X;
    LTileY := LInput.PositionY - FPanels.MinimapPanel.Y;
    TWarMapCamera.TileToMap(LTileX, LTileY, True, LMapX, LMapY);
    LTarget.X := LMapX;
    LTarget.Y := LMapY;
    FBinding.Commands.Execute(WAR_COMMAND_MOVE, LTarget);
  end;
end;

procedure TWarMapScene.FillSelection(var AView: TWarHudView);
var
  LContext: TWarModelContext;
  LIndex: Integer;
  LSlot: Integer;
  LEntity: PWarEntity;
begin
  LContext := FBinding.World.Context;
  AView.SelectedCount := Min(LContext.Selection.Count, 4);
  for LIndex := 0 to 3 do
    AView.Selected[LIndex] := Default(TWarHudSelected);
  for LIndex := 0 to AView.SelectedCount - 1 do
  begin
    LSlot := LContext.Pool.FindSlot(LContext.Selection[LIndex]);
    if LSlot = 0 then
      Continue;
    LEntity := LContext.Pool.Slots[LSlot];
    if not LEntity^.HasUnit then
      Continue;
    AView.Selected[LIndex].Valid := True;
    AView.Selected[LIndex].UnitType := LEntity^.UnitData.UnitType;
    AView.Selected[LIndex].Hp := LEntity^.UnitData.Hp;
    AView.Selected[LIndex].MaxHp := LEntity^.UnitData.MaxHp;
    AView.Selected[LIndex].Mana := LEntity^.UnitData.Mana;
    AView.Selected[LIndex].MaxMana := LEntity^.UnitData.MaxMana;
    AView.Selected[LIndex].IsDude := TWarUnitClassifier.IsDude(LEntity^.UnitData.UnitType);
    AView.Selected[LIndex].IsMagic := TWarUnitClassifier.IsMagic(LEntity^.UnitData.UnitType);
    AView.Selected[LIndex].IsBuilding := TWarUnitClassifier.IsBuilding(LEntity^.UnitData.UnitType);
    AView.Selected[LIndex].UnderConstruction := LEntity^.UnitData.Building;
    AView.Selected[LIndex].BuildPercent := LEntity^.UnitData.BuildPercent;
  end;
end;

procedure TWarMapScene.RenderMapUi;
var
  LView: TWarHudView;
  LClicks: TWarHudClicks;
  LPlayer: TWarPlayerInfo;
begin
  // wmui_renderMapUI: the panels, the rectangle of the selection, the command that waits, the minimap, then the HUD
  FSetup.Services.Canvas.Transform.Save;
  LPlayer := FMap.Players[0];
  FHud.RenderStaticPanels(LPlayer.Race);
  if FSelecting.IsDragging then
  begin
    FSetup.Services.Canvas.Transform.Save;
    FSetup.Services.Canvas.Transform.StrokeRect(FSelecting.DragRect, WAR_MAPUI_GREEN_SELECTION);
    FSetup.Services.Canvas.Transform.Restore;
  end;
  FCommandPreview.Render(FSetup.Services.Input);
  FRenderer.RenderMinimap(FPanels.MinimapPanel.X, FPanels.MinimapPanel.Y);
  FillSelection(LView);
  LView.Race := LPlayer.Race;
  LView.Gold := FBinding.World.Context.Players[0]^.Gold;
  LView.Wood := FBinding.World.Context.Players[0]^.Wood;
  LView.Panel := FCommandPanel;
  LView.Status := FStatus;
  LView.MenuOpen := FMenu.State <> wmsNone;
  LView.CheatsOpen := CheatsOpen;
  LView.CheatCursorX := FCheats.CursorX;
  LView.CheatFeedback := '';
  if FCheats.Enabled and FCheats.Feedback then
    LView.CheatFeedback := FCheats.FeedbackText;
  LView.CheatDebugText := '';
  if FCheats.Enabled and FCheats.DebugTextActive then
    LView.CheatDebugText := FCheats.DebugText;
  LView.OriginalWidth := FSetup.Services.Host.OriginalWidth;
  LView.OriginalHeight := FSetup.Services.Host.OriginalHeight;
  FHud.RenderHud(LView, LClicks);
  // the click handler of a button runs while the HUD is drawn: it chooses the command (or cancels), the next update executes it
  if LClicks.Command >= 0 then
    FCommandRunner.ClickCommand(FCommandPanel.Slots[LClicks.Command].Command);
  // the button of the menu opens it, and the menu is drawn in this same frame
  if LClicks.Menu then
    FMenu.OpenMain;
  FMenuView.Render(LPlayer.Race, FResult, ObjectivesText, Round(FSetup.Services.Host.OriginalWidth * WindowScale),
    Round(FSetup.Services.Host.OriginalHeight * WindowScale));
  FSetup.Services.Canvas.Transform.Restore;
end;

function TWarMapScene.ObjectivesText: AnsiString;
begin
  // wcamp_getCampaignData(wmap_getCampaignMapTypeByLevelInfoIndex(map->levelInfoIndex)).objectives
  Result := '';
  if Assigned(FSetup.Services.Campaigns) then
    Result := FSetup.Services.Campaigns.GetData(FSetup.Services.Campaigns.MapTypeOfLevel(FSetup.MapType)).Objectives;
end;

procedure TWarMapScene.SaveGame;
begin
  if Assigned(FSetup.Services.Sessions) then
    FSetup.Services.Sessions.RequestSave;
end;

procedure TWarMapScene.LoadGame;
begin
  if Assigned(FSetup.Services.Sessions) then
    FSetup.Services.Sessions.RequestLoad;
end;

function TWarMapScene.DebugDrawing: Boolean;
var
  LFlag: TWarDebugRenderFlag;
begin
  Result := False;
  if Assigned(FSetup.Services.DebugRender) then
    for LFlag := Low(TWarDebugRenderFlag) to High(TWarDebugRenderFlag) do
      if FSetup.Services.DebugRender.Flag[LFlag] then
        Exit(True);
end;

function TWarMapScene.CanSaveState: Boolean;
begin
  Result := Assigned(FBinding) and (not FSetup.Level.Info.CustomMap) and
    (FSetup.MapType >= WAR_CAMPAIGN_HUMANS_01) and (FSetup.MapType <= WAR_CAMPAIGN_ORCS_12) and
    Supports(FSetup.Random, IWarRandomState) and Supports(FAudio, IWarSavedState) and (not DebugDrawing);
end;

function TWarMapScene.SnapshotMapType: Integer;
begin
  Result := FSetup.MapType;
end;

// the panel of the commands and the status line: with a menu open the update stops before it makes them again, and the
// picture shows the ones of the last update
procedure TWarMapScene.SaveLines(const AStream: TStream);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FCommandPanel.Slots) do
  begin
    TWarStreamFields.WriteBoolean(AStream, FCommandPanel.SlotsActive[LIndex]);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].Command);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].FrameIndex);
    TWarStreamFields.WriteByte(AStream, Ord(FCommandPanel.Slots[LIndex].HotKey));
    TWarStreamFields.WriteAnsiString(AStream, FCommandPanel.Slots[LIndex].Tooltip);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].HighlightIndex);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].HighlightCount);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].Gold);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.Slots[LIndex].Wood);
  end;
  for LIndex := 0 to High(FCommandPanel.Texts) do
  begin
    TWarStreamFields.WriteBoolean(AStream, FCommandPanel.TextsVisible[LIndex]);
    TWarStreamFields.WriteAnsiString(AStream, FCommandPanel.Texts[LIndex]);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.TextsHighlightIndex[LIndex]);
    TWarStreamFields.WriteInteger(AStream, FCommandPanel.TextsHighlightCount[LIndex]);
  end;
  TWarStreamFields.WriteAnsiString(AStream, FStatus.Text);
  TWarStreamFields.WriteInteger(AStream, FStatus.HighlightIndex);
  TWarStreamFields.WriteInteger(AStream, FStatus.HighlightCount);
  TWarStreamFields.WriteInteger(AStream, FStatus.Gold);
  TWarStreamFields.WriteInteger(AStream, FStatus.Wood);
end;

procedure TWarMapScene.LoadLines(const AStream: TStream);
var
  LIndex: Integer;
  LKey: Byte;
begin
  for LIndex := 0 to High(FCommandPanel.Slots) do
  begin
    FCommandPanel.SlotsActive[LIndex] := TWarStreamFields.ReadBoolean(AStream);
    FCommandPanel.Slots[LIndex].Command := TWarStreamFields.ReadInteger(AStream);
    FCommandPanel.Slots[LIndex].FrameIndex := TWarStreamFields.ReadInteger(AStream);
    LKey := TWarStreamFields.ReadByte(AStream);
    if Integer(LKey) > Ord(High(TWarKey)) then
      raise EWarException.Create(SWarStreamFieldBad);
    FCommandPanel.Slots[LIndex].HotKey := TWarKey(LKey);
    FCommandPanel.Slots[LIndex].Tooltip := TWarStreamFields.ReadAnsiString(AStream, MAX_SAVED_TEXT);
    FCommandPanel.Slots[LIndex].HighlightIndex := TWarStreamFields.ReadInteger(AStream);
    FCommandPanel.Slots[LIndex].HighlightCount := TWarStreamFields.ReadInteger(AStream);
    FCommandPanel.Slots[LIndex].Gold := TWarStreamFields.ReadInteger(AStream);
    FCommandPanel.Slots[LIndex].Wood := TWarStreamFields.ReadInteger(AStream);
  end;
  for LIndex := 0 to High(FCommandPanel.Texts) do
  begin
    FCommandPanel.TextsVisible[LIndex] := TWarStreamFields.ReadBoolean(AStream);
    FCommandPanel.Texts[LIndex] := TWarStreamFields.ReadAnsiString(AStream, MAX_SAVED_TEXT);
    FCommandPanel.TextsHighlightIndex[LIndex] := TWarStreamFields.ReadInteger(AStream);
    FCommandPanel.TextsHighlightCount[LIndex] := TWarStreamFields.ReadInteger(AStream);
  end;
  FStatus.Text := TWarStreamFields.ReadAnsiString(AStream, MAX_SAVED_TEXT);
  FStatus.HighlightIndex := TWarStreamFields.ReadInteger(AStream);
  FStatus.HighlightCount := TWarStreamFields.ReadInteger(AStream);
  FStatus.Gold := TWarStreamFields.ReadInteger(AStream);
  FStatus.Wood := TWarStreamFields.ReadInteger(AStream);
end;

// the time the host had at the last update (the flash of a message counts from it) and the message, then the audio
procedure TWarMapScene.SaveHost(const AStream: TStream);
var
  LFlash: TWarFlashStatus;
begin
  TWarStreamFields.WriteDouble(AStream, FHost.GetRealTime);
  LFlash := FHost.GetFlash;
  TWarStreamFields.WriteBoolean(AStream, LFlash.Enabled);
  TWarStreamFields.WriteDouble(AStream, LFlash.EndRealTime);
  TWarStreamFields.WriteAnsiString(AStream, LFlash.Text);
  (FAudio as IWarSavedState).SaveTo(AStream);
end;

procedure TWarMapScene.LoadHost(const AStream: TStream);
var
  LFlash: TWarFlashStatus;
begin
  FHost.SetRealTime(TWarStreamFields.ReadDouble(AStream));
  LFlash.Enabled := TWarStreamFields.ReadBoolean(AStream);
  LFlash.EndRealTime := TWarStreamFields.ReadDouble(AStream);
  LFlash.Text := TWarStreamFields.ReadAnsiString(AStream, MAX_SAVED_TEXT);
  FHost.SetFlash(LFlash);
  (FAudio as IWarSavedState).LoadFrom(AStream);
end;

procedure TWarMapScene.SaveState(const AStream: TStream);
var
  LModel: TWarModelSnapshot;
begin
  if not CanSaveState then
    raise EWarException.Create(SSnapshotNotSaved);
  TWarStreamFields.WriteCardinal(AStream, SCENE_SIGNATURE);
  TWarStreamFields.WriteInteger(AStream, FSetup.MapType);
  TWarStreamFields.WriteByte(AStream, Ord(FResult));
  TWarStreamFields.WriteSingle(AStream, FObjectivesTime);
  SaveLines(AStream);
  FMenu.SaveTo(AStream);
  FCamera.SaveTo(AStream);
  FSelecting.SaveTo(AStream);
  TWarStreamFields.WriteInteger(AStream, FCommandState.CommandType);
  TWarStreamFields.WriteBoolean(AStream, FCommandState.SuppressSelectionOnRelease);
  TWarStreamFields.WriteBoolean(AStream, FCommandState.SuppressMinimapViewportOnRelease);
  FCheats.SaveTo(AStream);
  TWarStreamFields.WriteByte(AStream, Ord(FEditing.Mode));
  TWarStreamFields.WriteInteger(AStream, FEditing.UnitType);
  SaveHost(AStream);
  TWarStreamFields.WriteBoolean(AStream, Assigned(FRescue));
  if Assigned(FRescue) then
    FRescue.SaveTo(AStream);
  FMap.SaveTo(AStream);
  LModel := TWarModelSnapshot.Create(FBinding.World, FMap.Grid, FSetup.Random as IWarRandomState);
  try
    TWarStreamFields.WriteBytes(AStream, LModel.Capture);
  finally
    LModel.Free;
  end;
end;

procedure TWarMapScene.LoadState(const AStream: TStream);
var
  LMapType: Integer;
  LByte: Byte;
  LUnitType: Integer;
  LModel: TWarModelSnapshot;
  LModelData: TBytes;
begin
  if not CanSaveState then
    raise EWarException.Create(SSnapshotNotSaved);
  if TWarStreamFields.ReadCardinal(AStream) <> SCENE_SIGNATURE then
    raise EWarException.Create(SWarStreamFieldBad);
  LMapType := TWarStreamFields.ReadInteger(AStream);
  if LMapType <> FSetup.MapType then
    raise EWarException.CreateFmt(SSnapshotOtherMap, [LMapType, FSetup.MapType]);
  LByte := TWarStreamFields.ReadByte(AStream);
  if Integer(LByte) > Ord(High(TWarLevelResult)) then
    raise EWarException.Create(SWarStreamFieldBad);
  FResult := TWarLevelResult(LByte);
  FObjectivesTime := TWarStreamFields.ReadSingle(AStream);
  LoadLines(AStream);
  FMenu.LoadFrom(AStream);
  FCamera.LoadFrom(AStream);
  FSelecting.LoadFrom(AStream);
  FCommandState.CommandType := TWarStreamFields.ReadInteger(AStream);
  FCommandState.SuppressSelectionOnRelease := TWarStreamFields.ReadBoolean(AStream);
  FCommandState.SuppressMinimapViewportOnRelease := TWarStreamFields.ReadBoolean(AStream);
  FCheats.LoadFrom(AStream);
  LByte := TWarStreamFields.ReadByte(AStream);
  LUnitType := TWarStreamFields.ReadInteger(AStream);
  if Integer(LByte) > Ord(High(TWarMapEditMode)) then
    raise EWarException.Create(SWarStreamFieldBad);
  // the unit type is kept only by the mode that adds units
  FEditing.SetMode(wemAddUnit, LUnitType);
  FEditing.SetMode(TWarMapEditMode(LByte), LUnitType);
  LoadHost(AStream);
  if TWarStreamFields.ReadBoolean(AStream) <> Assigned(FRescue) then
    raise EWarException.Create(SWarStreamFieldBad);
  if Assigned(FRescue) then
    FRescue.LoadFrom(AStream);
  FMap.LoadFrom(AStream);
  LModelData := TWarStreamFields.ReadBytes(AStream, MAX_SAVED_MODEL);
  LModel := TWarModelSnapshot.Create(FBinding.World, FMap.Grid, FSetup.Random as IWarRandomState);
  try
    LModel.Restore(LModelData);
  finally
    LModel.Free;
  end;
  // the units of the map are the model's: the ones of the level just entered are forgotten, not merged
  FMap.Units.Clear;
  FBinding.SyncUnits;
  if Assigned(FPositional) then
    FPositional.SetViewport(FCamera.X, FCamera.Y, FMap.Viewport.Width, FMap.Viewport.Height);
end;

procedure TWarMapScene.RestartMap;
var
  LScene: IWarScene;
begin
  // wmap_createMap of the same level (a custom game keeps its units and its camera) and wg_setNextMap after a second; the
  // setup is the same, so the level is too: its maps are as the first game left them
  LScene := TWarMapScene.Create(FSetup);
  FSetup.Services.Host.SetNextScene(LScene, 1.0);
end;

procedure TWarMapScene.ContinueAfterGameOver;
var
  LRace: TWarRace;
begin
  if FSetup.Level.Info.CustomMap or (FSetup.MapType < WAR_CAMPAIGN_HUMANS_01) or (FSetup.MapType > WAR_CAMPAIGN_ORCS_12) then
  begin
    ReturnToMainMenu;
    Exit;
  end;
  LRace := FMap.Players[0].Race;
  case FResult of
    wlrWin:
      // after the last mission there is no other one: 141 is the custom map and 142 is no level at all
      if FSetup.MapType + 2 > WAR_CAMPAIGN_ORCS_12 then
      begin
        // the ending of the campaign is the port's own, like the introduction: the original has no code for it
        if FSetup.Services.EndingsAfterCampaign and Assigned(FSetup.Services.Cinematics) then
          // no transition: the scene is entered at once and updated after it, so a delay would skip that much of the
          // animation
          FSetup.Services.Host.SetNextScene(FSetup.Services.Scenes.CreateEnding(LRace), 0)
        else
          ReturnToMainMenu;
      end
      else
        FSetup.Services.Host.SetNextScene(FSetup.Services.Scenes.CreateBriefing(LRace, FSetup.MapType + 2), 1.0);
    wlrLose:
      FSetup.Services.Host.SetNextScene(FSetup.Services.Scenes.CreateBriefing(LRace, FSetup.MapType), 1.0);
  else
    // "It shouldn't reach here": the original logs it and stops on an assert
    raise EWarException.CreateFmt(SEndMenuOpen, [Ord(FResult)]);
  end;
end;

procedure TWarMapScene.ReturnToMainMenu;
begin
  FSetup.Services.Host.SetNextScene(FSetup.Services.Scenes.CreateMainMenu, 1.0);
end;

procedure TWarMapScene.QuitGame;
begin
  FSetup.Services.Host.RequestQuit;
end;

function TWarMapScene.CursorOnMap: Integer;
var
  LContext: TWarModelContext;
  LInput: IWarUiInput;
  LMapX: Single;
  LMapY: Single;
  LTileX: Single;
  LTileY: Single;
  LKind: Integer;
  LUnder: Integer;
  LSelected: Integer;
  LUnderEntity: PWarEntity;
  LSelectedEntity: PWarEntity;
  LTile: TWarVec2;
  LUnderUnit: Boolean;
begin
  // updateMapCursor over the map with no command waiting: what is under the mouse and what is selected
  LContext := FBinding.World.Context;
  LInput := FSetup.Services.Input;
  FCamera.ScreenToMap(LInput.PositionX, LInput.PositionY, LMapX, LMapY);
  TWarMapCamera.MapToTile(LMapX, LMapY, LTileX, LTileY);
  LKind := FPicker.Find(LMapX, LMapY, True, True, LUnder);
  if LKind = WAR_ENTITY_NONE then
    Exit(WAR_CURSOR_ARROW);
  LUnderEntity := LContext.Pool.Slots[LUnder];
  LSelected := 0;
  if LContext.Selection.Count > 0 then
    LSelected := LContext.Pool.FindSlot(LContext.Selection[0]);
  if LSelected <> 0 then
  begin
    LSelectedEntity := LContext.Pool.Slots[LSelected];
    if (LSelectedEntity^.UnitData.Player = 0) and TWarUnitClassifier.IsDude(LSelectedEntity^.UnitData.UnitType) then
    begin
      LUnderUnit := LKind = WAR_ENTITY_UNIT;
      if LUnderUnit and (LUnderEntity^.UnitData.UnitType = WAR_UNIT_GOLDMINE) then
      begin
        LTile := TWarUnitGeometry.Tile(LUnderEntity);
        if (not FMap.Fog.AreAllTilesInState(Trunc(LTile.X), Trunc(LTile.Y), LUnderEntity^.UnitData.SizeX,
          LUnderEntity^.UnitData.SizeY, wtsUnknown)) and TWarUnitClassifier.IsWorker(LSelectedEntity^.UnitData.UnitType) then
          Exit(WAR_CURSOR_YELLOW_CROSSHAIR);
      end;
      if (LKind = WAR_ENTITY_FOREST) and (not FMap.Fog.IsTileUnknown(Trunc(LTileX), Trunc(LTileY))) and
        TWarUnitClassifier.IsWorker(LSelectedEntity^.UnitData.UnitType) then
        Exit(WAR_CURSOR_YELLOW_CROSSHAIR);
      if (LKind = WAR_ENTITY_WALL) and (not FMap.Fog.IsTileUnknown(Trunc(LTileX), Trunc(LTileY))) and
        TWarUnitClassifier.IsWarrior(LSelectedEntity^.UnitData.UnitType) and
        LContext.Queries.CanAttack(LSelected, LUnder) then
        Exit(WAR_CURSOR_RED_CROSSHAIR);
      // wu_isFriendlyUnit of what is not a unit is false
      if ((not LUnderUnit) or (LUnderEntity^.UnitData.Player <> 0)) and
        TWarUnitClassifier.IsWarrior(LSelectedEntity^.UnitData.UnitType) and
        LContext.Queries.CanAttack(LSelected, LUnder) then
        Exit(WAR_CURSOR_RED_CROSSHAIR);
    end;
  end;
  if (LKind = WAR_ENTITY_FOREST) or (LKind = WAR_ENTITY_WALL) then
    Result := WAR_CURSOR_ARROW
  else
    Result := WAR_CURSOR_MAGNIFYING_GLASS;
end;

procedure TWarMapScene.UpdateMapCursor;
var
  LInput: IWarUiInput;
  LImui: TWarImui;
  LDirX: Single;
  LDirY: Single;
  LCursor: Integer;
begin
  // updateMapCursor: the cursor follows what the mouse is on
  LInput := FSetup.Services.Input;
  LImui := FSetup.Services.Imui;
  if not FMenu.Playing then
  begin
    LImui.ChangeCursorType(WAR_CURSOR_ARROW);
    Exit;
  end;
  if FSelecting.IsDragging then
  begin
    LImui.ChangeCursorType(WAR_CURSOR_GREEN_CROSSHAIR);
    Exit;
  end;
  if WarRectContains(FPanels.MapPanel, LInput.PositionX, LInput.PositionY) then
  begin
    // a command that waits has its cursor; with none (or one that does not choose) it is what is under the mouse
    LCursor := TWarCommandCursor.OverMap(FCommandState.CommandType);
    if LCursor < 0 then
      LCursor := CursorOnMap;
    LImui.ChangeCursorType(LCursor);
  end
  else if WarRectContains(FPanels.MinimapPanel, LInput.PositionX, LInput.PositionY) then
    LImui.ChangeCursorType(TWarCommandCursor.OverMinimap(FCommandState.CommandType))
  else
  begin
    // at the edge of the screen the arrow points where the map scrolls
    TWarMapCamera.DirFromMousePosition(LInput, FSetup.Services.Host.OriginalWidth, FSetup.Services.Host.OriginalHeight,
      LDirX, LDirY);
    if (LDirX < 0) and (LDirY < 0) then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_UP_LEFT)
    else if (LDirX < 0) and (LDirY > 0) then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_BOTTOM_LEFT)
    else if (LDirX > 0) and (LDirY < 0) then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_UP_RIGHT)
    else if (LDirX > 0) and (LDirY > 0) then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_BOTTOM_RIGHT)
    else if LDirX < 0 then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_LEFT)
    else if LDirX > 0 then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_RIGHT)
    else if LDirY < 0 then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_UP)
    else if LDirY > 0 then
      LImui.ChangeCursorType(WAR_CURSOR_ARROW_BOTTOM)
    else
      LImui.ChangeCursorType(WAR_CURSOR_ARROW);
  end;
end;

procedure TWarMapScene.Render;
begin
  // wmap_renderMap: the cursor of the mouse, the map, then the interface
  UpdateMapCursor;
  FRenderer.RenderPanel;
  RenderMapUi;
end;

end.
