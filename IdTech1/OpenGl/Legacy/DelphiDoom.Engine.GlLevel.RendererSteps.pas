{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the OpenGL renderer in the loading of a level          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlLevel.RendererSteps;

{$I Doom32.inc}

interface

uses
  DelphiDoom.GameState.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Level.Intf,
  DelphiDoom.Engine.Level.RendererSteps.Intf;

type
  /// <summary>
  ///   ILevelRendererSteps of the OpenGL executables: the GL nodes of the WAD (gl_setup) and the data of the
  ///   renderer, freed before the next level and built after the graphics are precached (gl_render)
  /// </summary>
  TEngineGlLevelRendererSteps = class(TInterfacedObject, ILevelRendererSteps)
  strict private
    FMap: ILevelMapReader;
    FNodes: ILevelNodes;
    FGame: IGameContext;
    FLumps: IEngineLumps;
  public
    /// <summary>The steps of the OpenGL renderer</summary>
    /// <param name="AMap">Reads the subsectors and the nodes in the format of the map</param>
    /// <param name="ANodes">Finds the GL nodes of the map and their version</param>
    /// <param name="AGame">Says when the steps are printed (-devparm)</param>
    /// <param name="ALumps">Gives the name of the lump of the GL nodes</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const AMap: ILevelMapReader; const ANodes: ILevelNodes; const AGame: IGameContext;
      const ALumps: IEngineLumps);
    /// <summary>Frees the data of the previous level (gld_CleanMemory)</summary>
    procedure ReleaseLevel;
    /// <summary>
    ///   Looks for the GL nodes of the map, if they are wanted; sets glmapnum and glnodesver, True when the
    ///   version is known
    /// </summary>
    function FindOwnNodes(AMapLump: Integer): Boolean;
    /// <summary>The vertexes of the map followed by the GL ones (P_GLLoadVertexes)</summary>
    procedure LoadVertexes(ALump: Integer);
    /// <summary>Nothing: the OpenGL renderer has no field of the sectors to set here</summary>
    procedure CompleteSectors;
    /// <summary>The number and the length of every seg; a miniseg has no length</summary>
    procedure CompleteSegs;
    /// <summary>The subsectors, nodes and segs of the GL nodes; False if the map has none</summary>
    function LoadOwnNodes: Boolean;
    /// <summary>Says that the standard nodes are used</summary>
    procedure ReportStandardNodes;
    /// <summary>Nothing: the OpenGL renderer prepares its geometry in PreprocessLevel</summary>
    procedure PrecalcGeometry;
    /// <summary>Nothing: no cache of columns</summary>
    procedure PrepareCaches;
    /// <summary>Builds the data of the renderer for the level (gld_PreprocessLevel)</summary>
    procedure PreprocessLevel;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdata,
  g_game,
  gl_render,
  gl_setup,
  nd_main,
  p_setup,
  p_udmf,
  r_defs;

const
  SMapIsNil = 'TEngineGlLevelRendererSteps: the reader of the map is nil';
  SNodesIsNil = 'TEngineGlLevelRendererSteps: the nodes of the level are nil';
  SGameIsNil = 'TEngineGlLevelRendererSteps: the game context is nil';
  SLumpsIsNil = 'TEngineGlLevelRendererSteps: the lumps are nil';

{ TEngineGlLevelRendererSteps }

constructor TEngineGlLevelRendererSteps.Create(const AMap: ILevelMapReader; const ANodes: ILevelNodes;
  const AGame: IGameContext; const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(AMap) then
    raise EArgumentNilException.Create(SMapIsNil);
  if not Assigned(ANodes) then
    raise EArgumentNilException.Create(SNodesIsNil);
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SGameIsNil);
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create(SLumpsIsNil);
  FMap := AMap;
  FNodes := ANodes;
  FGame := AGame;
  FLumps := ALumps;
end;

procedure TEngineGlLevelRendererSteps.ReleaseLevel;
begin
  TGlRenderRoutines.gld_CleanMemory; // JVAL OPENGL
end;

function TEngineGlLevelRendererSteps.FindOwnNodes(AMapLump: Integer): Boolean;
begin
  Result := False;
  if TSetupBaseRoutines.useglnodesifavailable and not TGameRoutines.G_NeedsCompatibilityMode and not TUdmfState.hasudmfdata then
  begin
    TGlSetupRoutines.glmapnum := FNodes.FindGlMapLump(AMapLump);
    TNodesBuilderState.glnodesver := FNodes.DetectGlNodesVersion(TGlSetupRoutines.glmapnum);
    Result := TNodesBuilderState.glnodesver > 0;
  end
  else
  begin
    TGlSetupRoutines.glmapnum := -1;
    TNodesBuilderState.glnodesver := 0;
  end;
end;

procedure TEngineGlLevelRendererSteps.LoadVertexes(ALump: Integer);
begin
  TGlSetupRoutines.P_GLLoadVertexes(ALump, TGlSetupRoutines.glmapnum + Ord(ML_GL_VERTS));
end;

procedure TEngineGlLevelRendererSteps.CompleteSectors;
begin
end;

procedure TEngineGlLevelRendererSteps.CompleteSegs;
var
  LIndex: Integer;
  LSeg: Pseg_t;
begin
  LSeg := @TSetupBaseRoutines.segs[0];
  for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    LSeg.iSegID := LIndex;
    if LSeg.miniseg then
      LSeg.length := 0
    else
      LSeg.length := TGlSetupRoutines.GetDistance(LSeg.v2.x - LSeg.v1.x, LSeg.v2.y - LSeg.v1.y);
    Inc(LSeg);
  end;
end;

function TEngineGlLevelRendererSteps.LoadOwnNodes: Boolean;
var
  LGlMapName: string;
begin
  // glnodesver is read again: the GWA built after FindOwnNodes writes it too
  Result := (TNodesBuilderState.glnodesver > 0) and (TGlSetupRoutines.glmapnum <> -1);
  if not Result then
    Exit;

  LGlMapName := FLumps.NameOf(TGlSetupRoutines.glmapnum);
  TConsolePrinter.Printf(' GL nodes v%d found (%s)'#13#10, [TNodesBuilderState.glnodesver, LGlMapName]);
  if TNodesBuilderState.glnodesver >= 3 then
    TGlSetupRoutines.P_LoadSubsectorsV3V5(TGlSetupRoutines.glmapnum + Ord(ML_GL_SSECT))
  else
    FMap.LoadSubsectors(TGlSetupRoutines.glmapnum + Ord(ML_GL_SSECT));
  if TNodesBuilderState.glnodesver >= 4 then
    TGlSetupRoutines.P_LoadNodesV4V5(TGlSetupRoutines.glmapnum + Ord(ML_GL_NODES))
  else
    FMap.LoadNodes(TGlSetupRoutines.glmapnum + Ord(ML_GL_NODES));
  TGlSetupRoutines.P_LoadGLSegs(TGlSetupRoutines.glmapnum + Ord(ML_GL_SEGS));
end;

procedure TEngineGlLevelRendererSteps.ReportStandardNodes;
begin
  TConsolePrinter.Printf(' GL nodes not found, using standard nodes'#13#10);
end;

procedure TEngineGlLevelRendererSteps.PrecalcGeometry;
begin
end;

procedure TEngineGlLevelRendererSteps.PrepareCaches;
begin
end;

procedure TEngineGlLevelRendererSteps.PreprocessLevel;
begin
  if FGame.IsDeveloperMode then
    TConsolePrinter.Printf('gld_PreprocessLevel()'#13#10);
  TGlRenderRoutines.gld_PreprocessLevel; // JVAL OPENGL
end;

end.
