{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shader passes                              }
{                                                                              }
{  Port of RB_SetProgramEnvironment, RB_SetProgramEnvironmentSpace,            }
{  RB_STD_T_RenderShaderPasses and RB_STD_DrawShaderPasses (draw_common.cpp)   }
{  and of RB_BindVariableStageImage (tr_render.cpp) of the Doom 3 GPL Source   }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.ShaderPassSettings.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings.Intf,
  DelphiDoom.D3Backend.VariableStageImages.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.D3Backend.StageTexturing;

type
  /// <summary>
  ///   The ShaderPasses of a view: every stage that is not a light stage of the surfaces, the fixed function stages
  ///   with their color, vertex color and texgens, the stages with a vertex and fragment program with their
  ///   parameters and images; the copy of the view in _currentRender before the first post process surface
  /// </summary>
  TD3ShaderPass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3BackendSettings;
    FDrawSettings: ID3BackendDrawSettings;
    FShaderSettings: ID3ShaderPassSettings;
    FImages: ID3BackendImages;
    FShaderImages: ID3BackendShaderPassImages;
    FPrograms: ID3BackendProgramNumbers;
    FVertexCache: ID3VertexCache;
    FViewState: TD3BackendViewState;
    FElements: TD3ElementsDrawer;
    FStageTexturing: TD3StageTexturing;
    FLog: ILog;
    FDynamicSettings: ID3DynamicImageSettings;
    FVariableImages: ID3BackendVariableStageImages;
    function VariableImages(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
      const AMessage: string): ID3BackendVariableStageImages;
    procedure SetProgramEnvironment;
    procedure SetProgramEnvironmentSpace;
    procedure BindVariableStageImage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
      const AStage: TMaterialStage);
    procedure DrawNewStage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
      const AStage: TMaterialStage; const AVertices: PD3DrawVert);
    procedure DrawOldStage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
      const AStage: TMaterialStage; const AVertices: PD3DrawVert);
    procedure RenderShaderPasses(const ASurface: TD3BackendSurface);
    function ShaderImages: ID3BackendShaderPassImages;
    function StageMegaTexture(const ASurface: TD3BackendSurface; const AStageIndex: Integer): ID3MegaTexture;
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil, except AShaderImages (without them a post process surface or
    ///   the program environment is an ED3BackendException) and APrograms (without them a stage with programs is an
    ///   ED3BackendException). The view state, the draw of the elements and the texturing are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendSettings;
      const ADrawSettings: ID3BackendDrawSettings; const AShaderSettings: ID3ShaderPassSettings;
      const AImages: ID3BackendImages; const AShaderImages: ID3BackendShaderPassImages;
      const APrograms: ID3BackendProgramNumbers; const AVertexCache: ID3VertexCache;
      const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
      const AStageTexturing: TD3StageTexturing; const ALog: ILog); overload;
    /// <summary>
    ///   The passes with the variable images of the stages (slice 8, 2026-12-20): the images the subviews left in
    ///   the remote, mirror and xray stages, the cinematics, with the cvars of the dynamic images
    ///   (EArgumentNilException if ADynamicSettings is nil). AVariableImages may be nil: a subview or cinematic stage
    ///   is then an ED3BackendException. The constructor without them takes the defaults of the cvars and nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendSettings;
      const ADrawSettings: ID3BackendDrawSettings; const AShaderSettings: ID3ShaderPassSettings;
      const AImages: ID3BackendImages; const AShaderImages: ID3BackendShaderPassImages;
      const APrograms: ID3BackendProgramNumbers; const AVertexCache: ID3VertexCache;
      const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
      const AStageTexturing: TD3StageTexturing; const ALog: ILog; const ADynamicSettings: ID3DynamicImageSettings;
      const AVariableImages: ID3BackendVariableStageImages); overload;
    /// <summary>
    ///   RB_STD_DrawShaderPasses of ACount surfaces of the view from AFirst: the number of surfaces processed (ACount
    ///   with r_skipAmbient in a 3D view, 0 with r_skipPostProcess if the first one is a post process surface,
    ///   otherwise up to the first post process surface when _currentRender is not copied yet)
    /// </summary>
    function Draw(const AFirst, ACount: Integer): Integer;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf,
  DelphiDoom.D3Backend.MegaTextureMaterial.Intf,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.DepthHack;

