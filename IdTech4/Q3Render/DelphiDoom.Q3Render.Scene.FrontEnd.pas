{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL (phase R1) - the front end    }
{                                                                              }
{  RE_RenderScene, R_RenderView, R_GenerateDrawSurfs, R_AddEntitySurfaces,     }
{  R_AddPolygonSurfaces, R_AddMD3Surfaces (with R_CullModel and                }
{  R_ComputeFogNum) and R_SortDrawSurfs of renderer\tr_scene.c, tr_main.c and  }
{  tr_mesh.c: from the scene that the module built to the sorted list of       }
{  drawSurfs of a view. Based on the Quake III Arena GPL Source Code (id       }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Scene.FrontEnd;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Collision.Q3.Types, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Skin.Intf, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Scene.Buffers, DelphiDoom.Q3Render.Draw.List, DelphiDoom.Q3Render.View.Culler,
  DelphiDoom.Q3Render.World.Surfaces, DelphiDoom.Q3Render.View.Portal, DelphiDoom.Models.Md4.Intf,
  DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf;

type
  /// <summary>Turns a handle of the module (the host numbers) into the index of the renderer's own table</summary>
  TQ3HandleMapper = reference to function(AHostHandle: Integer): Integer;

  /// <summary>R_GetSkinByHandle for a skin handle of the module; nil for a handle that is not a skin</summary>
  TQ3SkinMapper = reference to function(AHostHandle: Integer): IQ3Skin;

  /// <summary>R_AddDrawSurfCmd: a view was sorted; the surfaces are a copy of its range of the list</summary>
  TQ3DrawSurfsEvent = reference to procedure(const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef;
    const ASurfaces: TArray<TQ3DrawSurf>; const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
    const ADlights: TArray<TQ3DynamicLight>);

  /// <summary>What a view left: its parameters and where its sorted drawSurfs are in the list</summary>
  TQ3ViewResult = record
    View: TQ3FrontViewParms;
    FirstDrawSurf: Integer;
    NumDrawSurfs: Integer;
  end;

  /// <summary>
  ///   The first half of the renderer: the buffers of the scene, and for RenderScene the view, the surfaces of the
  ///   world that it sees, the polys, the entities and the sort. The result is the sorted list of drawSurfs of the
  ///   view (TQ3DrawList) that the backend draws
  /// </summary>
  /// <remarks>
  ///   The surfaces whose shader sorts as SS_PORTAL are counted in Stats.PortalSurfaces; the first of them that
  ///   gives a view (R_MirrorViewBySurface, TQ3PortalView) makes a view through the portal or the mirror before the
  ///   view that sees it, one level deep. Not ported: the lighting of the entities
  /// </remarks>
  TQ3FrontEnd = class // stile-ok: S05 il record del risultato e il front end che lo scrive
  strict private
    type
      /// <summary>What the cull, the fog and the level of detail read of a frame of a model (md3 or mdr)</summary>
      TFrameVolume = record
        Mins, Maxs, Origin: TQ3Vec3;
        Radius: Single;
      end;
  strict private
    FPortal: TQ3PortalView;
    FSceneViews: TList<TQ3ViewResult>;
    FShaders: IQ3ShaderTable;
    FModels: IQ3ModelRegistry;
    FShaderMapper: TQ3HandleMapper;
    FModelMapper: TQ3HandleMapper;
    FSkinMapper: TQ3SkinMapper;
    FSettings: TQ3RenderSettings;
    FBuffers: TQ3SceneBuffers;
    FList: TQ3DrawList;
    FCuller: TQ3ViewCuller;
    FWorld: IQ3RenderWorld;
    FAdder: TQ3WorldSurfaceAdder;
    FRefDef: TQ3RefDef;
    FViewCount: Integer;
    // tr.frameCount and tr.frameSceneNum
    FFrameCount: Integer;
    FFrameSceneNumber: Integer;
    FFirstSceneDrawSurf: Integer;
    FVidHeight: Integer;
    FAreaMask: array[0..Q3_MAX_MAP_AREA_BYTES - 1] of Byte;
    FStats: TQ3FrontEndStats;
    FLastResult: TQ3ViewResult;
    FEntities: TArray<TQ3RefEntity>;
    FPolys: TArray<TQ3ScenePoly>;
    FDlights: TArray<TQ3DynamicLight>;
    FVisMins: TQ3Vec3;
    FVisMaxs: TQ3Vec3;
    FAreaMaskModified: Boolean;
    FOnDrawSurfs: TQ3DrawSurfsEvent;
    procedure AddPolygonSurfaces;
    procedure AddEntitySurfaces(const AView: TQ3FrontViewParms);
    procedure AddMd3Surfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; AHandle: Integer;
      const AModel: IMd3Model; const AView: TQ3FrontViewParms);
    procedure AddMd4Surfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; const AModel: IMd4Model);
    procedure AddMdrSurfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; const AModel: IMdrModel;
      const AView: TQ3FrontViewParms);
    function ProjectRadius(ARadius: Single; const ALocation: TQ3Vec3; const AView: TQ3FrontViewParms): Single;
    function ComputeLod(const AEntity: TQ3RefEntity; const AFrame: TFrameVolume; ANumLods: Integer;
      const AView: TQ3FrontViewParms): Integer;
    function CullModel(const AEntity: TQ3RefEntity; const ANewFrame, AOldFrame: TFrameVolume): Integer;
    function SpriteFogNumber(const AEntity: TQ3RefEntity): Integer;
    function ModelFogNumber(const AEntity: TQ3RefEntity; const AFrame: TFrameVolume): Integer;
    function MdrSurfaceShader(const AEntity: TQ3RefEntity; const ASkin: IQ3Skin;
      const ASurface: TMdrSurface): Integer;
    class function Md3Volume(const AModel: IMd3Model; AFrame: Integer): TFrameVolume; static;
    class function MdrVolume(const AModel: IMdrModel; AFrame: Integer): TFrameVolume; static;
    procedure GenerateDrawSurfs(var AView: TQ3FrontViewParms);
    function SortDrawSurfs(AFirst, ACount: Integer; const AView: TQ3FrontViewParms): Boolean;
    function GetSceneViews: TArray<TQ3ViewResult>;
    procedure RenderView(var AParms: TQ3FrontViewParms);
    function CustomSkinOf(const AEntity: TQ3RefEntity): IQ3Skin;
    function Md3SurfaceShader(const AEntity: TQ3RefEntity; const ASkin: IQ3Skin;
      const ASurfaceName: AnsiString; const AShaderNames: TArray<AnsiString>): Integer;
  public
    /// <summary>Without ASkinMapper no custom skin is known: the surfaces take the shaders of the md3</summary>
    constructor Create(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
      const AShaderMapper, AModelMapper: TQ3HandleMapper; const ASettings: TQ3RenderSettings;
      const ASkinMapper: TQ3SkinMapper = nil);
    destructor Destroy; override;
    /// <summary>RE_LoadWorldMap: the world the views draw (nil forgets it)</summary>
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    /// <summary>RE_ClearScene, RE_AddRefEntityToScene, RE_AddPolyToScene, RE_AddDynamicLightToScene</summary>
    procedure ClearScene;
    /// <summary>RE_AddRefEntityToScene</summary>
    procedure AddRefEntity(const AEntity: TQ3RefEntity);
    /// <summary>RE_AddPolyToScene</summary>
    procedure AddPolys(AHostShader, ANumVerts: Integer; const AVerts: TArray<TQ3PolyVert>; ANumPolys: Integer);
    /// <summary>RE_AddLightToScene and RE_AddAdditiveLightToScene</summary>
    procedure AddLight(const AOrigin: TQ3Vec3; AIntensity, ARed, AGreen, ABlue: Single; AAdditive: Boolean);
    /// <summary>
    ///   RE_RenderScene: a view of the scene, its surfaces added to the list and sorted. Without a world and without
    ///   RDF_NOWORLDMODEL the C ends with ERR_DROP: here an EQ3RenderException
    /// </summary>
    procedure RenderScene(const ARefDef: TQ3RefDef);
    /// <summary>RE_BeginFrame: the number of the frame, and its scenes start from zero</summary>
    procedure BeginFrame(AFrameCount: Integer);
    /// <summary>The frame is over: R_ToggleSmpFrame</summary>
    procedure EndFrame;
    /// <summary>The entities, polys and lights of the scenes</summary>
    property Buffers: TQ3SceneBuffers read FBuffers;
    /// <summary>The drawSurfs of the frame</summary>
    property DrawList: TQ3DrawList read FList;
    /// <summary>The counters of the front end</summary>
    property Stats: TQ3FrontEndStats read FStats;
    /// <summary>The main view of the last RenderScene and where its sorted drawSurfs are in the list</summary>
    property LastResult: TQ3ViewResult read FLastResult;
    /// <summary>
    ///   The views of the last RenderScene in the order of R_AddDrawSurfCmd: the view through a portal comes before
    ///   the view that sees it; with r_portalOnly the main view is not there
    /// </summary>
    property SceneViews: TArray<TQ3ViewResult> read GetSceneViews;
    /// <summary>What happened to the portal surfaces (no view, why)</summary>
    property Portal: TQ3PortalView read FPortal;
    /// <summary>The height of the window (glConfig.vidHeight): the viewport of a view is counted from the bottom</summary>
    property VidHeight: Integer read FVidHeight write FVidHeight;
    /// <summary>r_shadows (cg_shadows) from the next scene on: only the md3 surfaces read it</summary>
    procedure SetShadows(AShadows: Integer);
    /// <summary>The cvars the front end was built with</summary>
    property Settings: TQ3RenderSettings read FSettings;
    /// <summary>Called for every view that was sorted (R_AddDrawSurfCmd), also for a view without surfaces</summary>
    property OnDrawSurfs: TQ3DrawSurfsEvent read FOnDrawSurfs write FOnDrawSurfs;
  end;

