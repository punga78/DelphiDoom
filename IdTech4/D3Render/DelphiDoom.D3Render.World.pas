{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the world of a map                        }
{                                                                              }
{  Port of the logic of idRenderWorldLocal without drawing: InitFromMap,       }
{  FreeWorld, ClearWorld, AddWorldModelEntities, CheckAreaForPortalSky         }
{  (RenderWorld_load.cpp) and the queries of RenderWorld.cpp and               }
{  RenderWorld_portals.cpp, of the Doom 3 GPL Source Code. Copyright (C)       }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.World;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.MapFile.Proc.Intf, DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.AreaTree,
  DelphiDoom.D3Render.PortalGraph, DelphiDoom.D3Render.AreaRefs, DelphiDoom.D3Render.EntityDefs,
  DelphiDoom.D3Render.LightDefs, DelphiDoom.D3Render.ViewFinder, DelphiDoom.D3Render.RenderState,
  DelphiDoom.D3Render.Interactions, DelphiDoom.D3Render.DynamicModels, DelphiDoom.D3Render.FrustumAreas,
  DelphiDoom.D3Render.InteractionBuilder, DelphiDoom.D3Render.Frontend, DelphiDoom.D3Render.Areas.Intf,
  DelphiDoom.D3Render.Portals.Intf, DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.Views.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf, DelphiDoom.D3Render.PortalFog, DelphiDoom.D3Render.LightPortalFlow,
  DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Render.Settings.Intf, DelphiDoom.D3Render.World.Intf,
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.Decals.Intf,
  DelphiDoom.D3Render.DecalProjector, DelphiDoom.D3Render.ModelResolver.Intf, DelphiDoom.D3Render.ModelResolution.Intf,
  DelphiDoom.D3Render.EntityHandles.Intf, DelphiDoom.D3Render.LightHandles.Intf;