const
  // the generic attributes of the tangents
  D3_ATTRIB_TANGENT0 = 9;
  D3_ATTRIB_TANGENT1 = 10;

resourcestring
  SShaderDeviceNil = 'The shader passes need a device';
  SShaderStateNil = 'The shader passes need the GL state';
  SShaderSettingsNil = 'The shader passes need the settings of the backend';
  SShaderDrawSettingsNil = 'The shader passes need the settings of the drawing';
  SShaderPassSettingsNil = 'The shader passes need their settings';
  SShaderImagesNil = 'The shader passes need the images of every view';
  SShaderCacheNil = 'The shader passes need the vertex cache';
  SShaderViewStateNil = 'The shader passes need the state of the view';
  SShaderElementsNil = 'The shader passes need the draw of the elements';
  SShaderTexturingNil = 'The shader passes need the texturing of the stages';
  SShaderLogNil = 'The shader passes need a log';
  SShaderMaterial = 'RB_STD_T_RenderShaderPasses: %s is not a material of the shader passes';
  SShaderNoShaderImages = 'RB_STD_DrawShaderPasses: the program environment and _currentRender need the images ' +
    'of the shader passes';
  SShaderNoPrograms = 'RB_STD_T_RenderShaderPasses: the stage %d of %s has programs and the backend has no ' +
    'numbers of the programs (slice 4)';
  SShaderMegaTexture = 'RB_STD_T_RenderShaderPasses: the stage %d of %s has a megaTexture and no mega texture ' +
    'was loaded for it';
  SShaderDynamicSettingsNil = 'The shader passes need the settings of the dynamic images';
  SShaderNoCinematics = 'RB_BindVariableStageImage: the stage %d of %s has a cinematic and the shader passes have ' +
    'no variable images';
  SShaderNoCinematic = 'RB_BindVariableStageImage: no cinematic is given for the stage %d of %s';
  SShaderNoDynamicImages = 'RB_BindVariableStageImage: the stage %d of %s is drawn by a subview and the shader ' +
    'passes have no variable images';
  // the text of common->Printf in draw_common.cpp
  SShaderNoAmbientCache = 'RB_T_RenderShaderPasses: !tri->ambientCache';

{ TD3ShaderPass }

constructor TD3ShaderPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendSettings; const ADrawSettings: ID3BackendDrawSettings;
  const AShaderSettings: ID3ShaderPassSettings; const AImages: ID3BackendImages;
  const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
  const AVertexCache: ID3VertexCache; const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
  const AStageTexturing: TD3StageTexturing; const ALog: ILog);
begin
  Create(ADevice, AState, ASettings, ADrawSettings, AShaderSettings, AImages, AShaderImages, APrograms, AVertexCache,
    AViewState, AElements, AStageTexturing, ALog, TD3DynamicImageSettings.Create, nil);
end;

constructor TD3ShaderPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendSettings; const ADrawSettings: ID3BackendDrawSettings;
  const AShaderSettings: ID3ShaderPassSettings; const AImages: ID3BackendImages;
  const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
  const AVertexCache: ID3VertexCache; const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
  const AStageTexturing: TD3StageTexturing; const ALog: ILog; const ADynamicSettings: ID3DynamicImageSettings;
  const AVariableImages: ID3BackendVariableStageImages);