implementation

uses
  System.Math, DelphiDoom.Collision.Q3.Math, DelphiDoom.Collision.Q3.VectorMath, DelphiDoom.Decl.Q3Shader.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.Models.Static.Md3.Types, DelphiDoom.Models.Md4.Types,
  DelphiDoom.Q3Render.Types,
  DelphiDoom.Q3Render.View.Setup;

resourcestring
  SQ3RenderNoWorld = 'R_RenderScene: NULL worldmodel';
  SQ3RenderBadEntityType = 'R_AddEntitySurfaces: Bad reType %d';
  SQ3RenderBadShaderSort = 'Shader ''%s'' with sort == SS_BAD';

constructor TQ3FrontEnd.Create(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const AShaderMapper, AModelMapper: TQ3HandleMapper; const ASettings: TQ3RenderSettings;
  const ASkinMapper: TQ3SkinMapper);
begin
  inherited Create;
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  if not Assigned(AModels) then
    raise EArgumentNilException.Create('AModels');
  FShaders := AShaders;
  FModels := AModels;
  FShaderMapper := AShaderMapper;
  FModelMapper := AModelMapper;
  FSkinMapper := ASkinMapper;
  FSettings := ASettings;
  FBuffers := TQ3SceneBuffers.Create(ASettings.MaxPolys, ASettings.MaxPolyVerts);
  FList := TQ3DrawList.Create(AShaders);
  FCuller := TQ3ViewCuller.Create(ASettings.NoCull);
  FPortal := TQ3PortalView.Create(nil, AShaders, ASettings);
  FSceneViews := TList<TQ3ViewResult>.Create;
  FVidHeight := 480;
