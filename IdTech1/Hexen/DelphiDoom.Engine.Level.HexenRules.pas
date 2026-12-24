{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level of Hexen                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.HexenRules;

{$I Doom32.inc}

interface

uses
  doomdata,
  r_defs,
  p_udmf,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   What the loading of a level does only in Hexen: MAPINFO, the animations of p_anim and
  ///   the lava, the arguments of the lines, the sound sequences of the sectors, the list of the
  ///   thing ids, the corpses, the starts of a deathmatch and its timer, the fade table of the
  ///   map. Hexen has no polyobject reset, no ANIMDEFS of IdTech1\Definitions, no special 260
  /// </summary>
  THexenLevelRules = class(TInterfacedObject, ILevelGameRules, ILevelGeometryRules, ILevelThingRules)
  strict private
    FCommandLine: ICommandLine;
  public
    /// <param name="ACommandLine">Where the deathmatch timer (-timer) is looked for</param>
    /// <summary>Creates the Hexen level rules with the command line used to read the -timer parameter</summary>
    constructor Create(const ACommandLine: ICommandLine);
    // ILevelGameRules
    /// <summary>
    ///   Initializes MAPINFO, the switch list, the animations, flat and texture animations and the lava specials at
    ///   game start
    /// </summary>
    procedure InitializeData;
    /// <summary>Releases the animation data of Hexen when the game shuts down</summary>
    procedure ShutDownData;
    /// <summary>Always False: Hexen does not print the step-by-step trace while loading a level</summary>
    function TracesSteps: Boolean;
    /// <summary>Returns the map lump name from the map number only; Hexen has no episodes</summary>
    function MapName(AEpisode, AMap: Integer): string;
    /// <summary>Prints a separator and the line 'Loading lump (MAPINFO description)' to the console log</summary>
    procedure PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
    /// <summary>
    ///   Clears the world totals, max frags, sets par time to 180 and zeroes kill, secret and item counts of every
    ///   player
    /// </summary>
    procedure ResetStatistics;
    /// <summary>No-op: Hexen has no extra per-level data to clear before loading a map</summary>
    procedure ClearLevelData;
    /// <summary>No-op: Hexen does nothing after the blockmap is loaded</summary>
    procedure AfterBlockmap;
    /// <summary>No-op: Hexen does nothing after the BSP nodes of the map lump are loaded</summary>
    procedure AfterNodes(AMapLump: Integer);
    /// <summary>No-op: Hexen does nothing before the things of the map are loaded</summary>
    procedure BeforeThings;
    /// <summary>No-op: Hexen does nothing right after the things are read</summary>
    procedure AfterThings;
    /// <summary>Resets the deathmatch game timer to zero before the deathmatch players are spawned</summary>
    procedure BeforeDeathmatchSpawn;
    /// <summary>
    ///   Spawns a temporary fighter mobj for the player, runs the deathmatch start selection and removes the temporary
    ///   mobj
    /// </summary>
    procedure SpawnDeathmatchPlayer(APlayer: Integer);
    /// <summary>
    ///   Sets the deathmatch timer from the -timer command line argument, converted from minutes to tics
    /// </summary>
    procedure AfterDeathmatchSpawn;
    /// <summary>Switches the colormap to the fade table defined by MAPINFO for the current map</summary>
    procedure AfterSpecials;
    /// <summary>
    ///   Initializes the lightning effect and stops all sounds and sound sequences when a level has been set up
    /// </summary>
    procedure AfterLevel;
    // ILevelGeometryRules
    /// <summary>Gives a new sector the default sound sequence type SEQTYPE_STONE</summary>
    procedure InitializeSector(ASector: Psector_t);
    /// <summary>Resolves the top, bottom and middle texture names of a map sidedef to texture numbers</summary>
    procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
    /// <summary>No-op: the Hexen linedefs need no fix-up after loading</summary>
    procedure FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
    /// <summary>Copies the five special arguments (arg1 to arg5) of the map linedef into the runtime line</summary>
    procedure ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
    /// <summary>No-op: Hexen does nothing before the lines are grouped into sectors</summary>
    procedure BeforeGroupLines;
    /// <summary>No-op: Hexen does not mark transparent lines</summary>
    procedure MarkTransparentLines;
    /// <summary>Always True: the Hexen line bounding boxes use the internal block coordinates</summary>
    function UsesInternalBlockCoordinates: Boolean;
    /// <summary>No-op: Hexen does nothing after the lines are grouped into sectors</summary>
    procedure AfterGroupLines;
    // ILevelThingRules
    /// <summary>Spawns the map thing only if its type is valid for Hexen in the current game mode</summary>
    procedure SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
    /// <summary>
    ///   Builds the thing id (TID) list and initializes the creature corpse queue without scanning for corpses
    /// </summary>
    procedure AfterMapThingsSpawned;
    /// <summary>In deathmatch, raises an error when more players are in the game than deathmatch starts exist</summary>
    procedure AfterThingsLoaded;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  g_game,
  i_system,
  info_h,
  m_fixed,
  p_mobj_h,
  p_mobj,
  p_tick,
  p_setup,
  DelphiDoom.Engine.World.SpecRules,
  DelphiDoom.Engine.World.SwitchRules,
  DelphiDoom.Engine.World.EnemyRules,
  p_mapinfo,
  p_anim,
  r_data,
  s_sound,
  s_sndseq,
  w_wad;

{ THexenLevelRules }

constructor THexenLevelRules.Create(const ACommandLine: ICommandLine);
begin
  inherited Create;
  if not Assigned(ACommandLine) then
    raise EArgumentNilException.Create('ACommandLine');
  FCommandLine := ACommandLine;
end;

procedure THexenLevelRules.InitializeData;
begin
  TMapInfoRoutines.P_InitMapInfo;
  TSwitchRoutines.P_InitSwitchList;
  THexenAnimationRoutines.P_InitAnimations;
  THexenAnimationRoutines.P_InitFTAnims; // Init flat and texture animations
  TSpecRoutines.P_InitLava;
end;

procedure THexenLevelRules.ShutDownData;
begin
  THexenAnimationRoutines.P_ShutDownAnimations;
end;

function THexenLevelRules.TracesSteps: Boolean;
begin
  Result := False;
end;

function THexenLevelRules.MapName(AEpisode, AMap: Integer): string;
begin
  Result := TSetupBaseRoutines.P_GetMapName(AMap);
end;

procedure THexenLevelRules.PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
begin
  TConsolePrinter.Printf(#13#10'-----------------------'#13#10);
  TConsolePrinter.Printf('Loading %s (%s)'#13#10, [ALumpName, TMapInfoRoutines.P_GetMapDescName(AMap)]);
end;

procedure THexenLevelRules.ResetStatistics;
var
  LPlayer: Integer;
begin
  TTickRoutines.P_World.Totals.Clear;

  TGameSession.WmInfo.maxfrags := 0;
  TGameSession.WmInfo.partime := 180;

  for LPlayer := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[LPlayer].killcount := 0;
    TGameSession.Players[LPlayer].secretcount := 0;
    TGameSession.Players[LPlayer].itemcount := 0;
  end;
end;

procedure THexenLevelRules.ClearLevelData;
begin
end;

procedure THexenLevelRules.AfterBlockmap;
begin
end;

procedure THexenLevelRules.AfterNodes(AMapLump: Integer);
begin
end;

procedure THexenLevelRules.BeforeThings;
begin
end;

procedure THexenLevelRules.AfterThings;
begin
end;

procedure THexenLevelRules.BeforeDeathmatchSpawn;
begin
  TTickState.TimerGame := 0;
end;

procedure THexenLevelRules.SpawnDeathmatchPlayer(APlayer: Integer);
var
  LMobj: Pmobj_t;
begin
  // a body at the start of the player while the random start is chosen
  LMobj := TMobjBaseRoutines.P_SpawnMobj(TSetupBaseRoutines.playerstarts[0][APlayer].x * FRACUNIT, TSetupBaseRoutines.playerstarts[0][APlayer].y * FRACUNIT, 0,
    Ord(MT_PLAYER_FIGHTER));
  TGameSession.Players[APlayer].mo := LMobj;
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayer);
  TMobjBaseRoutines.P_RemoveMobj(LMobj);
end;

procedure THexenLevelRules.AfterDeathmatchSpawn;
var
  LParameter: Integer;
begin
  LParameter := FCommandLine.IndexOf('-timer');
  if (LParameter > 0) and (LParameter < FCommandLine.Count - 1) then
    TTickState.TimerGame := TDelphiRoutines.atoi(FCommandLine[LParameter + 1]) * TICRATE * 60;
end;

procedure THexenLevelRules.AfterSpecials;
begin
  TRendererData.R_ChangeColormap(TWadRoutines.W_GetNameForNum(TMapInfoRoutines.P_GetMapFadeTable(TGameSession.GameMap)));
end;

procedure THexenLevelRules.AfterLevel;
begin
  // Check if the level is a lightning level
  THexenAnimationRoutines.P_InitLightning;
  TSoundRoutines.S_StopAllSounds;
  TSoundSequenceRoutines.S_StopAllSequences;
end;

procedure THexenLevelRules.InitializeSector(ASector: Psector_t);
begin
  ASector.seqType := SEQTYPE_STONE; // default seqType
end;

procedure THexenLevelRules.ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
begin
  ASide.toptexture := TRendererData.R_TextureNumForName(string(AMapSide.toptexture));
  ASide.bottomtexture := TRendererData.R_TextureNumForName(string(AMapSide.bottomtexture));
  ASide.midtexture := TRendererData.R_TextureNumForName(string(AMapSide.midtexture));
end;

procedure THexenLevelRules.FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
begin
end;

procedure THexenLevelRules.ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
begin
  ALine.arg1 := AMapLine.arg1;
  ALine.arg2 := AMapLine.arg2;
  ALine.arg3 := AMapLine.arg3;
  ALine.arg4 := AMapLine.arg4;
  ALine.arg5 := AMapLine.arg5;
end;

procedure THexenLevelRules.BeforeGroupLines;
begin
end;

procedure THexenLevelRules.MarkTransparentLines;
begin
end;

function THexenLevelRules.UsesInternalBlockCoordinates: Boolean;
begin
  Result := True;
end;

procedure THexenLevelRules.AfterGroupLines;
begin
end;

procedure THexenLevelRules.SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
begin
  if TSetupBaseRoutines.P_GameValidThing(AThing._type) then // Do spawn all other stuff.
    TMobjBaseRoutines.P_SpawnMapThing(AThing, AExtra);
end;

procedure THexenLevelRules.AfterMapThingsSpawned;
begin
  TMobjBaseRoutines.P_CreateTIDList;
  THexenMonsterActions.P_InitCreatureCorpseQueue(False); // false = do NOT scan for corpses
end;

procedure THexenLevelRules.AfterThingsLoaded;
var
  LPlayer: Integer;
  LPlayerCount: Integer;
begin
  if TGameSession.DeathMatch = 0 then
    Exit;

  LPlayerCount := 0;
  for LPlayer := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LPlayer] then
      Inc(LPlayerCount);

  if TSetupBaseRoutines.deathmatch_p < LPlayerCount then
    I_Error('P_LoadThings(): Player count (%d) exceeds deathmatch spots (%d)', [LPlayerCount, TSetupBaseRoutines.deathmatch_p]);
end;

end.
