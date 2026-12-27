{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL (phase R1) - the backend      }
{                                                                              }
{  RB_ExecuteRenderCommands, RB_DrawSurfs, RB_RenderDrawSurfList,              }
{  RB_BeginDrawingView, RB_SetGL2D, RB_StretchPic, RE_StretchRaw,              }
{  RB_BeginSurface,                                                            }
{  RB_EndSurface, RB_StageIteratorGeneric, RB_StageIteratorVertexLitTexture,   }
{  RB_StageIteratorLightmappedMultitexture, DrawMultitextured and the          }
{  surface functions RB_SurfaceFace and RB_SurfaceTriangles of renderer\       }
{  tr_backend.c, tr_shade.c and tr_surface.c, down to the stream of GL calls   }
{  (IQ3GlSink). Based on the Quake III Arena GPL Source Code (id Software).    }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Executor;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Kit, DelphiDoom.MathCore.Patch.Intf, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Q3Render.Backend.State, DelphiDoom.Q3Render.Backend.Surfaces, DelphiDoom.Q3Render.Backend.Sky,
  DelphiDoom.Q3Render.Backend.Passes, DelphiDoom.Q3Render.Frame.Commands, DelphiDoom.Q3Render.Scene.EntityLighting,
  DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Q3Render.Texture.Intf, DelphiDoom.Q3Render.Backend.Shadows,
  DelphiDoom.Decl.Q3Shader.Calc.Remapper, DelphiDoom.Q3Render.Backend.Flares, DelphiDoom.Models.Md4.Intf,
  DelphiDoom.Models.Mdr.Intf;

type
  /// <summary>What the backend drew and what it left out (a surface kind that is not ported draws nothing)</summary>
  TQ3BackendStats = record
    Surfaces: Integer;
    Batches: Integer;
    Vertexes: Integer;
    Indexes: Integer;
    FacesDrawn: Integer;
    TrianglesDrawn: Integer;
    StretchPics: Integer;
    /// <summary>The images of RE_StretchRaw (the frames of a cinematic)</summary>
    RawImages: Integer;
    GridsDrawn: Integer;
    PolysDrawn: Integer;
    SpritesDrawn: Integer;
    BeamsDrawn: Integer;
    RailsDrawn: Integer;
    LightningDrawn: Integer;
    Md3Drawn: Integer;
    Md4Drawn: Integer;
    /// <summary>Surfaces of mdr models of ioquake3 drawn and skipped</summary>
    MdrDrawn: Integer;
    AxisDrawn: Integer;
    SkippedFlares: Integer;
    SkippedMd3: Integer;
    SkippedMd4: Integer;
    SkippedMdr: Integer;
    SkiesDrawn: Integer;
    /// <summary>The draws of the dynamic light pass (one for every light that reaches a batch) and of the fog pass</summary>
    DlightDraws: Integer;
    FogDraws: Integer;
  end;

  /// <summary>
  ///   The backend of the renderer: it executes the commands of a frame and the GL calls it would make go to the
  ///   sink. The state of the GL (bound textures, blend, culling) is tracked as the C tracks it. Texture numbers are
  ///   made up (1, 2, 3 ... in the order the images are first bound: no texture is ever created)
  /// </summary>
  /// <remarks>
  ///   A flare surface draws nothing, as RB_SurfaceFlare of the C (counted in the stats). The light flares of
  ///   tr_flares.c are Backend.Flares, tested at the end of every view with r_flares; as in the C nothing here adds
  ///   one. The grids of patches, the polygons, the sprites,
  ///   the beams, the rails, the lightning, the md3 and the md4 models are drawn: Backend.Surfaces; the sky:
  ///   Backend.Sky; the dynamic light pass and the fog pass: Backend.Passes; the stencil shadows: Backend.Shadows. The compiled vertex
  ///   array
  ///   extension and two texture units are taken as there (glLockArraysEXT, the multitexture iterators), the colours
  ///   are those of the overbright bits of the settings (default 1: identity light 0.5)
  /// </remarks>
  // stile-ok: S05 record dei contatori usato solo da questa classe
  TQ3Backend = class
  strict private
    const
      SHADER_MAX_VERTEXES = 1000;
      SHADER_MAX_INDEXES = 6 * SHADER_MAX_VERTEXES;
      PTR_XYZ = 1;
      PTR_TEXCOORDS0 = 2;
      PTR_TEXCOORDS1 = 3;
      PTR_SV_TEXCOORDS0 = 4;
      PTR_SV_TEXCOORDS1 = 5;
      PTR_SV_COLORS = 6;
      PTR_CONSTANT255 = 7;
      PTR_PASS_TEXCOORDS = 8;
      PTR_PASS_COLORS = 9;
  strict private
    FSink: IQ3GlSink;
    FState: TQ3GlState;
    FShaders: IQ3ShaderTable;
    FModels: IQ3ModelRegistry;
    FModelMapper: TQ3HandleMapper;
    FWorld: IQ3RenderWorld;
    FGrids: TArray<IPatchGrid>;
    FTessellator: TQ3SurfaceTessellator;
    FSky: TQ3SkyBox;
    FShadows: TQ3StencilShadows;
    FFlares: TQ3Flares;
    FFogs: TArray<TQ3Fog>;
    FTransformedDlights: TArray<TQ3Vec3>;
    FPassTexCoords: TArray<Single>;
    FPassColors: TBytes;
    FSettings: TQ3RenderSettings;
    // tr.identityLight and tr.identityLightByte of the overbright bits of the settings
    FIdentityLight: Single;
    FIdentityLightByte: Byte;
    FSkyRenderedThisView: Boolean;
    FDlightBits: Integer;
    FPolys: TArray<TQ3ScenePoly>;
    FDlights: TArray<TQ3DynamicLight>;
    FCalc: TQ3ShaderCalc;
    FVidWidth: Integer;
    FVidHeight: Integer;
    FNowMilliseconds: TFunc<Integer>;
    FTextureIds: TDictionary<string, Integer>;
    FTextures: IQ3TextureStore;
    // the last texture number given: a number is never used again
    FLastTexture: Integer;
    // tr.scratchImage: the texture number of each client of RE_StretchRaw (0 until it is first drawn) and its size
    FScratchTextures: array[0..15] of Integer;
    FScratchSizes: array[0..15] of Int64;
    FStats: TQ3BackendStats;
    // tess
    FTess: TQ3ShaderTess;
    FTessShader: Integer;
    FTessEntry: TQ3ShaderEntry;
    FTessFog: Integer;
    FTessShaderTime: Single;
    // shader_t.timeOffset of the shader of tess (the one it was remapped to)
    FTessTimeOffset: Single;
    // R_RemapShader: shader_t.remappedShader and timeOffset, kept by the renderer (not owned)
    FRemapper: TQ3ShaderRemapper;
    FSvarColors: TBytes;
    FSvarTexCoords: array[0..1] of TArray<Single>;
    // backEnd
    FRefDef: TQ3RefDef;
    FFloatTime: Single;
    FView: TQ3FrontViewParms;
    FOrientation: TQ3ViewOrientation;
    FEntities: TArray<TQ3RefEntity>;
    FCurrentEntityWorld: Boolean;
    FCurrentEntity: TQ3RefEntity;
    // R_SetupEntityLighting: the lighting fields of the current entity (zero for the world and the 2D)
    FLighting: TQ3EntityLighting;
    FEntityLight: TQ3EntityShading;
    FProjection2D: Boolean;
    FFinishCalled: Boolean;
    FColor2D: array[0..3] of Byte;
    // the client arrays: which source each pointer was last given
    FVertexPointer: Integer;
    FColorPointer: Integer;
    FTexCoordPointer: array[0..1] of Integer;
    FColorArray: Boolean;
    FTexCoordArray: array[0..1] of Boolean;
    function TextureNumber(const AName: AnsiString; ALightmapIndex: Integer;
      const AParams: TQ3TextureParams): Integer;
    procedure BindImage(const AName: AnsiString; ALightmapIndex: Integer); overload;
    procedure BindImage(const AName: AnsiString; ALightmapIndex: Integer; const AParams: TQ3TextureParams); overload;
    function StageParams(const ABundle: TQ3TextureBundle): TQ3TextureParams;
    procedure ForgetTextures;
    procedure ApplyOverBright;
    procedure BindAnimatedImage(const ABundle: TQ3TextureBundle);
    procedure ClientState(AEnable: Boolean; ACapability: Cardinal);
    procedure SetPointer(const AName: string; ASize: Integer; AStride: Integer; ASource: Integer);
    function ArrayBlock(ASource, AStride: Integer): TBytes;
    procedure DrawElements;
    procedure DrawElementsFrom(const AIndexes: TArray<Integer>; ACount: Integer);
    procedure DrawPass(const ADraw: TQ3PassDraw);
    procedure ShadingPasses;
    procedure BuildFogs;
    procedure TransformDlights;
    procedure CheckOverflow(AVertexes, AIndexes: Integer);
    procedure BeginSurface(AShader, AFogNumber: Integer);
    procedure EndSurface;
    procedure DeformGeometry;
    procedure ComputeStage(const AStage: TQ3ShaderStage);
    procedure DrawMultitextured(const AStage: TQ3ShaderStage);
    procedure StageIteratorGeneric;
    procedure StageIteratorSky;
    procedure StageIteratorVertexLitTexture;
    procedure StageIteratorLightmappedMultitexture;
    function IteratorKind(const AEntry: TQ3ShaderEntry): Integer;
    procedure SurfaceFace(AIndex: Integer);
    procedure SurfaceTriangles(AIndex: Integer);
    procedure SurfaceEntity;
    procedure SurfaceMesh(const ASurface: TQ3SurfaceRef);
    procedure SurfaceSkinned(const ASurface: TQ3SurfaceRef);
    procedure SurfaceMdr(const ASurface: TQ3SurfaceRef);
    procedure SurfaceBeam;
    procedure SurfaceAxis;
    procedure DrawFlare(const AQuad: TQ3FlareQuad);
    procedure RenderFlares;
    procedure FlushSurface;
    procedure RestartSurface;
    procedure SetGL2D;
    procedure BeginDrawingView;
    procedure RenderDrawSurfList(const ASurfaces: TArray<TQ3DrawSurf>);
    procedure StretchPic(const ACommand: TQ3RenderCommand);
    procedure StretchRaw(const ACommand: TQ3RenderCommand);
    procedure DrawSurfs(const ACommand: TQ3RenderCommand);
    procedure MatrixCall(const AName: string; const AMatrix: array of Single);
    procedure PrepareTessEntity;
  public
    /// <summary>The backend over the sink; the tables are not owned</summary>
    /// <param name="AModels">The md3 models the entities of the scene refer to (by the handle the mapper gives)</param>
    /// <param name="ATextures">Makes the textures of a GL context; nil: the numbers have no image</param>
    constructor Create(const ASink: IQ3GlSink; const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
      const AModelMapper: TQ3HandleMapper; AVidWidth, AVidHeight: Integer; const ANowMilliseconds: TFunc<Integer>;
      const ATextures: IQ3TextureStore = nil);
    destructor Destroy; override;
    /// <summary>RE_LoadWorldMap: the surfaces the draw commands refer to (nil forgets them)</summary>
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    /// <summary>
    ///   The cvars of the backend (r_fastsky, r_showsky, r_drawSun, r_lodCurveError, the rail ones and the
    ///   overbright bits)
    /// </summary>
    procedure SetSettings(const ASettings: TQ3RenderSettings);
    /// <summary>glConfig.vidWidth and vidHeight: the viewport and the projection of the 2D pictures</summary>
    procedure SetVideoSize(AWidth, AHeight: Integer);
    /// <summary>R_DeleteTextures of RE_Shutdown: every texture is forgotten and the store deletes them</summary>
    procedure DeleteTextures;
    /// <summary>
    ///   R_Init on the same backend: the world is forgotten, the textures deleted and the tables are the ones given
    ///   (ATextures may be nil). The state of the GL is kept, since the context is the same, and so is the last
    ///   texture number: a number is never given again
    /// </summary>
    procedure Restart(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
      const ATextures: IQ3TextureStore);
    /// <summary>RB_ExecuteRenderCommands</summary>
    procedure Execute(const ACommands: TQ3CommandList);
    /// <summary>r_shadows (cg_shadows) from the next frame on: the front end reads its own copy</summary>
    procedure SetShadows(AShadows: Integer);
    /// <summary>r_flares, r_flareSize and r_flareFade from the next frame on</summary>
    procedure SetFlares(const ASettings: TQ3FlareSettings);
    /// <summary>The light flares, with their state across the frames</summary>
    property Flares: TQ3Flares read FFlares;
    /// <summary>What was drawn since the start</summary>
    property Stats: TQ3BackendStats read FStats;
    /// <summary>The stencil shadows (cg_shadows 2), with their numbers</summary>
    property Shadows: TQ3StencilShadows read FShadows;
    /// <summary>The number of images that got a texture number</summary>
    function TextureCount: Integer;
    /// <summary>
    ///   R_LightForPoint: the light of the grid of the world at a point (R_SetupEntityLightingGrid of an entity there:
    ///   no minimum, no dynamic light, the direction in the world). False when the world has no light grid
    /// </summary>
    function LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3): Boolean;
    /// <summary>
    ///   The remappings of R_RemapShader (not owned; nil: none): RB_BeginSurface draws the shader a shader was remapped
    ///   to, with the time offset of that one
    /// </summary>
    property Remapper: TQ3ShaderRemapper read FRemapper write FRemapper;
  end;

