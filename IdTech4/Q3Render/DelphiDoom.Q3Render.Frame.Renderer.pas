{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL (phase R1) - the renderer     }
{                                                                              }
{  The entry points of the refexport_t of Quake III that a frame uses          }
{  (RE_LoadWorldMap, RE_BeginFrame, RE_ClearScene, RE_AddRefEntityToScene,     }
{  RE_AddPolyToScene, RE_AddLightToScene, RE_RenderScene, RE_SetColor,         }
{  RE_StretchPic, RE_StretchRaw, RE_EndFrame) over the front end, the list of  }
{  commands and                                                                }
{  the backend. Written for the repository (licence GPL v2 or later) after     }
{  tr_cmds.c and tr_scene.c of the Quake III Arena GPL Source Code (id         }
{  Software).                                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Frame.Renderer;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.Collision.Q3.Types, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Frame.Commands,
  DelphiDoom.Q3Render.Backend.Executor, DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Q3Render.Types,
  DelphiDoom.Q3Render.Texture.Intf, DelphiDoom.Decl.Q3Shader.Calc.Remapper;

type
  /// <summary>
  ///   A renderer that draws into a recorder of GL calls: the scene of a frame becomes a list of drawSurfs, the 2D
  ///   calls and the views become commands, and the end of the frame runs the backend, which writes the calls it
  ///   would make into the frame of the recorder. Handles are those of the module; the two mappers turn them into
  ///   the entries of the shader table and the handles of the model registry
  /// </summary>
  TQ3Renderer = class
  strict private
    FRecorder: IGlCallRecorder;
    FShaderMapper: TQ3HandleMapper;
    FModelMapper: TQ3HandleMapper;
    FSkinMapper: TQ3SkinMapper;
    FFront: TQ3FrontEnd;
    FCommands: TQ3CommandList;
    FBackend: TQ3Backend;
    FFrameCount: Integer;
    FEndedFrameCount: Integer;
    FRestartCount: Integer;
    FShadowsOf: TFunc<Integer>;
    FFlaresOf: TFunc<TQ3FlareSettings>;
    FSortNotice: IQ3ShaderSortNotice;
    FSortTicket: Integer;
    FRemapper: TQ3ShaderRemapper;
    procedure WatchShaders(const AShaders: IQ3ShaderTable);
    procedure ShiftSortedShaders(AFirstMoved: Integer);
    procedure CreateFront(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
      const ASettings: TQ3RenderSettings; AVidHeight: Integer);
  public
    /// <summary>
    ///   The recorder and the tables are not owned by the class; mappers turn module handles. ASink is where the
    ///   calls of the backend go (the sink of a GL context); without it they are written to the recorder, which
    ///   otherwise only sees the frames. ATextures makes the textures of the context of the sink
    /// </summary>
    constructor Create(const ARecorder: IGlCallRecorder; const AShaders: IQ3ShaderTable;
      const AModels: IQ3ModelRegistry; const AShaderMapper, AModelMapper: TQ3HandleMapper;
      const ASettings: TQ3RenderSettings; AVidWidth, AVidHeight: Integer; const ANowMilliseconds: TFunc<Integer>;
      const ASink: IQ3GlSink = nil; const ATextures: IQ3TextureStore = nil; const ASkinMapper: TQ3SkinMapper = nil);
    destructor Destroy; override;
    /// <summary>RE_LoadWorldMap: the world (nil forgets it)</summary>
    procedure LoadWorld(const AWorld: IQ3RenderWorld);
    /// <summary>RE_BeginFrame: opens the frame of the recorder and queues the draw buffer command</summary>
    procedure BeginFrame;
    /// <summary>RE_ClearScene</summary>
    procedure ClearScene;
    /// <summary>RE_AddRefEntityToScene</summary>
    procedure AddRefEntity(const AEntity: TQ3RefEntity);
    /// <summary>RE_AddPolyToScene</summary>
    procedure AddPolys(AHostShader, ANumVerts: Integer; const AVerts: TArray<TQ3PolyVert>; ANumPolys: Integer);
    /// <summary>RE_AddLightToScene and RE_AddAdditiveLightToScene</summary>
    procedure AddLight(const AOrigin: TQ3Vec3; AIntensity, ARed, AGreen, ABlue: Single; AAdditive: Boolean);
    /// <summary>RE_RenderScene</summary>
    procedure RenderScene(const ARefDef: TQ3RefDef);
    /// <summary>RE_SetColor: four floats, or none for white</summary>
    procedure SetColor(const AColor: TArray<Single>);
    /// <summary>RE_StretchPic: a 2D picture with a shader of the module</summary>
    procedure StretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AHostShader: Integer);
    /// <summary>
    ///   RE_StretchRaw: EQ3RenderException when the size is not a power of two or the client is not 0..15 (the C:
    ///   ERR_DROP, and an index out of tr.scratchImage)
    /// </summary>
    procedure StretchRaw(AX, AY, AWidth, AHeight: Single; ACols, ARows: Integer; const APixels: TArray<Cardinal>;
      AClient: Integer; ADirty: Boolean);
    /// <summary>
    ///   RE_EndFrame: the swap command, the backend runs the commands, the frame of the recorder closes with the label
    /// </summary>
    procedure EndFrame(const ALabel: string);
    /// <summary>Drops the open frame: its commands and drawSurfs are forgotten, nothing is drawn</summary>
    procedure AbortFrame;
    /// <summary>The numbers of the frames that were ended</summary>
    function Totals: TQ3RenderTotals;
    /// <summary>RE_Shutdown: an open frame is dropped and every texture is deleted (R_DeleteTextures)</summary>
    procedure Shutdown;
    /// <summary>
    ///   R_Init on the same object: a new front end over the tables given (the scene, the world and the drawSurfs are
    ///   forgotten), the backend keeps the state of the context and takes the tables, the store and the settings.
    ///   The numbers of the frames and of the backend go on counting
    /// </summary>
    procedure Restart(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
      const ASettings: TQ3RenderSettings; const ATextures: IQ3TextureStore);
    /// <summary>glConfig.vidWidth and vidHeight from now on (a new mode of the screen)</summary>
    procedure SetVideoSize(AWidth, AHeight: Integer);
    /// <summary>
    ///   R_RemapShader: every entry named AOldShader (any lightmap) is drawn as ANewShader from now on, which takes
    ///   atof(ATimeOffset) as its time offset; a shader that is not found changes nothing (the C warns). The sort of
    ///   the surfaces stays the one of their own shader
    /// </summary>
    procedure RemapShader(const AOldShader, ANewShader, ATimeOffset: AnsiString);
    /// <summary>R_LightForPoint on the light grid of the world; False when there is none</summary>
    function LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3): Boolean;
    /// <summary>How many times Restart was called</summary>
    property RestartCount: Integer read FRestartCount;
    /// <summary>The remappings of R_RemapShader (forgotten by Restart, as R_Init forgets the shaders)</summary>
    property Remapper: TQ3ShaderRemapper read FRemapper;
    /// <summary>The front end, with its numbers</summary>
    property Front: TQ3FrontEnd read FFront;
    /// <summary>The backend, with its numbers</summary>
    property Backend: TQ3Backend read FBackend;
    /// <summary>The frames that were begun</summary>
    property FrameCount: Integer read FFrameCount;
    /// <summary>
    ///   r_shadows (the cvar cg_shadows), read where the C reads it: by the front end at every RenderScene and by the
    ///   backend at every EndFrame; nil: the value of the settings stays
    /// </summary>
    property ShadowsOf: TFunc<Integer> read FShadowsOf write FShadowsOf;
    /// <summary>r_flares, r_flareSize and r_flareFade, read at every EndFrame; nil: the settings stay</summary>
    property FlaresOf: TFunc<TQ3FlareSettings> read FFlaresOf write FFlaresOf;
  end;