begin
  inherited Create;
  if not Assigned(ADynamicSettings) then
    raise EArgumentNilException.Create(SShaderDynamicSettingsNil);
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SShaderDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SShaderStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SShaderSettingsNil);
  if not Assigned(ADrawSettings) then
    raise EArgumentNilException.Create(SShaderDrawSettingsNil);
  if not Assigned(AShaderSettings) then
    raise EArgumentNilException.Create(SShaderPassSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SShaderImagesNil);
  if not Assigned(AVertexCache) then
    raise EArgumentNilException.Create(SShaderCacheNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SShaderViewStateNil);
  if not Assigned(AElements) then
    raise EArgumentNilException.Create(SShaderElementsNil);
  if not Assigned(AStageTexturing) then
    raise EArgumentNilException.Create(SShaderTexturingNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SShaderLogNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FDrawSettings := ADrawSettings;
  FShaderSettings := AShaderSettings;
  FImages := AImages;
  FShaderImages := AShaderImages;
  FPrograms := APrograms;
  FVertexCache := AVertexCache;
  FViewState := AViewState;
  FElements := AElements;
  FStageTexturing := AStageTexturing;
  FLog := ALog;
  FDynamicSettings := ADynamicSettings;
  FVariableImages := AVariableImages;
end;

function TD3ShaderPass.VariableImages(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
  const AMessage: string): ID3BackendVariableStageImages;
begin
  if not Assigned(FVariableImages) then
    raise ED3BackendException.CreateFmt(AMessage, [AStageIndex, string(ASurface.Material.Name)]);
  Result := FVariableImages;
end;

function TD3ShaderPass.StageMegaTexture(const ASurface: TD3BackendSurface;
  const AStageIndex: Integer): ID3MegaTexture;
var
  LMaterial: ID3BackendMegaTextureMaterial;
begin
  // the original draws the stage with the dangling pointer of a mega texture that InitFromMegaFile rejected
  Result := nil;
  if Supports(ASurface.Material, ID3BackendMegaTextureMaterial, LMaterial) then
    Result := LMaterial.StageMegaTexture(AStageIndex);
  if not Assigned(Result) then
    raise ED3BackendException.CreateFmt(SShaderMegaTexture, [AStageIndex, string(ASurface.Material.Name)]);
end;

function TD3ShaderPass.ShaderImages: ID3BackendShaderPassImages;
begin
  if not Assigned(FShaderImages) then
    raise ED3BackendException.Create(SShaderNoShaderImages);
  Result := FShaderImages;
end;

procedure TD3ShaderPass.SetProgramEnvironment;
var
  LView: TD3BackendView;
  LParameters: array[0..3] of Single;
  LWidth, LHeight: Integer;
begin
  // glConfig.ARBVertexProgramAvailable is true on the ARB2 path
  LView := FViewState.View;

  // screen power of two correction factor, assuming the copy to _currentRender
  // also copied an extra row and column for the bilerp
  LWidth := LView.Viewport.X2 - LView.Viewport.X1 + 1;
  LParameters[0] := Single(LWidth) / ShaderImages.CurrentRenderUploadWidth;

  LHeight := LView.Viewport.Y2 - LView.Viewport.Y1 + 1;
  LParameters[1] := Single(LHeight) / ShaderImages.CurrentRenderUploadHeight;

  LParameters[2] := 0;
  LParameters[3] := 1;
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 0, @LParameters[0]);

  FDevice.ProgramEnvParameter4fv(GL_FRAGMENT_PROGRAM_ARB, 0, @LParameters[0]);

  // window coord to 0.0 to 1.0 conversion
  LParameters[0] := 1.0 / LWidth;
  LParameters[1] := 1.0 / LHeight;
  LParameters[2] := 0;
  LParameters[3] := 1;
  FDevice.ProgramEnvParameter4fv(GL_FRAGMENT_PROGRAM_ARB, 1, @LParameters[0]);

  //
  // set eye position in global space
  //
  LParameters[0] := LView.ViewOrigin.X;
  LParameters[1] := LView.ViewOrigin.Y;
  LParameters[2] := LView.ViewOrigin.Z;
  LParameters[3] := 1.0;
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 1, @LParameters[0]);
end;

procedure TD3ShaderPass.SetProgramEnvironmentSpace;
var
  LSpace: TD3BackendSpace;
  LLocal: TGeoVec3;
  LParameters: array[0..3] of Single;