implementation

uses
  System.Math, DelphiDoom.MapFile.Bsp.Intf, DelphiDoom.Decl.Q3Shader.Calc.FloatMask, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.MapFile.Bsp.RenderTypes, DelphiDoom.MapFile.Bsp.Types,
  DelphiDoom.Decl.Q3Shader.Calc.StageColors, DelphiDoom.Decl.Q3Shader.Calc.LightCalc,
  DelphiDoom.Q3Render.View.Setup, DelphiDoom.Q3Render.Draw.List, DelphiDoom.Q3Render.View.Portal,
  DelphiDoom.Models.Md4.Factory, DelphiDoom.Models.Mdr.Factory;

resourcestring
  SOverflowVertexes = 'RB_CheckOverflow: verts > MAX (%d > %d)';
  SOverflowIndexes = 'RB_CheckOverflow: indices > MAX (%d > %d)';

const
  Thousandth: Single = 0.001;
  // r_offsetFactor and r_offsetUnits
  OffsetFactor: Single = -1;
  OffsetUnits: Single = -2;

function FloatBytes(const AValues: TArray<Single>; ACount: Integer): TBytes;
begin
  SetLength(Result, ACount * 4);
  if ACount > 0 then
    Move(AValues[0], Result[0], ACount * 4);
end;

constructor TQ3Backend.Create(const ASink: IQ3GlSink; const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const AModelMapper: TQ3HandleMapper; AVidWidth, AVidHeight: Integer; const ANowMilliseconds: TFunc<Integer>;
  const ATextures: IQ3TextureStore);
var
  LIndex: Integer;
begin
  inherited Create;
  if not Assigned(ASink) then
    raise EArgumentNilException.Create('ASink');
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  FSink := ASink;
  FState := TQ3GlState.Create(ASink);
  FShaders := AShaders;
  FModels := AModels;
  FModelMapper := AModelMapper;
  FCalc := TQ3ShaderCalc.Create;
  FTessellator := TQ3SurfaceTessellator.Create(FlushSurface, RestartSurface, FCalc.Tables.SinTable,
    TMd4Factory.CreateSkinner, TMdrFactory.CreateSkinner);
  FSky := TQ3SkyBox.Create;
  // GL_Bind( tr.whiteImage ) and GL_State, through the caches of the backend
  FShadows := TQ3StencilShadows.Create(ASink,
    procedure
    begin
      BindImage('$whiteimage', 0);
    end,
    procedure(AState: Cardinal)
    begin
      FState.State(AState);
    end);
  FLighting := TQ3EntityLighting.Create(FCalc.Tables.SinTable);
  FFlares := TQ3Flares.Create(ASink, DrawFlare);
  FSettings := TQ3RenderSettings.Defaults;
  ApplyOverBright;
  FVidWidth := AVidWidth;
  FVidHeight := AVidHeight;
  FNowMilliseconds := ANowMilliseconds;
  FTextureIds := TDictionary<string, Integer>.Create;
  FTextures := ATextures;
  FTessShader := -1;
  SetLength(FTess.Xyz, SHADER_MAX_VERTEXES * 4);
  SetLength(FTess.Normal, SHADER_MAX_VERTEXES * 4);
  SetLength(FTess.TexCoords, SHADER_MAX_VERTEXES * 4);
  SetLength(FTess.VertexColors, SHADER_MAX_VERTEXES * 4);
  SetLength(FTess.Indexes, SHADER_MAX_INDEXES);
  SetLength(FSvarColors, SHADER_MAX_VERTEXES * 4);
  for LIndex := 0 to 1 do
    SetLength(FSvarTexCoords[LIndex], SHADER_MAX_VERTEXES * 2);
  FTess.Entity.AmbientLightInt := 0;
end;

destructor TQ3Backend.Destroy;
begin
  FTextureIds.Free;
  FLighting.Free;
  FFlares.Free;
  FShadows.Free;
  FSky.Free;
  FTessellator.Free;
  FCalc.Free;
  FState.Free;
  inherited Destroy;
end;

procedure TQ3Backend.SetWorld(const AWorld: IQ3RenderWorld);
begin
  // R_DeleteTextures: another world (or none) starts with no texture
  if Assigned(FWorld) and (FWorld <> AWorld) then
    ForgetTextures;
  // R_ClearFlares: the flares of another world are not of this one
  if FWorld <> AWorld then
    FFlares.Clear;
  if Assigned(FTextures) then
    FTextures.SetWorld(AWorld);
  FWorld := AWorld;
  if Assigned(AWorld) then
  begin
    FGrids := AWorld.GetGrids;
    FLighting.SetGrid(AWorld.GetLightGrid);
  end
  else
  begin
    FGrids := nil;
    FLighting.ClearGrid;
  end;
  BuildFogs;
end;

procedure TQ3Backend.SetSettings(const ASettings: TQ3RenderSettings);
begin
  FSettings := ASettings;
  ApplyOverBright;
  FLighting.SetSettings(ASettings);
  FTessellator.SetLodCurveError(ASettings.LodCurveError);
  FTessellator.SetRailSettings(ASettings.RailWidth, ASettings.RailCoreWidth, ASettings.RailSegmentLength);
  FFlares.SetSettings(ASettings.Flares);
end;

procedure TQ3Backend.SetFlares(const ASettings: TQ3FlareSettings);
begin
  FSettings.Flares := ASettings;
  FFlares.SetSettings(ASettings);
end;

// RB_RenderFlare from RB_BeginSurface to RB_EndSurface; z keeps what tess held
procedure TQ3Backend.DrawFlare(const AQuad: TQ3FlareQuad);
const
  INDEXES: array[0..5] of Integer = (0, 1, 2, 0, 2, 3);
var
  LVertex, LIndex: Integer;
begin
  BeginSurface(FShaders.FindShader('flareShader', LIGHTMAP_NONE), AQuad.FogNumber);
  for LVertex := 0 to 3 do
  begin
    FTess.Xyz[LVertex * 4] := AQuad.Corners[LVertex][0];
    FTess.Xyz[LVertex * 4 + 1] := AQuad.Corners[LVertex][1];
    FTess.TexCoords[LVertex * 4] := AQuad.TexCoords[LVertex][0];
    FTess.TexCoords[LVertex * 4 + 1] := AQuad.TexCoords[LVertex][1];
    FTess.VertexColors[LVertex * 4] := AQuad.Color[0];
    FTess.VertexColors[LVertex * 4 + 1] := AQuad.Color[1];
    FTess.VertexColors[LVertex * 4 + 2] := AQuad.Color[2];
    FTess.VertexColors[LVertex * 4 + 3] := 255;
  end;
  for LIndex := 0 to High(INDEXES) do
    FTess.Indexes[LIndex] := INDEXES[LIndex];
  FTess.NumVertexes := 4;
  FTess.NumIndexes := 6;
  EndSurface;
