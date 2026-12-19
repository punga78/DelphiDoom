{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.Loader;

{$I Doom32.inc}

interface

uses
  doomdef,
  DelphiDoom.Console.Intf,
  DelphiDoom.GameState.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MusInfo.Intf,
  DelphiDoom.Nodes.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Level.Intf,
  DelphiDoom.Engine.Level.RendererSteps.Intf;

type
  /// <summary>
  ///   The loading of a level, in the order that most of the steps need: the text map and the
  ///   nodes are prepared, the lumps of the map are read (with the GL nodes, a GWA or the
  ///   nodes of the map), then the lines are grouped, the slopes, the 3d floors and the things
  ///   are set up, the specials spawned and the graphics precached. The composition root gives
  ///   the readers of the lumps, the nodes, the blockmap, the text maps, MUSINFO, the rules
  ///   of the game and what the renderer does. It was P_SetupLevel, P_Init and P_ShutDown of p_setup.pas
  /// </summary>
  TLevelLoader = class(TInterfacedObject, ILevelLoader)
  strict private
    FGame: IGameContext;
    FRules: ILevelGameRules;
    FMap: ILevelMapReader;
    FThings: ILevelThings;
    FNodes: ILevelNodes;
    FBlockmap: ILevelBlockmap;
    FUdmf: ILevelUdmf;
    FMusInfo: IMusInfoLoader;
    FCommands: ICommandRegistry;
    FRandom: IGameRandom;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FRenderer: ILevelRendererSteps;
    procedure Trace(const AStep: string);
    procedure ResetLevel;
    function FindNodes(AMapLump: Integer; const AMapName: string): INodesGwa;
    procedure LoadVertexes(AMapLump: Integer; const AGwa: INodesGwa);
    procedure LoadNodes(AMapLump: Integer; const AGwa: INodesGwa);
    procedure SetupGeometry;
    procedure SpawnThings(AMapLump: Integer);
    procedure SpawnDeathmatchPlayers;
    procedure FinishLevel;
  public
    /// <summary>
    ///   AGame says when the steps are printed (-devparm); ARules is the class of the game;
    ///   ACommands gets the console commands of the level; ARandom gives the seed of the
    ///   random monsters; ALumps finds the label of the map and reloads the development maps,
    ///   AZone frees the memory of the previous level; ARenderer is what the renderer of the
    ///   program does while the level is loaded
    /// </summary>
    constructor Create(const AGame: IGameContext; const ARules: ILevelGameRules;
      const AMap: ILevelMapReader; const AThings: ILevelThings; const ANodes: ILevelNodes;
      const ABlockmap: ILevelBlockmap; const AUdmf: ILevelUdmf; const AMusInfo: IMusInfoLoader;
      const ACommands: ICommandRegistry; const ARandom: IGameRandom;
      const ALumps: IEngineLumps; const AZone: IZoneAllocator;
      const ARenderer: ILevelRendererSteps);
    /// <summary>The data of the play loop read once at the start (P_Init)</summary>
    procedure Initialize;
    /// <summary>Frees what Initialize made (P_ShutDown)</summary>
    procedure ShutDown;
    /// <summary>Loads the map and spawns its things (P_SetupLevel)</summary>
    procedure SetupLevel(AEpisode, AMap, APlayerMask: Integer; ASkill: skill_t);
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdata,
  doomstat,
  d_player,
  g_game,
  i_system,
  info,
  p_local,
  p_mobj_h,
  p_mobj,
  p_setup,
  p_tick,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_inter,
  p_maputl,
  p_adjust,
  p_bridge,
  p_acs,
  p_3dfloors,
  p_slopes,
  p_easyangle,
  p_easywind,
  p_affectees,
  po_man,
  ps_main,
  r_data,
  r_things,
  mt_utils,
  r_intrpl,
  r_subsectors,
  s_sound,
  DelphiDoom.Zone.Types;

{ TLevelLoader }

constructor TLevelLoader.Create(const AGame: IGameContext; const ARules: ILevelGameRules;
  const AMap: ILevelMapReader; const AThings: ILevelThings; const ANodes: ILevelNodes;
  const ABlockmap: ILevelBlockmap; const AUdmf: ILevelUdmf; const AMusInfo: IMusInfoLoader;
  const ACommands: ICommandRegistry; const ARandom: IGameRandom; const ALumps: IEngineLumps;
  const AZone: IZoneAllocator; const ARenderer: ILevelRendererSteps);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(ARules) then
    raise EArgumentNilException.Create('ARules');
  if not Assigned(AMap) then
    raise EArgumentNilException.Create('AMap');
  if not Assigned(AThings) then
    raise EArgumentNilException.Create('AThings');
  if not Assigned(ANodes) then
    raise EArgumentNilException.Create('ANodes');
  if not Assigned(ABlockmap) then
    raise EArgumentNilException.Create('ABlockmap');
  if not Assigned(AUdmf) then
    raise EArgumentNilException.Create('AUdmf');
  if not Assigned(AMusInfo) then
    raise EArgumentNilException.Create('AMusInfo');
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create('ARenderer');
  FGame := AGame;
  FRules := ARules;
  FMap := AMap;
  FThings := AThings;
  FNodes := ANodes;
  FBlockmap := ABlockmap;
  FUdmf := AUdmf;
  FMusInfo := AMusInfo;
  FCommands := ACommands;
  FRandom := ARandom;
  FLumps := ALumps;
  FZone := AZone;
  FRenderer := ARenderer;
end;

procedure TLevelLoader.Trace(const AStep: string);
begin
  if FRules.TracesSteps and FGame.IsDeveloperMode then
    TDelphiRoutines.printf('  %s'#13#10, [AStep]);
end;

procedure TLevelLoader.Initialize;
begin
  FRules.InitializeData;
  TRendererThings.R_InitSprites(TInfoRoutines.sprnames);
  FMusInfo.Load;
  // the commands have always been called with both parameters, whatever their own declaration
  FCommands.Add('suicide',
    procedure(const AParameter1, AParameter2: string)
    begin
      TInteractionRoutines.P_CmdSuicide;
    end);
  FCommands.Add('doadjustmissingtextures',
    procedure(const AParameter1, AParameter2: string)
    begin
      TTextureAdjustRoutines.P_AdjustMissingTextures;
    end);
end;

procedure TLevelLoader.ShutDown;
begin
  FRules.ShutDownData;
end;

procedure TLevelLoader.ResetLevel;
begin
  FRules.ResetStatistics;

  TTickState.isgamefreezed := False;

  if not TGameSession.PreparingDemoPlayback then
    FRandom.SystemSeed := FRandom.NextUnpredictable;

  // Initial height of PointOfView will be set by player think.
  TGameSession.Players[TGameSession.ConsolePlayer].viewz := 1;

  // Make sure all sounds are stopped before Z_FreeTags.
  Trace('S_Start');
  TSoundRoutines.S_Start;

  FRenderer.ReleaseLevel;

  Trace('MT_WaitTasks');
  TWorkerRoutines.MT_WaitTasks;

  Trace('Z_FreeTags');
  FZone.FreeTags(ZONE_TAG_LEVEL, ZONE_TAG_PURGELEVEL - 1);

  FRules.ClearLevelData;

  Trace('R_SetupLevel');
  TRendererData.R_SetupLevel;

  Trace('P_InitThinkers');
  TTickRoutines.P_InitThinkers;
  Trace('P_InitIntercepts');
  TMapUtilRoutines.P_InitIntercepts;

  // if working with a devlopment map, reload it
  Trace('W_Reload');
  FLumps.Reload;
end;

function TLevelLoader.FindNodes(AMapLump: Integer; const AMapName: string): INodesGwa;
var
  LOwnNodes: Boolean;
begin
  LOwnNodes := FRenderer.FindOwnNodes(AMapLump);

  TTickState.LevelTime := 0;

  Result := nil;
  if not LOwnNodes then
  begin
    Trace('ND_GetNodes');
    Result := FNodes.FindGwa(AMapName);
  end;
end;

procedure TLevelLoader.LoadVertexes(AMapLump: Integer; const AGwa: INodesGwa);
begin
  if Assigned(AGwa) then
    FNodes.LoadVertexes(AMapLump + Ord(ML_VERTEXES), AGwa)
  else
    FRenderer.LoadVertexes(AMapLump + Ord(ML_VERTEXES));
end;

procedure TLevelLoader.LoadNodes(AMapLump: Integer; const AGwa: INodesGwa);
begin
  if FRenderer.LoadOwnNodes then
    Exit;

  if Assigned(AGwa) then
  begin
    FNodes.LoadSubsectors(AGwa);
    FNodes.LoadNodes(AGwa);
    FNodes.LoadSegs(AGwa);
    FRenderer.CompleteSegs;
    Exit;
  end;

  FRenderer.ReportStandardNodes;
  Trace('P_LoadSubsectors');
  FMap.LoadSubsectors(AMapLump + Ord(ML_SSECTORS));
  Trace('P_LoadNodes');
  FMap.LoadNodes(AMapLump + Ord(ML_NODES));
  Trace('P_LoadSegs');
  FMap.LoadSegs(AMapLump + Ord(ML_SEGS));
  FRenderer.CompleteSegs;
end;

procedure TLevelLoader.SetupGeometry;
begin
  Trace('UDMF_MakeLines');
  FUdmf.ApplyLines;
  Trace('P_GroupLines');
  FMap.GroupLines;

  Trace('UDMF_MakeSegs');
  FUdmf.ApplySegs;

  Trace('P_3dFloorSetupSegs');
  T3dFloorRoutines.P_3dFloorSetupSegs; // JVAL: 3d Floors

  Trace('P_RemoveSlimeTrails');
  FBlockmap.RemoveSlimeTrails; // killough 10/98: remove slime trails from wad

  FRenderer.PrecalcGeometry;

  Trace('P_SlopesSetup');
  TSlopeRoutines.P_SlopesSetup; // JVAL: Slopes

  Trace('UDMF_MakeSectors');
  FUdmf.ApplySectors;

  Trace('P_SetupSectorAffectees');
  TAffecteeRoutines.P_SetupSectorAffectees;

  if TTextureAdjustRoutines.autoadjustmissingtextures then
    TTextureAdjustRoutines.P_AdjustMissingTextures;

  Trace('P_CalcSubSectorsBridge');
  TBridgeRoutines.P_CalcSubSectorsBridge;

  Trace('R_PrecalcPointInSubSector');
  TRendererSubsectors.R_PrecalcPointInSubSector;
end;

procedure TLevelLoader.SpawnDeathmatchPlayers;
var
  LPlayer: Integer;
begin
  // if deathmatch, randomly spawn the active players
  FRules.BeforeDeathmatchSpawn;
  if TGameSession.DeathMatch = 0 then
    Exit;

  for LPlayer := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LPlayer] then
      FRules.SpawnDeathmatchPlayer(LPlayer);
  FRules.AfterDeathmatchSpawn;
end;

procedure TLevelLoader.SpawnThings(AMapLump: Integer);
begin
  TTickRoutines.P_World.ClearCorpses;
  TPolyobjRoutines.po_NumPolyobjs := 0;
  TSetupBaseRoutines.deathmatch_p := 0;
  FRules.BeforeThings;

  if FGame.IsDeveloperMode then
    TDelphiRoutines.printf('P_LoadThings()'#13#10);
  FThings.Load(AMapLump + Ord(ML_THINGS));

  // JVAL: 20201229 - Easy floor and ceiling texture angle
  TEasyAngleRoutines.P_AdjustEasyAngle;

  // JVAL: 20220222 - Easy wind
  TEasyWindRoutines.P_AdjustEasyWind;

  FRules.AfterThings;
  TPolyobjRoutines.PO_Init(AMapLump + Ord(ML_THINGS)); // Initialize the polyobjs
  Trace('P_LoadACScripts');
  TAcsScriptRoutines.P_LoadACScripts(AMapLump + Ord(ML_BEHAVIOR)); // ACS object code

  SpawnDeathmatchPlayers;

  // clear special respawning que
  TTickRoutines.P_World.ItemRespawn.Clear;
end;

procedure TLevelLoader.FinishLevel;
begin
  // set up world state
  if FGame.IsDeveloperMode then
    TDelphiRoutines.printf('P_SpawnSpecials()'#13#10);
  Trace('P_SpawnSpecials');
  TSpecRoutines.P_SpawnSpecials;
  FRules.AfterSpecials;

  FRenderer.PrepareCaches;

  // preload graphics
  // JVAL
  // Precache if we have external textures
  if TGameSession.Precache or TGameStatState.externalpakspresent then
  begin
    if FGame.IsDeveloperMode then
      TDelphiRoutines.printf('R_PrecacheLevel()'#13#10);
    Trace('R_PrecacheLevel');
    TRendererData.R_PrecacheLevel;
    if FGame.IsDeveloperMode then
      TDelphiRoutines.printf('S_PrecacheSounds()'#13#10);
    Trace('S_PrecacheSounds');
    TSoundRoutines.S_PrecacheSounds;
  end;

  FRenderer.PreprocessLevel;

  TRendererInterpolation.R_SetInterpolateSkipTicks(2);

  FRules.AfterLevel;
end;

procedure TLevelLoader.SetupLevel(AEpisode, AMap, APlayerMask: Integer; ASkill: skill_t);
var
  LMapName: string;
  LMapLump: Integer;
  LGwa: INodesGwa;
begin
  ResetLevel;

  // find map name
  LMapName := FRules.MapName(AEpisode, AMap);
  FRules.PrintLoading(LMapName, AEpisode, AMap);

  Trace('UDMF_Check');
  FUdmf.Prepare(LMapName);
  Trace('ND_NodesCheck');
  FNodes.CheckNodes(LMapName);
  Trace('PS_LinkScriptEvents');
  TScriptMainRoutines.PS_LinkScriptEvents(LMapName); // JVAL: Script Events

  Trace('W_GetNumForName');
  LMapLump := FLumps.GetNumForName(LMapName);

  LGwa := FindNodes(LMapLump, LMapName);

  // note: most of this ordering is important
  LoadVertexes(LMapLump, LGwa);
  Trace('P_LoadSectors');
  FMap.LoadSectors(LMapLump + Ord(ML_SECTORS));
  FRenderer.CompleteSectors;
  Trace('P_LoadSideDefs');
  FMap.LoadSideDefs(LMapLump + Ord(ML_SIDEDEFS));
  Trace('UDMF_MakeSides');
  FUdmf.ApplySides;
  Trace('P_LoadLineDefs');
  FMap.LoadLineDefs(LMapLump + Ord(ML_LINEDEFS));
  Trace('P_LoadBlockMap');
  FBlockmap.Load(LMapLump + Ord(ML_BLOCKMAP));
  FRules.AfterBlockmap;
  LoadNodes(LMapLump, LGwa);
  LGwa := nil;
  FRules.AfterNodes(LMapLump);

  FMap.LoadReject(LMapLump + Ord(ML_REJECT));

  SetupGeometry;
  SpawnThings(LMapLump);
  FinishLevel;
end;

end.