begin
  LSpace := FViewState.View.Spaces[FViewState.CurrentSpace];

  // set eye position in local space
  LLocal := TD3Transform.GlobalPointToLocal(LSpace.ModelMatrix, FViewState.View.ViewOrigin);
  LParameters[0] := LLocal.X;
  LParameters[1] := LLocal.Y;
  LParameters[2] := LLocal.Z;
  LParameters[3] := 1.0;
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 5, @LParameters[0]);

  // we need the model matrix without it being combined with the view matrix
  // so we can transform local vectors to global coordinates
  LParameters[0] := LSpace.ModelMatrix[0];
  LParameters[1] := LSpace.ModelMatrix[4];
  LParameters[2] := LSpace.ModelMatrix[8];
  LParameters[3] := LSpace.ModelMatrix[12];
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 6, @LParameters[0]);
  LParameters[0] := LSpace.ModelMatrix[1];
  LParameters[1] := LSpace.ModelMatrix[5];
  LParameters[2] := LSpace.ModelMatrix[9];
  LParameters[3] := LSpace.ModelMatrix[13];
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 7, @LParameters[0]);
  LParameters[0] := LSpace.ModelMatrix[2];
  LParameters[1] := LSpace.ModelMatrix[6];
  LParameters[2] := LSpace.ModelMatrix[10];
  LParameters[3] := LSpace.ModelMatrix[14];
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 8, @LParameters[0]);
end;

procedure TD3ShaderPass.BindVariableStageImage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
  const AStage: TMaterialStage);
var
  LImage: ID3BackendImage;
  LImages: ID3BackendVariableStageImages;
  LCinematic: ID3BackendCinematic;
  LFrame: TD3BackendCinematicFrame;
  LSeconds: Double;
begin
  if AStage.Texture.HasCinematic then
  begin
    LImages := VariableImages(ASurface, AStageIndex, SShaderNoCinematics);
    if FDynamicSettings.SkipDynamicTextures then
    begin
      LImages.DefaultImage.Bind;
      Exit;
    end;

    LCinematic := LImages.Cinematic(ASurface.Material, AStageIndex);
    if not Assigned(LCinematic) then
      raise ED3BackendException.CreateFmt(SShaderNoCinematic, [AStageIndex, string(ASurface.Material.Name)]);
    // offset time by shaderParm[7] (FIXME: make the time offset a parameter of the shader?) We make no attempt to
    // optimize for multiple identical cinematics being in view, or for cinematics going at a lower framerate than
    // the renderer. The sum of the two floats is not rounded to a float before the product: the x87 of the original
    // keeps it in a register (bcc32c does the same: 7.777 + 0.001 gives 7777, a float sum would give 7778)
    LSeconds := Double(FViewState.View.FloatTime) + Double(FViewState.View.CinematicTimeOffset);
    LFrame := LCinematic.ImageForTime(Trunc(1000 * LSeconds));

    if Assigned(LFrame.Pixels) then
      LImages.CinematicImage.UploadScratch(LFrame.Pixels, LFrame.Width, LFrame.Height)
    else
      LImages.BlackImage.Bind;
    Exit;
  end;

  // the image of a remote, mirror or xray stage is the one its subview left in the stage (texture->image of the
  // shared material: the scratch image of the last capture, or nothing)
  if AStage.Texture.Dynamic in [TMaterialDynamicImage.MirrorRender, TMaterialDynamicImage.XRayRender,
    TMaterialDynamicImage.RemoteRender] then
    LImage := VariableImages(ASurface, AStageIndex, SShaderNoDynamicImages).DynamicStageImage(ASurface.Material,
      AStageIndex)
  else
    LImage := ASurface.Material.StageImage(AStageIndex);
  //FIXME: see why image is invalid
  if Assigned(LImage) then
    LImage.Bind;
end;

procedure TD3ShaderPass.DrawNewStage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
  const AStage: TMaterialStage; const AVertices: PD3DrawVert);