end;

// RB_RenderFlares at the end of a view
procedure TQ3Backend.RenderFlares;
var
  LView: TQ3FlareView;
  LIndex: Integer;
begin
  LView.FrameCount := FView.FrameCount;
  LView.SceneNumber := FView.FrameSceneNumber;
  LView.IsPortal := FView.IsPortal;
  LView.ViewportX := FView.ViewportX;
  LView.ViewportY := FView.ViewportY;
  LView.ViewportWidth := FView.ViewportWidth;
  LView.ViewportHeight := FView.ViewportHeight;
  LView.Time := FRefDef.Time;
  LView.IdentityLight := FIdentityLight;
  LView.ViewOrigin := FView.Orientation.Origin;
  for LIndex := 0 to 15 do
  begin
    LView.ModelMatrix[LIndex] := FOrientation.ModelMatrix[LIndex];
    LView.ProjectionMatrix[LIndex] := FView.ProjectionMatrix[LIndex];
  end;
  // the read of the depth is as good as a glFinish: the swap makes one
  if FFlares.Render(LView) > 0 then
    FFinishCalled := False;
end;

procedure TQ3Backend.SetShadows(AShadows: Integer);
begin
  FSettings.Shadows := AShadows;
end;

procedure TQ3Backend.ApplyOverBright;
var
  LIdentityLight: Single;
begin
  LIdentityLight := 1 / (1 shl FSettings.OverBrightBits);
  if LIdentityLight = FIdentityLight then
    Exit;
  FIdentityLight := LIdentityLight;
  // truncated, as the C converts it: 255, 127, 63
  FIdentityLightByte := Trunc(255 * FIdentityLight);
  // the colours of the fogs hold the identity light
  if Assigned(FWorld) then
    BuildFogs;
end;

procedure TQ3Backend.FlushSurface;
begin
  EndSurface;
end;

procedure TQ3Backend.RestartSurface;
begin
  BeginSurface(FTessShader, FTessFog);
end;

function TQ3Backend.TextureCount: Integer;
begin
  Result := FTextureIds.Count;
end;

function TQ3Backend.LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3): Boolean;
begin
  Result := FLighting.LightForPoint(APoint, AAmbient, ADirected, ADirection);
end;

function TQ3Backend.TextureNumber(const AName: AnsiString; ALightmapIndex: Integer;
  const AParams: TQ3TextureParams): Integer;
var
  LKey: string;
  LName: AnsiString;
begin
  // the images the renderer makes itself: the lightmap of the shader, the white image when there is none
  LName := AName;
  if AName = '$lightmap' then
  begin
    if ALightmapIndex >= 0 then
      LKey := 'lightmap:' + IntToStr(ALightmapIndex)
    else
    begin
      LKey := '$whiteimage';
      LName := '$whiteimage';
    end;
  end
  else
    LKey := LowerCase(string(AName));
  if FTextureIds.TryGetValue(LKey, Result) then
    Exit;
  Inc(FLastTexture);
  Result := FLastTexture;
  FTextureIds.Add(LKey, Result);
  // before the bind that follows, which puts the unit back on this number
  if Assigned(FTextures) then
    FTextures.Define(Result, LName, ALightmapIndex, AParams);
end;

procedure TQ3Backend.ForgetTextures;
begin
  // the numbers are not given again (FLastTexture stays), so what the state of the GL remembers is never taken
  // for a new texture
  FTextureIds.Clear;
  FillChar(FScratchTextures, SizeOf(FScratchTextures), 0);
  if Assigned(FTextures) then
    FTextures.DeleteAll;
end;

procedure TQ3Backend.DeleteTextures;
begin
  ForgetTextures;
end;

procedure TQ3Backend.Restart(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const ATextures: IQ3TextureStore);
begin
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  SetWorld(nil);
  FFlares.Clear;
  ForgetTextures;
  FShaders := AShaders;
  FModels := AModels;
  FTextures := ATextures;
  FTessShader := -1;
  FTessEntry := Default(TQ3ShaderEntry);
  FTessTimeOffset := 0;
end;

procedure TQ3Backend.SetVideoSize(AWidth, AHeight: Integer);
begin
  FVidWidth := AWidth;
  FVidHeight := AHeight;
end;

function TQ3Backend.StageParams(const ABundle: TQ3TextureBundle): TQ3TextureParams;
begin
  // R_FindImageFile of a shader: mipmaps and picmip unless it says no. It clamps for a clampmap and for a shader
  // made from an image alone without mipmaps (RE_RegisterShaderNoMip)
  Result := TQ3TextureParams.Make(not FTessEntry.Data.NoMipMaps, not FTessEntry.Data.NoPicMip,
    ABundle.IsClampMap or (FTessEntry.Data.NoMipMaps and not FTessEntry.Data.ExplicitlyDefined));
end;

procedure TQ3Backend.BindImage(const AName: AnsiString; ALightmapIndex: Integer);
begin
  // the images of the renderer itself: the store knows their parameters
  BindImage(AName, ALightmapIndex, TQ3TextureParams.Make(False, False, True));
end;

procedure TQ3Backend.BindImage(const AName: AnsiString; ALightmapIndex: Integer; const AParams: TQ3TextureParams);
begin
  FState.Bind(TextureNumber(AName, ALightmapIndex, AParams));
end;

procedure TQ3Backend.BindAnimatedImage(const ABundle: TQ3TextureBundle);
var
  LIndex: Integer;
begin
  // a video map runs the cinematic and uploads it: no GL call that a sink can show
  if ABundle.IsVideoMap then
    Exit;
  if ABundle.NumImageAnimations <= 1 then
  begin
    BindImage(ABundle.ImageNames[0], FTessEntry.LightmapIndex, StageParams(ABundle));
    Exit;
  end;
  // the animation lines up with the waveforms of the same frequency
  LIndex := TQ3CMath.FloatToInt(FTessShaderTime * ABundle.ImageAnimationSpeed * Q3_FUNCTABLE_SIZE);
  LIndex := LIndex div Q3_FUNCTABLE_SIZE;
  if LIndex < 0 then
    LIndex := 0;
  LIndex := LIndex mod ABundle.NumImageAnimations;
  BindImage(ABundle.ImageNames[LIndex], FTessEntry.LightmapIndex, StageParams(ABundle));
end;

procedure TQ3Backend.ClientState(AEnable: Boolean; ACapability: Cardinal);
begin
  if AEnable then
    FSink.Call('glEnableClientState', [TQ3GlArg.FromEnum(ACapability)])
  else
    FSink.Call('glDisableClientState', [TQ3GlArg.FromEnum(ACapability)]);
  case ACapability of
    GL_COLOR_ARRAY:
      FColorArray := AEnable;
    GL_TEXTURE_COORD_ARRAY:
      FTexCoordArray[FState.CurrentTmu] := AEnable;
  end;
end;

procedure TQ3Backend.SetPointer(const AName: string; ASize, AStride, ASource: Integer);
var
  LType: Cardinal;
begin
  if AName = 'glColorPointer' then
    LType := GL_UNSIGNED_BYTE
  else
    LType := GL_FLOAT;
  // the pointer is symbolic: the number says which buffer of the renderer it is
  FSink.Call(AName, [TQ3GlArg.FromInt(ASize), TQ3GlArg.FromEnum(LType), TQ3GlArg.FromInt(AStride),
    TQ3GlArg.FromInt(ASource)]);
  if AName = 'glVertexPointer' then
    FVertexPointer := ASource
  else if AName = 'glColorPointer' then
    FColorPointer := ASource
  else
    FTexCoordPointer[FState.CurrentTmu] := ASource;
end;

function TQ3Backend.ArrayBlock(ASource, AStride: Integer): TBytes;
var
  LIndex, LComponent, LCount: Integer;
  LValues: TArray<Single>;
begin
  LCount := FTess.NumVertexes;
  case ASource of
    PTR_XYZ:
      begin
        SetLength(LValues, LCount * 3);
        for LIndex := 0 to LCount - 1 do
          for LComponent := 0 to 2 do
            LValues[LIndex * 3 + LComponent] := FTess.Xyz[LIndex * 4 + LComponent];
        Result := FloatBytes(LValues, LCount * 3);
      end;
    PTR_TEXCOORDS0, PTR_TEXCOORDS1:
      begin
        SetLength(LValues, LCount * 2);
        for LIndex := 0 to LCount - 1 do
          for LComponent := 0 to 1 do
            LValues[LIndex * 2 + LComponent] := FTess.TexCoords[LIndex * 4 + (ASource - PTR_TEXCOORDS0) * 2 + LComponent];
        Result := FloatBytes(LValues, LCount * 2);
      end;
    PTR_SV_TEXCOORDS0, PTR_SV_TEXCOORDS1:
      Result := FloatBytes(FSvarTexCoords[ASource - PTR_SV_TEXCOORDS0], LCount * 2);
    PTR_SV_COLORS:
      Result := Copy(FSvarColors, 0, LCount * 4);
    PTR_PASS_TEXCOORDS:
      Result := FloatBytes(FPassTexCoords, LCount * 2);
    PTR_PASS_COLORS:
      Result := Copy(FPassColors, 0, LCount * 4);
    PTR_CONSTANT255:
      begin
        SetLength(Result, LCount * 4);
        for LIndex := 0 to High(Result) do
          Result[LIndex] := $FF;
      end;
  else
    SetLength(Result, 0);
  end;
end;

procedure TQ3Backend.DrawElements;
begin
  DrawElementsFrom(FTess.Indexes, FTess.NumIndexes);
end;

procedure TQ3Backend.DrawElementsFrom(const AIndexes: TArray<Integer>; ACount: Integer);
var
  LIndexes: TBytes;
  LIndex: Integer;
  LTex0, LTex1, LColors: TBytes;