end;

destructor TQ3FrontEnd.Destroy;
begin
  FSceneViews.Free;
  FPortal.Free;
  FAdder.Free;
  FCuller.Free;
  FList.Free;
  FBuffers.Free;
  inherited Destroy;
end;

procedure TQ3FrontEnd.SetShadows(AShadows: Integer);
begin
  FSettings.Shadows := AShadows;
end;

procedure TQ3FrontEnd.BeginFrame(AFrameCount: Integer);
begin
  FFrameCount := AFrameCount;
  FFrameSceneNumber := 0;
end;

procedure TQ3FrontEnd.SetWorld(const AWorld: IQ3RenderWorld);
begin
  FreeAndNil(FAdder);
  FreeAndNil(FPortal);
  FPortal := TQ3PortalView.Create(AWorld, FShaders, FSettings);
  FWorld := AWorld;
  if Assigned(AWorld) then
  begin
    FAdder := TQ3WorldSurfaceAdder.Create(AWorld, FShaders, FSettings);
    FBuffers.SetFogs(AWorld.GetFogs);
  end
  else
    FBuffers.SetFogs(nil);
end;

procedure TQ3FrontEnd.ClearScene;
begin
  FBuffers.ClearScene;
end;

procedure TQ3FrontEnd.AddRefEntity(const AEntity: TQ3RefEntity);
begin
  FBuffers.AddEntity(AEntity);
end;

procedure TQ3FrontEnd.AddPolys(AHostShader, ANumVerts: Integer; const AVerts: TArray<TQ3PolyVert>;
  ANumPolys: Integer);
begin
  // the null shader: the C warns and adds nothing
  if AHostShader = 0 then
    Exit;
  FBuffers.AddPolys(FShaderMapper(AHostShader), ANumVerts, AVerts, ANumPolys);
end;

procedure TQ3FrontEnd.AddLight(const AOrigin: TQ3Vec3; AIntensity, ARed, AGreen, ABlue: Single;
  AAdditive: Boolean);
begin
  FBuffers.AddLight(AOrigin, AIntensity, ARed, AGreen, ABlue, AAdditive);
end;

procedure TQ3FrontEnd.EndFrame;
begin
  FBuffers.ResetFrame;
  FList.Clear;
  FFirstSceneDrawSurf := 0;
end;

function TQ3FrontEnd.SpriteFogNumber(const AEntity: TQ3RefEntity): Integer;
var
  LFogs: TArray<TQ3WorldFog>;
  LFog, LAxis: Integer;
  LOutside: Boolean;
begin
  Result := 0;
  if (FRefDef.RdFlags and RDF_NOWORLDMODEL) <> 0 then
    Exit;
  if not Assigned(FWorld) then
    Exit;
  LFogs := FWorld.GetFogs;
  for LFog := 1 to High(LFogs) do
  begin
    LOutside := False;
    for LAxis := 0 to 2 do
      if (AEntity.Origin[LAxis] - AEntity.Radius >= LFogs[LFog].Maxs[LAxis]) or
        (AEntity.Origin[LAxis] + AEntity.Radius <= LFogs[LFog].Mins[LAxis]) then
      begin
        LOutside := True;
        Break;
      end;
    if not LOutside then
      Exit(LFog);
  end;
end;

class function TQ3FrontEnd.Md3Volume(const AModel: IMd3Model; AFrame: Integer): TFrameVolume;
var
  LFrame: TMd3Frame;
begin
  LFrame := AModel.Frames[AFrame];
  Result.Mins[0] := LFrame.BoundsMin.X;
  Result.Mins[1] := LFrame.BoundsMin.Y;
  Result.Mins[2] := LFrame.BoundsMin.Z;
  Result.Maxs[0] := LFrame.BoundsMax.X;
  Result.Maxs[1] := LFrame.BoundsMax.Y;
  Result.Maxs[2] := LFrame.BoundsMax.Z;
  Result.Origin[0] := LFrame.LocalOrigin.X;
  Result.Origin[1] := LFrame.LocalOrigin.Y;
  Result.Origin[2] := LFrame.LocalOrigin.Z;
  Result.Radius := LFrame.Radius;
end;

class function TQ3FrontEnd.MdrVolume(const AModel: IMdrModel; AFrame: Integer): TFrameVolume;
var
  LFrame: TMdrFrame;
  LAxis: Integer;
begin
  LFrame := AModel.Frames[AFrame];
  for LAxis := 0 to 2 do
  begin
    Result.Mins[LAxis] := LFrame.BoundsMin[LAxis];
    Result.Maxs[LAxis] := LFrame.BoundsMax[LAxis];
    Result.Origin[LAxis] := LFrame.LocalOrigin[LAxis];
  end;
  Result.Radius := LFrame.Radius;
end;

function TQ3FrontEnd.ModelFogNumber(const AEntity: TQ3RefEntity; const AFrame: TFrameVolume): Integer;
var
  LFogs: TArray<TQ3WorldFog>;
  LOrigin: TQ3Vec3;
  LFog, LAxis: Integer;
  LOutside: Boolean;