var
  LShaderMaterial: ID3BackendShaderMaterial;
  LRegisters: TArray<Single>;
  LIndex: Integer;
  LParameters: array[0..3] of Single;
  LImage: ID3BackendImage;
  LFragmentProgram: Cardinal;
  LMegaTexture: ID3MegaTexture;
  LLocalViewer: TGeoVec3;
begin
  // tr.backEndRenderer is BE_ARB2: the stage is drawn
  if FShaderSettings.SkipNewAmbient then
    Exit;
  if not Assigned(FPrograms) then
    raise ED3BackendException.CreateFmt(SShaderNoPrograms, [AStageIndex, string(ASurface.Material.Name)]);
  Supports(ASurface.Material, ID3BackendShaderMaterial, LShaderMaterial);
  LRegisters := ASurface.ShaderRegisters;

  FDevice.ColorPointer(4, GL_UNSIGNED_BYTE, D3_DRAW_VERT_SIZE, @AVertices.Color[0]);
  FDevice.VertexAttribPointer(D3_ATTRIB_TANGENT0, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @AVertices.Tangents[0, 0]);
  FDevice.VertexAttribPointer(D3_ATTRIB_TANGENT1, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @AVertices.Tangents[1, 0]);
  FDevice.NormalPointer(GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.Normal[0]);

  FDevice.EnableClientState(GL_COLOR_ARRAY);
  FDevice.EnableVertexAttribArray(D3_ATTRIB_TANGENT0);
  FDevice.EnableVertexAttribArray(D3_ATTRIB_TANGENT1);
  FDevice.EnableClientState(GL_NORMAL_ARRAY);

  FState.State(AStage.DrawStateBits);

  FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, FPrograms.ProgramNumber(AStage.NewStage.VertexProgram, False));
  FDevice.Enable(GL_VERTEX_PROGRAM_ARB);

  // megaTextures bind a lot of images and set a lot of parameters
  LMegaTexture := nil;
  if AStage.NewStage.MegaTexture <> '' then
  begin
    LMegaTexture := StageMegaTexture(ASurface, AStageIndex);
    // the vertexes of the ambient cache: the original reads tri->verts
    LMegaTexture.SetMappingForSurface(AVertices, ASurface.Geometry.NumVerts);
    LLocalViewer := TD3Transform.GlobalPointToLocal(FViewState.View.Spaces[ASurface.Space].ModelMatrix,
      FViewState.View.ViewOrigin);
    LMegaTexture.BindForViewOrigin(LLocalViewer);
  end;

  for LIndex := 0 to AStage.NewStage.NumVertexParms - 1 do
  begin
    LParameters[0] := LRegisters[AStage.NewStage.VertexParms[LIndex, 0]];
    LParameters[1] := LRegisters[AStage.NewStage.VertexParms[LIndex, 1]];
    LParameters[2] := LRegisters[AStage.NewStage.VertexParms[LIndex, 2]];
    LParameters[3] := LRegisters[AStage.NewStage.VertexParms[LIndex, 3]];
    FDevice.ProgramLocalParameter4fv(GL_VERTEX_PROGRAM_ARB, LIndex, @LParameters[0]);
  end;

  for LIndex := 0 to AStage.NewStage.NumFragmentImages - 1 do
  begin
    LImage := LShaderMaterial.FragmentProgramImage(AStageIndex, LIndex);
    if Assigned(LImage) then
    begin
      FState.SelectTexture(LIndex);
      LImage.Bind;
    end;
  end;
  LFragmentProgram := FPrograms.ProgramNumber(AStage.NewStage.FragmentProgram, True);
  FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, LFragmentProgram);
  FDevice.Enable(GL_FRAGMENT_PROGRAM_ARB);

  // draw it
  FElements.Draw(ASurface.Geometry);

  for LIndex := 1 to AStage.NewStage.NumFragmentImages - 1 do
    if Assigned(LShaderMaterial.FragmentProgramImage(AStageIndex, LIndex)) then
    begin
      FState.SelectTexture(LIndex);
      FImages.BindNull;
    end;
  if Assigned(LMegaTexture) then
    LMegaTexture.Unbind;

  FState.SelectTexture(0);

  FDevice.Disable(GL_VERTEX_PROGRAM_ARB);
  FDevice.Disable(GL_FRAGMENT_PROGRAM_ARB);
  // Fixme: Hack to get around an apparent bug in ATI drivers.  Should remove as soon as it gets fixed.
  FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, 0);

  FDevice.DisableClientState(GL_COLOR_ARRAY);
  FDevice.DisableVertexAttribArray(D3_ATTRIB_TANGENT0);
  FDevice.DisableVertexAttribArray(D3_ATTRIB_TANGENT1);
  FDevice.DisableClientState(GL_NORMAL_ARRAY);