begin
  // R_DrawElements with the compiled vertex arrays of the card: triangles
  SetLength(LIndexes, ACount * 4);
  for LIndex := 0 to ACount - 1 do
    PCardinal(@LIndexes[LIndex * 4])^ := Cardinal(AIndexes[LIndex]);
  SetLength(LTex0, 0);
  SetLength(LTex1, 0);
  SetLength(LColors, 0);
  if FTexCoordArray[0] then
    LTex0 := ArrayBlock(FTexCoordPointer[0], 0);
  if FTexCoordArray[1] then
    LTex1 := ArrayBlock(FTexCoordPointer[1], 0);
  if FColorArray then
    LColors := ArrayBlock(FColorPointer, 0);
  // what the card reads through the pointers is part of the call: the arrays follow the elements
  FSink.Call('glDrawElements', [TQ3GlArg.FromEnum(GL_TRIANGLES), TQ3GlArg.FromInt(ACount),
    TQ3GlArg.FromEnum(GL_UNSIGNED_INT), TQ3GlArg.FromBytes(LIndexes),
    TQ3GlArg.FromBytes(ArrayBlock(FVertexPointer, 16)), TQ3GlArg.FromBytes(LTex0), TQ3GlArg.FromBytes(LTex1),
    TQ3GlArg.FromBytes(LColors)]);
end;

procedure TQ3Backend.MatrixCall(const AName: string; const AMatrix: array of Single);
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  SetLength(LBytes, Length(AMatrix) * 4);
  for LIndex := 0 to High(AMatrix) do
    PSingle(@LBytes[LIndex * 4])^ := AMatrix[LIndex];
  FSink.Call(AName, [TQ3GlArg.FromBytes(LBytes)]);
end;

procedure TQ3Backend.PrepareTessEntity;
var
  LAxis: Integer;
begin
  FTess.Fogs := FFogs;
  FTess.Entity := Default(TQ3EntityShading);
  FTess.Entity.Present := True;
  FTess.Entity.IsWorld := FCurrentEntityWorld;
  if FCurrentEntityWorld then
  begin
    for LAxis := 0 to 3 do
      FTess.Entity.ShaderRGBA[LAxis] := 0;
  end
  else
  begin
    for LAxis := 0 to 3 do
      FTess.Entity.ShaderRGBA[LAxis] := FCurrentEntity.ShaderRGBA[LAxis];
    FTess.Entity.ShaderTexCoord[0] := FCurrentEntity.ShaderTexCoord[0];
    FTess.Entity.ShaderTexCoord[1] := FCurrentEntity.ShaderTexCoord[1];
    FTess.Entity.AmbientLight := FEntityLight.AmbientLight;
    FTess.Entity.AmbientLightInt := FEntityLight.AmbientLightInt;
    FTess.Entity.DirectedLight := FEntityLight.DirectedLight;
    FTess.Entity.LightDirection := FEntityLight.LightDirection;
    // the floor of the projection shadows (deformVertexes projectionShadow, cg_shadows 3)
    FTess.Entity.ShadowPlane := FCurrentEntity.ShadowPlane;
  end;
  for LAxis := 0 to 2 do
  begin
    FTess.View.Origin[LAxis] := FView.Orientation.Origin[LAxis];
    FTess.View.Axis[0][LAxis] := FView.Orientation.Axis[0][LAxis];
    FTess.View.Axis[1][LAxis] := FView.Orientation.Axis[1][LAxis];
    FTess.View.Axis[2][LAxis] := FView.Orientation.Axis[2][LAxis];
    FTess.ViewOrigin[LAxis] := FOrientation.ViewOrigin[LAxis];
    FTess.Orientation.Origin[LAxis] := FOrientation.Origin[LAxis];
    FTess.Orientation.Axis[0][LAxis] := FOrientation.Axis[0][LAxis];
    FTess.Orientation.Axis[1][LAxis] := FOrientation.Axis[1][LAxis];
    FTess.Orientation.Axis[2][LAxis] := FOrientation.Axis[2][LAxis];
  end;
  FTess.View.IsMirror := FView.IsMirror;
  for LAxis := 0 to 15 do
    FTess.Orientation.ModelMatrix[LAxis] := FOrientation.ModelMatrix[LAxis];
end;

procedure TQ3Backend.BeginSurface(AShader, AFogNumber: Integer);
var
  LShader: Integer;
begin
  FTess.NumIndexes := 0;
  FTess.NumVertexes := 0;
  // will be ORed in by the surface functions
  FDlightBits := 0;
  // shader->remappedShader: the state is the one of the shader it was remapped to
  LShader := AShader;
  FTessTimeOffset := 0;
  if Assigned(FRemapper) then
  begin
    LShader := FRemapper.RemappedShader(AShader);
    FTessTimeOffset := FRemapper.TimeOffset(LShader);
  end;
  FTessShader := LShader;
  FTessEntry := FShaders.GetEntry(LShader);
  FTessFog := AFogNumber;
  FTessShaderTime := FFloatTime - FTessTimeOffset;
  if (FTessEntry.Data.ClampTime <> 0) and (FTessShaderTime >= FTessEntry.Data.ClampTime) then
    FTessShaderTime := FTessEntry.Data.ClampTime;
end;

function TQ3Backend.IteratorKind(const AEntry: TQ3ShaderEntry): Integer;
var
  LData: TQ3ShaderData;
begin
  // ComputeStageIteratorFunc: 0 generic, 1 sky, 2 vertex lit texture, 3 lightmapped multitexture
  LData := AEntry.Data;
  Result := 0;
  if LData.IsSky then
    Exit(1);
  if LData.NumUnfoggedPasses = 1 then
  begin
    if (LData.Stages[0].RgbGen = cgLightingDiffuse) and (LData.Stages[0].AlphaGen = agIdentity) and
      (LData.Stages[0].Bundle.TcGen = tgTexture) and (not LData.PolygonOffset) and
      (LData.MultitextureEnv = meNone) and (LData.NumDeforms = 0) then
      Exit(2);
    if (LData.Stages[0].RgbGen = cgIdentity) and (LData.Stages[0].AlphaGen = agIdentity) and
      (LData.Stages[0].Bundle.TcGen = tgTexture) and (LData.Stages[0].Bundle2.TcGen = tgLightmap) and
      (not LData.PolygonOffset) and (LData.NumDeforms = 0) and (LData.MultitextureEnv <> meNone) then
      Exit(3);
  end;
end;

procedure TQ3Backend.EndSurface;
begin
  if FTess.NumIndexes = 0 then
    Exit;
  // the stencil shadow marker: the volume of the batch goes into the stencil. As in the C, tess keeps its indexes:
  // the next RB_EndSurface without a RB_BeginSurface (a StretchPic, the next view, the swap) draws it again
  if FTessShader = 1 then
  begin
    FShadows.TessEnd(FTess, FEntityLight.LightDirection, FView.IsMirror, FSettings.StencilBits);
    Exit;
  end;
  Inc(FStats.Batches);
  Inc(FStats.Vertexes, FTess.NumVertexes);
  Inc(FStats.Indexes, FTess.NumIndexes);
  PrepareTessEntity;
  FTess.ShaderTime := FTessShaderTime;
  FTess.RefDefTime := FRefDef.Time;
  case IteratorKind(FTessEntry) of
    1:
      StageIteratorSky;
    2:
      StageIteratorVertexLitTexture;
    3:
      StageIteratorLightmappedMultitexture;
  else
    StageIteratorGeneric;
  end;
  FTess.NumIndexes := 0;
end;

procedure TQ3Backend.CheckOverflow(AVertexes, AIndexes: Integer);
var
  LShader, LFog: Integer;
begin
  if (FTess.NumVertexes + AVertexes < SHADER_MAX_VERTEXES) and (FTess.NumIndexes + AIndexes < SHADER_MAX_INDEXES) then
    Exit;
  EndSurface;
  if AVertexes >= SHADER_MAX_VERTEXES then
    raise EArgumentException.CreateFmt(SOverflowVertexes, [AVertexes, SHADER_MAX_VERTEXES]);
  if AIndexes >= SHADER_MAX_INDEXES then
    raise EArgumentException.CreateFmt(SOverflowIndexes, [AIndexes, SHADER_MAX_INDEXES]);
  LShader := FTessShader;
  LFog := FTessFog;
  BeginSurface(LShader, LFog);
end;

procedure TQ3Backend.DeformGeometry;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FTessEntry.Data.NumDeforms - 1 do
    FCalc.Deforms.Apply(FTessEntry.Data.Deforms[LIndex], FTess);
end;

procedure TQ3Backend.ComputeStage(const AStage: TQ3ShaderStage);
var
  LLighting: TQ3StageLighting;
  LBundle: Integer;
begin
  LLighting.IdentityLight := FIdentityLight;
  LLighting.IdentityLightByte := FIdentityLightByte;
  LLighting.PortalRange := FTessEntry.Data.PortalRange;
  FTess.FogNumber := FTessFog;
  FCalc.StageColors.Compute(AStage, FTess, LLighting, FSvarColors);
  for LBundle := 0 to 1 do
  begin
    if LBundle = 0 then
      FCalc.TexCoords.Compute(AStage.Bundle, FTess, FSvarTexCoords[0])
    else
      FCalc.TexCoords.Compute(AStage.Bundle2, FTess, FSvarTexCoords[1]);
  end;
end;

procedure TQ3Backend.DrawMultitextured(const AStage: TQ3ShaderStage);
begin
  FState.State(AStage.StateBits);
  // the hack of the C for a GeForce driver bug with multitexture and clip planes
  if FView.IsPortal then
    FSink.Call('glPolygonMode', [TQ3GlArg.FromEnum(GL_FRONT_AND_BACK), TQ3GlArg.FromEnum(GL_FILL)]);
  // the base
  FState.SelectTexture(0);
  SetPointer('glTexCoordPointer', 2, 0, PTR_SV_TEXCOORDS0);
  BindAnimatedImage(AStage.Bundle);
  // the lightmap or the second pass
  FState.SelectTexture(1);
  FSink.Call('glEnable', [TQ3GlArg.FromEnum(GL_TEXTURE_2D)]);
  ClientState(True, GL_TEXTURE_COORD_ARRAY);
  if FTessEntry.Data.MultitextureEnv = meAdd then
    FState.TexEnv(GL_ADD)
  else
    FState.TexEnv(GL_MODULATE);
  SetPointer('glTexCoordPointer', 2, 0, PTR_SV_TEXCOORDS1);
  BindAnimatedImage(AStage.Bundle2);
  DrawElements;
  // texturing off on the second unit, then back to the first
  FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_TEXTURE_2D)]);
  FState.SelectTexture(0);
