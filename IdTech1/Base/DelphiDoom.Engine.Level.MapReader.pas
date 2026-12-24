{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the lumps of a classic map                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.MapReader;

{$I Doom32.inc}

interface

uses
  DelphiDoom.GameState.Intf,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   Reads the lumps of a classic map (VERTEXES, SECTORS, SIDEDEFS, LINEDEFS, SSECTORS, NODES,
  ///   SEGS, REJECT) in the global structures of p_setup.pas and groups the lines in the
  ///   sectors. What depends on the game (fields of the sectors, textures of the sides,
  ///   arguments of the lines, the lines drawn as transparent or with a colormap) is asked to
  ///   the rules of the game. The fields of the sectors and of the segs that only one renderer
  ///   has are not set here (ILevelRendererSteps). It was the P_Load* procedures of p_setup.pas
  /// </summary>
  TEngineLevelMapReader = class(TInterfacedObject, ILevelMapReader)
  strict private
    FRules: ILevelGeometryRules;
    FGame: IGameContext;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FLog: ILog;
    FShutdown: IEngineShutdown;
    procedure FindSubsectorSectors;
    procedure CountSectorLines(out ATotal: Integer);
    procedure BuildSectorLines(ATotal: Integer);
  public
    /// <summary>
    ///   AGame says when the lines with wrong sides are printed (-devparm); ALumps gives the
    ///   lumps of the map and AZone the memory of the level; ALog receives the warnings of
    ///   the lines and AShutdown stops the game on a map that can not be grouped (I_Error)
    /// </summary>
    constructor Create(const ARules: ILevelGeometryRules; const AGame: IGameContext;
      const ALumps: IEngineLumps; const AZone: IZoneAllocator; const ALog: ILog;
      const AShutdown: IEngineShutdown);
    /// <summary>vertexes[] and largemap from the lump VERTEXES</summary>
    procedure LoadVertexes(ALump: Integer);
    /// <summary>sectors[] from the lump SECTORS</summary>
    procedure LoadSectors(ALump: Integer);
    /// <summary>sides[] from the lump SIDEDEFS</summary>
    procedure LoadSideDefs(ALump: Integer);
    /// <summary>lines[] from the lump LINEDEFS</summary>
    procedure LoadLineDefs(ALump: Integer);
    /// <summary>subsectors[] from the lump SSECTORS</summary>
    procedure LoadSubsectors(ALump: Integer);
    /// <summary>nodes[] from the lump NODES</summary>
    procedure LoadNodes(ALump: Integer);
    /// <summary>segs[] from the lump SEGS</summary>
    procedure LoadSegs(ALump: Integer);
    /// <summary>The reject matrix of the lump REJECT</summary>
    procedure LoadReject(ALump: Integer);
    /// <summary>The lines of each sector, the sector of each subsector and the block boxes</summary>
    procedure GroupLines;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  doomdata,
  doomtype,
  m_fixed,
  r_defs,
  r_data,
  p_local,
  p_setup,
  r_intrpl,
  DelphiDoom.Zone.Types,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.BoundingBox;

const
  SRulesIsNil = 'TEngineLevelMapReader: the rules of the game are nil';
  SGameIsNil = 'TEngineLevelMapReader: the game context is nil';
  SLumpsIsNil = 'TEngineLevelMapReader: the lumps are nil';
  SZoneIsNil = 'TEngineLevelMapReader: the zone allocator is nil';
  SLogIsNil = 'TEngineLevelMapReader: the log is nil';
  SShutdownIsNil = 'TEngineLevelMapReader: the shutdown is nil';

{ TEngineLevelMapReader }

constructor TEngineLevelMapReader.Create(const ARules: ILevelGeometryRules; const AGame: IGameContext;
  const ALumps: IEngineLumps; const AZone: IZoneAllocator; const ALog: ILog;
  const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SLogIsNil);
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create(SShutdownIsNil);
  FLog := ALog;
  FShutdown := AShutdown;
  if not Assigned(ARules) then
    raise EArgumentNilException.Create(SRulesIsNil);
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SGameIsNil);
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create(SLumpsIsNil);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create(SZoneIsNil);
  FRules := ARules;
  FGame := AGame;
  FLumps := ALumps;
  FZone := AZone;
end;

procedure TEngineLevelMapReader.LoadVertexes(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapVertex: Pmapvertex_t;
  LVertex: Pvertex_t;
  LMinX, LMaxX, LMinY, LMaxY: Integer;
  LDeltaX, LDeltaY: Integer;
begin
  TSetupBaseRoutines.numvertexes := FLumps.LengthOf(ALump) div SizeOf(mapvertex_t);
  TSetupBaseRoutines.vertexes := FZone.Allocate(TSetupBaseRoutines.numvertexes * SizeOf(vertex_t), ZONE_TAG_LEVEL, nil);
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);
  LMapVertex := Pmapvertex_t(LData);

  // internal representation as fixed
  LVertex := @TSetupBaseRoutines.vertexes[0];

  // JVAL: 20200414 -> Find map boundaries
  LMinX := 100000;
  LMaxX := -100000;
  LMinY := 100000;
  LMaxY := -100000;
  for LIndex := 0 to TSetupBaseRoutines.numvertexes - 1 do
  begin
    if LMapVertex.x > LMaxX then
      LMaxX := LMapVertex.x;
    if LMapVertex.x < LMinX then
      LMinX := LMapVertex.x;
    if LMapVertex.y > LMaxY then
      LMaxY := LMapVertex.y;
    if LMapVertex.y < LMinY then
      LMinY := LMapVertex.y;
    LVertex.x := LMapVertex.x * FRACUNIT;
    LVertex.y := LMapVertex.y * FRACUNIT;
    LVertex.amvalidcount := 0;
    LVertex.interpvalidcount := 0;
    Inc(LMapVertex);
    Inc(LVertex);
  end;

  LDeltaX := LMaxX - LMinX;
  LDeltaY := LMaxY - LMinY;
  TSetupBaseRoutines.largemap := (LDeltaX < -32767) or (LDeltaX > 32767) or (LDeltaY < -32767) or (LDeltaY > 32767);

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadSegs(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapSeg: Pmapseg_t;
  LSeg: Pseg_t;
  LLine: Pline_t;
  LLineNumber: Integer;
  LSide: Integer;
  LSideNumber: Integer;
begin
  TSetupBaseRoutines.numsegs := FLumps.LengthOf(ALump) div SizeOf(mapseg_t);
  TSetupBaseRoutines.segs := FZone.Allocate(TSetupBaseRoutines.numsegs * SizeOf(seg_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.segs, TSetupBaseRoutines.numsegs * SizeOf(seg_t));
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  LMapSeg := Pmapseg_t(LData);
  LSeg := @TSetupBaseRoutines.segs[0];
  for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    LSeg.v1 := @TSetupBaseRoutines.vertexes[TEngineSmallIntRoutines.smallintwarp2(LMapSeg.v1)];
    LSeg.v2 := @TSetupBaseRoutines.vertexes[TEngineSmallIntRoutines.smallintwarp2(LMapSeg.v2)];

    LSeg.angle := LMapSeg.angle * FRACUNIT;
    LSeg.offset := LMapSeg.offset * FRACUNIT;
    LLineNumber := TEngineSmallIntRoutines.smallintwarp2(LMapSeg.linedef);
    LLine := @TSetupBaseRoutines.lines[LLineNumber];
    LSeg.linedef := LLine;
    LSide := TEngineSmallIntRoutines.smallintwarp2(LMapSeg.side);
    LSeg.sidedef := @TSetupBaseRoutines.sides[LLine.sidenum[LSide]];
    LSeg.frontsector := LSeg.sidedef.sector;
    if LLine.flags and ML_TWOSIDED <> 0 then
    begin
      LSideNumber := LLine.sidenum[LSide xor 1];
      if LSideNumber = -1 then
      begin
        FLog.Warning(Format('P_LoadSegs(): Line %d is marked with ML_TWOSIDED flag without backsector'#13#10, [LLineNumber]));
        LLine.flags := LLine.flags and not ML_TWOSIDED;
        LSeg.backsector := nil;
      end
      else
        LSeg.backsector := TSetupBaseRoutines.sides[LSideNumber].sector
    end
    else
      LSeg.backsector := nil;
    LSeg.miniseg := False;
    Inc(LMapSeg);
    Inc(LSeg);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadSubsectors(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapSubsector: Pmapsubsector_t;
  LSubsector: Psubsector_t;
begin
  TSetupBaseRoutines.numsubsectors := FLumps.LengthOf(ALump) div SizeOf(mapsubsector_t);
  TSetupBaseRoutines.subsectors := FZone.Allocate(TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t), ZONE_TAG_LEVEL, nil);
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  LMapSubsector := Pmapsubsector_t(LData);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.subsectors, TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t));

  LSubsector := @TSetupBaseRoutines.subsectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    LSubsector.numlines := LMapSubsector.numsegs;
    LSubsector.firstline := LMapSubsector.firstseg;
    Inc(LMapSubsector);
    Inc(LSubsector);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadSectors(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapSector: Pmapsector_t;
  LSector: Psector_t;
begin
  TSetupBaseRoutines.numsectors := FLumps.LengthOf(ALump) div SizeOf(mapsector_t);
  TSetupBaseRoutines.sectors := FZone.Allocate(TSetupBaseRoutines.numsectors * SizeOf(sector_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.sectors, TSetupBaseRoutines.numsectors * SizeOf(sector_t));
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  LMapSector := Pmapsector_t(LData);
  LSector := @TSetupBaseRoutines.sectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSector.floorheight := LMapSector.floorheight * FRACUNIT;
    LSector.ceilingheight := LMapSector.ceilingheight * FRACUNIT;
    LSector.floorpic := TRendererData.R_FlatNumForName(string(LMapSector.floorpic));
    LSector.ceilingpic := TRendererData.R_FlatNumForName(string(LMapSector.ceilingpic));
    // https://www.doomworld.com/forum/topic/118126-doom-sector-light-levels/
    // JVAL: 20220116 -> If sector lightlevel in WAD is 256 change it to 255,
    //                   do not treat as fog sector
    if LMapSector.lightlevel = 256 then
      LMapSector.lightlevel := $FF;
    LSector.lightlevel := LMapSector.lightlevel;
    LSector.special := LMapSector.special;
    LSector.tag := LMapSector.tag;
    LSector.thinglist := nil;
    LSector.midsec := -1;    // JVAL: 3d floors
    LSector.midline := -1;
    LSector.renderflags := 0;
    if LSector.lightlevel >= 1000 then // JVAL: Fog sectors
    begin
      LSector.renderflags := LSector.renderflags or SRF_FOG;
      LSector.lightlevel := LSector.lightlevel - 1000;
    end;
    LSector.flags := 0;
    LSector.gravity := GRAVITY;  // JVAL: sector gravity (VERSION 204)
    LSector.floorangle := 0;     // JVAL: 20200221 - Texture angle
    LSector.flooranglex := 0;    // JVAL: 20201229 - Texture angle rover
    LSector.floorangley := 0;    // JVAL: 20201229 - Texture angle rover
    LSector.ceilingangle := 0;   // JVAL: 20200221 - Texture angle
    LSector.ceilinganglex := 0;  // JVAL: 20201229 - Texture angle rover
    LSector.ceilingangley := 0;  // JVAL: 20201229 - Texture angle rover
    // JVAL: 20220327 - Group sectors to interpolate groups
    LSector.interpolate_group := LIndex mod NUM_SECTOR_INTERPOLATE_GROUPS;

    LSector.iSectorID := LIndex; // JVAL: 3d Floors
    FRules.InitializeSector(LSector);
    Inc(LMapSector);
    Inc(LSector);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadNodes(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LChild: Integer;
  LCorner: Integer;
  LMapNode: Pmapnode_t;
  LNode: Pnode_t;
begin
  TSetupBaseRoutines.numnodes := FLumps.LengthOf(ALump) div SizeOf(mapnode_t);
  TSetupBaseRoutines.nodes := FZone.Allocate(TSetupBaseRoutines.numnodes * SizeOf(node_t), ZONE_TAG_LEVEL, nil);
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  LMapNode := Pmapnode_t(LData);
  LNode := @TSetupBaseRoutines.nodes[0];
  for LIndex := 0 to TSetupBaseRoutines.numnodes - 1 do
  begin
    LNode.x := LMapNode.x * FRACUNIT;
    LNode.y := LMapNode.y * FRACUNIT;
    LNode.dx := LMapNode.dx * FRACUNIT;
    LNode.dy := LMapNode.dy * FRACUNIT;
    for LChild := 0 to 1 do
    begin
      // JVAL: glbsp
      if LMapNode.children[LChild] and NF_SUBSECTOR <> 0 then
      begin
        LMapNode.children[LChild] := LMapNode.children[LChild] and not NF_SUBSECTOR;
        LNode.children[LChild] := LMapNode.children[LChild];
        LNode.children[LChild] := LNode.children[LChild] or NF_SUBSECTOR_V5;
      end
      else
        LNode.children[LChild] := LMapNode.children[LChild];

      for LCorner := 0 to 3 do
        LNode.bbox[LChild, LCorner] := LMapNode.bbox[LChild, LCorner] * FRACUNIT;
    end;
    Inc(LMapNode);
    Inc(LNode);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadLineDefs(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapLine: Pmaplinedef_t;
  LLine: Pline_t;
  LVertex1: Pvertex_t;
  LVertex2: Pvertex_t;
  LSize: Integer;
begin
  LSize := FLumps.LengthOf(ALump);
  TSetupBaseRoutines.numlines := LSize div SizeOf(maplinedef_t);
  TSetupBaseRoutines.lines := FZone.Allocate(TSetupBaseRoutines.numlines * SizeOf(line_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.lines, TSetupBaseRoutines.numlines * SizeOf(line_t));
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  FRules.FixLineDefs(LData, LSize, TSetupBaseRoutines.numlines);

  LMapLine := Pmaplinedef_t(LData);
  LLine := @TSetupBaseRoutines.lines[0];
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LLine.flags := LMapLine.flags;
    LLine.special := LMapLine.special;
    FRules.ReadLineArguments(LMapLine, LLine);
    LLine.v1 := @TSetupBaseRoutines.vertexes[TEngineSmallIntRoutines.smallintwarp2(LMapLine.v1)];
    LVertex1 := LLine.v1;
    LLine.v2 := @TSetupBaseRoutines.vertexes[TEngineSmallIntRoutines.smallintwarp2(LMapLine.v2)];
    LVertex2 := LLine.v2;
    LLine.dx := LVertex2.x - LVertex1.x;
    LLine.dy := LVertex2.y - LVertex1.y;

    if LLine.dx = 0 then
      LLine.slopetype := ST_VERTICAL
    else if LLine.dy = 0 then
      LLine.slopetype := ST_HORIZONTAL
    else if TEngineFixedRoutines.FixedDiv(LLine.dy, LLine.dx) > 0 then
      LLine.slopetype := ST_POSITIVE
    else
      LLine.slopetype := ST_NEGATIVE;

    if LVertex1.x < LVertex2.x then
    begin
      LLine.bbox[BOX_LEFT] := LVertex1.x;
      LLine.bbox[BOX_RIGHT] := LVertex2.x;
    end
    else
    begin
      LLine.bbox[BOX_LEFT] := LVertex2.x;
      LLine.bbox[BOX_RIGHT] := LVertex1.x;
    end;

    if LVertex1.y < LVertex2.y then
    begin
      LLine.bbox[BOX_BOTTOM] := LVertex1.y;
      LLine.bbox[BOX_TOP] := LVertex2.y;
    end
    else
    begin
      LLine.bbox[BOX_BOTTOM] := LVertex2.y;
      LLine.bbox[BOX_TOP] := LVertex1.y;
    end;

    LLine.sidenum[0] := TEngineSmallIntRoutines.smallintwarp1(LMapLine.sidenum[0]);
    LLine.sidenum[1] := TEngineSmallIntRoutines.smallintwarp1(LMapLine.sidenum[1]);

    if (LLine.sidenum[0] >= 0) and (LLine.sidenum[0] < TSetupBaseRoutines.numsides) then
      LLine.frontsector := TSetupBaseRoutines.sides[LLine.sidenum[0]].sector
    else
    begin
      if FGame.IsDeveloperMode then
        TConsolePrinter.Printf('P_LoadLineDefs(): Line %d does has invalid front sidedef %d'#13#10, [LIndex, LLine.sidenum[0]]);
      LLine.sidenum[0] := 0;
      LLine.frontsector := TSetupBaseRoutines.sides[0].sector;
    end;

    if (LLine.sidenum[1] >= 0) and (LLine.sidenum[1] < TSetupBaseRoutines.numsides) then
      LLine.backsector := TSetupBaseRoutines.sides[LLine.sidenum[1]].sector
    else
    begin
      LLine.backsector := nil;
      if FGame.IsDeveloperMode then
        if LLine.sidenum[1] >= TSetupBaseRoutines.numsides then
          TConsolePrinter.Printf('P_LoadLineDefs(): Line %d does has invalid back sidedef %d'#13#10, [LIndex, LLine.sidenum[0]]);
    end;

    LLine.renderflags := 0;

    Inc(LMapLine);
    Inc(LLine);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadSideDefs(ALump: Integer);
var
  LData: Pointer;
  LIndex: Integer;
  LMapSide: Pmapsidedef_t;
  LSide: Pside_t;
begin
  TSetupBaseRoutines.numsides := FLumps.LengthOf(ALump) div SizeOf(mapsidedef_t);
  TSetupBaseRoutines.sides := FZone.Allocate(TSetupBaseRoutines.numsides * SizeOf(side_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.sides, TSetupBaseRoutines.numsides * SizeOf(side_t));
  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);

  LMapSide := Pmapsidedef_t(LData);
  LSide := @TSetupBaseRoutines.sides[0];
  for LIndex := 0 to TSetupBaseRoutines.numsides - 1 do
  begin
    LSide.textureoffset := LMapSide.textureoffset * FRACUNIT;
    LSide.rowoffset := LMapSide.rowoffset * FRACUNIT;
    FRules.ReadSideTextures(LMapSide, LSide);
    LSide.sector := @TSetupBaseRoutines.sectors[TEngineSmallIntRoutines.smallintwarp2(LMapSide.sector)];
    Inc(LMapSide);
    Inc(LSide);
  end;

  FZone.FreeBlock(LData);
end;

procedure TEngineLevelMapReader.LoadReject(ALump: Integer);
begin
  TSetupBaseRoutines.rejectmatrix := FLumps.Cache(ALump, ZONE_TAG_LEVEL);
  TSetupBaseRoutines.rejectmatrixsize := FLumps.LengthOf(ALump);
end;

procedure TEngineLevelMapReader.FindSubsectorSectors;
var
  LIndex: Integer;
  LInner: Integer;
  LSubsector: Psubsector_t;
  LSeg: Pseg_t;
begin
  LSubsector := @TSetupBaseRoutines.subsectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    LSeg := @TSetupBaseRoutines.segs[LSubsector.firstline];
    LSubsector.sector := nil;
    for LInner := 0 to LSubsector.numlines - 1 do
    begin
      if Assigned(LSeg.sidedef) then
      begin
        LSubsector.sector := LSeg.sidedef.sector;
        Break;
      end;
      Inc(LSeg);
    end;
    if not Assigned(LSubsector.sector) then
      FShutdown.Fail(Format('P_GroupLines(): Subsector %d is not part of a sector', [LIndex]));
    Inc(LSubsector);
  end;
end;

procedure TEngineLevelMapReader.CountSectorLines(out ATotal: Integer);
var
  LIndex: Integer;
  LLine: Pline_t;
begin
  ATotal := 0;
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LLine := @TSetupBaseRoutines.lines[LIndex];
    Inc(ATotal);
    if Assigned(LLine.frontsector) then
      LLine.frontsector.linecount := LLine.frontsector.linecount + 1
    else
    begin
      if not Assigned(LLine.backsector) then
        FLog.Warning(Format('P_GroupLines(): Line %d is missing frontsector & backsector'#13#10, [LIndex]))
      else
        FLog.Warning(Format('P_GroupLines(): Line %d is missing frontsector'#13#10, [LIndex]));
    end;

    if Assigned(LLine.backsector) and (LLine.backsector <> LLine.frontsector) then
    begin
      LLine.backsector.linecount := LLine.backsector.linecount + 1;
      Inc(ATotal);
    end;
  end;
end;

procedure TEngineLevelMapReader.BuildSectorLines(ATotal: Integer);
var
  LLineBuffer: Pline_tPArray; // pointer to an array of pointers Pline_t
  LIndex: Integer;
  LInner: Integer;
  LLine: Pline_t;
  LSector: Psector_t;
  LBox: TBoundingBox;
  LBlock: Integer;
  LInternal: Boolean;
begin
  // the same for every sector of the level
  LInternal := FRules.UsesInternalBlockCoordinates;

  LLineBuffer := FZone.Allocate(ATotal * SizeOf(Pline_t), ZONE_TAG_LEVEL, nil);
  LSector := @TSetupBaseRoutines.sectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    TBoundingBoxMath.Clear(LBox);
    LSector.lines := LLineBuffer;
    LLine := @TSetupBaseRoutines.lines[0];
    for LInner := 0 to TSetupBaseRoutines.numlines - 1 do
    begin
      if (LLine.frontsector = LSector) or (LLine.backsector = LSector) then
      begin
        LLineBuffer[0] := LLine;
        LLineBuffer := @LLineBuffer[1];
        TBoundingBoxMath.AddPoint(LBox, LLine.v1.x, LLine.v1.y);
        TBoundingBoxMath.AddPoint(LBox, LLine.v2.x, LLine.v2.y);
      end;
      Inc(LLine);
    end;
    if TDelphiRoutines.pDiff(LLineBuffer, LSector.lines, SizeOf(Pointer)) <> LSector.linecount then
      FShutdown.Fail('P_GroupLines(): miscounted');

    // set the degenmobj_t to the middle of the bounding box
    if TSetupBaseRoutines.largemap then
    begin
      LSector.soundorg.x := LBox[BOX_RIGHT] div 2 + LBox[BOX_LEFT] div 2;
      LSector.soundorg.y := LBox[BOX_TOP] div 2 + LBox[BOX_BOTTOM] div 2;
    end
    else
    begin
      LSector.soundorg.x := (LBox[BOX_RIGHT] + LBox[BOX_LEFT]) div 2;
      LSector.soundorg.y := (LBox[BOX_TOP] + LBox[BOX_BOTTOM]) div 2;
    end;

    // adjust bounding box to map blocks
    if LInternal then
      LBlock := TEngineMapBlockRoutines.MapBlockIntY(Int64(LBox[BOX_TOP]) - Int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS)
    else
      LBlock := TEngineMapBlockRoutines.MapBlockInt(LBox[BOX_TOP] - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
    if LBlock >= TSetupBaseRoutines.bmapheight then
      LBlock := TSetupBaseRoutines.bmapheight - 1;
    LSector.blockbox[BOX_TOP] := LBlock;

    if LInternal then
      LBlock := TEngineMapBlockRoutines.MapBlockIntY(Int64(LBox[BOX_BOTTOM]) - Int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS)
    else
      LBlock := TEngineMapBlockRoutines.MapBlockInt(LBox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
    if LBlock < 0 then
      LBlock := 0;
    LSector.blockbox[BOX_BOTTOM] := LBlock;

    if LInternal then
      LBlock := TEngineMapBlockRoutines.MapBlockIntX(Int64(LBox[BOX_RIGHT]) - Int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS)
    else
      LBlock := TEngineMapBlockRoutines.MapBlockInt(LBox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
    if LBlock >= TSetupBaseRoutines.bmapwidth then
      LBlock := TSetupBaseRoutines.bmapwidth - 1;
    LSector.blockbox[BOX_RIGHT] := LBlock;

    if LInternal then
      LBlock := TEngineMapBlockRoutines.MapBlockIntX(Int64(LBox[BOX_LEFT]) - Int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS)
    else
      LBlock := TEngineMapBlockRoutines.MapBlockInt(LBox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
    if LBlock < 0 then
      LBlock := 0;
    LSector.blockbox[BOX_LEFT] := LBlock;

    Inc(LSector);
  end;
end;

procedure TEngineLevelMapReader.GroupLines;
var
  LTotal: Integer;
begin
  FRules.BeforeGroupLines;
  // look up sector number for each subsector
  FindSubsectorSectors;
  // count number of lines in each sector
  CountSectorLines(LTotal);
  FRules.MarkTransparentLines;
  // build line tables for each sector
  BuildSectorLines(LTotal);
  FRules.AfterGroupLines;
end;

end.