begin
  // R_ComputeFogNum and R_MDRComputeFogNum
  Result := 0;
  if (FRefDef.RdFlags and RDF_NOWORLDMODEL) <> 0 then
    Exit;
  if not Assigned(FWorld) then
    Exit;
  LFogs := FWorld.GetFogs;
  LOrigin[0] := AEntity.Origin[0] + AFrame.Origin[0];
  LOrigin[1] := AEntity.Origin[1] + AFrame.Origin[1];
  LOrigin[2] := AEntity.Origin[2] + AFrame.Origin[2];
  for LFog := 1 to High(LFogs) do
  begin
    LOutside := False;
    for LAxis := 0 to 2 do
      if (LOrigin[LAxis] - AFrame.Radius >= LFogs[LFog].Maxs[LAxis]) or
        (LOrigin[LAxis] + AFrame.Radius <= LFogs[LFog].Mins[LAxis]) then
      begin
        LOutside := True;
        Break;
      end;
    if not LOutside then
      Exit(LFog);
  end;
end;

function TQ3FrontEnd.CullModel(const AEntity: TQ3RefEntity; const ANewFrame, AOldFrame: TFrameVolume): Integer;
var
  LMins, LMaxs: TQ3Vec3;
  LSphere, LSphereOld, LAxis: Integer;
begin
  // R_CullModel and R_MDRCullModel: the bounding sphere is tested only if the entity is not scaled up
  if AEntity.NonNormalizedAxes = 0 then
  begin
    if AEntity.Frame = AEntity.OldFrame then
    begin
      case FCuller.CullLocalPointAndRadius(ANewFrame.Origin, ANewFrame.Radius) of
        CULL_OUT:
          Exit(CULL_OUT);
        CULL_IN:
          Exit(CULL_IN);
      end;
    end
    else
    begin
      LSphere := FCuller.CullLocalPointAndRadius(ANewFrame.Origin, ANewFrame.Radius);
      LSphereOld := FCuller.CullLocalPointAndRadius(AOldFrame.Origin, AOldFrame.Radius);
      if LSphere = LSphereOld then
      begin
        if LSphere = CULL_OUT then
          Exit(CULL_OUT);
        if LSphere = CULL_IN then
          Exit(CULL_IN);
      end;
    end;
  end;
  // a box in the current coordinate system: the union of the two frames
  for LAxis := 0 to 2 do
  begin
    LMins[LAxis] := Min(AOldFrame.Mins[LAxis], ANewFrame.Mins[LAxis]);
    LMaxs[LAxis] := Max(AOldFrame.Maxs[LAxis], ANewFrame.Maxs[LAxis]);
  end;
  Result := FCuller.CullLocalBox(LMins, LMaxs);
end;

function TQ3FrontEnd.ProjectRadius(ARadius: Single; const ALocation: TQ3Vec3; const AView: TQ3FrontViewParms): Single;
var
  LC, LDistance, LTerm, LProjected, LW: Single;
  LP: array[0..2] of Single;
  LMatrix: array[0..15] of Single;
begin
  LC := TQ3Math.Dot(AView.Orientation.Axis[0], AView.Orientation.Origin);
  LDistance := TQ3Math.Dot(AView.Orientation.Axis[0], ALocation);
  LDistance := LDistance - LC;
  if LDistance <= 0 then
    Exit(0);
  LP[0] := 0;
  LP[1] := Abs(ARadius);
  LP[2] := -LDistance;
  Move(AView.ProjectionMatrix, LMatrix, SizeOf(LMatrix));
  // projected[1] = p[0] * m[1] + p[1] * m[5] + p[2] * m[9] + m[13] and projected[3] likewise with 3, 7, 11, 15
  LProjected := LP[0] * LMatrix[1];
  LTerm := LP[1] * LMatrix[5];
  LProjected := LProjected + LTerm;
  LTerm := LP[2] * LMatrix[9];
  LProjected := LProjected + LTerm;
  LProjected := LProjected + LMatrix[13];
  LW := LP[0] * LMatrix[3];
  LTerm := LP[1] * LMatrix[7];
  LW := LW + LTerm;
  LTerm := LP[2] * LMatrix[11];
  LW := LW + LTerm;
  LW := LW + LMatrix[15];
  Result := LProjected / LW;
  if Result > 1.0 then
    Result := 1.0;
end;

function TQ3FrontEnd.ComputeLod(const AEntity: TQ3RefEntity; const AFrame: TFrameVolume; ANumLods: Integer;
  const AView: TQ3FrontViewParms): Integer;
var
  LCorner: TQ3Vec3;
  LProjected, LLodScale, LFlod, LTerm, LA, LB: Single;
  LLocation: TQ3Vec3;
  LAxis: Integer;
begin
  if ANumLods < 2 then
    // model has only 1 LOD level, skip computations and bias
    Result := 0
  else
  begin
    // multiple LODs exist, so compute projected bounding sphere and use that as a criteria for selecting LOD
    // (RadiusFromBounds of the frame of the entity, md3 or mdr)
    for LAxis := 0 to 2 do
    begin
      LA := Abs(AFrame.Mins[LAxis]);
      LB := Abs(AFrame.Maxs[LAxis]);
      if LA > LB then
        LCorner[LAxis] := LA
      else
        LCorner[LAxis] := LB;
    end;
    LLocation := AEntity.Origin;
    LProjected := ProjectRadius(TQ3VectorMath.Length(LCorner), LLocation, AView);
    if LProjected <> 0 then
    begin
      LLodScale := FSettings.LodScale;
      if LLodScale > 20 then
        LLodScale := 20;
      LTerm := LProjected * LLodScale;
      LFlod := 1.0 - LTerm;
    end
    else
      // object intersects near view plane, e.g. view weapon
      LFlod := 0;
    LFlod := LFlod * ANumLods;
    Result := TQ3CMath.FloatToInt(LFlod);
    if Result < 0 then
      Result := 0
    else if Result >= ANumLods then
      Result := ANumLods - 1;
  end;
  Inc(Result, FSettings.LodBias);
  if Result >= ANumLods then
    Result := ANumLods - 1;
  if Result < 0 then
    Result := 0;
