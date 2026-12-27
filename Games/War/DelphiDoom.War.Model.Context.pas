{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what the model works on                           }
{                                                                              }
{  Port of war1 (acoto87/war1), the parts of WarContext and WarMap that the    }
{  entities and their states use, (c) 2019 Alejandro Coto Gutierrez, zlib      }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Context;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Sound.Intf,
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Stats.Types, DelphiDoom.War.Model.Intf,
  DelphiDoom.War.Model.Combat.Intf, DelphiDoom.War.CombatEvents.Intf, DelphiDoom.War.CombatServices.Intf,
  DelphiDoom.War.Model.EntityPool,
  DelphiDoom.War.Model.StateStorage, DelphiDoom.War.Model.GatherWorld, DelphiDoom.War.Model.Construction.Intf,
  DelphiDoom.War.OccupancyProbe.Intf,
  DelphiDoom.War.Model.Walls, DelphiDoom.War.Autotile.Ruins, DelphiDoom.War.Autotile.Line,
  DelphiDoom.War.Model.Selection, DelphiDoom.War.Map.Grid, DelphiDoom.War.Map.Fog, DelphiDoom.War.Ai.Intf;

type
  PWarPlayerInfo = ^TWarPlayerInfo;
  PWarGameClock = ^TWarGameClock;

  /// <summary>
  ///   The data and the services that the classes of the model share: no global variable. The pool of the entities and
  ///   the storage of the states belong to the context; the services are interfaces given by whoever builds it
  ///   (TWarModelFactory). The clock is written by the game once per tic
  /// </summary>
  TWarModelContext = class
  strict private
    FPool: TWarEntityPool;
    FStorage: TWarStateStorage;
    FDatabase: IWarDatabase;
    FRandom: IWarRandom;
    FEvents: IWarModelEvents;
    FOccupancy: IWarOccupancy;
    FSteering: IWarMovementSteering;
    FUnitGrid: TWarMapGrid;
    FFogUpdater: IWarFogUpdater;
    FFog: TWarFogOfWar;
    FQueries: IWarUnitQueries;
    FEntities: IWarEntityManager;
    FCombat: IWarCombatServices;
    FCombatEvents: IWarCombatEvents;
    FGather: TWarGatherWorld;
    FConstructionHost: IWarConstructionHost;
    FProbe: IWarOccupancyProbe;
    FWalls: TWarWalls;
    FRuins: TWarRuins;
    FRoads: TWarLine;
    FSelection: TWarSelection;
    FSpellEvents: IWarSpellEvents;
    FViewportTop: Single;
    FInterruptibleCasts: Boolean;
    FSpellStats: array[0..WAR_SPELL_COUNT - 1] of TWarSpellStats;
    FSpellStatsRead: array[0..WAR_SPELL_COUNT - 1] of Boolean;
    FHurryUp: Boolean;
    FRealTime: Double;
    FAiProgress: IWarAiProgress;
    FPlayers: array[0..WAR_MAX_PLAYERS_COUNT - 1] of TWarPlayerInfo;
    FPlayersCount: Integer;
    FUnsignedDirections: Boolean;
    FPortMovement: Boolean;
    FClock: TWarGameClock;
    FSpeeds: array[0..WAR_UNIT_COUNT - 1, 0..2] of Single;
    function GetPlayer(AIndex: Integer): PWarPlayerInfo;
    function GetClock: PWarGameClock;
    procedure SetConstructionHost(const AValue: IWarConstructionHost);
    procedure SetProbe(const AValue: IWarOccupancyProbe);
  public
    /// <summary>Creates the model context over the database, the random source and the events.</summary>
    constructor Create(const ADatabase: IWarDatabase; const ARandom: IWarRandom; const AEvents: IWarModelEvents;
      const AOccupancy: IWarOccupancy);
    destructor Destroy; override;
    /// <summary>Pool of entities.</summary>
    property Pool: TWarEntityPool read FPool;
    /// <summary>Storage of the entity states.</summary>
    property Storage: TWarStateStorage read FStorage;
    /// <summary>Database of unit data.</summary>
    property Database: IWarDatabase read FDatabase;
    /// <summary>Random source.</summary>
    property Random: IWarRandom read FRandom;
    /// <summary>Receiver of model events.</summary>
    property Events: IWarModelEvents read FEvents;
    /// <summary>Tile occupancy.</summary>
    property Occupancy: IWarOccupancy read FOccupancy;
    /// <summary>
    ///   The flow fields and the avoidance between units (TWarFlowSteering); nil (the default) means that the units go
    ///   straight to their next waypoint
    /// </summary>
    property Steering: IWarMovementSteering read FSteering write FSteering;
    /// <summary>
    ///   wgrid_build's grid (map->grid): the units by cell of 4 x 4 tiles, rebuilt once per tic after the states. Given by
    ///   the combat services that build it; not owned. The avoidance reads it during the states, so it is the grid of the
    ///   tic before. nil while nobody builds it (the avoidance then sees no neighbor)
    /// </summary>
    property UnitGrid: TWarMapGrid read FUnitGrid write FUnitGrid;
    /// <summary>
    ///   updateFoW and determineFoWTypes at the end of the tic (TWarFogRevealer over the fog of the map); nil (the default)
    ///   and the fog is not updated
    /// </summary>
    property FogUpdater: IWarFogUpdater read FFogUpdater write FFogUpdater;
    /// <summary>
    ///   map->tiles seen from the model: what the player knows. Not owned; nil (the default) means that every tile is known.
    ///   Where a rule of the original asks wmap_isTileUnknown (we_checkRectToBuild: nothing can be built on a tile that was
    ///   never seen) the model reads it here
    /// </summary>
    property Fog: TWarFogOfWar read FFog write FFog;
    /// <summary>Questions about the units and the creation of units: given by the factory once the model is built</summary>
    property Queries: IWarUnitQueries read FQueries write FQueries;
    /// <summary>Entity manager.</summary>
    property Entities: IWarEntityManager read FEntities write FEntities;
    /// <summary>The blows and the projectiles (given by the registration of the attack states); nil if none</summary>
    property Combat: IWarCombatServices read FCombat write FCombat;
    /// <summary>Sounds and explosions of the combat; nil if nobody listens</summary>
    property CombatEvents: IWarCombatEvents read FCombatEvents write FCombatEvents;
    /// <summary>
    ///   The grid, the forests and the sounds that the gatherers use; given by the game after the model is built, not owned.
    ///   nil (the default) and the states of the gatherers raise EWarException when they need it
    /// </summary>
    property Gather: TWarGatherWorld read FGather write FGather;
    /// <summary>The same, EWarException if the game did not give it</summary>
    function RequireGather: TWarGatherWorld;
    /// <summary>
    ///   Images, sounds and fog for building and training (a host that does nothing until the game gives its own). Nil
    ///   gives the default again
    /// </summary>
    property ConstructionHost: IWarConstructionHost read FConstructionHost write SetConstructionHost;
    /// <summary>
    ///   Which tile is free and where the nearest free one is (wpath_isEmpty, wpath_findEmptyTile). The factory takes it from
    ///   the occupancy when that can answer; otherwise every tile is free. Nil gives the default again
    /// </summary>
    property Probe: IWarOccupancyProbe read FProbe write SetProbe;
    /// <summary>The wall of the map (map->editing.wall); owned by the context</summary>
    property Walls: TWarWalls read FWalls;
    /// <summary>The ruins that the buildings that collapsed leave (map->editing.ruin); owned by the context</summary>
    property Ruins: TWarRuins read FRuins;
    /// <summary>The road of the map (map->editing.road: the pieces that the town hall builds); owned by the context</summary>
    property Roads: TWarLine read FRoads;
    /// <summary>The selected entities and the selection groups (map->selectedEntities, map->selectionGroups); owned by the context</summary>
    property Selection: TWarSelection read FSelection;
    /// <summary>The sounds of the spells; nil if nobody listens</summary>
    property SpellEvents: IWarSpellEvents read FSpellEvents write FSpellEvents;
    /// <summary>
    ///   map->camera.viewport.y: the top of what the player sees, in pixels of the map. Defect of the original kept: the
    ///   fire of a rain of fire starts from above the top of the view, so where the camera is changes how long it falls
    /// </summary>
    property ViewportTop: Single read FViewportTop write FViewportTop;
    /// <summary>
    ///   Defect of the original kept by default (False): a unit that is casting a spell accepts no order, because the
    ///   function that says when a cast can be interrupted (wst_canInterruptCast) is never registered. True applies that
    ///   function: any order interrupts a cast, and a rain of fire is not interrupted by what the unit decides by itself
    /// </summary>
    property InterruptibleCasts: Boolean read FInterruptibleCasts write FInterruptibleCasts;
    /// <summary>map->hurryUp, the cheat that makes buildings, units and upgrades 100 times faster</summary>
    property HurryUp: Boolean read FHurryUp write FHurryUp;
    /// <summary>
    ///   context->realTime (seconds): the wall clock of the game, which the sleeps of the computer player wait on (the clock of
    ///   the game does not move while paused and the hurry up cheat does not shorten them). The game writes it once per tic
    /// </summary>
    property RealTime: Double read FRealTime write FRealTime;
    /// <summary>
    ///   Who is told that a training ordered by a computer request has been paid (wai_applyUnitRequestProgress); nil when
    ///   nobody plays the computer: the training states then keep no request
    /// </summary>
    property AiProgress: IWarAiProgress read FAiProgress write FAiProgress;
    /// <summary>The player 0..4 (the original keeps them in the map); EWarException outside</summary>
    property Players[AIndex: Integer]: PWarPlayerInfo read GetPlayer;
    /// <summary>Number of players.</summary>
    property PlayersCount: Integer read FPlayersCount write FPlayersCount;
    /// <summary>
    ///   The speed of a unit type at a level of speed (pixels per second); 0 for a type without statistics (the original stops on an assert).
    ///   A level above 2 (the original reads past the array) is the level 2. Read from the database once, at creation
    /// </summary>
    function UnitSpeed(AUnitType, ALevel: Integer): Single;
    /// <summary>
    ///   wu_getSpellStats, read from the database the first time a spell is asked for (a unit that casts asks at every
    ///   tic: no call to an interface there after the first). EWarException for a type that is not a spell (the original stops on an assert)
    /// </summary>
    function SpellStats(ASpellType: Integer): TWarSpellStats;
    /// <summary>
    ///   The directions of the original are an enum: the game written for MSVC (signed) turns from North to North West, the same C built with gcc (unsigned) turns
    ///   from North to North, because a negative step wraps around. False (the default) is the first; the golden of parity was made with gcc and sets True
    /// </summary>
    property UnsignedDirections: Boolean read FUnsignedDirections write FUnsignedDirections;
    /// <summary>
    ///   Rules of the port for the movement (issue 253), off by default as the C (the golden files of parity):
    ///   (1) a unit that moves with its center on a static tile (a building, a tree, a unit that stands), where the
    ///   flow field has no direction, goes to the neighbor tile with the cheapest way to the goal instead of straight
    ///   to its waypoint (the original keeps every unit out of the tiles of the buildings; the remake has no collision
    ///   with them, and the avoidance stopped such a unit for minutes); (2) the follow of a delivery and of the
    ///   gathering of gold, as the one of the repair, ends after a blocked move if the unit is in range in tiles
    ///   (TWarFollowState.EnoughInRange: the avoidance kept workers a pixel farther than the distance of the follow,
    ///   beside the hall or the mine, for minutes); the follows of an attack or an order stay the C's; (3) a worker that
    ///   is inside a town hall that disappears comes out visible (the original never draws it again); (4) a moving worker
    ///   that the avoidance has kept still for 2 seconds goes to the nearest free tile (TWarStuckEscape)
    /// </summary>
    property PortMovement: Boolean read FPortMovement write FPortMovement;
    /// <summary>The clock: the game writes the time and the length of each tic here</summary>
    property Clock: PWarGameClock read GetClock;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Model.Construction.NullHost;

