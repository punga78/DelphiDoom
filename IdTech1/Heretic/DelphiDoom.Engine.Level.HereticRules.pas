{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level of Heretic                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.HereticRules;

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
  ///   What the loading of a level does only in Heretic: the title of the map, the ambient
  ///   sounds, the monsters and the weapons placed in the map, the textures of the sides
  ///   without colormaps
  /// </summary>
  THereticLevelRules = class(TInterfacedObject, ILevelGameRules, ILevelGeometryRules, ILevelThingRules)
  strict private
    FAnimDefs: IEngineAnimDefsLoader;
    FRandom: IGameRandom;
  public
    /// <param name="ARandom">Gives the seed of the random monsters that PrintLoading shows</param>
    /// <summary>
    ///   Builds the Heretic level rules from the animation definitions loader and the random number source; both are
    ///   required.
    /// </summary>
    constructor Create(const AAnimDefs: IEngineAnimDefsLoader; const ARandom: IGameRandom);
    // ILevelGameRules
    /// <summary>
    ///   Initializes the switch list and picture animations, then loads the ANIMDEFS flat and texture animations;
    ///   called when level data is set up.
    /// </summary>
    procedure InitializeData;
    /// <summary>Releases the animation definitions loaded by InitializeData when the level data is shut down.</summary>
    procedure ShutDownData;
    /// <summary>Tells that Heretic does not trace player steps while loading a level: always False.</summary>
    function TracesSteps: Boolean;
    /// <summary>
    ///   Returns the lump name of the map for the given episode and map number using the Heretic naming scheme.
    /// </summary>
    function MapName(AEpisode, AMap: Integer): string;
    /// <summary>
    ///   Prints the loading banner with the lump name and map title, plus the random monsters seed when random monster
    ///   spawning is on.
    /// </summary>
    procedure PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
    /// <summary>
    ///   Clears the level totals, the intermission frag limit and par time (180), and every player's kill, item and
    ///   secret counters before loading a map.
    /// </summary>
    procedure ResetStatistics;
    /// <summary>
    ///   Resets the polyobject count and polyobject blockmap, which Heretic owns, before a new level is loaded.
    /// </summary>
    procedure ClearLevelData;
    /// <summary>Hook called after the blockmap is loaded; Heretic needs no extra work here.</summary>
    procedure AfterBlockmap;
    /// <summary>Hook called after the BSP nodes of the map lump are loaded; Heretic needs no extra work here.</summary>
    procedure AfterNodes(AMapLump: Integer);
    /// <summary>
    ///   Called before map things are spawned: initializes ambient sounds and the monster and weapon tables for the
    ///   level.
    /// </summary>
    procedure BeforeThings;
    /// <summary>Called after the map things are processed: closes the weapon tables opened by BeforeThings.</summary>
    procedure AfterThings;
    /// <summary>Hook called before deathmatch starts are used; Heretic needs no extra work here.</summary>
    procedure BeforeDeathmatchSpawn;
    /// <summary>Clears the player's mobj reference and spawns the player at a deathmatch start.</summary>
    procedure SpawnDeathmatchPlayer(APlayer: Integer);
    /// <summary>Hook called after deathmatch players are spawned; Heretic needs no extra work here.</summary>
    procedure AfterDeathmatchSpawn;
    /// <summary>Hook called after sector and line specials are spawned; Heretic needs no extra work here.</summary>
    procedure AfterSpecials;
    /// <summary>Called once the level is fully loaded: initializes the lightning effect.</summary>
    procedure AfterLevel;
    // ILevelGeometryRules
    /// <summary>Gives a freshly loaded sector the maximum lightning light level (255).</summary>
    procedure InitializeSector(ASector: Psector_t);
    /// <summary>
    ///   Resolves the top, bottom and middle texture names of a map sidedef into texture numbers on the runtime side.
    /// </summary>
    procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
    /// <summary>Hook for patching raw linedef data after loading; Heretic applies no fixes.</summary>
    procedure FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
    /// <summary>Copies the map linedef tag to the runtime line; Heretic has no linedef arguments.</summary>
    procedure ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
    /// <summary>Hook called before lines are grouped into sectors; Heretic needs no extra work here.</summary>
    procedure BeforeGroupLines;
    /// <summary>
    ///   Marks the lines that have transparent middle textures through the shared level transparent line marker.
    /// </summary>
    procedure MarkTransparentLines;
    /// <summary>Tells that Heretic keeps its blockmap in internal block coordinates: always True.</summary>
    function UsesInternalBlockCoordinates: Boolean;
    /// <summary>Hook called after lines are grouped into sectors; Heretic needs no extra work here.</summary>
    procedure AfterGroupLines;
    // ILevelThingRules
    /// <summary>
    ///   Spawns a map thing only when its type is valid for Heretic, delegating to the common map thing spawner.
    /// </summary>
    procedure SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
    /// <summary>Hook called after all map things are spawned; Heretic needs no extra work here.</summary>
    procedure AfterMapThingsSpawned;
    /// <summary>Hook called after the things lump is loaded; Heretic needs no extra work here.</summary>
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
  p_ambient,
  DelphiDoom.Engine.World.EnemyRules,
  DelphiDoom.Engine.World.PspriteRules,
  po_man,
  r_data,
  DelphiDoom.Engine.Level.TransparentLines;

{ THereticLevelRules }

constructor THereticLevelRules.Create(const AAnimDefs: IEngineAnimDefsLoader;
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

procedure THereticLevelRules.InitializeData;
begin
  TSwitchRoutines.P_InitSwitchList;
  TSpecRoutines.P_InitPicAnims;
  FAnimDefs.Load; // Init flat and texture animations
end;

procedure THereticLevelRules.ShutDownData;
begin
  FAnimDefs.Release;
end;

function THereticLevelRules.TracesSteps: Boolean;
begin
  Result := False;
end;

function THereticLevelRules.MapName(AEpisode, AMap: Integer): string;
begin
  Result := TSetupBaseRoutines.P_GetMapName(AEpisode, AMap);
end;

procedure THereticLevelRules.PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
begin
  TConsolePrinter.Printf(#13#10'-------------'#13#10);
  TConsolePrinter.Printf('Loading %s (%s)'#13#10, [ALumpName, TSetupBaseRoutines.P_GetMapTitle(AEpisode, AMap)]);
  if TMobjOptionsData.spawnrandommonsters then
    TConsolePrinter.Printf(' Random monsters seed=%d'#13#10, [FRandom.SystemSeed]);
end;

procedure THereticLevelRules.ResetStatistics;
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

procedure THereticLevelRules.ClearLevelData;
begin
  TPolyobjRoutines.po_NumPolyobjs := 0;
  TPolyobjRoutines.PolyBlockMap := nil;
end;

procedure THereticLevelRules.AfterBlockmap;
begin
end;

procedure THereticLevelRules.AfterNodes(AMapLump: Integer);
begin
end;

procedure THereticLevelRules.BeforeThings;
begin
  TAmbientSoundRoutines.P_InitAmbientSound;
  THereticMonsterActions.P_InitMonsters;
  THereticWeaponActions.P_OpenWeapons;
end;

procedure THereticLevelRules.AfterThings;
begin
  THereticWeaponActions.P_CloseWeapons;
end;

procedure THereticLevelRules.BeforeDeathmatchSpawn;
begin
end;

procedure THereticLevelRules.SpawnDeathmatchPlayer(APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo := nil;
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayer);
end;

procedure THereticLevelRules.AfterDeathmatchSpawn;
begin
end;

procedure THereticLevelRules.AfterSpecials;
begin
end;

procedure THereticLevelRules.AfterLevel;
begin
  // Check if the level is a lightning level
  TUdmfSpecRoutines.P_InitLightning;
end;

procedure THereticLevelRules.InitializeSector(ASector: Psector_t);
begin
  ASector.lightninglightlevel := 255; // JVAL: 20220218 - Lightning
end;

procedure THereticLevelRules.ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
begin
  ASide.toptexture := TRendererData.R_TextureNumForName(string(AMapSide.toptexture));
  ASide.bottomtexture := TRendererData.R_TextureNumForName(string(AMapSide.bottomtexture));
  ASide.midtexture := TRendererData.R_TextureNumForName(string(AMapSide.midtexture));
end;

procedure THereticLevelRules.FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
begin
end;

procedure THereticLevelRules.ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
begin
  ALine.tag := AMapLine.tag;
end;

procedure THereticLevelRules.BeforeGroupLines;
begin
end;

procedure THereticLevelRules.MarkTransparentLines;
begin
  TLevelTransparentLines.Mark;
end;

function THereticLevelRules.UsesInternalBlockCoordinates: Boolean;
begin
  Result := True;
end;

procedure THereticLevelRules.AfterGroupLines;
begin
end;

procedure THereticLevelRules.SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
begin
  if TSetupBaseRoutines.P_GameValidThing(AThing._type) then // Do spawn all other stuff.
    TMobjBaseRoutines.P_SpawnMapThing(AThing, AExtra);
end;

procedure THereticLevelRules.AfterMapThingsSpawned;
begin
end;

procedure THereticLevelRules.AfterThingsLoaded;
begin
end;

end.