end;

procedure TD3ShaderPass.DrawOldStage(const ASurface: TD3BackendSurface; const AStageIndex: Integer;
  const AStage: TMaterialStage; const AVertices: PD3DrawVert);
var
  LRegisters: TArray<Single>;
  LColor: array[0..3] of Single;
  LBlend: Integer;
begin
  LRegisters := ASurface.ShaderRegisters;

  // set the color
  LColor[0] := LRegisters[AStage.ColorRegisters[0]];
  LColor[1] := LRegisters[AStage.ColorRegisters[1]];
  LColor[2] := LRegisters[AStage.ColorRegisters[2]];
  LColor[3] := LRegisters[AStage.ColorRegisters[3]];

  LBlend := AStage.DrawStateBits and (GLS_SRCBLEND_BITS or GLS_DSTBLEND_BITS);
  // skip the entire stage if an add would be black
  if (LBlend = GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE) and (LColor[0] <= 0) and (LColor[1] <= 0) and
    (LColor[2] <= 0) then
    Exit;

  // skip the entire stage if a blend would be completely transparent
  if (LBlend = GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA) and (LColor[3] <= 0) then
    Exit;

  // select the vertex color source
  if AStage.VertexColor = TMaterialVertexColor.Ignore then
    FDevice.Color4fv(@LColor[0])
  else
  begin
    FDevice.ColorPointer(4, GL_UNSIGNED_BYTE, D3_DRAW_VERT_SIZE, @AVertices.Color[0]);
    FDevice.EnableClientState(GL_COLOR_ARRAY);

    if AStage.VertexColor = TMaterialVertexColor.InverseModulate then
    begin
      FState.TexEnv(GL_COMBINE_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_COMBINE_RGB_ARB, GL_MODULATE);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE0_RGB_ARB, GL_TEXTURE);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE1_RGB_ARB, GL_PRIMARY_COLOR_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND0_RGB_ARB, GL_SRC_COLOR);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND1_RGB_ARB, GL_ONE_MINUS_SRC_COLOR);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_RGB_SCALE_ARB, 1);
    end;

    // for vertex color and modulated color, we need to enable a second
    // texture stage
    if (LColor[0] <> 1) or (LColor[1] <> 1) or (LColor[2] <> 1) or (LColor[3] <> 1) then
    begin
      FState.SelectTexture(1);

      FImages.WhiteImage.Bind;
      FState.TexEnv(GL_COMBINE_ARB);

      FDevice.TexEnvfv(GL_TEXTURE_ENV, GL_TEXTURE_ENV_COLOR, @LColor[0]);

      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_COMBINE_RGB_ARB, GL_MODULATE);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE0_RGB_ARB, GL_PREVIOUS_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE1_RGB_ARB, GL_CONSTANT_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND0_RGB_ARB, GL_SRC_COLOR);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND1_RGB_ARB, GL_SRC_COLOR);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_RGB_SCALE_ARB, 1);

      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_COMBINE_ALPHA_ARB, GL_MODULATE);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE0_ALPHA_ARB, GL_PREVIOUS_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_SOURCE1_ALPHA_ARB, GL_CONSTANT_ARB);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND0_ALPHA_ARB, GL_SRC_ALPHA);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_OPERAND1_ALPHA_ARB, GL_SRC_ALPHA);
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_ALPHA_SCALE, 1);

      FState.SelectTexture(0);
    end;
  end;

  // bind the texture
  BindVariableStageImage(ASurface, AStageIndex, AStage);

  // set the state
  FState.State(AStage.DrawStateBits);

  FStageTexturing.Prepare(AStage, ASurface, AVertices);

  // draw it
  FElements.Draw(ASurface.Geometry);

  FStageTexturing.Finish(AStage, ASurface, AVertices);

  if AStage.VertexColor <> TMaterialVertexColor.Ignore then
  begin
    FDevice.DisableClientState(GL_COLOR_ARRAY);

    FState.SelectTexture(1);
    FState.TexEnv(GL_MODULATE);
    FImages.BindNull;
    FState.SelectTexture(0);
    FState.TexEnv(GL_MODULATE);
  end;