{ TWarModelContext }

constructor TWarModelContext.Create(const ADatabase: IWarDatabase; const ARandom: IWarRandom;
  const AEvents: IWarModelEvents; const AOccupancy: IWarOccupancy);
var
  LIndex: Integer;
  LLevel: Integer;
  LStats: TWarUnitStatsFull;
begin
  inherited Create;
  FPool := TWarEntityPool.Create;
  FStorage := TWarStateStorage.Create;
  FDatabase := ADatabase;
  FRandom := ARandom;
  FEvents := AEvents;
  FOccupancy := AOccupancy;
  FConstructionHost := TWarNullConstructionHost.Create;
  FProbe := TWarNullOccupancyProbe.Create;
  FWalls := TWarWalls.Create;
  FRuins := TWarRuins.Create;
  FRoads := TWarLine.CreateRoad;
  FSelection := TWarSelection.Create;
  FPlayersCount := WAR_MAX_PLAYERS_COUNT;
  for LIndex := 0 to High(FPlayers) do
    FPlayers[LIndex].Index := Byte(LIndex);
  for LIndex := 0 to WAR_UNIT_COUNT - 1 do
    if ADatabase.TryGetUnitStats(LIndex, LStats) then
      for LLevel := 0 to 2 do
        FSpeeds[LIndex, LLevel] := LStats.Speeds[LLevel];
  FClock.GlobalSpeed := 1.0;
  FClock.GameSpeed := 2;