type
  /// <summary>
  ///   The render world of a map without drawing (idRenderWorldLocal): the node tree, the portals and their state,
  ///   the entity and light definitions with the areas they are in, the flow of a view through the portals and the
  ///   frontend that makes the surfaces a view draws, with the interactions of lights and entities.
  ///   <para>A new world has no area and no node (the original before InitFromMap). A map is always read again
  ///   (the time stamp of the original, which keeps the same map, is not ported). The world owns its parts, the
  ///   definitions, the interactions and the counters of the render system (<c>tr</c>, which outlive the loads);
  ///   it is counted by reference (all its contracts are the same object).</para>
  /// </summary>
  TD3RenderWorld = class(TInterfacedObject, ID3RenderWorld, ID3RenderAreas, ID3RenderPortals, ID3RenderDefs,
    ID3RenderViews, ID3RenderScenes, ID3RenderSettings, ID3RenderDecals, ID3RenderModelResolution,
    ID3RenderEntityHandles, ID3RenderLightHandles)
  strict private
    FReader: IProcFileReader;
    FLog: IIdLibLog;
    FMaterials: ID3RenderMaterials;
    FCleanup: ID3SurfaceCleanup;
    FState: TD3RenderState;
    FMapName: AnsiString;
    FTree: TD3AreaTree;
    FGraph: TD3PortalGraph;
    FRefs: TD3AreaReferences;
    FInteractions: TD3InteractionTable;
    FEntities: TD3EntityDefList;
    FLights: TD3LightDefList;
    FFog: TD3PortalFog;
    FFlow: TD3LightPortalFlow;
    FUseLightPortalFlow: Boolean;
    FFinder: TD3ViewFinder;
    FFrustumAreas: TD3FrustumAreaFlood;
    FDynamicModels: TD3DynamicModels;
    FBuilder: TD3InteractionBuilder;
    FFrontend: TD3RenderFrontend;
    FDecalProjector: TD3DecalProjector;
    FProcModels: TDictionary<AnsiString, ID3RenderModel>;
    FModelResolvers: TArray<ID3RenderModelResolver>;
    // the _BEAM model of the model manager, made at its first request
    FBeamModel: ID3RenderModel;
    procedure Printf(const AMessage: string);
    procedure Build(const ATree: TD3AreaTree; const AGraph: TD3PortalGraph);
    procedure FreeWorld;
    procedure ClearWorld;
    procedure BuildFromFile(const AFile: TProcFile);
    procedure AddWorldModelEntities(const AFile: TProcFile);
  public
    /// <summary>
    ///   A world that reads the .proc files with the reader and finds the materials of the frontend; the log
    ///   (messages) may be nil, the materials may not; with a cleanup the surfaces of the .proc models have their
    ///   triangles and the frontend makes the light triangles and the shadow volumes (nil: decisions only)
    /// </summary>
    constructor Create(const AReader: IProcFileReader; const ALog: IIdLibLog; const AMaterials: ID3RenderMaterials;
      const ACleanup: ID3SurfaceCleanup = nil);
    destructor Destroy; override;
  protected
    // the contracts are reached through the interfaces (documented there)
    // ID3RenderWorld
    function InitFromMap(const AName: AnsiString): Boolean;
    function MapName: AnsiString;
    function Areas: ID3RenderAreas;
    function Portals: ID3RenderPortals;
    function Defs: ID3RenderDefs;
    function Views: ID3RenderViews;
    // ID3RenderAreas
    function NumAreas: Integer;
    function PointInArea(const APoint: TIdVec3): Integer;
    function BoundsInAreas(const ABounds: TGeoBounds; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    function NumPortalsInArea(const AAreaNum: Integer): Integer;
    function GetPortal(const AAreaNum, APortalNum: Integer): TD3ExitPortal;
    function CheckAreaForPortalSky(const AAreaNum: Integer): Boolean;
    // ID3RenderPortals
    function NumPortals: Integer;
    function FindPortal(const ABounds: TGeoBounds): Integer;
    procedure SetPortalState(const AHandle, ABlockTypes: Integer);
    function GetPortalState(const AHandle: Integer): Integer;
    function AreasAreConnected(const AAreaNum1, AAreaNum2, AConnection: Integer): Boolean;
    // ID3RenderDefs
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    procedure FreeEntityDef(const AHandle: Integer);
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    function NumEntityDefs: Integer;
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    procedure FreeLightDef(const AHandle: Integer);
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    function LightArea(const AHandle: Integer): Integer;
    function NumLightDefs: Integer;
    // ID3RenderViews
    function FindView(const AView: TD3RenderView): TD3ViewResult;
    // ID3RenderScenes
    function RenderScene(const AView: TD3RenderView): TD3SceneResult;
    function NumInteractions: Integer;
    function FindProcModel(const AName: AnsiString): ID3RenderModel;
    // ID3RenderSettings
    function UseLightPortalFlow: Boolean;
    procedure SetUseLightPortalFlow(const AValue: Boolean);
    // ID3RenderDecals
    procedure ProjectDecalOntoWorld(const AWinding: array of TGeoTexturedPoint; const AProjectionOrigin: TIdVec3;
      const AParallel: Boolean; const AFadeDepth: Single; const AMaterialName: AnsiString; const AStartTime: Integer);
    procedure ProjectDecal(const AEntityHandle: Integer; const AWinding: array of TGeoTexturedPoint;
      const AProjectionOrigin: TIdVec3; const AParallel: Boolean; const AFadeDepth: Single;
      const AMaterialName: AnsiString; const AStartTime: Integer);
    procedure ProjectOverlay(const AEntityHandle: Integer; const ALocalTextureAxis: TD3OverlayAxes;
      const AMaterialName: AnsiString);
    // ID3RenderModelResolution
    procedure AddModelResolver(const AResolver: ID3RenderModelResolver);
    function NumModelResolvers: Integer;
    procedure RemoveDecals(const AEntityHandle: Integer);
    function DecalStats(const AEntityHandle: Integer): TD3DecalStats;
    // ID3RenderEntityHandles
    function IsEntityDef(const AHandle: Integer): Boolean;
    // ID3RenderLightHandles
    function IsLightDef(const AHandle: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MapFile.Proc.Types, DelphiDoom.MapFile.Proc.Model,
  DelphiDoom.MapFile.Proc.ShadowModel, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.ProcAreaModel, DelphiDoom.D3Render.ProcShadowModel, DelphiDoom.D3Render.BeamModel;

const
  SNotFound = 'idRenderWorldLocal::InitFromMap: %s not found';
  SBadAreaModel = 'idRenderWorldLocal::InitFromMap: bad area model lookup';
  SAreaModelName = '_area%d';
  // model names of the form _area* are static parts of the world (idRenderModelStatic::InitEmpty)
  SAreaModelPrefix: AnsiString = '_area';
  SBadAreaNum = 'CheckAreaForPortalSky: area %d of %d';
  SNilModelResolver = 'AResolver';

{ TD3RenderWorld }

constructor TD3RenderWorld.Create(const AReader: IProcFileReader; const ALog: IIdLibLog;
  const AMaterials: ID3RenderMaterials; const ACleanup: ID3SurfaceCleanup);
begin
  inherited Create;
  FReader := AReader;
  FLog := ALog;
  FMaterials := AMaterials;
  FCleanup := ACleanup;
  FState := TD3RenderState.Create;
  FProcModels := TDictionary<AnsiString, ID3RenderModel>.Create;
  FUseLightPortalFlow := True;
  Build(TD3AreaTree.Create(nil, 0), TD3PortalGraph.Create(0, []));
end;

destructor TD3RenderWorld.Destroy;
begin
  FreeWorld;
  FProcModels.Free;
  FState.Free;
  inherited Destroy;
end;

procedure TD3RenderWorld.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Printf(AMessage + #10);
end;

procedure TD3RenderWorld.Build(const ATree: TD3AreaTree; const AGraph: TD3PortalGraph);
begin
  FTree := ATree;
  FGraph := AGraph;
  FRefs := TD3AreaReferences.Create(FGraph.NumAreas);
  FInteractions := TD3InteractionTable.Create;
  FEntities := TD3EntityDefList.Create(FTree, FRefs, FInteractions, FLog);
  FFog := TD3PortalFog.Create(FGraph);
  FLights := TD3LightDefList.Create(FTree, FRefs, FInteractions, FMaterials, FLog);
  FLights.Fog := FFog;
  FFlow := TD3LightPortalFlow.Create(FGraph, FRefs);
  if FUseLightPortalFlow then
    FLights.Flow := FFlow;
  FFinder := TD3ViewFinder.Create(FTree, FGraph, FRefs, FFog);
  FFrustumAreas := TD3FrustumAreaFlood.Create(FGraph);
  FDynamicModels := TD3DynamicModels.Create(FInteractions, FState);
  FBuilder := TD3InteractionBuilder.Create(FRefs, FInteractions, FMaterials, FDynamicModels, FFrustumAreas);
  FFrontend := TD3RenderFrontend.Create(FFinder, FEntities, FLights, FInteractions, FMaterials, FState,
    FDynamicModels, FBuilder);
  FDecalProjector := TD3DecalProjector.Create(FTree, FRefs, FEntities, FMaterials, FDynamicModels);
end;

procedure TD3RenderWorld.FreeWorld;
begin
  FreeAndNil(FDecalProjector);
  FreeAndNil(FFrontend);
  FreeAndNil(FBuilder);
  FreeAndNil(FDynamicModels);
  FreeAndNil(FFrustumAreas);
  FreeAndNil(FFinder);
  // the definitions first: they take their interactions and their references out of the areas
  FreeAndNil(FLights);
  // the lights give their fogged portals back when they are freed
  FreeAndNil(FFog);
  FreeAndNil(FFlow);
  FreeAndNil(FEntities);
  FreeAndNil(FInteractions);
  FreeAndNil(FRefs);
  FreeAndNil(FGraph);
  FreeAndNil(FTree);
  FProcModels.Clear;
end;

procedure TD3RenderWorld.ClearWorld;
begin
  FreeWorld;
  // even though we only have a single area, create a node that has both children pointing at it
  Build(TD3AreaTree.CreateSingleArea, TD3PortalGraph.Create(1, []));
end;

procedure TD3RenderWorld.BuildFromFile(const AFile: TProcFile);
var
  LNodes: TArray<TD3AreaNode>;
  LPortals: TArray<TD3PortalSource>;
  LIndex: Integer;
begin
  // if it was a trivial map without any areas, create a single area
  if AFile.NumAreas = 0 then
  begin
    ClearWorld;
    Exit;
  end;
  SetLength(LNodes, AFile.Nodes.Count);
  for LIndex := 0 to AFile.Nodes.Count - 1 do
  begin
    LNodes[LIndex].Plane := AFile.Nodes[LIndex].Plane;
    LNodes[LIndex].Children[0] := AFile.Nodes[LIndex].PositiveChild;
    LNodes[LIndex].Children[1] := AFile.Nodes[LIndex].NegativeChild;
  end;
  SetLength(LPortals, AFile.Portals.Count);
  for LIndex := 0 to AFile.Portals.Count - 1 do
  begin
    LPortals[LIndex].Area1 := AFile.Portals[LIndex].PositiveArea;
    LPortals[LIndex].Area2 := AFile.Portals[LIndex].NegativeArea;
    LPortals[LIndex].Points := AFile.Portals[LIndex].Points;
  end;
  FreeWorld;
  // the tree computes the common children of its nodes (CommonChildrenArea_r)
  Build(TD3AreaTree.Create(LNodes, AFile.NumAreas), TD3PortalGraph.Create(AFile.NumAreas, LPortals));
end;

procedure TD3RenderWorld.AddWorldModelEntities(const AFile: TProcFile);
var
  LIndex: Integer;
  LModel: TProcModel;
  LShadowModel: TProcShadowModel;
  LAreaModel: ID3RenderModel;
  LPrefix: AnsiString;
begin
  LPrefix := SAreaModelPrefix;
  // the models of the file are kept by name, as the model manager of the original keeps them; FinishSurfaces adds
  // the back sides of the two sided lit materials
  for LModel in AFile.Models do
    FProcModels.AddOrSetValue(LModel.Name, TD3ProcAreaModel.Create(LModel,
      Copy(LModel.Name, 1, Length(LPrefix)) = LPrefix, FCleanup, FMaterials));
  for LShadowModel in AFile.ShadowModels do
    FProcModels.AddOrSetValue(LShadowModel.Name, TD3ProcShadowModel.Create(LShadowModel));

  // add the world model for each portal area: not by its bounds, explicitly into the correct area
  for LIndex := 0 to FGraph.NumAreas - 1 do
  begin
    if not FProcModels.TryGetValue(AnsiString(Format(SAreaModelName, [LIndex])), LAreaModel) then
      raise ED3RenderException.Create(SBadAreaModel);
    FEntities.AddWorldArea(LIndex, LAreaModel);
  end;
end;

function TD3RenderWorld.InitFromMap(const AName: AnsiString): Boolean;
var
  LFile: TProcFile;
begin
  // if this is an empty world, initialize manually
  if AName = '' then
  begin
    FMapName := '';
    ClearWorld;
    Exit(True);
  end;

  FreeWorld;
  Build(TD3AreaTree.Create(nil, 0), TD3PortalGraph.Create(0, []));
  FMapName := '';
  LFile := FReader.Parse(AName);
  if not Assigned(LFile) then
  begin
    Printf(Format(SNotFound, [string(AName) + '.' + PROC_FILE_EXT]));
    ClearWorld;
    Exit(False);
  end;
  try
    FMapName := AName;
    BuildFromFile(LFile);
    AddWorldModelEntities(LFile);
  finally
    LFile.Free;
  end;
  Result := True;
end;

function TD3RenderWorld.MapName: AnsiString;
begin
  Result := FMapName;
end;

function TD3RenderWorld.Areas: ID3RenderAreas;
begin
  Result := Self;
end;

function TD3RenderWorld.Portals: ID3RenderPortals;
begin
  Result := Self;
end;

function TD3RenderWorld.Defs: ID3RenderDefs;
begin
  Result := Self;
end;

function TD3RenderWorld.Views: ID3RenderViews;
begin
  Result := Self;
end;

function TD3RenderWorld.NumAreas: Integer;
begin
  Result := FGraph.NumAreas;
end;

function TD3RenderWorld.PointInArea(const APoint: TIdVec3): Integer;
begin
  Result := FTree.PointInArea(APoint);
end;

function TD3RenderWorld.BoundsInAreas(const ABounds: TGeoBounds; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  Result := FTree.BoundsInAreas(ABounds, AAreas, AMaxAreas);
end;

function TD3RenderWorld.NumPortalsInArea(const AAreaNum: Integer): Integer;
begin
  Result := FGraph.NumPortalsInArea(AAreaNum);
end;

function TD3RenderWorld.GetPortal(const AAreaNum, APortalNum: Integer): TD3ExitPortal;
begin
  Result := FGraph.GetPortal(AAreaNum, APortalNum);
end;

function TD3RenderWorld.CheckAreaForPortalSky(const AAreaNum: Integer): Boolean;
var
  LEntity: TD3RenderEntityLocal;
begin
  if (AAreaNum < 0) or (AAreaNum >= FRefs.NumAreas) then
    raise ED3RenderException.CreateFmt(SBadAreaNum, [AAreaNum, FRefs.NumAreas]);
  for LEntity in FRefs.EntitiesOf(AAreaNum) do
    if LEntity.NeedsPortalSky then
      Exit(True);
  Result := False;
end;

function TD3RenderWorld.NumPortals: Integer;
begin
  Result := FGraph.NumPortals;
end;

function TD3RenderWorld.FindPortal(const ABounds: TGeoBounds): Integer;
begin
  Result := FGraph.FindPortal(ABounds);
end;

procedure TD3RenderWorld.SetPortalState(const AHandle, ABlockTypes: Integer);
begin
  FGraph.SetPortalState(AHandle, ABlockTypes);
end;

function TD3RenderWorld.GetPortalState(const AHandle: Integer): Integer;
begin
  Result := FGraph.GetPortalState(AHandle);
end;

function TD3RenderWorld.AreasAreConnected(const AAreaNum1, AAreaNum2, AConnection: Integer): Boolean;
begin
  Result := FGraph.AreasAreConnected(AAreaNum1, AAreaNum2, AConnection);
end;

function TD3RenderWorld.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := FEntities.Add(AParms);
end;

procedure TD3RenderWorld.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  FEntities.Update(AHandle, AParms);
end;

procedure TD3RenderWorld.FreeEntityDef(const AHandle: Integer);
begin
  FEntities.FreeDef(AHandle);
end;

function TD3RenderWorld.GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  Result := FEntities.GetParms(AHandle, AParms);
end;

function TD3RenderWorld.EntityAreas(const AHandle: Integer): TArray<Integer>;
var
  LDef: TD3RenderEntityLocal;
begin
  LDef := FEntities.Find(AHandle);
  if Assigned(LDef) then
    Result := LDef.Areas.ToArray
  else
    Result := nil;
end;

function TD3RenderWorld.NumEntityDefs: Integer;
begin
  Result := FEntities.Count;
end;

function TD3RenderWorld.IsEntityDef(const AHandle: Integer): Boolean;
begin
  Result := Assigned(FEntities.Find(AHandle));
end;

function TD3RenderWorld.IsLightDef(const AHandle: Integer): Boolean;
begin
  Result := Assigned(FLights.Find(AHandle));
end;

function TD3RenderWorld.NumLightDefs: Integer;
begin
  Result := FLights.Count;
end;

function TD3RenderWorld.AddLightDef(const AParms: TD3RenderLightParms): Integer;
begin
  Result := FLights.Add(AParms);
end;

procedure TD3RenderWorld.UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
  FLights.Update(AHandle, AParms);
end;

procedure TD3RenderWorld.FreeLightDef(const AHandle: Integer);
begin
  FLights.FreeDef(AHandle);
end;

function TD3RenderWorld.GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  Result := FLights.GetParms(AHandle, AParms);
end;

function TD3RenderWorld.LightAreas(const AHandle: Integer): TArray<Integer>;
var
  LLight: TD3RenderLightLocal;
begin
  LLight := FLights.Find(AHandle);
  if Assigned(LLight) then
    Result := LLight.Areas.ToArray
  else
    Result := nil;
end;

function TD3RenderWorld.LightArea(const AHandle: Integer): Integer;
var
  LLight: TD3RenderLightLocal;
begin
  LLight := FLights.Find(AHandle);
  if Assigned(LLight) then
    Result := LLight.AreaNum
  else
    Result := -1;
end;

function TD3RenderWorld.FindView(const AView: TD3RenderView): TD3ViewResult;
begin
  Result := FFinder.FindView(AView);
end;

function TD3RenderWorld.RenderScene(const AView: TD3RenderView): TD3SceneResult;
begin
  Result := FFrontend.RenderView(AView);
end;

function TD3RenderWorld.NumInteractions: Integer;
begin
  Result := FInteractions.Count;
end;

function TD3RenderWorld.FindProcModel(const AName: AnsiString): ID3RenderModel;
var
  LResolver: ID3RenderModelResolver;
begin
  if FProcModels.TryGetValue(AName, Result) then
    Exit;
  // the beam model of idRenderModelManagerLocal::Init, found by a name in any case as the models of the manager
  if SameText(string(AName), string(D3_BEAM_MODEL_NAME)) then
  begin
    if not Assigned(FBeamModel) then
      FBeamModel := TD3BeamRenderModel.Create;
    Exit(FBeamModel);
  end;
  // renderModelManager->FindModel: the files that are not models of the .proc (particle systems...)
  for LResolver in FModelResolvers do
  begin
    Result := LResolver.FindModel(AName);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
end;

procedure TD3RenderWorld.AddModelResolver(const AResolver: ID3RenderModelResolver);
begin
  if not Assigned(AResolver) then
    raise EArgumentNilException.Create(SNilModelResolver);
  FModelResolvers := FModelResolvers + [AResolver];
end;

function TD3RenderWorld.NumModelResolvers: Integer;
begin
  Result := Length(FModelResolvers);
end;

function TD3RenderWorld.UseLightPortalFlow: Boolean;
begin
  Result := FUseLightPortalFlow;
end;

procedure TD3RenderWorld.SetUseLightPortalFlow(const AValue: Boolean);
begin
  FUseLightPortalFlow := AValue;
  if AValue then
    FLights.Flow := FFlow
  else
    FLights.Flow := nil;
end;

procedure TD3RenderWorld.ProjectDecalOntoWorld(const AWinding: array of TGeoTexturedPoint;
  const AProjectionOrigin: TIdVec3; const AParallel: Boolean; const AFadeDepth: Single;
  const AMaterialName: AnsiString; const AStartTime: Integer);
begin
  FDecalProjector.ProjectDecalOntoWorld(AWinding, AProjectionOrigin, AParallel, AFadeDepth, AMaterialName,
    AStartTime);
end;

procedure TD3RenderWorld.ProjectDecal(const AEntityHandle: Integer; const AWinding: array of TGeoTexturedPoint;
  const AProjectionOrigin: TIdVec3; const AParallel: Boolean; const AFadeDepth: Single;
  const AMaterialName: AnsiString; const AStartTime: Integer);
begin
  FDecalProjector.ProjectDecal(AEntityHandle, AWinding, AProjectionOrigin, AParallel, AFadeDepth, AMaterialName,
    AStartTime);
end;

procedure TD3RenderWorld.ProjectOverlay(const AEntityHandle: Integer; const ALocalTextureAxis: TD3OverlayAxes;
  const AMaterialName: AnsiString);
begin
  FDecalProjector.ProjectOverlay(AEntityHandle, ALocalTextureAxis, AMaterialName);
end;

procedure TD3RenderWorld.RemoveDecals(const AEntityHandle: Integer);
begin
  FDecalProjector.RemoveDecals(AEntityHandle);
end;

function TD3RenderWorld.DecalStats(const AEntityHandle: Integer): TD3DecalStats;
begin
  Result := FDecalProjector.DecalStats(AEntityHandle);
end;

end.
