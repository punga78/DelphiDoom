{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the nodes of a level                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.Nodes;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  r_defs,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.SaveFileNames.Intf,
  DelphiDoom.Platform.Intf,
  DelphiDoom.Glbsp.Client,
  DelphiDoom.Nodes.Intf,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Nodes.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   The nodes of a level with the services of IdTech1\Nodes: the GL nodes in the WAD, the GWA
  ///   that glBSP builds in DATA\BSP and the WAD built for a map without nodes (DATA\WADS),
  ///   converted in vertexes[], subsectors[], nodes[] and segs[]. It was the level part of
  ///   nd_main.pas (ND_NodesCheck, ND_GetNodes, ND_ReadGwa, ND_Load*)
  /// </summary>
  TEngineLevelNodes = class(TInterfacedObject, ILevelNodes)
  strict private
    FSource: INodesLumpSource;
    FDetector: INodesGlDetector;
    FFinder: INodesGlMapFinder;
    FInputBuilder: INodesGlbspInputBuilder;
    FTempFiles: ITempFiles;
    FSaveFileNames: ISaveFileNames;
    FHexen: Boolean;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FLog: ILog;
    FShutdown: IEngineShutdown;
    FGlbsp: IEngineGlbspRunner;
    // the first GL vertex of the GWA in vertexes[]
    FFirstGlVertex: Integer;
    class procedure WriteBytes(const AFileName: string; const ABytes: TBytes); static;
    class function OffsetOf(AVertex1, AVertex2: Pvertex_t): Integer; static;
    function GlbspOptions: TGlbspOptions;
    function LumpCrc32(ALump: Integer): string;
    function ReadGwa(const AFileName: string): INodesGwa;
    function BuildGwa(const AMapName: string): string;
  public
    /// <summary>
    ///   ASaveFileNames puts DATA\ in the working folder of the CD-ROM when needed; AHexen:
    ///   the maps are in the Hexen format and glBSP is told so; ALumps gives the lumps of the
    ///   map and the files added at runtime, AZone the memory of the level; ALog receives the
    ///   warnings and AShutdown stops the game on a GWA that can not be read (I_Error);
    ///   AGlbsp runs glBSP
    /// </summary>
    constructor Create(const ASource: INodesLumpSource; const ADetector: INodesGlDetector;
      const AFinder: INodesGlMapFinder; const AInputBuilder: INodesGlbspInputBuilder;
      const ATempFiles: ITempFiles; const ASaveFileNames: ISaveFileNames; AHexen: Boolean;
      const ALumps: IEngineLumps; const AZone: IZoneAllocator; const ALog: ILog;
      const AShutdown: IEngineShutdown; const AGlbsp: IEngineGlbspRunner);
    /// <summary>Builds the nodes of a map that has none and loads them (ND_NodesCheck)</summary>
    procedure CheckNodes(const AMapName: string);
    /// <summary>The GWA of the map, built by glBSP if it is not there; nil if it fails</summary>
    function FindGwa(const AMapName: string): INodesGwa;
    /// <summary>The lump GL_xxx of the map, -1 if it is not there</summary>
    function FindGlMapLump(AMapLump: Integer): Integer;
    /// <summary>The version of the GL nodes after the lump GL_xxx, 0 if there are none</summary>
    function DetectGlNodesVersion(AGlMapLump: Integer): Integer;
    /// <summary>The vertexes of the lump followed by the GL ones of the GWA</summary>
    procedure LoadVertexes(ALump: Integer; const AGwa: INodesGwa);
    /// <summary>subsectors[] from the GWA</summary>
    procedure LoadSubsectors(const AGwa: INodesGwa);
    /// <summary>nodes[] from the GWA</summary>
    procedure LoadNodes(const AGwa: INodesGwa);
    /// <summary>segs[] from the GWA; the fields of one renderer only are left to ILevelRendererSteps</summary>
    procedure LoadSegs(const AGwa: INodesGwa);
  end;

implementation

uses
  System.Classes,
  d_delphi,
  doomdata,
  m_fixed,
  r_main,
  p_setup,
  nd_main,
  DelphiDoom.Zone.Types,
  DelphiDoom.MathCore.Crc32,
  DelphiDoom.Wad.Types,
  DelphiDoom.Nodes.Types,
  DelphiDoom.Nodes.Adler32,
  DelphiDoom.Nodes.Factory,
  DelphiDoom.Nodes.MapScanner,
  DelphiDoom.Nodes.GlVertexIndex,
  DelphiDoom.Nodes.FileNames;

const
  SSourceIsNil = 'TEngineLevelNodes: the source of the lumps is nil';
  SDetectorIsNil = 'TEngineLevelNodes: the detector of the GL nodes is nil';
  SFinderIsNil = 'TEngineLevelNodes: the finder of the GL nodes is nil';
  SInputBuilderIsNil = 'TEngineLevelNodes: the builder of the input of glBSP is nil';
  STempFilesIsNil = 'TEngineLevelNodes: the temporary files are nil';
  SSaveFileNamesIsNil = 'TEngineLevelNodes: the names of the saved files are nil';
  SLumpsIsNil = 'TEngineLevelNodes: the lumps are nil';
  SZoneIsNil = 'TEngineLevelNodes: the zone allocator is nil';
  SLogIsNil = 'TEngineLevelNodes: the log is nil';
  SShutdownIsNil = 'TEngineLevelNodes: the shutdown is nil';
  SGlbspIsNil = 'TEngineLevelNodes: the runner of glBSP is nil';

{ TEngineLevelNodes }

constructor TEngineLevelNodes.Create(const ASource: INodesLumpSource; const ADetector: INodesGlDetector;
  const AFinder: INodesGlMapFinder; const AInputBuilder: INodesGlbspInputBuilder;
  const ATempFiles: ITempFiles; const ASaveFileNames: ISaveFileNames; AHexen: Boolean;
  const ALumps: IEngineLumps; const AZone: IZoneAllocator; const ALog: ILog;
  const AShutdown: IEngineShutdown; const AGlbsp: IEngineGlbspRunner);
begin
  inherited Create;
  if not Assigned(AGlbsp) then
    raise EArgumentNilException.Create(SGlbspIsNil);
  FGlbsp := AGlbsp;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SLogIsNil);
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create(SShutdownIsNil);
  FLog := ALog;
  FShutdown := AShutdown;
  if not Assigned(ASaveFileNames) then
    raise EArgumentNilException.Create(SSaveFileNamesIsNil);
  FSaveFileNames := ASaveFileNames;
  if not Assigned(ASource) then
    raise EArgumentNilException.Create(SSourceIsNil);
  if not Assigned(ADetector) then
    raise EArgumentNilException.Create(SDetectorIsNil);
  if not Assigned(AFinder) then
    raise EArgumentNilException.Create(SFinderIsNil);
  if not Assigned(AInputBuilder) then
    raise EArgumentNilException.Create(SInputBuilderIsNil);
  if not Assigned(ATempFiles) then
    raise EArgumentNilException.Create(STempFilesIsNil);
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create(SLumpsIsNil);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create(SZoneIsNil);
  FLumps := ALumps;
  FZone := AZone;
  FSource := ASource;
  FDetector := ADetector;
  FFinder := AFinder;
  FInputBuilder := AInputBuilder;
  FTempFiles := ATempFiles;
  FHexen := AHexen;