end;

procedure TQ3Backend.StageIteratorGeneric;
var
  LStage: Integer;
  LSetArraysOnce: Boolean;
begin
  DeformGeometry;
  FState.Cull(Ord(FTessEntry.Data.CullType), FView.IsMirror);
  if FTessEntry.Data.PolygonOffset then
  begin
    FSink.Call('glEnable', [TQ3GlArg.FromEnum(GL_POLYGON_OFFSET_FILL)]);
    FSink.Call('glPolygonOffset', [TQ3GlArg.FromSingle(OffsetFactor), TQ3GlArg.FromSingle(OffsetUnits)]);
  end;
  // one pass: the colour and texture arrays are set before the lock; several: they change from pass to pass
  if (FTessEntry.Data.NumUnfoggedPasses > 1) or (FTessEntry.Data.MultitextureEnv <> meNone) then
  begin
    LSetArraysOnce := False;
    ClientState(False, GL_COLOR_ARRAY);
    ClientState(False, GL_TEXTURE_COORD_ARRAY);
  end
  else
  begin
    LSetArraysOnce := True;
    ClientState(True, GL_COLOR_ARRAY);
    SetPointer('glColorPointer', 4, 0, PTR_SV_COLORS);
    ClientState(True, GL_TEXTURE_COORD_ARRAY);
    SetPointer('glTexCoordPointer', 2, 0, PTR_SV_TEXCOORDS0);
  end;
  SetPointer('glVertexPointer', 3, 16, PTR_XYZ);
  FSink.Call('glLockArraysEXT', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(FTess.NumVertexes)]);
  if not LSetArraysOnce then
  begin
    ClientState(True, GL_TEXTURE_COORD_ARRAY);
    ClientState(True, GL_COLOR_ARRAY);
  end;
  // RB_IterateStagesGeneric
  for LStage := 0 to Q3_MAX_SHADER_STAGES - 1 do
  begin
    if (LStage >= FTessEntry.Data.NumUnfoggedPasses) or (not FTessEntry.Data.Stages[LStage].Active) then
      Break;
    ComputeStage(FTessEntry.Data.Stages[LStage]);
    if not LSetArraysOnce then
    begin
      ClientState(True, GL_COLOR_ARRAY);
      SetPointer('glColorPointer', 4, 0, PTR_SV_COLORS);
    end;
    if FTessEntry.Data.Stages[LStage].Bundle2.ImageNames[0] <> '' then
      DrawMultitextured(FTessEntry.Data.Stages[LStage])
    else
    begin
      if not LSetArraysOnce then
        SetPointer('glTexCoordPointer', 2, 0, PTR_SV_TEXCOORDS0);
      BindAnimatedImage(FTessEntry.Data.Stages[LStage].Bundle);
      FState.State(FTessEntry.Data.Stages[LStage].StateBits);
      DrawElements;
    end;
  end;
  // now do any dynamic lighting needed, then the fog
  ShadingPasses;
  FSink.Call('glUnlockArraysEXT', []);
  if FTessEntry.Data.PolygonOffset then
    FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_POLYGON_OFFSET_FILL)]);
end;

procedure TQ3Backend.TransformDlights;
var
  LIndex: Integer;
begin
  // R_TransformDlights: the lights in the space of the entity (the world has the identity)
  SetLength(FTransformedDlights, Length(FDlights));
  for LIndex := 0 to High(FDlights) do
    FTransformedDlights[LIndex] := TQ3ShadingPasses.TransformDlight(FDlights[LIndex].Origin, FOrientation.Origin,
      FOrientation.Axis);
end;

procedure TQ3Backend.BuildFogs;
var
  LBsp: IBspFile;
  LFogs: TArray<TBspFog>;
  LSides: TArray<TBspBrushSide>;
  LPlanes: TArray<TBspPlane>;
  LIndex, LShader, LFirstSide, LPlane, LAxis, LColor: Integer;
  LParms: TQ3FogParms;
  LDepth, LValue: Single;
  LEntry: TQ3ShaderEntry;
  LFog: TQ3Fog;
begin
  // R_LoadFogs: the parts of fog_t that the passes read (the bounds are in the world); entry 0 is "no fog"
  SetLength(FFogs, 1);
  FFogs[0] := Default(TQ3Fog);
  if not Assigned(FWorld) then
    Exit;
  LBsp := FWorld.GetBsp;
  if not Assigned(LBsp) then
    Exit;
  LFogs := LBsp.Fogs;
  LSides := LBsp.BrushSides;
  LPlanes := LBsp.Planes;
  SetLength(FFogs, Length(LFogs) + 1);
  for LIndex := 0 to High(LFogs) do
  begin
    LFog := Default(TQ3Fog);
    if (LFogs[LIndex].BrushNum >= 0) and (LFogs[LIndex].BrushNum < Length(LBsp.Brushes)) then
    begin
      // get information from the shader for fog parameters
      LShader := FShaders.FindShader(LBsp.FogShaderName(LIndex), LIGHTMAP_NONE);
      LEntry := FShaders.GetEntry(LShader);
      LParms := LEntry.Data.FogParms;
      LColor := 0;
      for LAxis := 0 to 2 do
      begin
        // ColorBytes4( color * tr.identityLight ... ): the bytes are (byte)(r * 255)
        LValue := LParms.Color[LAxis] * FIdentityLight;
        LValue := LValue * 255;
        LColor := LColor or ((TQ3CMath.FloatToInt(LValue) and $FF) shl (LAxis * 8));
      end;
      LFog.ColorInt := Cardinal(LColor) or $FF000000;
      LDepth := LParms.DepthForOpaque;
      if LDepth < 1 then
        LDepth := 1;
      LValue := LDepth * 8;
      LFog.TcScale := 1.0 / LValue;
      // set the gradient vector
      LFirstSide := LBsp.Brushes[LFogs[LIndex].BrushNum].FirstSide;
      if LFogs[LIndex].VisibleSide = -1 then
        LFog.HasSurface := False
      else if (LFirstSide >= 0) and (LFirstSide + LFogs[LIndex].VisibleSide >= 0) and
        (LFirstSide + LFogs[LIndex].VisibleSide < Length(LSides)) then
      begin
        LPlane := LSides[LFirstSide + LFogs[LIndex].VisibleSide].PlaneNum;
        if (LPlane >= 0) and (LPlane < Length(LPlanes)) then
        begin
          LFog.HasSurface := True;
          for LAxis := 0 to 2 do
            LFog.Surface[LAxis] := 0 - LPlanes[LPlane].Normal[LAxis];
          LFog.Surface[3] := 0 - LPlanes[LPlane].Dist;
        end;
      end;
    end;
    FFogs[LIndex + 1] := LFog;
  end;
end;

procedure TQ3Backend.DrawPass(const ADraw: TQ3PassDraw);
begin
  if ADraw.Image = piDlight then
    BindImage('*dlight', 0)
  else
    BindImage('*fog', 0);
  ClientState(True, GL_TEXTURE_COORD_ARRAY);
  FPassTexCoords := ADraw.TexCoords;
  SetPointer('glTexCoordPointer', 2, 0, PTR_PASS_TEXCOORDS);
  ClientState(True, GL_COLOR_ARRAY);
  FPassColors := ADraw.Colors;
  SetPointer('glColorPointer', 4, 0, PTR_PASS_COLORS);
  FState.State(ADraw.StateBits);
  DrawElementsFrom(ADraw.Indexes, Length(ADraw.Indexes));
end;

procedure TQ3Backend.ShadingPasses;
var
  LDraws: TArray<TQ3PassDraw>;
  LIndex: Integer;
begin
  // now do any dynamic lighting needed
  if (FDlightBits <> 0) and (FTessEntry.Data.Sort <= SS_OPAQUE) and
    ((FTessEntry.Data.SurfaceFlags and (SURF_NODLIGHT or SURF_SKY)) = 0) then
  begin
    LDraws := TQ3ShadingPasses.ProjectDlights(FTess, FDlightBits, FDlights, FTransformedDlights);
    for LIndex := 0 to High(LDraws) do
    begin
      DrawPass(LDraws[LIndex]);
      Inc(FStats.DlightDraws);
    end;
  end;
  // now do fog
  if (FTessFog <> 0) and (FTessEntry.Data.FogPass <> fpNone) then
  begin
    FTess.Fogs := FFogs;
    FTess.FogNumber := FTessFog;
    DrawPass(TQ3ShadingPasses.FogPass(FTess, FTessEntry.Data.FogPass, FCalc.Fog));
    Inc(FStats.FogDraws);
  end;
end;

procedure TQ3Backend.StageIteratorSky;
var
  LStages, LStage: Integer;
begin
  LStages := 0;
  for LStage := 0 to Q3_MAX_SHADER_STAGES - 1 do
  begin
    if not FTessEntry.Data.Stages[LStage].Active then
      Break;
    Inc(LStages);
  end;
  // the outer box is the images that the shader names: a sky with "-" for the box has none
  if FSky.StageIterator(FTess, FView.Orientation.Origin, FView.ZFar, FSettings.FastSky, FSettings.ShowSky,
    FTessEntry.Data.Sky.OuterBox[0] <> '', FIdentityLight, FTessEntry.Data.Sky.CloudHeight, LStages, FSink,
    procedure(AImage: Integer)
    begin
      // ParseSkyParms: mipmaps, picmip, clamp
      BindImage(FTessEntry.Data.Sky.OuterBox[AImage], 0, TQ3TextureParams.Make(True, True, True));
    end,
    procedure(AState: Cardinal)
    begin
      FState.State(AState);
    end,
    procedure
    begin
      StageIteratorGeneric;
    end) then
  begin
    // note that sky was drawn so we will draw a sun later
    FSkyRenderedThisView := True;
    Inc(FStats.SkiesDrawn);
  end;
