{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the software renderer in the loading of a level        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.RendererSteps;

{$I Doom32.inc}

interface

uses
  DelphiDoom.GameState.Intf,
  DelphiDoom.Engine.Level.Intf,
  DelphiDoom.Engine.Level.RendererSteps.Intf;

type
  /// <summary>
  ///   ILevelRendererSteps of the software executables: the vertexes are the ones of the map, the walls
  ///   are prepared after the geometry and the cache of the columns is cleared after the specials
  /// </summary>
  TEngineLevelRendererSteps = class(TInterfacedObject, ILevelRendererSteps)
  strict private
    FMap: ILevelMapReader;
    FGame: IGameContext;
    FRules: ILevelGameRules;
    procedure Trace(const AStep: string);
  public
    /// <summary>The steps of the software renderer</summary>
    /// <param name="AMap">Reads the vertexes of the map</param>
    /// <param name="AGame">Says when the steps are printed (-devparm)</param>
    /// <param name="ARules">Says if the game prints the steps of the loading</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const AMap: ILevelMapReader; const AGame: IGameContext;
      const ARules: ILevelGameRules);
    /// <summary>Nothing to free: the data of the software renderer are in the zone memory</summary>
    procedure ReleaseLevel;
    /// <summary>Always False: the software renderer has no nodes of its own</summary>
    function FindOwnNodes(AMapLump: Integer): Boolean;
    /// <summary>The vertexes of the lump of the map</summary>
    procedure LoadVertexes(ALump: Integer);
    /// <summary>The fields of R_WiggleFix and of the visslopes of every sector</summary>
    procedure CompleteSectors;
    /// <summary>Nothing: the software renderer prepares the segs in PrecalcGeometry</summary>
    procedure CompleteSegs;
    /// <summary>Always False</summary>
    function LoadOwnNodes: Boolean;
    /// <summary>Nothing to say: the nodes of the map are the expected ones</summary>
    procedure ReportStandardNodes;
    /// <summary>Checks the boundaries of the map and prepares the segs (R_CalcSectors, R_PrecalcSegs)</summary>
    procedure PrecalcGeometry;
    /// <summary>Clears the cache of the columns of 32 bits (R_Clear32Cache)</summary>
    procedure PrepareCaches;
    /// <summary>Nothing: the software renderer has no data of the level of its own to build</summary>
    procedure PreprocessLevel;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  p_setup,
  r_cache_main,
  r_defs,
  r_segs2;

const
  SMapIsNil = 'TEngineLevelRendererSteps: the reader of the map is nil';
  SGameIsNil = 'TEngineLevelRendererSteps: the game context is nil';
  SRulesIsNil = 'TEngineLevelRendererSteps: the rules of the game are nil';

{ TEngineLevelRendererSteps }

constructor TEngineLevelRendererSteps.Create(const AMap: ILevelMapReader; const AGame: IGameContext;
  const ARules: ILevelGameRules);
begin
  inherited Create;
  if not Assigned(AMap) then
    raise EArgumentNilException.Create(SMapIsNil);
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SGameIsNil);
  if not Assigned(ARules) then
    raise EArgumentNilException.Create(SRulesIsNil);
  FMap := AMap;
  FGame := AGame;
  FRules := ARules;
end;

procedure TEngineLevelRendererSteps.Trace(const AStep: string);
begin
  if FRules.TracesSteps and FGame.IsDeveloperMode then
    TConsolePrinter.Printf('  %s'#13#10, [AStep]);
end;

procedure TEngineLevelRendererSteps.ReleaseLevel;
begin
end;

function TEngineLevelRendererSteps.FindOwnNodes(AMapLump: Integer): Boolean;
begin
  Result := False;
end;

procedure TEngineLevelRendererSteps.LoadVertexes(ALump: Integer);
begin
  FMap.LoadVertexes(ALump);
end;

procedure TEngineLevelRendererSteps.CompleteSectors;
var
  LIndex: Integer;
  LSector: Psector_t;
begin
  LSector := @TSetupBaseRoutines.sectors[0];
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    // [kb] For R_WiggleFix
    LSector.cachedheight := 0;
    LSector.scaleindex := 0;
    // JVAL: 20201225 - Speed up maps with large number of slopes
    LSector.floorvisslope := -1;
    LSector.ceilingvisslope := -1;
    Inc(LSector);
  end;
end;

procedure TEngineLevelRendererSteps.CompleteSegs;
begin
end;

function TEngineLevelRendererSteps.LoadOwnNodes: Boolean;
begin
  Result := False;
end;

procedure TEngineLevelRendererSteps.ReportStandardNodes;
begin
end;

procedure TEngineLevelRendererSteps.PrecalcGeometry;
begin
  Trace('R_CalcSectors');
  TRendererSegs2.R_CalcSectors; // JVAL 20200105 - Check the map boundaries
  Trace('R_PrecalcSegs');
  // https://www.doomworld.com/forum/topic/70288-dynamic-wiggletall-sector-fix-for-fixed-point-software-renderer/?do=findComment&comment=1340433
  TRendererSegs2.R_PrecalcSegs;
end;

procedure TEngineLevelRendererSteps.PrepareCaches;
begin
  if FGame.IsDeveloperMode then
    TConsolePrinter.Printf('R_Clear32Cache()'#13#10);
  Trace('R_Clear32Cache');
  TRendererCacheMain.R_Clear32Cache;
end;

procedure TEngineLevelRendererSteps.PreprocessLevel;
begin
end;

end.
