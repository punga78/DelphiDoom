{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level of Heretic                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Level.HereticRules;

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
    constructor Create(const AAnimDefs: IEngineAnimDefsLoader; const ARandom: IGameRandom);
    // ILevelGameRules
    procedure InitializeData;
    procedure ShutDownData;
    function TracesSteps: Boolean;
    function MapName(AEpisode, AMap: Integer): string;
    procedure PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
    procedure ResetStatistics;
    procedure ClearLevelData;
    procedure AfterBlockmap;
    procedure AfterNodes(AMapLump: Integer);
    procedure BeforeThings;
    procedure AfterThings;
    procedure BeforeDeathmatchSpawn;
    procedure SpawnDeathmatchPlayer(APlayer: Integer);
    procedure AfterDeathmatchSpawn;
    procedure AfterSpecials;
    procedure AfterLevel;
    // ILevelGeometryRules
    procedure InitializeSector(ASector: Psector_t);
    procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
    procedure FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
    procedure ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
    procedure BeforeGroupLines;
    procedure MarkTransparentLines;
    function UsesInternalBlockCoordinates: Boolean;
    procedure AfterGroupLines;
    // ILevelThingRules
    procedure SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
    procedure AfterMapThingsSpawned;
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
  TDelphiRoutines.printf(#13#10'-------------'#13#10);
  TDelphiRoutines.printf('Loading %s (%s)'#13#10, [ALumpName, TSetupBaseRoutines.P_GetMapTitle(AEpisode, AMap)]);
  if TMobjOptionsData.spawnrandommonsters then
    TDelphiRoutines.printf(' Random monsters seed=%d'#13#10, [FRandom.SystemSeed]);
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
