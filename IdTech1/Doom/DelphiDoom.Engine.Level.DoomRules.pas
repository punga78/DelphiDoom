{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loading of a level of Doom                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.DoomRules;

{$I Doom32.inc}

interface

uses
  doomdata,
  r_defs,
  p_udmf,
  DelphiDoom.GameState.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Engine.Definitions.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   What the loading of a level does only in Doom: the switches of the lump SWITCHES, the
  ///   nodes and the block links of the old engine for the old demos, the fields of BOOM in the
  ///   sectors, the colormaps of the sides, the correction of the lines of the shareware E1M1
  ///   (flags over 511), the barrels drawn once and the steps printed with -devparm
  /// </summary>
  TDoomLevelRules = class(TInterfacedObject, ILevelGameRules, ILevelGeometryRules, ILevelThingRules)
  strict private
    FSwitches: IEngineSwitchListLoader;
    FAnimDefs: IEngineAnimDefsLoader;
    FVanillaNodes: ILevelVanillaNodes;
    FGame: IGameContext;
    FRandom: IGameRandom;
    procedure Trace(const AStep: string);
    class procedure HideDuplicateThings(AType: Integer); static;
  public
    /// <summary>
    ///   AGame says when the steps are printed (-devparm); ARandom gives the seed of the
    ///   random monsters that PrintLoading shows
    /// </summary>
    constructor Create(const ASwitches: IEngineSwitchListLoader; const AAnimDefs: IEngineAnimDefsLoader;
      const AVanillaNodes: ILevelVanillaNodes; const AGame: IGameContext;
      const ARandom: IGameRandom);
    // ILevelGameRules
    /// <summary>
    ///   Doom: loads the switch list and the flat and texture animations (P_InitPicAnims plus the ANIMDEFS lump) when
    ///   the game data is initialised.
    /// </summary>
    procedure InitializeData;
    /// <summary>Doom: releases the animation definitions loaded by InitializeData.</summary>
    procedure ShutDownData;
    /// <summary>Doom: returns True, so the loading steps are printed when running with -devparm.</summary>
    function TracesSteps: Boolean;
    /// <summary>
    ///   Doom: builds the lump name of a map from episode and map number (ExMy or MAPxx according to the game mode).
    /// </summary>
    function MapName(AEpisode, AMap: Integer): string;
    /// <summary>
    ///   Doom: prints the separator and the Loading line of the map to the log, plus the random monsters seed when
    ///   random monsters are enabled.
    /// </summary>
    procedure PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
    /// <summary>
    ///   Doom: clears the kill, item and secret totals of the level, the par time (180) and the kill and secret
    ///   counters of every player.
    /// </summary>
    procedure ResetStatistics;
    /// <summary>
    ///   Doom: forgets the polyobject tables and the vanilla seg, subsector and node arrays of the previous level (the
    ///   memory was already freed with the level zone).
    /// </summary>
    procedure ClearLevelData;
    /// <summary>
    ///   Doom: allocates the vanilla block links array (one thing pointer per blockmap cell), cleared to zero, used by
    ///   the old engine compatible code.
    /// </summary>
    procedure AfterBlockmap;
    /// <summary>
    ///   Doom: for demos recorded with an engine older than 1.10 on classic maps (fewer than 32768 sides and no UDMF
    ///   data) loads the vanilla nodes so that the old behaviour is reproduced.
    /// </summary>
    procedure AfterNodes(AMapLump: Integer);
    /// <summary>Doom: nothing to do before the things are spawned.</summary>
    procedure BeforeThings;
    /// <summary>Doom: traces the PO_Init step (Doom has no polyobjects) once the things are spawned.</summary>
    procedure AfterThings;
    /// <summary>Doom: nothing to do before the deathmatch players are spawned.</summary>
    procedure BeforeDeathmatchSpawn;
    /// <summary>
    ///   Doom: clears the mobj of the player and spawns it at a random deathmatch start (G_DeathMatchSpawnPlayer).
    /// </summary>
    procedure SpawnDeathmatchPlayer(APlayer: Integer);
    /// <summary>Doom: nothing to do after the deathmatch players are spawned.</summary>
    procedure AfterDeathmatchSpawn;
    /// <summary>Doom: nothing to do after the specials are spawned.</summary>
    procedure AfterSpecials;
    /// <summary>Doom: initialises the lightning effect, the last step of the level loading.</summary>
    procedure AfterLevel;
    // ILevelGeometryRules
    /// <summary>
    ///   Doom: sets the extra sector fields of the port (lightning level, stair lock, scroll offsets, height, floor and
    ///   ceiling light and colormap sectors) to their neutral values.
    /// </summary>
    procedure InitializeSector(ASector: Psector_t);
    /// <summary>
    ///   Doom: reads the texture names of a sidedef, resolving the special colormap lines, through the shared level
    ///   colormap code.
    /// </summary>
    procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
    /// <summary>
    ///   Doom: when the LINEDEFS lump is exactly the shareware E1M1 of version 1.1 or 1.2 (checked by line count and
    ///   SHA-1) masks the line flags to 9 bits to remove the garbage the original data carries.
    /// </summary>
    procedure FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
    /// <summary>Doom: a line has a single argument, the tag copied from the map line.</summary>
    procedure ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
    /// <summary>
    ///   Doom: when vanilla nodes are loaded, assigns to every vanilla subsector the sector of its first seg sidedef.
    /// </summary>
    procedure BeforeGroupLines;
    /// <summary>
    ///   Doom: marks the lines that are drawn as transparent through the shared level code, once the lines of each
    ///   sector are counted.
    /// </summary>
    procedure MarkTransparentLines;
    /// <summary>
    ///   Doom: tells whether the engine internal blockmap format is in use (the blockmap was rebuilt by the port
    ///   instead of read in the vanilla layout).
    /// </summary>
    function UsesInternalBlockCoordinates: Boolean;
    /// <summary>Doom: applies the special colormaps declared by lines to the sectors.</summary>
    procedure AfterGroupLines;
    // ILevelThingRules
    /// <summary>
    ///   Doom: spawns the thing only when its type is valid for the current game mode, using the shared
    ///   P_SpawnMapThing.
    /// </summary>
    procedure SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
    /// <summary>Doom: nothing to do once all the map things are spawned.</summary>
    procedure AfterMapThingsSpawned;
    /// <summary>
    ///   Doom: when the option to hide duplicated barrels is on, hides the barrels stacked at the same spot.
    /// </summary>
    procedure AfterThingsLoaded;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  d_think,
  g_game,
  info_h,
  p_mobj_h,
  p_mobj,
  p_tick,
  p_setup,
  udmf_spec,
  DelphiDoom.Engine.World.SpecRules,
  po_man,
  z_zone,
  DelphiDoom.MathCore.Sha1,
  DelphiDoom.Engine.Level.TransparentLines,
  DelphiDoom.Engine.Level.ColormapLines;

const
  // the lines of E1M1 of the shareware 1.1 and of 1.2 to 1.9: the flags over 511 are cleared
  SHAREWARE_E1M1_LINES = 1764;
  SHAREWARE_E1M1_SHA1_12 = '86C7KC17C14E1B684A49A2481S9AA9LFB8FF4';
  SHAREWARE_E1M1_SHA1_11 = 'SAF04WA061FB7AF3E2BF5KC89349D25F5A9';

{ TDoomLevelRules }

constructor TDoomLevelRules.Create(const ASwitches: IEngineSwitchListLoader;
  const AAnimDefs: IEngineAnimDefsLoader; const AVanillaNodes: ILevelVanillaNodes;
  const AGame: IGameContext; const ARandom: IGameRandom);
begin
  inherited Create;
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  FRandom := ARandom;
  if not Assigned(ASwitches) then
    raise EArgumentNilException.Create('ASwitches');
  if not Assigned(AAnimDefs) then
    raise EArgumentNilException.Create('AAnimDefs');
  if not Assigned(AVanillaNodes) then
    raise EArgumentNilException.Create('AVanillaNodes');
  FSwitches := ASwitches;
  FAnimDefs := AAnimDefs;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FVanillaNodes := AVanillaNodes;
  FGame := AGame;
end;

procedure TDoomLevelRules.Trace(const AStep: string);
begin
  if FGame.IsDeveloperMode then
    TConsolePrinter.Printf('  %s'#13#10, [AStep]);
end;

procedure TDoomLevelRules.InitializeData;
begin
  FSwitches.Load;
  TSpecRoutines.P_InitPicAnims;
  FAnimDefs.Load; // Init flat and texture animations
end;

procedure TDoomLevelRules.ShutDownData;
begin
  FAnimDefs.Release;
end;

function TDoomLevelRules.TracesSteps: Boolean;
begin
  Result := True;
end;

function TDoomLevelRules.MapName(AEpisode, AMap: Integer): string;
begin
  Result := TSetupBaseRoutines.P_GetMapName(AEpisode, AMap);
end;

procedure TDoomLevelRules.PrintLoading(const ALumpName: string; AEpisode, AMap: Integer);
begin
  TConsolePrinter.Printf(#13#10'-------------'#13#10);
  TConsolePrinter.Printf('Loading %s'#13#10, [ALumpName]);
  if TMobjOptionsData.spawnrandommonsters then
    TConsolePrinter.Printf(' Random monsters seed=%d'#13#10, [FRandom.SystemSeed]);
end;

procedure TDoomLevelRules.ResetStatistics;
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
    TGameSession.Players[LPlayer].lastsoundstepx := 0;
    TGameSession.Players[LPlayer].lastsoundstepy := 0;
    TGameSession.Players[LPlayer].lastbreath := 0;
  end;
end;

procedure TDoomLevelRules.ClearLevelData;
begin
  TPolyobjRoutines.po_NumPolyobjs := 0;
  TPolyobjRoutines.PolyBlockMap := nil;

  TSetupBaseRoutines.numvanillasegs := 0;
  TSetupBaseRoutines.vanillasegs := nil;

  TSetupBaseRoutines.numvanillasubsectors := 0;
  TSetupBaseRoutines.vanillasubsectors := nil;

  TSetupBaseRoutines.numvanillanodes := 0;
  TSetupBaseRoutines.vanillanodes := nil;

  TSetupBaseRoutines.hasvanillanodes := False;
end;

procedure TDoomLevelRules.AfterBlockmap;
var
  LCount: Integer;
begin
  Trace('P_InitVanillaBlockLinks');
  LCount := SizeOf(Pmobj_t) * TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight;
  TSetupBaseRoutines.vanillablocklinks := TZoneRoutines.Z_Malloc(LCount, PU_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.vanillablocklinks, LCount);
end;

procedure TDoomLevelRules.AfterNodes(AMapLump: Integer);
begin
  if TGameSession.PreparingDemoPlayback and (TGameRoutines.G_PlayingEngineVersion < VERSION110) and (TSetupBaseRoutines.numlines < 32768) and
     (TSetupBaseRoutines.numsides < 32768) and not TUdmfState.hasudmfdata then
    FVanillaNodes.Load(AMapLump);
end;

procedure TDoomLevelRules.BeforeThings;
begin
end;

procedure TDoomLevelRules.AfterThings;
begin
  Trace('PO_Init');
end;

procedure TDoomLevelRules.BeforeDeathmatchSpawn;
begin
end;

procedure TDoomLevelRules.SpawnDeathmatchPlayer(APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo := nil;
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayer);
end;

procedure TDoomLevelRules.AfterDeathmatchSpawn;
begin
end;

procedure TDoomLevelRules.AfterSpecials;
begin
end;

procedure TDoomLevelRules.AfterLevel;
begin
  // Check if the level is a lightning level
  TUdmfSpecRoutines.P_InitLightning;
end;

procedure TDoomLevelRules.InitializeSector(ASector: Psector_t);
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

procedure TDoomLevelRules.ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
begin
  TLevelColormapLines.ReadSideTextures(AMapSide, ASide);
end;

procedure TDoomLevelRules.FixLineDefs(AData: Pointer; ALumpSize, ACount: Integer);
var
  LSha1: string;
  LLine: Pmaplinedef_t;
  LIndex: Integer;
begin
  if ACount <> SHAREWARE_E1M1_LINES then
    Exit;
  LSha1 := TDelphiRoutines.strupper(TDelphiRoutines.readablestring(TSha1.ToRawString(TSha1.Calculate(AData^, ALumpSize))));
  if (LSha1 <> SHAREWARE_E1M1_SHA1_12) and (LSha1 <> SHAREWARE_E1M1_SHA1_11) then
    Exit;
  LLine := Pmaplinedef_t(AData);
  for LIndex := 0 to ACount - 1 do
  begin
    PWord(@LLine.flags)^ := PWord(@LLine.flags)^ and 511;
    Inc(LLine);
  end;
end;

procedure TDoomLevelRules.ReadLineArguments(AMapLine: Pmaplinedef_t; ALine: Pline_t);
begin
  ALine.tag := AMapLine.tag;
end;

procedure TDoomLevelRules.BeforeGroupLines;
var
  LIndex: Integer;
  LVanillaSeg: Pvanillaseg_t;
begin
  // look up sector number for each subsector - vanilla nodes
  if TSetupBaseRoutines.hasvanillanodes then
    for LIndex := 0 to TSetupBaseRoutines.numvanillasubsectors - 1 do
    begin
      LVanillaSeg := @TSetupBaseRoutines.vanillasegs[TSetupBaseRoutines.vanillasubsectors[LIndex].firstline];
      TSetupBaseRoutines.vanillasubsectors[LIndex].sector := LVanillaSeg.sidedef.sector;
    end;
end;

procedure TDoomLevelRules.MarkTransparentLines;
begin
  TLevelTransparentLines.Mark;
end;

function TDoomLevelRules.UsesInternalBlockCoordinates: Boolean;
begin
  // a blockmap read from the lump keeps the 32 bit arithmetic of the old engine
  Result := TSetupBaseRoutines.internalblockmapformat;
end;

procedure TDoomLevelRules.AfterGroupLines;
begin
  TLevelColormapLines.ApplyToSectors;
end;

procedure TDoomLevelRules.SpawnMapThing(AThing: Pmapthing_t; AExtra: Pextrathing_t);
begin
  if TSetupBaseRoutines.P_GameValidThing(AThing._type) then // Do spawn all other stuff.
    TMobjBaseRoutines.P_SpawnMapThing(AThing, AExtra);
end;

procedure TDoomLevelRules.AfterMapThingsSpawned;
begin
end;

class procedure TDoomLevelRules.HideDuplicateThings(AType: Integer);
var
  LIndex, LInner, LCount: Integer;
  LMobjs: Pmobj_tPArray;
  LThinker: Pthinker_t;
begin
  LCount := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      if Pmobj_t(LThinker)._type = AType then
        Inc(LCount);
    LThinker := LThinker.next;
  end;

  if LCount = 0 then
    Exit;

  LMobjs := TZoneRoutines.Z_Malloc(LCount * SizeOf(Pmobj_t), PU_STATIC, nil);
  LIndex := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      if Pmobj_t(LThinker)._type = AType then
      begin
        LMobjs[LIndex] := Pmobj_t(LThinker);
        Inc(LIndex);
      end;
    LThinker := LThinker.next;
  end;

  for LIndex := 1 to LCount - 1 do
    for LInner := 0 to LIndex - 1 do
      if (LMobjs[LInner].x = LMobjs[LIndex].x) and
         (LMobjs[LInner].y = LMobjs[LIndex].y) and
         (LMobjs[LInner].z = LMobjs[LIndex].z) then
        LMobjs[LInner].flags2_ex := LMobjs[LInner].flags2_ex or MF2_EX_DONTDRAW;

  TZoneRoutines.Z_Free(LMobjs);
end;

procedure TDoomLevelRules.AfterThingsLoaded;
begin
  if TSetupBaseRoutines.hidedoublicatedbarrels then
    HideDuplicateThings(Ord(MT_BARREL));
end;

end.