implementation

uses
  DelphiDoom.Q3Render.Shader.Catalog;

resourcestring
  SRawNotPowerOfTwo = 'Draw_StretchRaw: size not a power of 2: %d by %d';
  SRawBadClient = 'Draw_StretchRaw: no scratch image %d';
  SRawShortImage = 'Draw_StretchRaw: %d pixels for an image of %d by %d';

const
  // tr.scratchImage[16]
  SCRATCH_IMAGES = 16;

constructor TQ3Renderer.Create(const ARecorder: IGlCallRecorder; const AShaders: IQ3ShaderTable;
  const AModels: IQ3ModelRegistry; const AShaderMapper, AModelMapper: TQ3HandleMapper;
  const ASettings: TQ3RenderSettings; AVidWidth, AVidHeight: Integer; const ANowMilliseconds: TFunc<Integer>;
  const ASink: IQ3GlSink; const ATextures: IQ3TextureStore; const ASkinMapper: TQ3SkinMapper);
var
  LSink: IQ3GlSink;
begin
  inherited Create;
  if not Assigned(ARecorder) then
    raise EArgumentNilException.Create('ARecorder');
  FRecorder := ARecorder;
  FShaderMapper := AShaderMapper;
  FModelMapper := AModelMapper;
  FSkinMapper := ASkinMapper;
  FCommands := TQ3CommandList.Create;
  CreateFront(AShaders, AModels, ASettings, AVidHeight);
  LSink := ASink;
  if not Assigned(LSink) then
    LSink := TQ3GlRecordingSink.Create(ARecorder);
  FBackend := TQ3Backend.Create(LSink, AShaders, AModels, AModelMapper, AVidWidth, AVidHeight, ANowMilliseconds,
    ATextures);
  FBackend.SetSettings(ASettings);
  WatchShaders(AShaders);
