{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the blockmap of a level                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Level.Blockmap;

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Blockmap.Types,
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   The blockmap of the level in blockmaplump, blockmap, blocklinks and the variables of
  ///   p_setup.pas: the lump BLOCKMAP if it can be used, otherwise built from the lines (a
  ///   missing, too small or too big lump, a large map or -blockmap). Also the removal of the
  ///   slime trails (killough 10/98). The calculations are the ones of IdTech1\Blockmap
  /// </summary>
  TEngineLevelBlockmap = class(TInterfacedObject, ILevelBlockmap)
  strict private
    FBuilder: IBlockmapBuilder;
    FLumpReader: IBlockmapLumpReader;
    FSlimeTrails: ISlimeTrailRemover;
    FCommandLine: ICommandLine;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FShutdown: IEngineShutdown;
    function BuildFromLines: TBlockmapData;
    function ReadData(ALump: Integer): TBlockmapData;
    procedure StoreData(const AData: TBlockmapData);
  public
    /// <summary>
    ///   Receives the blockmap builder, the lump reader and the slime trail remover of the library, the command line
    ///   (for -blockmap), the lumps, the zone allocator for the level memory and the shutdown service for fatal
    ///   errors. Raises EArgumentNilException when any of them is nil.
    /// </summary>
    /// <param name="ACommandLine">Where -blockmap (always build the blockmap) is looked for</param>
    /// <param name="ALumps">Gives the lump BLOCKMAP</param>
    /// <param name="AZone">The memory of the level</param>
    /// <param name="AShutdown">Stops the game when the blockmap can not be made (I_Error)</param>
    constructor Create(const ABuilder: IBlockmapBuilder; const ALumpReader: IBlockmapLumpReader;
      const ASlimeTrails: ISlimeTrailRemover; const ACommandLine: ICommandLine;
      const ALumps: IEngineLumps; const AZone: IZoneAllocator; const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Loads the blockmap of the level whose BLOCKMAP lump is ALump: it uses the lump when it is usable (not with
    ///   -blockmap or a large map), otherwise builds it from vertexes and lines. It stores it in level zone memory in
    ///   blockmaplump, blockmap, bmaporgx, bmaporgy, bmapwidth, bmapheight and clears blocklinks. A library error
    ///   stops the game.
    /// </summary>
    procedure Load(ALump: Integer);
    /// <summary>
    ///   Slime trails are inherent to Doom's coordinate system: a node builder cannot avoid them
    ///   because two lines through integer points may cross at a point that is not integer, and
    ///   a WAD has no fractional coordinates. The vertex of a seg that is not an end of its
    ///   linedef is moved onto the linedef (law of cosines); orthogonal linedefs and minisegs
    ///   are skipped
    /// </summary>
    procedure RemoveSlimeTrails;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  m_fixed,
  r_defs,
  p_setup,
  DelphiDoom.Zone.Types;

{ TEngineLevelBlockmap }

constructor TEngineLevelBlockmap.Create(const ABuilder: IBlockmapBuilder;
  const ALumpReader: IBlockmapLumpReader; const ASlimeTrails: ISlimeTrailRemover;
  const ACommandLine: ICommandLine; const ALumps: IEngineLumps; const AZone: IZoneAllocator;
  const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FShutdown := AShutdown;
  if not Assigned(ACommandLine) then
    raise EArgumentNilException.Create('ACommandLine');
  FCommandLine := ACommandLine;
  if not Assigned(ABuilder) then
    raise EArgumentNilException.Create('ABuilder');
  if not Assigned(ALumpReader) then
    raise EArgumentNilException.Create('ALumpReader');
  if not Assigned(ASlimeTrails) then
    raise EArgumentNilException.Create('ASlimeTrails');
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FBuilder := ABuilder;
  FLumpReader := ALumpReader;
  FSlimeTrails := ASlimeTrails;
  FLumps := ALumps;
  FZone := AZone;
end;

function TEngineLevelBlockmap.BuildFromLines: TBlockmapData;
var
  LIndex: Integer;
  LVertexes: TArray<TBlockmapPoint>;
  LLines: TArray<TBlockmapLine>;
begin
  SetLength(LVertexes, TSetupBaseRoutines.numvertexes);
  for LIndex := 0 to TSetupBaseRoutines.numvertexes - 1 do
  begin
    LVertexes[LIndex].X := TSetupBaseRoutines.vertexes[LIndex].x;
    LVertexes[LIndex].Y := TSetupBaseRoutines.vertexes[LIndex].y;
  end;
  SetLength(LLines, TSetupBaseRoutines.numlines);
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LLines[LIndex].X1 := TSetupBaseRoutines.lines[LIndex].v1.x;
    LLines[LIndex].Y1 := TSetupBaseRoutines.lines[LIndex].v1.y;
    LLines[LIndex].X2 := TSetupBaseRoutines.lines[LIndex].v2.x;
    LLines[LIndex].Y2 := TSetupBaseRoutines.lines[LIndex].v2.y;
  end;
  Result := FBuilder.Build(LVertexes, LLines);
end;

function TEngineLevelBlockmap.ReadData(ALump: Integer): TBlockmapData;
var
  LCount: Integer;
  LLumpBytes: TBytes;
  LFromLump: Boolean;
begin
  LFromLump := False;
  LCount := FLumps.LengthOf(ALump);
  if (FCommandLine.IndexOf('-blockmap') = 0) and not TSetupBaseRoutines.largemap and (LCount > 0) then
  begin
    SetLength(LLumpBytes, LCount);
    FLumps.Read(ALump, @LLumpBytes[0]);
    LFromLump := FLumpReader.IsUsable(LLumpBytes);
  end;

  try
    if LFromLump then
      Result := FLumpReader.Read(LLumpBytes)
    else
      Result := BuildFromLines;
  except
    on E: EBlockmapException do
      FShutdown.Fail('P_LoadBlockMap(): ' + E.Message);
  end;
end;

procedure TEngineLevelBlockmap.StoreData(const AData: TBlockmapData);
var
  LSize: Integer;
  LCount: Integer;
begin
  LSize := Length(AData.Lump) * SizeOf(Integer);
  TSetupBaseRoutines.blockmaplump := FZone.Allocate(LSize, ZONE_TAG_LEVEL, nil);
  Move(AData.Lump[0], TSetupBaseRoutines.blockmaplump[0], LSize);
  TSetupBaseRoutines.blockmapxneg := AData.NegX;
  TSetupBaseRoutines.blockmapyneg := AData.NegY;
  TSetupBaseRoutines.internalblockmapformat := AData.Built;

  TSetupBaseRoutines.blockmap := @TSetupBaseRoutines.blockmaplump[4];

  TSetupBaseRoutines.bmaporgx := TSetupBaseRoutines.blockmaplump[0] * FRACUNIT;
  TSetupBaseRoutines.bmaporgy := TSetupBaseRoutines.blockmaplump[1] * FRACUNIT;
  TSetupBaseRoutines.bmapwidth := TSetupBaseRoutines.blockmaplump[2];
  TSetupBaseRoutines.bmapheight := TSetupBaseRoutines.blockmaplump[3];
  TSetupBaseRoutines.bmapsize := TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight;
  // clear out mobj chains
  LCount := SizeOf(blocklinkitem_t) * TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight;
  TSetupBaseRoutines.blocklinks := FZone.Allocate(LCount, ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.blocklinks, LCount);
end;

procedure TEngineLevelBlockmap.Load(ALump: Integer);
begin
  StoreData(ReadData(ALump));
end;

procedure TEngineLevelBlockmap.RemoveSlimeTrails;
var
  LIndex: Integer;
  LVertexes: TArray<TBlockmapPoint>;
  LSegs: TArray<TBlockmapSeg>;
begin
  SetLength(LVertexes, TSetupBaseRoutines.numvertexes);
  for LIndex := 0 to TSetupBaseRoutines.numvertexes - 1 do
  begin
    LVertexes[LIndex].X := TSetupBaseRoutines.vertexes[LIndex].x;
    LVertexes[LIndex].Y := TSetupBaseRoutines.vertexes[LIndex].y;
  end;
  SetLength(LSegs, TSetupBaseRoutines.numsegs);
  for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    LSegs[LIndex].Vertex1 := (NativeInt(TSetupBaseRoutines.segs[LIndex].v1) - NativeInt(TSetupBaseRoutines.vertexes)) div SizeOf(vertex_t);
    LSegs[LIndex].Vertex2 := (NativeInt(TSetupBaseRoutines.segs[LIndex].v2) - NativeInt(TSetupBaseRoutines.vertexes)) div SizeOf(vertex_t);
    LSegs[LIndex].Miniseg := TSetupBaseRoutines.segs[LIndex].miniseg;
    if not TSetupBaseRoutines.segs[LIndex].miniseg then
    begin
      LSegs[LIndex].LineVertex1 := (NativeInt(TSetupBaseRoutines.segs[LIndex].linedef.v1) - NativeInt(TSetupBaseRoutines.vertexes)) div SizeOf(vertex_t);
      LSegs[LIndex].LineVertex2 := (NativeInt(TSetupBaseRoutines.segs[LIndex].linedef.v2) - NativeInt(TSetupBaseRoutines.vertexes)) div SizeOf(vertex_t);
      LSegs[LIndex].LineDeltaX := TSetupBaseRoutines.segs[LIndex].linedef.dx;
      LSegs[LIndex].LineDeltaY := TSetupBaseRoutines.segs[LIndex].linedef.dy;
    end;
  end;

  try
    FSlimeTrails.Remove(LVertexes, LSegs);
  except
    on E: EBlockmapException do
      FShutdown.Fail('P_RemoveSlimeTrails(): ' + E.Message);
  end;

  for LIndex := 0 to TSetupBaseRoutines.numvertexes - 1 do
  begin
    TSetupBaseRoutines.vertexes[LIndex].x := LVertexes[LIndex].X;
    TSetupBaseRoutines.vertexes[LIndex].y := LVertexes[LIndex].Y;
  end;
end;

end.