end;

function TWarModelContext.SpellStats(ASpellType: Integer): TWarSpellStats;
begin
  if (ASpellType < 0) or (ASpellType >= WAR_SPELL_COUNT) then
    raise EWarException.CreateFmt(SWarModelNoSpellStats, [ASpellType]);
  if not FSpellStatsRead[ASpellType] then
  begin
    FSpellStats[ASpellType] := FDatabase.GetSpellStats(ASpellType);
    FSpellStatsRead[ASpellType] := True;
  end;
  Result := FSpellStats[ASpellType];
end;

destructor TWarModelContext.Destroy;
begin
  FSelection.Free;
  FRoads.Free;
  FRuins.Free;
  FWalls.Free;
  FStorage.Free;
  FPool.Free;
  inherited;
end;

function TWarModelContext.UnitSpeed(AUnitType, ALevel: Integer): Single;
begin
  if (AUnitType < 0) or (AUnitType >= WAR_UNIT_COUNT) then
    Exit(0);
  if ALevel > 2 then
    ALevel := 2;
  if ALevel < 0 then
    ALevel := 0;
  Result := FSpeeds[AUnitType, ALevel];
end;

function TWarModelContext.RequireGather: TWarGatherWorld;
begin
  if not Assigned(FGather) then
    raise EWarException.CreateFmt(SWarModelNotRegistered, ['the map of the gatherers (Context.Gather)']);
  Result := FGather;
end;

function TWarModelContext.GetClock: PWarGameClock;
begin
  Result := @FClock;
end;

procedure TWarModelContext.SetConstructionHost(const AValue: IWarConstructionHost);
begin
  if Assigned(AValue) then
    FConstructionHost := AValue
  else
    FConstructionHost := TWarNullConstructionHost.Create;
end;

procedure TWarModelContext.SetProbe(const AValue: IWarOccupancyProbe);
begin
  if Assigned(AValue) then
    FProbe := AValue
  else
    FProbe := TWarNullOccupancyProbe.Create;
end;

function TWarModelContext.GetPlayer(AIndex: Integer): PWarPlayerInfo;
begin
  if (AIndex < 0) or (AIndex >= WAR_MAX_PLAYERS_COUNT) then
    raise EWarException.CreateFmt(SWarModelBadPlayer, [AIndex]);
  Result := @FPlayers[AIndex];
end;

end.