end;

procedure TQ3Backend.StageIteratorVertexLitTexture;
begin
  // RB_CalcDiffuseColor into the colours of the stage
  FTess.FogNumber := FTessFog;
  TQ3LightCalc.CalcDiffuseColor(FTess, FSvarColors);
  FState.Cull(Ord(FTessEntry.Data.CullType), FView.IsMirror);
  ClientState(True, GL_COLOR_ARRAY);
  ClientState(True, GL_TEXTURE_COORD_ARRAY);
  SetPointer('glColorPointer', 4, 0, PTR_SV_COLORS);
  SetPointer('glTexCoordPointer', 2, 16, PTR_TEXCOORDS0);
  SetPointer('glVertexPointer', 3, 16, PTR_XYZ);
  FSink.Call('glLockArraysEXT', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(FTess.NumVertexes)]);
  BindAnimatedImage(FTessEntry.Data.Stages[0].Bundle);
  FState.State(FTessEntry.Data.Stages[0].StateBits);
  DrawElements;
  ShadingPasses;
  FSink.Call('glUnlockArraysEXT', []);
end;

procedure TQ3Backend.StageIteratorLightmappedMultitexture;
begin
  FState.Cull(Ord(FTessEntry.Data.CullType), FView.IsMirror);
  // the colour is constant (all 255: the lightmaps are scaled when they are made)
  FState.State(GLS_DEFAULT);
  SetPointer('glVertexPointer', 3, 16, PTR_XYZ);
  ClientState(True, GL_COLOR_ARRAY);
  SetPointer('glColorPointer', 4, 0, PTR_CONSTANT255);
  // the base stage
  FState.SelectTexture(0);
  ClientState(True, GL_TEXTURE_COORD_ARRAY);
  BindAnimatedImage(FTessEntry.Data.Stages[0].Bundle);
  SetPointer('glTexCoordPointer', 2, 16, PTR_TEXCOORDS0);
  // the second stage
  FState.SelectTexture(1);
  FSink.Call('glEnable', [TQ3GlArg.FromEnum(GL_TEXTURE_2D)]);
  FState.TexEnv(GL_MODULATE);
  BindAnimatedImage(FTessEntry.Data.Stages[0].Bundle2);
  ClientState(True, GL_TEXTURE_COORD_ARRAY);
  SetPointer('glTexCoordPointer', 2, 16, PTR_TEXCOORDS1);
  FSink.Call('glLockArraysEXT', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(FTess.NumVertexes)]);
  DrawElements;
  FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_TEXTURE_2D)]);
  ClientState(False, GL_TEXTURE_COORD_ARRAY);
  FState.SelectTexture(0);
  ShadingPasses;
  FSink.Call('glUnlockArraysEXT', []);
end;

procedure TQ3Backend.SurfaceFace(AIndex: Integer);
var
  LFace: TBspFaceSurface;
  LIndex, LNumber, LAxis: Integer;
begin
  LFace := FWorld.GetFaces[AIndex];
  CheckOverflow(Length(LFace.Points), Length(LFace.Indexes));
  LNumber := FTess.NumVertexes;
  for LIndex := 0 to High(LFace.Indexes) do
    FTess.Indexes[FTess.NumIndexes + LIndex] := LFace.Indexes[LIndex] + LNumber;
  Inc(FTess.NumIndexes, Length(LFace.Indexes));
  // needsNormal is always set: the normal of the plane for every point
  for LIndex := 0 to High(LFace.Points) do
  begin
    for LAxis := 0 to 2 do
    begin
      FTess.Normal[(LNumber + LIndex) * 4 + LAxis] := LFace.PlaneNormal[LAxis];
      FTess.Xyz[(LNumber + LIndex) * 4 + LAxis] := LFace.Points[LIndex].Xyz[LAxis];
    end;
    FTess.TexCoords[(LNumber + LIndex) * 4] := LFace.Points[LIndex].St[0];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 1] := LFace.Points[LIndex].St[1];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 2] := LFace.Points[LIndex].Lightmap[0];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 3] := LFace.Points[LIndex].Lightmap[1];
    for LAxis := 0 to 3 do
      FTess.VertexColors[(LNumber + LIndex) * 4 + LAxis] := LFace.Points[LIndex].Color[LAxis];
  end;
  Inc(FTess.NumVertexes, Length(LFace.Points));
  Inc(FStats.FacesDrawn);
end;

procedure TQ3Backend.SurfaceTriangles(AIndex: Integer);
var
  LSurface: TBspTriangleSurface;
  LIndex, LNumber, LAxis: Integer;
begin
  LSurface := FWorld.GetTriangleSurfaces[AIndex];
  CheckOverflow(Length(LSurface.Verts), Length(LSurface.Indexes));
  LNumber := FTess.NumVertexes;
  for LIndex := 0 to High(LSurface.Indexes) do
    FTess.Indexes[FTess.NumIndexes + LIndex] := LNumber + LSurface.Indexes[LIndex];
  Inc(FTess.NumIndexes, Length(LSurface.Indexes));
  for LIndex := 0 to High(LSurface.Verts) do
  begin
    for LAxis := 0 to 2 do
    begin
      FTess.Xyz[(LNumber + LIndex) * 4 + LAxis] := LSurface.Verts[LIndex].Xyz[LAxis];
      FTess.Normal[(LNumber + LIndex) * 4 + LAxis] := LSurface.Verts[LIndex].Normal[LAxis];
    end;
    FTess.TexCoords[(LNumber + LIndex) * 4] := LSurface.Verts[LIndex].St[0];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 1] := LSurface.Verts[LIndex].St[1];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 2] := LSurface.Verts[LIndex].Lightmap[0];
    FTess.TexCoords[(LNumber + LIndex) * 4 + 3] := LSurface.Verts[LIndex].Lightmap[1];
    for LAxis := 0 to 3 do
      FTess.VertexColors[(LNumber + LIndex) * 4 + LAxis] := LSurface.Verts[LIndex].Color[LAxis];
  end;
  Inc(FTess.NumVertexes, Length(LSurface.Verts));
  Inc(FStats.TrianglesDrawn);
end;

procedure TQ3Backend.SurfaceEntity;
begin
  // RB_SurfaceEntity: the entities that have a single procedurally generated surface
  case FCurrentEntity.ReType of
    RT_SPRITE:
      begin
        FTessellator.Sprite(FTess, FCurrentEntity);
        Inc(FStats.SpritesDrawn);
      end;
    RT_BEAM:
      SurfaceBeam;
    RT_RAIL_CORE:
      begin
        FTessellator.RailCore(FTess, FCurrentEntity);
        Inc(FStats.RailsDrawn);
      end;
    RT_RAIL_RINGS:
      begin
        FTessellator.RailRings(FTess, FCurrentEntity);
        Inc(FStats.RailsDrawn);
      end;
    RT_LIGHTNING:
      begin
        FTessellator.LightningBolt(FTess, FCurrentEntity);
        Inc(FStats.LightningDrawn);
      end;
  else
    SurfaceAxis;
  end;
end;

procedure TQ3Backend.SurfaceBeam;
var
  LStrip: TArray<TQ3Vec3>;
  LIndex: Integer;
begin
  LStrip := FTessellator.BeamStrip(FCurrentEntity);
  if Length(LStrip) = 0 then
    Exit;
  // the beam is drawn straight with glBegin, not through tess
  BindImage('$whiteimage', 0);
  FState.State(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(1), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glBegin', [TQ3GlArg.FromEnum(GL_TRIANGLE_STRIP)]);
  for LIndex := 0 to High(LStrip) do
    FSink.Call('glVertex3fv', [TQ3GlArg.FromSingle(LStrip[LIndex][0]), TQ3GlArg.FromSingle(LStrip[LIndex][1]),
      TQ3GlArg.FromSingle(LStrip[LIndex][2])]);
  FSink.Call('glEnd', []);
  Inc(FStats.BeamsDrawn);
end;

procedure TQ3Backend.SurfaceAxis;
begin
  // RB_SurfaceAxis: x/y/z lines from the origin for orientation debugging (the null model)
  BindImage('$whiteimage', 0);
  FSink.Call('glLineWidth', [TQ3GlArg.FromSingle(3)]);
  FSink.Call('glBegin', [TQ3GlArg.FromEnum(GL_LINES)]);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(1), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(16), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(1), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(16), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(1)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(0), TQ3GlArg.FromSingle(16)]);
  FSink.Call('glEnd', []);
  FSink.Call('glLineWidth', [TQ3GlArg.FromSingle(1)]);
  Inc(FStats.AxisDrawn);
end;

procedure TQ3Backend.SurfaceMesh(const ASurface: TQ3SurfaceRef);
var
  LEntity: TQ3RefEntity;
  LModel: IMd3Model;
begin
  // the surface of an md3 of the entity: the frames, the old frame and the back lerp are the entity's
  LModel := nil;
  if (ASurface.Index >= 0) and (ASurface.Index < Length(FEntities)) and Assigned(FModels) and
    Assigned(FModelMapper) then
  begin
    LEntity := FEntities[ASurface.Index];
    // the level of detail that the front end chose for the entity
    LModel := FModels.GetModelLod(FModelMapper(LEntity.HModel), ASurface.Lod);
  end;
  if (not Assigned(LModel)) or (ASurface.Sub >= LModel.NumSurfaces) then
  begin
    Inc(FStats.SkippedMd3);
    Exit;
  end;
  FTessellator.Mesh(FTess, LModel.Surfaces[ASurface.Sub], LEntity.Frame, LEntity.OldFrame, LEntity.BackLerp);
  Inc(FStats.Md3Drawn);
end;