end;

procedure TQ3Renderer.RemapShader(const AOldShader, ANewShader, ATimeOffset: AnsiString);
begin
  // cgame always passes the third string (CG_R_REMAP_SHADER): atof of an empty one is 0
  FRemapper.Remap(AOldShader, ANewShader, ATimeOffset, True);
end;

function TQ3Renderer.LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3): Boolean;
begin
  Result := FBackend.LightForPoint(APoint, AAmbient, ADirected, ADirection);
end;

procedure TQ3Renderer.CreateFront(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const ASettings: TQ3RenderSettings; AVidHeight: Integer);
begin
  FFront := TQ3FrontEnd.Create(AShaders, AModels, FShaderMapper, FModelMapper, ASettings, FSkinMapper);
  FFront.VidHeight := AVidHeight;
  FFront.OnDrawSurfs :=
    procedure(const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const ASurfaces: TArray<TQ3DrawSurf>;
      const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
      const ADlights: TArray<TQ3DynamicLight>)
    begin
      FCommands.AddDrawSurfs(AView, ARefDef, ASurfaces, AEntities, APolys, ADlights);
    end;
end;

procedure TQ3Renderer.WatchShaders(const AShaders: IQ3ShaderTable);
begin
  if Assigned(FSortNotice) then
    FSortNotice.Unsubscribe(FSortTicket);
  FSortNotice := nil;
  FSortTicket := 0;
  // the remappings live in the shaders of tr: new tables, no remapping
  if Assigned(FBackend) then
    FBackend.Remapper := nil;
  FreeAndNil(FRemapper);
  if not Assigned(AShaders) then
    Exit;
  FRemapper := TQ3ShaderRemapper.Create(TQ3ShaderTableCatalog.Create(AShaders), nil);
  if Assigned(FBackend) then
    FBackend.Remapper := FRemapper;
  // a table that cannot grow during a frame (the fakes of the tests) has no notice
  if Supports(AShaders, IQ3ShaderSortNotice, FSortNotice) then
    FSortTicket := FSortNotice.Subscribe(ShiftSortedShaders);
end;

procedure TQ3Renderer.ShiftSortedShaders(AFirstMoved: Integer);
begin
  // FixRenderCommandList walks the commands of the frame. Here a shader also enters while the front end fills a
  // view (the shader of a skin or of a md3 surface is found when the scene is rendered, not when it is registered):
  // the drawSurfs of the frame are fixed too
  FCommands.ShiftSortedShaders(AFirstMoved);
  FFront.DrawList.ShiftSortedShaders(AFirstMoved);
end;

procedure TQ3Renderer.Shutdown;
begin
  AbortFrame;
  FBackend.DeleteTextures;
end;

procedure TQ3Renderer.Restart(const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const ASettings: TQ3RenderSettings; const ATextures: IQ3TextureStore);
var
  LVidHeight: Integer;
begin
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  if not Assigned(AModels) then
    raise EArgumentNilException.Create('AModels');
  AbortFrame;
  LVidHeight := FFront.VidHeight;
  FFront.OnDrawSurfs := nil;
  FreeAndNil(FFront);
  CreateFront(AShaders, AModels, ASettings, LVidHeight);
  WatchShaders(AShaders);
  FBackend.Restart(AShaders, AModels, ATextures);
  FBackend.SetSettings(ASettings);
  Inc(FRestartCount);
end;

procedure TQ3Renderer.SetVideoSize(AWidth, AHeight: Integer);
begin
  FFront.VidHeight := AHeight;
  FBackend.SetVideoSize(AWidth, AHeight);
