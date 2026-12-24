{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level of Strife                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.StrifeRules;

{$I Doom32.inc}

interface

uses
  doomdata,
  r_defs,
  p_udmf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Engine.Definitions.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   What the loading of a level does only in Strife: the allegiance of the players, the
  ///   spots of the rifts (things 118..127, haleyjd 08/24/10), the fields of BOOM in the
  ///   sectors and the colormaps of the sides; Strife has no count of the items
  /// </summary>
  TStrifeLevelRules = class(TInterfacedObject, ILevelGameRules, ILevelGeometryRules, ILevelThingRules)
  strict private
    FAnimDefs: IEngineAnimDefsLoader;
    FRandom: IGameRandom;
  public
    /// <param name="ARandom">Gives the seed of the random monsters that PrintLoading shows</param>
    /// <summary>
    ///   Creates the Strife level rules with the animation definitions loader and the random generator; raises if
    ///   either is missing.
    /// </summary>
    constructor Create(const AAnimDefs: IEngineAnimDefsLoader; const ARandom: IGameRandom);
    // ILevelGameRules
    /// <summary>
    ///   Initializes switch lists, picture animations and flat/texture animation definitions at game startup.
    /// </summary>
    procedure InitializeData;
    /// <summary>Releases the animation definitions loaded at startup when the engine shuts down.</summary>
    procedure ShutDownData;
    /// <summary>Always False: Strife does not record player footsteps for monster sound propagation.</summary>
    function TracesSteps: Boolean;
    /// <summary>
    ///   Returns the Strife map lump name for the map number; the episode is ignored because Strife maps are numbered
    ///   only.
    /// </summary>
    function MapName(AEpisode, AMap: Integer): string;
    /// <summary>
    ///   Prints the loading banner with the lump name and, when random monsters are on, the random monsters seed.
    /// </summary>
    procedure PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
    /// <summary>
    ///   Clears the level totals and resets each player's allegiance (to the player number), kill count and last breath
    ///   counter.
    /// </summary>
    procedure ResetStatistics;
    /// <summary>Resets the polyobject count and polyobject blockmap before a new level is loaded.</summary>
    procedure ClearLevelData;
    /// <summary>Hook called after the blockmap is loaded; Strife has nothing to do here.</summary>
    procedure AfterBlockmap;
    /// <summary>Hook called after the BSP nodes are loaded; Strife has nothing to do here.</summary>
    procedure AfterNodes(AMapLump: Integer);
    /// <summary>Hook called before the map things are loaded; Strife has nothing to do here.</summary>
    procedure BeforeThings;
    /// <summary>Hook called after the map things are loaded; Strife has nothing to do here.</summary>
    procedure AfterThings;
    /// <summary>Hook called before the deathmatch players are spawned; Strife has nothing to do here.</summary>
    procedure BeforeDeathmatchSpawn;
    /// <summary>Clears the player's mobj and spawns the player at a deathmatch start.</summary>
    procedure SpawnDeathmatchPlayer(APlayer: Integer);
    /// <summary>Hook called after the deathmatch players are spawned; Strife has nothing to do here.</summary>
    procedure AfterDeathmatchSpawn;
    /// <summary>Hook called after the level specials are set up; Strife has nothing to do here.</summary>
    procedure AfterSpecials;
    /// <summary>Runs the final step of level setup by initializing the lightning effect.</summary>
    procedure AfterLevel;
    // ILevelGeometryRules
    /// <summary>
    ///   Sets the extra sector fields to their defaults (lightning level, touching list, stair locking links, offsets)
    ///   when a sector is loaded.
    /// </summary>
    procedure InitializeSector(ASector: Psector_t);
    /// <summary>Reads the texture names of a map sidedef into the runtime side, handling colormap lines.</summary>
    procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
    /// <summary>Hook to repair the raw linedef lump after loading; Strife applies no fixes.</summary>
    procedure FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
    /// <summary>
    ///   Copies the line tag from the map linedef into the runtime line; Strife has no extra line arguments.
    /// </summary>
    procedure ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
    /// <summary>Hook called before lines are grouped into sectors; Strife has nothing to do here.</summary>
    procedure BeforeGroupLines;
    /// <summary>Flags the lines that are drawn as transparent mid-textures.</summary>
    procedure MarkTransparentLines;
    /// <summary>Always True: Strife uses the engine's internal block coordinates for the blockmap.</summary>
    function UsesInternalBlockCoordinates: Boolean;
    /// <summary>Applies the colormap lines to their sectors once lines are grouped.</summary>
    procedure AfterGroupLines;
    // ILevelThingRules
    /// <summary>
    ///   Spawns a map thing: rift markers are stored as rift spots, mystery 90xx things are ignored, and valid things
    ///   are spawned normally.
    /// </summary>
    procedure SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
    /// <summary>Hook called after all map things are spawned; Strife has nothing to do here.</summary>
    procedure AfterMapThingsSpawned;
    /// <summary>Hook called after the things lump is loaded; Strife has nothing to do here.</summary>
    procedure AfterThingsLoaded;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  p_tick,
  g_game,
  p_mobj_h,
  p_mobj,
  p_setup,
  udmf_spec,
  DelphiDoom.Engine.World.SpecRules,
  DelphiDoom.Engine.World.SwitchRules,
  po_man,
  DelphiDoom.Engine.Level.TransparentLines,
  DelphiDoom.Engine.Level.ColormapLines;

const
  // haleyjd 08/24/2010: the things that mark the spots of the rifts
  FIRST_RIFT_THING = 118;
  LAST_RIFT_THING = 127;
  // STRIFE-TODO: mystery array of 90xx objects
  FIRST_MYSTERY_THING = 9001;
  LAST_MYSTERY_THING = 9010;

{ TStrifeLevelRules }

constructor TStrifeLevelRules.Create(const AAnimDefs: IEngineAnimDefsLoader;
  const ARandom: IGameRandom);
begin
  inherited Create;
  if not Assigned(AAnimDefs) then
    raise EArgumentNilException.Create('AAnimDefs');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  FAnimDefs := AAnimDefs;
  FRandom := ARandom;
end;

procedure TStrifeLevelRules.InitializeData;
begin
  TSwitchRoutines.P_InitSwitchList;
  TSpecRoutines.P_InitPicAnims;
  FAnimDefs.Load; // Init flat and texture animations
end;

procedure TStrifeLevelRules.ShutDownData;
begin
  FAnimDefs.Release;
end;

function TStrifeLevelRules.TracesSteps: Boolean;
begin
  Result := False;
end;

function TStrifeLevelRules.MapName(AEpisode, AMap: Integer): string;
begin
  Result := TSetupBaseRoutines.P_GetMapName(AMap);
end;

procedure TStrifeLevelRules.PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
begin
  TDelphiRoutines.printf(#13#10'-------------'#13#10);
  TDelphiRoutines.printf('Loading %s'#13#10, [ALumpName]);
  if TMobjOptionsData.spawnrandommonsters then
    TDelphiRoutines.printf(' Random monsters seed=%d'#13#10, [FRandom.SystemSeed]);
end;

procedure TStrifeLevelRules.ResetStatistics;
var
  LPlayer: Integer;
begin
  TTickRoutines.P_World.Totals.Clear;

  for LPlayer := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[LPlayer].allegiance := LPlayer;
    TGameSession.Players[LPlayer].killcount := 0;
    TGameSession.Players[LPlayer].lastbreath := 0;
  end;
end;

procedure TStrifeLevelRules.ClearLevelData;
begin
  TPolyobjRoutines.po_NumPolyobjs := 0;
  TPolyobjRoutines.PolyBlockMap := nil;
end;

procedure TStrifeLevelRules.AfterBlockmap;
begin
end;

procedure TStrifeLevelRules.AfterNodes(AMapLump: Integer);
begin
end;

procedure TStrifeLevelRules.BeforeThings;
begin
end;

procedure TStrifeLevelRules.AfterThings;
begin
end;

procedure TStrifeLevelRules.BeforeDeathmatchSpawn;
begin
end;

procedure TStrifeLevelRules.SpawnDeathmatchPlayer(APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo := nil;
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayer);
end;

procedure TStrifeLevelRules.AfterDeathmatchSpawn;
begin
end;

procedure TStrifeLevelRules.AfterSpecials;
begin
end;

procedure TStrifeLevelRules.AfterLevel;
begin
  // Check if the level is a lightning level
  TUdmfSpecRoutines.P_InitLightning;
end;

procedure TStrifeLevelRules.InitializeSector(ASector: Psector_t);
begin
  ASector.lightninglightlevel := 255; // JVAL: 20220218 - Lightning
  ASector.touching_thinglist := nil;
  ASector.stairlock := 0;
  ASector.nextsec := -1; //jff 2/26/98 add fields to support locking out
  ASector.prevsec := -1; // stair retriggering until build completes
  ASector.floor_xoffs := 0;
  ASector.floor_yoffs := 0;
  ASector.ceiling_xoffs := 0;
  ASector.ceiling_yoffs := 0;
  ASector.heightsec := -1;
  ASector.floorlightsec := -1;   // sector used to get floor lighting
  ASector.topmap := -1;
  ASector.midmap := -1;
  ASector.bottommap := -1;
{$IFDEF OPENGL}
  ASector.floorlightlevel := ASector.lightlevel;
  ASector.ceilinglightlevel := ASector.lightlevel;
{$ENDIF}
  // killough 4/11/98 sector used to get ceiling lighting:
  ASector.ceilinglightsec := -1;
end;

procedure TStrifeLevelRules.ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
begin
  TLevelColormapLines.ReadSideTextures(AMapSide, ASide);
end;

procedure TStrifeLevelRules.FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
begin
end;

procedure TStrifeLevelRules.ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
begin
  ALine.tag := AMapLine.tag;
end;

procedure TStrifeLevelRules.BeforeGroupLines;
begin
end;

procedure TStrifeLevelRules.MarkTransparentLines;
begin
  TLevelTransparentLines.Mark;
end;

function TStrifeLevelRules.UsesInternalBlockCoordinates: Boolean;
begin
  Result := True;
end;

procedure TStrifeLevelRules.AfterGroupLines;
begin
  TLevelColormapLines.ApplyToSectors;
end;

procedure TStrifeLevelRules.SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
var
  LRift: Integer;
begin
  if (AThing._type >= FIRST_RIFT_THING) and (AThing._type <= LAST_RIFT_THING) then
  begin
    // initialize riftSpots
    LRift := AThing._type - FIRST_RIFT_THING;
    AThing._type := 1;
    TSetupBaseRoutines.riftSpots[LRift] := AThing^;
  end
  else if (AThing._type >= FIRST_MYSTERY_THING) and (AThing._type <= LAST_MYSTERY_THING) then
  begin
    // STRIFE-TODO: mystery array of 90xx objects
  end
  else if TSetupBaseRoutines.P_GameValidThing(AThing._type) then // Do spawn all other stuff.
    TMobjBaseRoutines.P_SpawnMapThing(AThing, AExtra);
end;

procedure TStrifeLevelRules.AfterMapThingsSpawned;
begin
end;

procedure TStrifeLevelRules.AfterThingsLoaded;
begin
end;

end.