procedure TQ3Backend.SurfaceSkinned(const ASurface: TQ3SurfaceRef);
var
  LEntity: TQ3RefEntity;
  LModel: IMd4Model;
begin
  LModel := nil;
  if (ASurface.Index >= 0) and (ASurface.Index < Length(FEntities)) and Assigned(FModels) and
    Assigned(FModelMapper) then
  begin
    LEntity := FEntities[ASurface.Index];
    LModel := FModels.GetMd4(FModelMapper(LEntity.HModel));
  end;
  if (not Assigned(LModel)) or (ASurface.Sub >= Length(LModel.Lods[0].Surfaces)) then
  begin
    Inc(FStats.SkippedMd4);
    Exit;
  end;
  FTessellator.SkinnedMesh(FTess, LModel, ASurface.Sub, LEntity.Frame, LEntity.OldFrame, LEntity.BackLerp);
  Inc(FStats.Md4Drawn);
end;

procedure TQ3Backend.SurfaceMdr(const ASurface: TQ3SurfaceRef);
var
  LEntity: TQ3RefEntity;
  LModel: IMdrModel;
begin
  LModel := nil;
  if (ASurface.Index >= 0) and (ASurface.Index < Length(FEntities)) and Assigned(FModels) and
    Assigned(FModelMapper) then
  begin
    LEntity := FEntities[ASurface.Index];
    LModel := FModels.GetMdr(FModelMapper(LEntity.HModel));
  end;
  // the level of detail the front end chose for the entity
  if (not Assigned(LModel)) or (ASurface.Lod < 0) or (ASurface.Lod >= LModel.NumLods) or
    (ASurface.Sub >= Length(LModel.Lods[ASurface.Lod].Surfaces)) then
  begin
    Inc(FStats.SkippedMdr);
    Exit;
  end;
  FTessellator.MdrMesh(FTess, LModel, ASurface.Lod, ASurface.Sub, LEntity.Frame, LEntity.OldFrame, LEntity.BackLerp);
  Inc(FStats.MdrDrawn);
end;

procedure TQ3Backend.SetGL2D;
begin
  FProjection2D := True;
  // the virtual screen
  FSink.Call('glViewport', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(FVidWidth),
    TQ3GlArg.FromInt(FVidHeight)]);
  FSink.Call('glScissor', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(FVidWidth),
    TQ3GlArg.FromInt(FVidHeight)]);
  FSink.Call('glMatrixMode', [TQ3GlArg.FromEnum(GL_PROJECTION)]);
  FSink.Call('glLoadIdentity', []);
  FSink.Call('glOrtho', [TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(FVidWidth), TQ3GlArg.FromDouble(FVidHeight),
    TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(1)]);
  FSink.Call('glMatrixMode', [TQ3GlArg.FromEnum(GL_MODELVIEW)]);
  FSink.Call('glLoadIdentity', []);
  FState.State(GLS_DEPTHTEST_DISABLE or GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA);
  FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_CULL_FACE)]);
  FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_CLIP_PLANE0)]);
  // the time of the 2D shaders
  FRefDef.Time := FNowMilliseconds();
  FFloatTime := FRefDef.Time * Thousandth;
end;

procedure TQ3Backend.StretchPic(const ACommand: TQ3RenderCommand);
var
  LVertexes, LIndexes, LIndex: Integer;
begin
  if not FProjection2D then
    SetGL2D;
  if ACommand.Shader <> FTessShader then
  begin
    if FTess.NumIndexes <> 0 then
      EndSurface;
    FCurrentEntityWorld := False;
    FCurrentEntity := Default(TQ3RefEntity);
    // backEnd.entity2D is never lit
    FEntityLight := Default(TQ3EntityShading);
    for LIndex := 0 to 3 do
      FCurrentEntity.ShaderRGBA[LIndex] := 255;
    BeginSurface(ACommand.Shader, 0);
  end;
  CheckOverflow(4, 6);
  LVertexes := FTess.NumVertexes;
  LIndexes := FTess.NumIndexes;
  Inc(FTess.NumVertexes, 4);
  Inc(FTess.NumIndexes, 6);
  FTess.Indexes[LIndexes] := LVertexes + 3;
  FTess.Indexes[LIndexes + 1] := LVertexes + 0;
  FTess.Indexes[LIndexes + 2] := LVertexes + 2;
  FTess.Indexes[LIndexes + 3] := LVertexes + 2;
  FTess.Indexes[LIndexes + 4] := LVertexes + 0;
  FTess.Indexes[LIndexes + 5] := LVertexes + 1;
  for LIndex := 0 to 3 do
  begin
    FTess.VertexColors[(LVertexes + LIndex) * 4] := FColor2D[0];
    FTess.VertexColors[(LVertexes + LIndex) * 4 + 1] := FColor2D[1];
    FTess.VertexColors[(LVertexes + LIndex) * 4 + 2] := FColor2D[2];
    FTess.VertexColors[(LVertexes + LIndex) * 4 + 3] := FColor2D[3];
    FTess.Xyz[(LVertexes + LIndex) * 4 + 2] := 0;
  end;
  FTess.Xyz[LVertexes * 4] := ACommand.X;
  FTess.Xyz[LVertexes * 4 + 1] := ACommand.Y;
  FTess.TexCoords[LVertexes * 4] := ACommand.S1;
  FTess.TexCoords[LVertexes * 4 + 1] := ACommand.T1;
  FTess.Xyz[(LVertexes + 1) * 4] := ACommand.X + ACommand.W;
  FTess.Xyz[(LVertexes + 1) * 4 + 1] := ACommand.Y;
  FTess.TexCoords[(LVertexes + 1) * 4] := ACommand.S2;
  FTess.TexCoords[(LVertexes + 1) * 4 + 1] := ACommand.T1;
  FTess.Xyz[(LVertexes + 2) * 4] := ACommand.X + ACommand.W;
  FTess.Xyz[(LVertexes + 2) * 4 + 1] := ACommand.Y + ACommand.H;
  FTess.TexCoords[(LVertexes + 2) * 4] := ACommand.S2;
  FTess.TexCoords[(LVertexes + 2) * 4 + 1] := ACommand.T2;
  FTess.Xyz[(LVertexes + 3) * 4] := ACommand.X;
  FTess.Xyz[(LVertexes + 3) * 4 + 1] := ACommand.Y + ACommand.H;
  FTess.TexCoords[(LVertexes + 3) * 4] := ACommand.S1;
  FTess.TexCoords[(LVertexes + 3) * 4 + 1] := ACommand.T2;
  Inc(FStats.StretchPics);
end;

// RE_StretchRaw: the scratch texture of the client gets the image and is stretched on the rectangle, without tess
procedure TQ3Backend.StretchRaw(const ACommand: TQ3RenderCommand);
var
  LUpload: IQ3RawTextureUpload;
  LHalfS, LHalfT, LEndS, LEndT: Single;
  LSize: Int64;
  LNew: Boolean;
begin
  // R_SyncRenderThread: what was queued before is drawn first
  if FTess.NumIndexes <> 0 then
    EndSurface;
  LNew := FScratchTextures[ACommand.RawClient] = 0;
  if LNew then
  begin
    Inc(FLastTexture);
    FScratchTextures[ACommand.RawClient] := FLastTexture;
  end;
  FState.SelectTexture(0);
  // the image is sent when the texture is new, has another size or the pixels changed (dirty), as in the C; the
  // store binds behind the cache of the state: the bind that follows puts the cache right
  LSize := Int64(ACommand.RawCols) shl 32 or Int64(ACommand.RawRows);
  if (LNew or ACommand.RawDirty or (FScratchSizes[ACommand.RawClient] <> LSize)) and
    Supports(FTextures, IQ3RawTextureUpload, LUpload) then
  begin
    LUpload.UploadRaw(FScratchTextures[ACommand.RawClient], ACommand.RawCols, ACommand.RawRows, ACommand.RawPixels);
    FScratchSizes[ACommand.RawClient] := LSize;
  end;
  FState.Bind(FScratchTextures[ACommand.RawClient]);
  SetGL2D;
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(FIdentityLight), TQ3GlArg.FromSingle(FIdentityLight),
    TQ3GlArg.FromSingle(FIdentityLight)]);
  // half a texel in from each border, in float as the C writes it
  LHalfS := 0.5 / ACommand.RawCols;
  LHalfT := 0.5 / ACommand.RawRows;
  LEndS := (ACommand.RawCols - 0.5) / ACommand.RawCols;
  LEndT := (ACommand.RawRows - 0.5) / ACommand.RawRows;
  FSink.Call('glBegin', [TQ3GlArg.FromEnum(GL_QUADS)]);
  FSink.Call('glTexCoord2fv', [TQ3GlArg.FromSingle(LHalfS), TQ3GlArg.FromSingle(LHalfT)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(ACommand.X), TQ3GlArg.FromSingle(ACommand.Y), TQ3GlArg.FromSingle(0)]);
  FSink.Call('glTexCoord2fv', [TQ3GlArg.FromSingle(LEndS), TQ3GlArg.FromSingle(LHalfT)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(ACommand.X + ACommand.W), TQ3GlArg.FromSingle(ACommand.Y),
    TQ3GlArg.FromSingle(0)]);
  FSink.Call('glTexCoord2fv', [TQ3GlArg.FromSingle(LEndS), TQ3GlArg.FromSingle(LEndT)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(ACommand.X + ACommand.W), TQ3GlArg.FromSingle(ACommand.Y + ACommand.H),
    TQ3GlArg.FromSingle(0)]);
  FSink.Call('glTexCoord2fv', [TQ3GlArg.FromSingle(LHalfS), TQ3GlArg.FromSingle(LEndT)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(ACommand.X), TQ3GlArg.FromSingle(ACommand.Y + ACommand.H),
    TQ3GlArg.FromSingle(0)]);
  FSink.Call('glEnd', []);
  Inc(FStats.RawImages);
end;

procedure TQ3Backend.BeginDrawingView;
var
  LBits: Cardinal;
  LPlane: TQ3PortalClipPlane;
  LBytes: TBytes;