end;

function TQ3FrontEnd.CustomSkinOf(const AEntity: TQ3RefEntity): IQ3Skin;
begin
  // a custom shader wins over the skin; a handle that is not a skin (customSkin >= tr.numSkins) is ignored
  if (AEntity.CustomShader = 0) and (AEntity.CustomSkin > 0) and Assigned(FSkinMapper) then
    Result := FSkinMapper(AEntity.CustomSkin)
  else
    Result := nil;
end;

function TQ3FrontEnd.Md3SurfaceShader(const AEntity: TQ3RefEntity; const ASkin: IQ3Skin;
  const ASurfaceName: AnsiString; const AShaderNames: TArray<AnsiString>): Integer;
var
  LIndex: Integer;
  LName: AnsiString;
begin
  if AEntity.CustomShader <> 0 then
    Result := FShaderMapper(AEntity.CustomShader)
  else if Assigned(ASkin) then
  begin
    // the surface of the skin with the same name (both lowercase); without one the default shader
    if ASkin.FindShader(ASurfaceName, LName) then
      Result := FShaders.FindShader(LName, LIGHTMAP_NONE)
    else
      Result := 0;
  end
  else if Length(AShaderNames) <= 0 then
    Result := 0
  else
  begin
    LIndex := AEntity.SkinNum mod Length(AShaderNames);
    if LIndex < 0 then
      LIndex := 0;
    Result := FShaders.FindShader(AShaderNames[LIndex], LIGHTMAP_NONE);
  end;
end;

procedure TQ3FrontEnd.AddMd3Surfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; AHandle: Integer;
  const AModel: IMd3Model; const AView: TQ3FrontViewParms);
var
  LPersonal: Boolean;
  LHeader: IMd3Model;
  LLod: Integer;
  LSurface, LCull, LFog, LShader: Integer;
  LSkin: IQ3Skin;
  LReference: TQ3SurfaceRef;
begin
  // third person objects are not added if the view is not through a portal
  LPersonal := ((AEntity.RenderFx and RF_THIRD_PERSON) <> 0) and not AView.IsPortal;
  if (AEntity.RenderFx and RF_WRAP_FRAMES) <> 0 then
  begin
    AEntity.Frame := AEntity.Frame mod AModel.NumFrames;
    AEntity.OldFrame := AEntity.OldFrame mod AModel.NumFrames;
  end;
  // the frames are validated so that nothing after this has to check them
  if (AEntity.Frame >= AModel.NumFrames) or (AEntity.Frame < 0) or (AEntity.OldFrame >= AModel.NumFrames) or
    (AEntity.OldFrame < 0) then
  begin
    AEntity.Frame := 0;
    AEntity.OldFrame := 0;
  end;
  // compute LOD: the level of detail by the size of the model on the screen, and the md3 of that level
  LLod := ComputeLod(AEntity, Md3Volume(AModel, AEntity.Frame), FModels.LodCount(AHandle), AView);
  LHeader := FModels.GetModelLod(AHandle, LLod);
  if not Assigned(LHeader) then
    LHeader := AModel;
  // the whole model is culled if the box of both frames is outside the frustum
  LCull := CullModel(AEntity, Md3Volume(LHeader, AEntity.Frame), Md3Volume(LHeader, AEntity.OldFrame));
  if LCull = CULL_OUT then
    Exit;
  LFog := ModelFogNumber(AEntity, Md3Volume(LHeader, AEntity.Frame));
  LReference := Default(TQ3SurfaceRef);
  LReference.Kind := skMd3;
  LReference.Index := AEntityNumber;
  LReference.Lod := LLod;
  LSkin := CustomSkinOf(AEntity);
  for LSurface := 0 to LHeader.NumSurfaces - 1 do
  begin
    LReference.Sub := LSurface;
    LShader := Md3SurfaceShader(AEntity, LSkin, LHeader.Surfaces[LSurface].Name,
      LHeader.Surfaces[LSurface].Shaders);
    // stencil shadows and projection shadows: another surface with the shadow shader
    if (not LPersonal) and (FSettings.Shadows = 2) and (LFog = 0) and
      ((AEntity.RenderFx and (RF_NOSHADOW or RF_DEPTHHACK)) = 0) and
      (FShaders.GetEntry(LShader).Data.Sort = SS_OPAQUE) then
      FList.Add(LReference, 1, 0, 0);
    if (FSettings.Shadows = 3) and (LFog = 0) and ((AEntity.RenderFx and 256) <> 0) and
      (FShaders.GetEntry(LShader).Data.Sort = SS_OPAQUE) then
      FList.Add(LReference, FShaders.FindShader('projectionShadow', LIGHTMAP_NONE), 0, 0);
    if not LPersonal then
      FList.Add(LReference, LShader, LFog, 0);
  end;
end;

procedure TQ3FrontEnd.AddMd4Surfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; const AModel: IMd4Model);
var
  LLod: TMd4Lod;
  LSurface: Integer;
  LReference: TQ3SurfaceRef;