end;

class procedure TEngineLevelNodes.WriteBytes(const AFileName: string; const ABytes: TBytes);
var
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(AFileName, fmCreate);
  try
    if Length(ABytes) > 0 then
      LStream.WriteBuffer(ABytes[0], Length(ABytes));
  finally
    LStream.Free;
  end;
end;

class function TEngineLevelNodes.OffsetOf(AVertex1, AVertex2: Pvertex_t): Integer;
var
  LDeltaX, LDeltaY: Single;
begin
  LDeltaX := (AVertex1.x - AVertex2.x) / FRACUNIT;
  LDeltaY := (AVertex1.y - AVertex2.y) / FRACUNIT;
  Result := Round(Sqrt(LDeltaX * LDeltaX + LDeltaY * LDeltaY) * FRACUNIT);
end;

function TEngineLevelNodes.GlbspOptions: TGlbspOptions;
begin
  if FHexen then
    Result := [goHexen]
  else
    Result := [];
end;

function TEngineLevelNodes.LumpCrc32(ALump: Integer): string;
var
  LBytes: TBytes;
begin
  // 'DEADDEAD' for a lump that is not there, as the old GetLumpCRC32 of m_crc32
  if ALump < 0 then
    Exit('DEADDEAD');
  LBytes := FSource.ReadLump(ALump);
  Result := TCrc32.ToHex(TCrc32.Calculate(Pointer(LBytes)^, Length(LBytes)));