end;

destructor TQ3Renderer.Destroy;
begin
  WatchShaders(nil);
  FFront.OnDrawSurfs := nil;
  FBackend.Free;
  FCommands.Free;
  FFront.Free;
  inherited Destroy;
end;

procedure TQ3Renderer.LoadWorld(const AWorld: IQ3RenderWorld);
begin
  FFront.SetWorld(AWorld);
  FBackend.SetWorld(AWorld);
end;

procedure TQ3Renderer.BeginFrame;
begin
  Inc(FFrameCount);
  FFront.BeginFrame(FFrameCount);
  FRecorder.BeginFrame;
  FCommands.AddDrawBuffer;
end;

procedure TQ3Renderer.ClearScene;
begin
  FFront.ClearScene;
end;

procedure TQ3Renderer.AddRefEntity(const AEntity: TQ3RefEntity);
begin
  FFront.AddRefEntity(AEntity);
end;

procedure TQ3Renderer.AddPolys(AHostShader, ANumVerts: Integer; const AVerts: TArray<TQ3PolyVert>;
  ANumPolys: Integer);
begin
  FFront.AddPolys(AHostShader, ANumVerts, AVerts, ANumPolys);
end;

procedure TQ3Renderer.AddLight(const AOrigin: TQ3Vec3; AIntensity, ARed, AGreen, ABlue: Single;
  AAdditive: Boolean);
begin
  FFront.AddLight(AOrigin, AIntensity, ARed, AGreen, ABlue, AAdditive);
end;

procedure TQ3Renderer.RenderScene(const ARefDef: TQ3RefDef);
begin
  // R_AddMD3Surfaces reads r_shadows while the scene is rendered
  if Assigned(FShadowsOf) then
    FFront.SetShadows(FShadowsOf());
  FFront.RenderScene(ARefDef);
end;

procedure TQ3Renderer.SetColor(const AColor: TArray<Single>);
begin
  FCommands.AddSetColor(AColor);
end;

procedure TQ3Renderer.StretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AHostShader: Integer);
begin
  FCommands.AddStretchPic(FShaderMapper(AHostShader), AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2);
end;

procedure TQ3Renderer.StretchRaw(AX, AY, AWidth, AHeight: Single; ACols, ARows: Integer;
  const APixels: TArray<Cardinal>; AClient: Integer; ADirty: Boolean);
begin
  // "make sure rows and cols are powers of 2"
  if (ACols <= 0) or (ARows <= 0) or ((ACols and (ACols - 1)) <> 0) or ((ARows and (ARows - 1)) <> 0) then
    raise EQ3RenderException.CreateFmt(SRawNotPowerOfTwo, [ACols, ARows]);
  if (AClient < 0) or (AClient >= SCRATCH_IMAGES) then
    raise EQ3RenderException.CreateFmt(SRawBadClient, [AClient]);
  // the C reads cols * rows pixels behind the pointer whatever it holds
  if Int64(Length(APixels)) < Int64(ACols) * ARows then
    raise EQ3RenderException.CreateFmt(SRawShortImage, [Length(APixels), ACols, ARows]);
  FCommands.AddStretchRaw(AX, AY, AWidth, AHeight, ACols, ARows, APixels, AClient, ADirty);
end;

procedure TQ3Renderer.EndFrame(const ALabel: string);
begin
  // the backend reads r_shadows when it runs (RB_BeginDrawingView, RB_ShadowFinish)
  if Assigned(FShadowsOf) then
    FBackend.SetShadows(FShadowsOf());
  // and r_flares, r_flareSize and r_flareFade
  if Assigned(FFlaresOf) then
    FBackend.SetFlares(FFlaresOf());
  FCommands.AddSwapBuffers;
  FBackend.Execute(FCommands);
  FCommands.Clear;
  FFront.EndFrame;
  FRecorder.EndFrame(ALabel);
  Inc(FEndedFrameCount);
end;

procedure TQ3Renderer.AbortFrame;
begin
  if not FRecorder.InFrame then
    Exit;
  FCommands.Clear;
  FFront.EndFrame;
  FRecorder.DiscardFrame;
end;

function TQ3Renderer.Totals: TQ3RenderTotals;
begin
  Result := Default(TQ3RenderTotals);
  Result.Frames := FEndedFrameCount;
  Result.DrawSurfs := FBackend.Stats.Surfaces;
  Result.Batches := FBackend.Stats.Batches;
end;

end.