begin
  // R_AddAnimSurfaces: no cull, no fog, no skin or custom shader, no shadows, also for a third person entity.
  // The C reads past the file for a frame the model does not have: here the frames are reset as for an md3
  if (AEntity.Frame >= AModel.NumFrames) or (AEntity.Frame < 0) or (AEntity.OldFrame >= AModel.NumFrames) or
    (AEntity.OldFrame < 0) then
  begin
    AEntity.Frame := 0;
    AEntity.OldFrame := 0;
  end;
  LReference := Default(TQ3SurfaceRef);
  LReference.Kind := skMd4;
  LReference.Index := AEntityNumber;
  // only the first level of detail is drawn
  LLod := AModel.Lods[0];
  for LSurface := 0 to High(LLod.Surfaces) do
  begin
    LReference.Sub := LSurface;
    FList.Add(LReference, FShaders.FindShader(LLod.Surfaces[LSurface].Shader, LIGHTMAP_NONE), 0, 0);
  end;
end;

function TQ3FrontEnd.MdrSurfaceShader(const AEntity: TQ3RefEntity; const ASkin: IQ3Skin;
  const ASurface: TMdrSurface): Integer;
var
  LName: AnsiString;
begin
  if AEntity.CustomShader <> 0 then
    Result := FShaderMapper(AEntity.CustomShader)
  else if Assigned(ASkin) then
  begin
    // the surface of the skin with the same name; without one tr.defaultShader
    if ASkin.FindShader(ASurface.Name, LName) then
      Result := FShaders.FindShader(LName, LIGHTMAP_NONE)
    else
      Result := 0;
  end
  else if ASurface.Shader = '' then
    Result := 0
  else
    // surface->shaderIndex, found by R_LoadMDR (0 for the default shader)
    Result := FShaders.FindShader(ASurface.Shader, LIGHTMAP_NONE);
end;

procedure TQ3FrontEnd.AddMdrSurfaces(AEntityNumber: Integer; var AEntity: TQ3RefEntity; const AModel: IMdrModel;
  const AView: TQ3FrontViewParms);
var
  LPersonal: Boolean;
  LLodNumber, LSurface, LFog, LShader: Integer;
  LLod: TMdrLod;
  LSkin: IQ3Skin;
  LReference: TQ3SurfaceRef;
begin
  // R_MDRAddAnimSurfaces of ioquake3, which is R_AddMD3Surfaces with the levels of detail inside the file
  LPersonal := ((AEntity.RenderFx and RF_THIRD_PERSON) <> 0) and not AView.IsPortal;
  if (AEntity.RenderFx and RF_WRAP_FRAMES) <> 0 then
  begin
    AEntity.Frame := AEntity.Frame mod AModel.NumFrames;
    AEntity.OldFrame := AEntity.OldFrame mod AModel.NumFrames;
  end;
  // validate the frames so there is no chance of a crash
  if (AEntity.Frame >= AModel.NumFrames) or (AEntity.Frame < 0) or (AEntity.OldFrame >= AModel.NumFrames) or
    (AEntity.OldFrame < 0) then
  begin
    AEntity.Frame := 0;
    AEntity.OldFrame := 0;
  end;
  // cull the entire model if merged bounding box of both frames is outside the view frustum
  if CullModel(AEntity, MdrVolume(AModel, AEntity.Frame), MdrVolume(AModel, AEntity.OldFrame)) = CULL_OUT then
    Exit;
  // R_ComputeLOD, then the closest level the model has
  LLodNumber := ComputeLod(AEntity, MdrVolume(AModel, AEntity.Frame), AModel.NumLods, AView);
  if AModel.NumLods <= 0 then
    Exit;
  if AModel.NumLods <= LLodNumber then
    LLodNumber := AModel.NumLods - 1;
  LFog := ModelFogNumber(AEntity, MdrVolume(AModel, AEntity.Frame));
  LLod := AModel.Lods[LLodNumber];
  LReference := Default(TQ3SurfaceRef);
  LReference.Kind := skMdr;
  LReference.Index := AEntityNumber;
  LReference.Lod := LLodNumber;
  LSkin := CustomSkinOf(AEntity);
  for LSurface := 0 to High(LLod.Surfaces) do
  begin
    LReference.Sub := LSurface;
    LShader := MdrSurfaceShader(AEntity, LSkin, LLod.Surfaces[LSurface]);
    // we will add shadows even if the main object isn't visible in the view
    if (not LPersonal) and (FSettings.Shadows = 2) and (LFog = 0) and
      ((AEntity.RenderFx and (RF_NOSHADOW or RF_DEPTHHACK)) = 0) and
      (FShaders.GetEntry(LShader).Data.Sort = SS_OPAQUE) then
      FList.Add(LReference, 1, 0, 0);
    // projection shadows work fine with personal models
    if (FSettings.Shadows = 3) and (LFog = 0) and ((AEntity.RenderFx and 256) <> 0) and
      (FShaders.GetEntry(LShader).Data.Sort = SS_OPAQUE) then
      FList.Add(LReference, FShaders.FindShader('projectionShadow', LIGHTMAP_NONE), 0, 0);
    if not LPersonal then
      FList.Add(LReference, LShader, LFog, 0);
  end;
end;

procedure TQ3FrontEnd.AddPolygonSurfaces;
var
  LIndex: Integer;
  LReference: TQ3SurfaceRef;
begin
  FList.SetEntity(Q3_ENTITYNUM_WORLD);
  LReference := Default(TQ3SurfaceRef);
  LReference.Kind := skPoly;
  LReference.Sub := 0;
  for LIndex := 0 to High(FPolys) do
  begin
    LReference.Index := LIndex;
    FList.Add(LReference, FPolys[LIndex].HShader, FPolys[LIndex].FogIndex, 0);
  end;
end;