end;

function TEngineLevelNodes.FindGlMapLump(AMapLump: Integer): Integer;
begin
  Result := FFinder.FindGlMapLump(AMapLump);
end;

function TEngineLevelNodes.DetectGlNodesVersion(AGlMapLump: Integer): Integer;
begin
  Result := FDetector.DetectVersion(AGlMapLump);
  if Result > 0 then
    TConsolePrinter.Printf('gld_GetGLNodesVersion(): GL v%d nodes found.'#13#10, [Result]);
end;

function TEngineLevelNodes.BuildGwa(const AMapName: string): string;
var
  LMapLump: Integer;
  LAdler32: Cardinal;
  LPath: string;
  LMapFileName: string;
begin
  LMapLump := FLumps.GetNumForName(AMapName);
  LAdler32 := TNodesAdler32.OfMap(FSource, LMapLump);

  LPath := FSaveFileNames.ResolveName('DATA\');
  TDelphiRoutines.MkDir(LPath);
  LPath := LPath + 'BSP\';
  TDelphiRoutines.MkDir(LPath);

  Result := TDelphiRoutines.fexpand(TNodesFileNames.GwaFileName(LPath, AMapName, LAdler32));
  if TDelphiRoutines.fexists(Result) then
    Exit;

  LMapFileName := FTempFiles.NewTempFile(TNodesFileNames.GlbspInputFileName(AMapName, LAdler32));
  WriteBytes(LMapFileName, FInputBuilder.BuildForMap(LMapLump));

  FGlbsp.BuildGlFriendly(LMapFileName, Result);

  if not TDelphiRoutines.fexists(Result) then
    Result := '';
end;

function TEngineLevelNodes.ReadGwa(const AFileName: string): INodesGwa;
var
  LStream: TFileStream;
  LBytes: TBytes;
begin
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(LBytes, LStream.Size);
    if LStream.Size > 0 then
      LStream.ReadBuffer(LBytes[0], LStream.Size);
  finally
    LStream.Free;
  end;

  try
    Result := TNodesFactory.ReadGwa(LBytes);
  except
    on E: ENodesException do
    begin
      Result := nil;
      FShutdown.Fail(Format('ND_ReadGwa(): %s (%s)', [E.Message, AFileName]));
    end;
  end;

  TNodesBuilderState.glnodesver := Result.Version;
  TConsolePrinter.Printf('ND_ReadGwa(): GL v%d nodes found.'#13#10, [TNodesBuilderState.glnodesver]);
end;

function TEngineLevelNodes.FindGwa(const AMapName: string): INodesGwa;
var
  LFileName: string;
begin
  LFileName := BuildGwa(AMapName);
  if LFileName = '' then
    Result := nil
  else
    Result := ReadGwa(LFileName);
end;

procedure TEngineLevelNodes.LoadVertexes(ALump: Integer; const AGwa: INodesGwa);
var
  LData: Pointer;
  LIndex: Integer;
  LMapVertex: Pmapvertex_t;
  LVertex: Pvertex_t;
  LGlVertexCount: Integer;
  LGlVertexes: TArray<TNodesGlVertex>;
  LMinX, LMaxX, LMinY, LMaxY: Integer;
  LDeltaX, LDeltaY: Integer;
begin
  if not Assigned(AGwa) then
    LGlVertexCount := 0
  else
  begin
    LGlVertexes := AGwa.GlVertexes;
    LGlVertexCount := Length(LGlVertexes);
  end;

  FFirstGlVertex := FLumps.LengthOf(ALump) div SizeOf(mapvertex_t);
  TSetupBaseRoutines.numvertexes := FFirstGlVertex + LGlVertexCount;

  TSetupBaseRoutines.vertexes := FZone.Allocate(TSetupBaseRoutines.numvertexes * SizeOf(vertex_t), ZONE_TAG_LEVEL, nil);

  LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);
  LMapVertex := Pmapvertex_t(LData);

  // JVAL: 20200414 -> Find map boundaries
  LMinX := 100000;
  LMaxX := -100000;
  LMinY := 100000;
  LMaxY := -100000;

  // internal representation as fixed
  LVertex := @TSetupBaseRoutines.vertexes[0];
  for LIndex := 0 to FFirstGlVertex - 1 do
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

  for LIndex := 0 to LGlVertexCount - 1 do
  begin
    LVertex.x := LGlVertexes[LIndex].X;
    LVertex.y := LGlVertexes[LIndex].Y;
    LVertex.amvalidcount := 0;
    LVertex.interpvalidcount := 0;
    Inc(LVertex);
  end;
end;

procedure TEngineLevelNodes.LoadSubsectors(const AGwa: INodesGwa);
var
  LIndex: Integer;
  LSubsector: Psubsector_t;
  LGlSubsectors: TArray<TNodesGlSubsector>;
begin
  LGlSubsectors := AGwa.Subsectors;
  TSetupBaseRoutines.numsubsectors := Length(LGlSubsectors);
  TSetupBaseRoutines.subsectors := FZone.Allocate(TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.subsectors, TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t));

  LSubsector := @TSetupBaseRoutines.subsectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    LSubsector.numlines := LGlSubsectors[LIndex].Count;
    LSubsector.firstline := LGlSubsectors[LIndex].FirstSeg;
    Inc(LSubsector);
  end;
end;

procedure TEngineLevelNodes.LoadNodes(const AGwa: INodesGwa);
var
  LIndex: Integer;
  LCorner: Integer;
  LNode: Pnode_t;
  LGlNodes: TArray<TNodesGlNode>;
begin
  LGlNodes := AGwa.Nodes;
  TSetupBaseRoutines.numnodes := Length(LGlNodes);
  TSetupBaseRoutines.nodes := FZone.Allocate(TSetupBaseRoutines.numnodes * SizeOf(node_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.nodes, TSetupBaseRoutines.numnodes * SizeOf(node_t));

  LNode := @TSetupBaseRoutines.nodes[0];
  for LIndex := 0 to TSetupBaseRoutines.numnodes - 1 do
  begin
    LNode.x := LGlNodes[LIndex].X * FRACUNIT;
    LNode.y := LGlNodes[LIndex].Y * FRACUNIT;
    LNode.dx := LGlNodes[LIndex].DeltaX * FRACUNIT;
    LNode.dy := LGlNodes[LIndex].DeltaY * FRACUNIT;
    LNode.children[0] := LGlNodes[LIndex].RightChild;
    LNode.children[1] := LGlNodes[LIndex].LeftChild;
    for LCorner := 0 to 3 do
      LNode.bbox[0, LCorner] := LGlNodes[LIndex].RightBoundingBox[LCorner] * FRACUNIT;
    for LCorner := 0 to 3 do
      LNode.bbox[1, LCorner] := LGlNodes[LIndex].LeftBoundingBox[LCorner] * FRACUNIT;
    Inc(LNode);
  end;
end;

procedure TEngineLevelNodes.LoadSegs(const AGwa: INodesGwa);
var
  LIndex: Integer;
  LGlSeg: TNodesGlSeg;
  LGlSegs: TArray<TNodesGlSeg>;
  LSeg: Pseg_t;
  LLine: Pline_t;
  LLineNumber: Integer;
  LSide: Integer;
  LSideNumber: Integer;
begin
  LGlSegs := AGwa.Segs;
  TSetupBaseRoutines.numsegs := Length(LGlSegs);
  TSetupBaseRoutines.segs := FZone.Allocate(TSetupBaseRoutines.numsegs * SizeOf(seg_t), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TSetupBaseRoutines.segs, TSetupBaseRoutines.numsegs * SizeOf(seg_t));

  LSeg := @TSetupBaseRoutines.segs[0];
  for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    LGlSeg := LGlSegs[LIndex];
    LSeg.v1 := @TSetupBaseRoutines.vertexes[TNodesGlVertexIndex.Resolve(TNodesBuilderState.glnodesver, LGlSeg.StartVertex, FFirstGlVertex)];
    LSeg.v2 := @TSetupBaseRoutines.vertexes[TNodesGlVertexIndex.Resolve(TNodesBuilderState.glnodesver, LGlSeg.EndVertex, FFirstGlVertex)];

    if LGlSeg.Linedef = Word(1 shl 16 - 1) then
    begin
      LSeg.miniseg := True;
      LSeg.angle := 0;
      LSeg.offset := 0;
      LSeg.linedef := nil;
      LSeg.sidedef := nil;
      LSeg.frontsector := nil;
      LSeg.backsector := nil;
    end
    else
    begin
      LSeg.miniseg := False;
      LSeg.angle := TRendererMain.R_PointToAngle2(LSeg.v1.x, LSeg.v1.y, LSeg.v2.x, LSeg.v2.y);
      LLineNumber := LGlSeg.Linedef;
      LLine := @TSetupBaseRoutines.lines[LLineNumber];
      if LGlSeg.Side <> 0 then
        LSeg.offset := OffsetOf(LSeg.v1, LLine.v2)
      else
        LSeg.offset := OffsetOf(LSeg.v1, LLine.v1);
      LSeg.linedef := LLine;
      LSide := LGlSeg.Side;
      LSeg.sidedef := @TSetupBaseRoutines.sides[LLine.sidenum[LSide]];
      LSeg.frontsector := LSeg.sidedef.sector;
      if LLine.flags and ML_TWOSIDED <> 0 then
      begin
        LSideNumber := LLine.sidenum[LSide xor 1];
        if LSideNumber = -1 then
        begin
          FLog.Warning(Format('ND_LoadSegs(): Line %d is marked with ML_TWOSIDED flag without backsector'#13#10, [LLineNumber]));
          LLine.flags := LLine.flags and not ML_TWOSIDED;
          LSeg.backsector := nil;
        end
        else
          LSeg.backsector := TSetupBaseRoutines.sides[LSideNumber].sector;
      end
      else
        LSeg.backsector := nil;
    end;
    Inc(LSeg);
  end;
end;

procedure TEngineLevelNodes.CheckNodes(const AMapName: string);
var
  LMapLump: Integer;
  LLayout: TNodesMapLayout;
  LBaseName: string;
  LOutFileName: string;
  LWadFileName: string;
  LMapFolder: string;
begin
  LMapLump := FLumps.GetNumForName(AMapName);
  if (LMapLump < 0) or (LMapLump >= FLumps.Count - 1) then
    Exit;

  LLayout := TNodesMapScanner.Scan(FSource, LMapLump, FHexen);

  if LLayout.IsComplete(FHexen) then
    Exit; // Nothing to do

  // Check if we can build the nodes
  if not LLayout.CanBuildNodes then
  begin
    FLog.Warning('ND_NodesCheck(): Missing critical map data to play the map'#13#10);
    Exit;
  end;

  LMapFolder := FSaveFileNames.ResolveName('DATA\');
  TDelphiRoutines.MkDir(LMapFolder);
  LMapFolder := LMapFolder + 'WADS\';
  TDelphiRoutines.MkDir(LMapFolder);
  LBaseName := TNodesFileNames.RebuiltMapName(LMapFolder, AMapName,
    [LumpCrc32(LMapLump + LLayout.Linedefs), LumpCrc32(LMapLump + LLayout.Sidedefs),
     LumpCrc32(LMapLump + LLayout.Vertexes), LumpCrc32(LMapLump + LLayout.Sectors)]);
  LWadFileName := LBaseName + '.wad';

  if not TDelphiRoutines.fexists(LWadFileName) then
  begin
    LOutFileName := LBaseName + '.out';
    FTempFiles.Declare(LOutFileName);

    WriteBytes(LOutFileName, FInputBuilder.BuildForMapWithoutNodes(LMapLump, LLayout));

    // Build the nodes
    TConsolePrinter.Printf(#13#10'  ND_NodesCheck: Building GL-Friendly nodes for %s'#13#10, [AMapName]);

    if not FGlbsp.Run(LOutFileName, LWadFileName, GlbspOptions) then
    begin
      TConsolePrinter.Printf(#13#10);
      FLog.Warning(Format('ND_NodesCheck(): Failed to build GL-Friendly nodes for %s'#13#10, [LOutFileName]));
      Exit;
    end;
    TConsolePrinter.Printf(#13#10);
  end;

  FLumps.RuntimeLoadFile(LWadFileName);
end;

end.