end;

procedure TD3ShaderPass.RenderShaderPasses(const ASurface: TD3BackendSurface);
var
  LShader: ID3BackendMaterial;
  LShaderMaterial: ID3BackendShaderMaterial;
  LView: TD3BackendView;
  LSpace: TD3BackendSpace;
  LMatrix: TD3Matrix4;
  LScissor: TD3ScreenRect;
  LRegisters: TArray<Single>;
  LVertices: PD3DrawVert;
  LStageIndex: Integer;
  LStage: TMaterialStage;
begin
  LShader := ASurface.Material;
  if not Supports(LShader, ID3BackendShaderMaterial, LShaderMaterial) then
    raise ED3BackendException.CreateFmt(SShaderMaterial, [string(LShader.Name)]);

  if not LShaderMaterial.HasAmbient then
    Exit;

  if LShaderMaterial.IsPortalSky then
    Exit;

  LView := FViewState.View;
  LSpace := LView.Spaces[ASurface.Space];

  // change the matrix if needed
  if ASurface.Space <> FViewState.CurrentSpace then
  begin
    LMatrix := LSpace.ModelViewMatrix;
    FDevice.LoadMatrixf(@LMatrix[0]);
    FViewState.CurrentSpace := ASurface.Space;
    SetProgramEnvironmentSpace;
  end;

  // change the scissor if needed
  if FSettings.UseScissor and not FViewState.CurrentScissor.Equals(ASurface.ScissorRect) then
  begin
    LScissor := ASurface.ScissorRect;
    FViewState.CurrentScissor := LScissor;
    FDevice.Scissor(LView.Viewport.X1 + LScissor.X1, LView.Viewport.Y1 + LScissor.Y1,
      LScissor.X2 + 1 - LScissor.X1, LScissor.Y2 + 1 - LScissor.Y1);
  end;

  // some deforms may disable themselves by setting numIndexes = 0
  if Length(ASurface.Geometry.Indexes) = 0 then
    Exit;

  if ASurface.Geometry.AmbientCache = D3_NO_VERTEX_CACHE then
  begin
    FLog.Info(SShaderNoAmbientCache);
    Exit;
  end;

  // get the expressions for conditionals / color / texcoords
  LRegisters := ASurface.ShaderRegisters;

  // set face culling appropriately
  FState.Cull(LShaderMaterial.CullType);

  // set polygon offset if necessary
  if LShader.TestMaterialFlag(MF_POLYGONOFFSET) then
  begin
    FDevice.Enable(GL_POLYGON_OFFSET_FILL);
    FDevice.PolygonOffset(FDrawSettings.OffsetFactor, FDrawSettings.OffsetUnits * LShader.PolygonOffset);
  end;

  if LSpace.WeaponDepthHack then
    TD3DepthHack.EnterWeapon(FDevice, LView);

  if LSpace.ModelDepthHack <> 0 then
    TD3DepthHack.EnterModel(FDevice, LView, LSpace.ModelDepthHack);

  LVertices := FVertexCache.Position(ASurface.Geometry.AmbientCache);
  FDevice.VertexPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.Xyz[0]);
  FDevice.TexCoordPointer(2, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.St[0]);

  for LStageIndex := 0 to LShader.NumStages - 1 do
  begin
    LStage := LShader.Stage(LStageIndex);

    // check the enable condition
    if LRegisters[LStage.ConditionRegister] = 0 then
      Continue;

    // skip the stages involved in lighting
    if LStage.Lighting <> TMaterialLighting.Ambient then
      Continue;

    // skip if the stage is ( GL_ZERO, GL_ONE ), which is used for some alpha masks
    if LStage.DrawStateBits and (GLS_SRCBLEND_BITS or GLS_DSTBLEND_BITS) = GLS_SRCBLEND_ZERO or GLS_DSTBLEND_ONE then
      Continue;

    // see if we are a new-style stage
    if LStage.HasNewStage then
      DrawNewStage(ASurface, LStageIndex, LStage, LVertices)
    else
      DrawOldStage(ASurface, LStageIndex, LStage, LVertices);
  end;

  // reset polygon offset
  if LShader.TestMaterialFlag(MF_POLYGONOFFSET) then
    FDevice.Disable(GL_POLYGON_OFFSET_FILL);
  if LSpace.WeaponDepthHack or (LSpace.ModelDepthHack <> 0) then
    TD3DepthHack.Leave(FDevice, LView);