procedure TQ3FrontEnd.AddEntitySurfaces(const AView: TQ3FrontViewParms);
var
  LNumber, LBrush, LHandle: Integer;
  LEntity: TQ3RefEntity;
  LOrientation: TQ3ViewOrientation;
  LModel: IMd3Model;
  LReference: TQ3SurfaceRef;
  LNotDrawnInView: Boolean;
begin
  if not FSettings.DrawEntities then
    Exit;
  LReference := Default(TQ3SurfaceRef);
  for LNumber := 0 to High(FEntities) do
  begin
    LEntity := FEntities[LNumber];
    // the entity number is shifted into the sort key of the surfaces that follow
    FList.SetEntity(LNumber);
    // the weapon is not in the mirrors: the true body is drawn there
    if ((LEntity.RenderFx and RF_FIRST_PERSON) <> 0) and AView.IsPortal then
      Continue;
    LNotDrawnInView := ((LEntity.RenderFx and RF_THIRD_PERSON) <> 0) and not AView.IsPortal;
    LReference.Index := LNumber;
    LReference.Sub := 0;
    case LEntity.ReType of
      RT_PORTALSURFACE:
        ;
      RT_SPRITE, RT_BEAM, RT_LIGHTNING, RT_RAIL_CORE, RT_RAIL_RINGS:
        begin
          // sprites and beams are not culled; blood and talk balloons of the player are not in the main view
          if LNotDrawnInView then
            Continue;
          LReference.Kind := skEntity;
          FList.Add(LReference, FShaderMapper(LEntity.CustomShader), SpriteFogNumber(LEntity), 0);
        end;
      RT_MODEL:
        begin
          // the orientation of the entity for the culling of the model
          TQ3ViewSetup.RotateForEntity(LEntity, AView, LOrientation);
          FCuller.SetOrientation(LOrientation);
          LHandle := FModelMapper(LEntity.HModel);
          LBrush := FModels.BrushIndex(LHandle);
          LModel := FModels.GetModel(LHandle);
          if LBrush >= 0 then
          begin
            if Assigned(FAdder) then
              FAdder.AddBrushModelSurfaces(LBrush, LOrientation.ViewOrigin);
          end
          else if Assigned(LModel) then
          begin
            AddMd3Surfaces(LNumber, LEntity, LHandle, LModel, AView);
            // the frames the model was given are kept in the entity, where the backend reads them
            FEntities[LNumber].Frame := LEntity.Frame;
            FEntities[LNumber].OldFrame := LEntity.OldFrame;
          end
          else if Assigned(FModels.GetMd4(LHandle)) then
          begin
            AddMd4Surfaces(LNumber, LEntity, FModels.GetMd4(LHandle));
            FEntities[LNumber].Frame := LEntity.Frame;
            FEntities[LNumber].OldFrame := LEntity.OldFrame;
          end
          else if Assigned(FModels.GetMdr(LHandle)) then
          begin
            AddMdrSurfaces(LNumber, LEntity, FModels.GetMdr(LHandle), AView);
            FEntities[LNumber].Frame := LEntity.Frame;
            FEntities[LNumber].OldFrame := LEntity.OldFrame;
          end
          else if not LNotDrawnInView then
          begin
            // MOD_BAD: the null model axis, with the default shader
            LReference.Kind := skEntity;
            FList.Add(LReference, 0, 0, 0);
          end;
        end;
    else
      raise EQ3RenderException.CreateFmt(SQ3RenderBadEntityType, [LEntity.ReType]);
    end;
  end;
end;

procedure TQ3FrontEnd.GenerateDrawSurfs(var AView: TQ3FrontViewParms);
var
  LDelta: Integer;
begin
  LDelta := FList.Count;
  if Assigned(FAdder) then
  begin
    FAdder.BeginView(AView.Orientation.Origin, AView.PvsOrigin, FRefDef, FCuller, FList, FDlights,
      Length(FDlights), FViewCount, FAreaMaskModified);
    FAdder.AddWorldSurfaces(FVisMins, FVisMaxs);
    AView.VisBounds[0] := FVisMins;
    AView.VisBounds[1] := FVisMaxs;
  end;
  Inc(FStats.WorldSurfaces, FList.Count - LDelta);
  LDelta := FList.Count;
  AddPolygonSurfaces;
  Inc(FStats.PolySurfaces, FList.Count - LDelta);
  // the projection with the smallest far plane now that the world is bounded: the entities use it for their
  // level of detail
  TQ3ViewSetup.SetupProjection(AView, FRefDef, FSettings.ZNear);
  LDelta := FList.Count;
  AddEntitySurfaces(AView);
  Inc(FStats.EntitySurfaces, FList.Count - LDelta);
end;

function TQ3FrontEnd.SortDrawSurfs(AFirst, ACount: Integer; const AView: TQ3FrontViewParms): Boolean;
var
  LIndex: Integer;
  LEntity, LSortedShader, LFog, LDlight: Integer;
  LEntry: TQ3ShaderEntry;
  LPortalView: TQ3FrontViewParms;