begin
  // the projection is changed before 2D images are drawn again
  FProjection2D := False;
  FSink.Call('glMatrixMode', [TQ3GlArg.FromEnum(GL_PROJECTION)]);
  MatrixCall('glLoadMatrixf', FView.ProjectionMatrix);
  FSink.Call('glMatrixMode', [TQ3GlArg.FromEnum(GL_MODELVIEW)]);
  FSink.Call('glViewport', [TQ3GlArg.FromInt(FView.ViewportX), TQ3GlArg.FromInt(FView.ViewportY),
    TQ3GlArg.FromInt(FView.ViewportWidth), TQ3GlArg.FromInt(FView.ViewportHeight)]);
  FSink.Call('glScissor', [TQ3GlArg.FromInt(FView.ViewportX), TQ3GlArg.FromInt(FView.ViewportY),
    TQ3GlArg.FromInt(FView.ViewportWidth), TQ3GlArg.FromInt(FView.ViewportHeight)]);
  // r_finish is 0: no glFinish, and the swap does not need one
  FFinishCalled := True;
  // the depth writes are on for the depth clear
  FState.State(GLS_DEFAULT);
  LBits := GL_DEPTH_BUFFER_BIT;
  // the stencil of the shadows starts from zero at every view
  if FSettings.Shadows = 2 then
    LBits := LBits or GL_STENCIL_BUFFER_BIT;
  FSink.Call('glClear', [TQ3GlArg.FromInt(LBits)]);
  FState.ForgetFaceCulling;
  // the view through a portal is clipped to the plane of the portal
  if FView.IsPortal then
  begin
    LPlane := TQ3PortalView.ClipPlane(FView);
    SetLength(LBytes, SizeOf(LPlane));
    Move(LPlane, LBytes[0], SizeOf(LPlane));
    MatrixCall('glLoadMatrixf', Q3FlipMatrix);
    FSink.Call('glClipPlane', [TQ3GlArg.FromEnum(GL_CLIP_PLANE0), TQ3GlArg.FromBytes(LBytes)]);
    FSink.Call('glEnable', [TQ3GlArg.FromEnum(GL_CLIP_PLANE0)]);
  end
  else
    FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_CLIP_PLANE0)]);
end;

procedure TQ3Backend.RenderDrawSurfList(const ASurfaces: TArray<TQ3DrawSurf>);
var
  LIndex, LEntity, LSortedShader, LFog, LDlight: Integer;
  LOldEntity, LOldFog, LOldDlighted, LShader, LOldShaderSorted: Integer;
  LOldSort: Int64;
  LDepthRange, LOldDepthRange, LHaveShader: Boolean;
  LEntry: TQ3ShaderEntry;
  LOriginalTime: Single;
  LSurface: TQ3SurfaceRef;
begin
  LOriginalTime := FFloatTime;
  FTessellator.SetView(FView.Orientation, FView.IsMirror);
  FTessellator.SetEntityOrientation(FView.World);
  BeginDrawingView;
  LOldEntity := -1;
  FCurrentEntityWorld := True;
  FCurrentEntity := Default(TQ3RefEntity);
  FEntityLight := Default(TQ3EntityShading);
  LHaveShader := False;
  LOldFog := -1;
  LOldDepthRange := False;
  LOldDlighted := 0;
  LOldSort := -1;
  LOldShaderSorted := -1;
  LDepthRange := False;
  Inc(FStats.Surfaces, Length(ASurfaces));
  for LIndex := 0 to High(ASurfaces) do
  begin
    LSurface := ASurfaces[LIndex].Surface;
    if Int64(ASurfaces[LIndex].Sort) <> LOldSort then
    begin
      LOldSort := ASurfaces[LIndex].Sort;
      TQ3DrawList.Decompose(ASurfaces[LIndex].Sort, LEntity, LSortedShader, LFog, LDlight);
      LEntry := FShaders.GetSortedEntry(LSortedShader);
      LShader := FShaders.GetSortedShader(LSortedShader);
      // a new batch when the shader, the fog or the dlights change (or the entity, if the shader is not mergable)
      if (not LHaveShader) or (LSortedShader <> LOldShaderSorted) or (LFog <> LOldFog) or (LDlight <> LOldDlighted) or
        ((LEntity <> LOldEntity) and (not LEntry.Data.EntityMergable)) then
      begin
        if LHaveShader then
          EndSurface;
        BeginSurface(LShader, LFog);
        LHaveShader := True;
        LOldShaderSorted := LSortedShader;
        LOldFog := LFog;
        LOldDlighted := LDlight;
      end;
      // the modelview matrix of the entity
      if LEntity <> LOldEntity then
      begin
        LDepthRange := False;
        if LEntity <> Q3_ENTITYNUM_WORLD then
        begin
          if LEntity < Length(FEntities) then
            FCurrentEntity := FEntities[LEntity]
          else
            FCurrentEntity := Default(TQ3RefEntity);
          FCurrentEntityWorld := False;
          FFloatTime := LOriginalTime - FCurrentEntity.ShaderTime;
          // the shader time again, otherwise the image animations start from the wrong frame
          FTessShaderTime := FFloatTime - FTessTimeOffset;
          TQ3ViewSetup.RotateForEntity(FCurrentEntity, FView, FOrientation);
          // only the models are lit (R_AddMD3Surfaces): without it their vertexes come out black
          FEntityLight := Default(TQ3EntityShading);
          if FCurrentEntity.ReType = RT_MODEL then
            FLighting.Compute(FRefDef, FCurrentEntity, FDlights, FEntityLight);
          // the weapon is drawn in a part of the depth range so that it does not poke into walls
          if (FCurrentEntity.RenderFx and RF_DEPTHHACK) <> 0 then
            LDepthRange := True;
        end
        else
        begin
          FCurrentEntityWorld := True;
          FCurrentEntity := Default(TQ3RefEntity);
          FFloatTime := LOriginalTime;
          FOrientation := FView.World;
          FTessShaderTime := FFloatTime - FTessTimeOffset;
        end;
        FTessellator.SetEntityOrientation(FOrientation);
        TransformDlights;
        MatrixCall('glLoadMatrixf', FOrientation.ModelMatrix);
        if LOldDepthRange <> LDepthRange then
        begin
          if LDepthRange then
            FSink.Call('glDepthRange', [TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(0.3)])
          else
            FSink.Call('glDepthRange', [TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(1)]);
          LOldDepthRange := LDepthRange;
        end;
        LOldEntity := LEntity;
      end;
    end;
    // the triangles of the surface (rb_surfaceTable)
    case LSurface.Kind of
      skFace:
        begin
          FDlightBits := FDlightBits or LSurface.DlightMask;
          SurfaceFace(FWorld.GetSurfaces[LSurface.Index].DataIndex);
        end;
      skTriangles:
        begin
          FDlightBits := FDlightBits or LSurface.DlightMask;
          SurfaceTriangles(FWorld.GetSurfaces[LSurface.Index].DataIndex);
        end;
      skGrid:
        begin
          // the surface of the world that is a grid: needsNormal is always set
          FTessellator.Grid(FTess, FDlightBits, True, FGrids[LSurface.Index], LSurface.DlightMask);
          Inc(FStats.GridsDrawn);
        end;
      skFlare:
        Inc(FStats.SkippedFlares);
      skPoly:
        begin
          FTessellator.Polychain(FTess, FPolys[LSurface.Index]);
          Inc(FStats.PolysDrawn);
        end;
      skEntity:
        SurfaceEntity;
      skMd3:
        SurfaceMesh(LSurface);
      skMd4:
        SurfaceSkinned(LSurface);
      skMdr:
        SurfaceMdr(LSurface);
    end;
  end;
  FFloatTime := LOriginalTime;
  // the contents of the last batch
  if LHaveShader then
    EndSurface;
  // back to the modelview matrix of the world
  MatrixCall('glLoadMatrixf', FView.World.ModelMatrix);
  if LDepthRange then
    FSink.Call('glDepthRange', [TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(1)]);
  // darken down any stencil shadows
  FShadows.Finish(FSettings.Shadows, FSettings.StencilBits);
  // add light flares on lights that aren't obscured
  RenderFlares;
end;

procedure TQ3Backend.DrawSurfs(const ACommand: TQ3RenderCommand);
begin
  // the 2D that is still waiting
  if FTess.NumIndexes <> 0 then
    EndSurface;
  FRefDef := ACommand.RefDef;
  FFloatTime := ACommand.FloatTime;
  FView := ACommand.View;
  FEntities := ACommand.Entities;
  FPolys := ACommand.Polys;
  FDlights := ACommand.Dlights;
  RenderDrawSurfList(ACommand.DrawSurfs);
end;

procedure TQ3Backend.Execute(const ACommands: TQ3CommandList);
var
  LIndex, LChannel: Integer;
  LCommand: TQ3RenderCommand;
  LValue: Single;
  LMask: IInterface;
begin
  // the C does not stop on a NaN or an infinity (a patch whose lightmap coordinates are junk has some)
  LMask := TQ3FloatMask.Enter;
  for LIndex := 0 to ACommands.Count - 1 do
  begin
    LCommand := ACommands.Item(LIndex);
    case LCommand.Kind of
      rcSetColor:
        for LChannel := 0 to 3 do
        begin
          LValue := LCommand.Color[LChannel] * 255;
          FColor2D[LChannel] := Byte(Trunc(LValue));
        end;
      rcStretchPic:
        StretchPic(LCommand);
      rcStretchRaw:
        StretchRaw(LCommand);
      rcDrawSurfs:
        DrawSurfs(LCommand);
      rcDrawBuffer:
        begin
          FFinishCalled := False;
          FSink.Call('glDrawBuffer', [TQ3GlArg.FromEnum(LCommand.Buffer)]);
        end;
      rcSwapBuffers:
        begin
          // the 2D that is still waiting
          if FTess.NumIndexes <> 0 then
            EndSurface;
          if not FFinishCalled then
            FSink.Call('glFinish', []);
          FProjection2D := False;
        end;
    end;
  end;
end;

end.