end;

function TD3ShaderPass.Draw(const AFirst, ACount: Integer): Integer;
var
  LView: TD3BackendView;
  LIndex: Integer;
  LSurface: TD3BackendSurface;
  LShaderMaterial: ID3BackendShaderMaterial;
begin
  LView := FViewState.View;

  // only obey skipAmbient if we are rendering a view
  if LView.HasViewEntities and FShaderSettings.SkipAmbient then
    Exit(ACount);

  // if we are about to draw the first surface that needs
  // the rendering in a texture, copy it over
  if LView.DrawSurfs[AFirst].Material.Sort >= SS_POST_PROCESS then
  begin
    if FShaderSettings.SkipPostProcess then
      Exit(0);

    // only dump if in a 3d view (tr.backEndRenderer is BE_ARB2)
    if LView.HasViewEntities then
      ShaderImages.CopyCurrentRender(LView.Viewport.X1, LView.Viewport.Y1, LView.Viewport.X2 - LView.Viewport.X1 + 1,
        LView.Viewport.Y2 - LView.Viewport.Y1 + 1);
    FViewState.CurrentRenderCopied := True;
  end;

  FState.SelectTexture(1);
  FImages.BindNull;

  FState.SelectTexture(0);
  FDevice.EnableClientState(GL_TEXTURE_COORD_ARRAY);

  SetProgramEnvironment;

  // we don't use RB_RenderDrawSurfListWithFunction()
  // because we want to defer the matrix load because many
  // surfaces won't draw any ambient passes
  FViewState.CurrentSpace := D3_NO_SPACE;
  LIndex := 0;
  while LIndex < ACount do
  begin
    LSurface := LView.DrawSurfs[AFirst + LIndex];
    if not Supports(LSurface.Material, ID3BackendShaderMaterial, LShaderMaterial) then
      raise ED3BackendException.CreateFmt(SShaderMaterial, [string(LSurface.Material.Name)]);
    if LShaderMaterial.SuppressInSubview then
    begin
      Inc(LIndex);
      Continue;
    end;

    if LView.IsXraySubview and LView.Spaces[LSurface.Space].HasEntityDef and
      (LView.Spaces[LSurface.Space].XrayIndex <> 2) then
    begin
      Inc(LIndex);
      Continue;
    end;

    // we need to draw the post process shaders after we have drawn the fog lights
    if (LSurface.Material.Sort >= SS_POST_PROCESS) and not FViewState.CurrentRenderCopied then
      Break;

    RenderShaderPasses(LSurface);
    Inc(LIndex);
  end;

  FState.Cull(TMaterialCullType.FrontSided);
  FDevice.Color3f(1, 1, 1);

  Result := LIndex;
end;

end.