begin
  Result := True;
  // a view can have no surfaces at all
  if ACount < 1 then
    Exit;
  // when MAX_DRAWSURFS overflowed the surfaces wrapped around: the first ones are gone, not the last
  if ACount > Q3_MAX_DRAWSURFS then
    ACount := Q3_MAX_DRAWSURFS;
  if AFirst + ACount > Q3_MAX_DRAWSURFS then
    ACount := Q3_MAX_DRAWSURFS - AFirst;
  FList.SortRange(AFirst, ACount);
  // pass through drawing (portals and mirrors) comes first in the order: it may render another view first
  for LIndex := AFirst to AFirst + ACount - 1 do
  begin
    TQ3DrawList.Decompose(FList.Item(LIndex).Sort, LEntity, LSortedShader, LFog, LDlight);
    LEntry := FShaders.GetSortedEntry(LSortedShader);
    if LEntry.Data.Sort > SS_PORTAL then
      Break;
    if LEntry.Data.Sort = SS_BAD then
      raise EQ3RenderException.CreateFmt(SQ3RenderBadShaderSort, [string(LEntry.Name)]);
    Inc(FStats.PortalSurfaces);
    // a mirror that was clipped away completely: another surface may give the view
    if FPortal.MirrorViewBySurface(FList.Item(LIndex), LEntity, AView, FRefDef, FEntities, FPolys, LPortalView) then
    begin
      RenderView(LPortalView);
      Inc(FStats.PortalViews);
      // r_portalOnly, a debug option to see exactly what is mirrored: the view that sees the portal is not drawn
      if FSettings.PortalOnly then
        Exit(False);
      // one mirror view at a time
      Break;
    end;
  end;
end;

function TQ3FrontEnd.GetSceneViews: TArray<TQ3ViewResult>;
begin
  Result := FSceneViews.ToArray;
end;

procedure TQ3FrontEnd.RenderView(var AParms: TQ3FrontViewParms);
var
  LFirst, LCount, LIndex: Integer;
  LWorld: TQ3ViewOrientation;
  LSurfaces: TArray<TQ3DrawSurf>;
  LResult: TQ3ViewResult;
begin
  if (AParms.ViewportWidth <= 0) or (AParms.ViewportHeight <= 0) then
    Exit;
  Inc(FViewCount);
  LFirst := FList.Count;
  Inc(FViewCount);
  // viewParms.world: the modelview matrix of the viewer
  TQ3ViewSetup.RotateForViewer(AParms, LWorld);
  TQ3ViewSetup.SetupFrustum(AParms);
  FCuller.SetView(AParms, LWorld);
  GenerateDrawSurfs(AParms);
  // the count of this view is taken before the sort: a view through a portal adds its surfaces after these
  LCount := FList.Count - LFirst;
  LResult.View := AParms;
  LResult.FirstDrawSurf := LFirst;
  LResult.NumDrawSurfs := LCount;
  // the view through a portal is not the main view of the scene
  if not AParms.IsPortal then
    FLastResult := LResult;
  if not SortDrawSurfs(LFirst, LCount, AParms) then
    Exit;
  FSceneViews.Add(LResult);
  if Assigned(FOnDrawSurfs) then
  begin
    SetLength(LSurfaces, LCount);
    for LIndex := 0 to High(LSurfaces) do
      LSurfaces[LIndex] := FList.Item(LFirst + LIndex);
    FOnDrawSurfs(AParms, FRefDef, LSurfaces, FEntities, FPolys, FDlights);
  end;
end;

procedure TQ3FrontEnd.RenderScene(const ARefDef: TQ3RefDef);
var
  LParms: TQ3FrontViewParms;
  LDifference: Byte;
  LIndex: Integer;
begin
  if (not Assigned(FWorld)) and ((ARefDef.RdFlags and RDF_NOWORLDMODEL) = 0) then
    raise EQ3RenderException.Create(SQ3RenderNoWorld);
  FRefDef := ARefDef;
  // a door that opened or shut forces the leafs to be marked again
  FAreaMaskModified := False;
  if (FRefDef.RdFlags and RDF_NOWORLDMODEL) = 0 then
  begin
    LDifference := 0;
    for LIndex := 0 to Q3_MAX_MAP_AREA_BYTES - 1 do
    begin
      LDifference := LDifference or (FAreaMask[LIndex] xor ARefDef.AreaMask[LIndex]);
      FAreaMask[LIndex] := ARefDef.AreaMask[LIndex];
    end;
    FAreaMaskModified := LDifference <> 0;
  end;
  FList.Count := FFirstSceneDrawSurf;
  FEntities := FBuffers.SceneEntities;
  FDlights := FBuffers.SceneDlights;
  FPolys := FBuffers.ScenePolys;
  // dynamic lighting off, or vertex lighting: no dlight at all
  if (not FSettings.DynamicLight) or FSettings.VertexLight then
    FDlights := nil;
  Inc(FStats.Scenes);
  // the view: the window (the refdef counts from the top, GL from the bottom), the field of view, the viewer
  LParms := Default(TQ3FrontViewParms);
  Inc(FFrameSceneNumber);
  LParms.FrameCount := FFrameCount;
  LParms.FrameSceneNumber := FFrameSceneNumber;
  LParms.ViewportX := FRefDef.X;
  LParms.ViewportY := FVidHeight - (FRefDef.Y + FRefDef.Height);
  LParms.ViewportWidth := FRefDef.Width;
  LParms.ViewportHeight := FRefDef.Height;
  LParms.IsPortal := False;
  LParms.FovX := FRefDef.FovX;
  LParms.FovY := FRefDef.FovY;
  LParms.Orientation.Origin := FRefDef.ViewOrigin;
  for LIndex := 0 to 2 do
    LParms.Orientation.Axis[LIndex] := FRefDef.ViewAxis[LIndex];
  LParms.PvsOrigin := FRefDef.ViewOrigin;
  FLastResult := Default(TQ3ViewResult);
  FSceneViews.Clear;
  RenderView(LParms);
  // the next scene of the frame goes after this one
  FFirstSceneDrawSurf := FList.Count;
  FBuffers.CloseScene;
  FStats.DrawSurfs := FList.Count;
end;

end.
