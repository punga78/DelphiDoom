{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the frame        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.BackendScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\backend (the grammar is in its README.txt) on TD3Backend with the recording
// device, as harness_backend.cpp runs it on the real code: the same lines, in the same order. With the shader passes
// (slice 6) the passes after the light loop are the real ones (TD3BackendFactory.CreateViewPasses), as
// harness_shaderpasses.cpp runs them, with the commands of Tests\Data\D3Backend\shaderpasses\README.txt.

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.DynamicStageImages.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial,
  DelphiDoom.Tests.D3Backend.FakeShaderPassImages,
  DelphiDoom.Tests.D3Backend.FakeCinematics;

type
  TTestD3BackendScenario = class
  strict private
    type
      TLitSource = record
        Global: Boolean;
        Space: Integer;
        Material: ID3BackendMaterial;
        Scissor: TD3ScreenRect;
        Ambient: Integer;
        Registers: TArray<Single>;
        Indexes: TArray<Integer>;
      end;

      TLightSource = record
        Material: ID3BackendMaterial;
        Local, Global, Translucent: Integer;
        Fog, Blend: Boolean;
        Registers: TArray<Single>;
        // slice 6
        Falloff: ID3BackendImage;
        FogPlane: array[0..3] of Single;
        LightProject: array[0..3, 0..3] of Single;
        Frustum: Boolean;
        FrustumVertices: TArray<TD3DrawVert>;
        FrustumIndexes: TArray<Integer>;
        Lit: TArray<TLitSource>;
      end;

      TSurfaceSource = record
        Space: Integer;
        Material: ID3BackendMaterial;
        Scissor: TD3ScreenRect;
        Cache: Boolean;
        Registers: TArray<Single>;
        Indexes: TArray<Integer>;
        Vertices: TArray<TD3DrawVert>;
      end;
  strict private
    FOutput: TStrings;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: ILog;
    FSettings: ID3BackendSettings;
    FDrawSettings: ID3BackendDrawSettings;
    FConfig: TD3GlConfig;
    FViewportOffsetX: Integer;
    FViewportOffsetY: Integer;
    FFactory: TD3BackendFactory;
    FBackend: TD3Backend;
    FVertexCache: TD3VertexCache;
    FVertexCacheReference: IInterface;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    FMaterials: TDictionary<AnsiString, TTestD3BackendMaterial>;
    FMaterialReferences: TList<ID3BackendMaterial>;
    FLastMaterial: TTestD3BackendMaterial;
    FView: TD3BackendView;
    FSurfaces: TList<TSurfaceSource>;
    FLights: TList<TLightSource>;
    FCommands: TList<TD3BackendCommand>;
    FShaderPasses: Boolean;
    FShaderSettings: TD3ShaderPassSettings;
    FShaderSettingsReference: IInterface;
    FShaderImages: TTestD3BackendShaderPassImages;
    FShaderImagesReference: IInterface;
    FWorldSpace: TD3BackendSpace;
    // slice 8: the subviews, the copies and the cinematics (Tests\Data\D3Backend\subviews\README.txt)
    FSubviews: Boolean;
    FDevice: ID3GlDevice;
    FMaxTextureSize: Integer;
    FImageSettings: TD3ImageSettings;
    FImageSettingsReference: IInterface;
    FDynamicSettings: TD3DynamicImageSettings;
    FDynamicSettingsReference: IInterface;
    FDynamicStages: ID3BackendDynamicStageImages;
    FCinematics: TTestD3BackendCinematics;
    FCinematicsReference: IInterface;
    function Factory: TD3BackendFactory;
    function DynamicStages: ID3BackendDynamicStageImages;
    function RequiredImage(const AName: AnsiString): ID3BackendImage;
    procedure AddGlImage(const AArguments: TArray<string>);
    function SubviewViewPasses(const AImages: ID3BackendImages): ID3BackendViewPasses;
    function RunSubviewCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
    function Backend: TD3Backend;
    procedure SetCvar(const AName, AValue: string);
    procedure Configure(const AArguments: TArray<string>);
    procedure AddStage(const AArguments: TArray<string>);
    procedure ResetView(const AArguments: TArray<string>);
    procedure AddSpace(const AArguments: TArray<string>);
    procedure AddLight(const AArguments: TArray<string>);
    procedure AddSurface(const AArguments: TArray<string>);
    procedure AddVertex(const AArguments: TArray<string>);
    procedure AddWholeVertex(const AArguments: TArray<string>);
    procedure SetStageMembers(const AArguments: TArray<string>);
    procedure SetNewStage(const AArguments: TArray<string>);
    procedure SetLightMembers(const AArguments: TArray<string>);
    procedure AddLitSurface(const AArguments: TArray<string>);
    function RunShaderCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
    function SkyTexCoords(const ASurface: TD3BackendSurface; const AVertices: TArray<TD3DrawVert>): Integer;
    procedure SetLastSurface(const ASurface: TSurfaceSource);
    function LastSurface: TSurfaceSource;
    procedure BuildView;
    procedure Execute;
    procedure Dump;
    procedure Run(const ACommand: string; const AArguments: TArray<string>; const ARest: string);
    procedure Flush;
    function Material(const AName: string): TTestD3BackendMaterial;
    class function Number(const AText: string): Integer; static;
    class function Float(const AText: string): Single; static;
    class function Matrix(const AArguments: TArray<string>; const AFirst: Integer): TD3Matrix4; static;
    class function Rect(const AArguments: TArray<string>; const AFirst: Integer): TD3ScreenRect; static;
  public
    /// <summary>
    ///   The lines of the scenario go to AOutput (not owned); with AShaderPasses the passes after the light loop are
    ///   the real ones (the light loop writes PASS RB_ARB2_DrawInteractions)
    /// </summary>
    constructor Create(const AOutput: TStrings; const AShaderPasses: Boolean = False); overload;
    /// <summary>
    ///   With ASubviews (slice 8) the shader passes are the real ones on the images of the scenario (glimage): the
    ///   copy of _currentRender, RC_COPY_RENDER, the images of the subview stages and the cinematics, as
    ///   harness_subviews.cpp runs them
    /// </summary>
    constructor Create(const AOutput: TStrings; const AShaderPasses, ASubviews: Boolean); overload;
    destructor Destroy; override;
    /// <summary>Runs every command of the scenario</summary>
    procedure ExecuteScenario(const AScenario: TStrings);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.DrawViewPlan,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Backend.LightParms.Types,
  DelphiDoom.D3Backend.SkyTexGen,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.GlImage,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.VariableStageImages,
  DelphiDoom.D3Backend.ShaderPassImages,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeViewPasses,
  DelphiDoom.Tests.D3Backend.FakeWindow;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SUnknownCvar = 'cvar sconosciuta: %s';
  SUnknownMaterial = 'materiale sconosciuto: %s';
  SUnknownImage = 'immagine sconosciuta: %s';
  SLateConfig = 'config deve venire prima del backend';
  SNoWobbleSky = 'R_WobbleskyTexGen non e'' nel driver';
  SNoCopyImage = 'l''immagine %s non riceve copie';
  // the handle of a cache with no vertex: never read (a surface without indexes returns before)
  NO_VERTEX_HANDLE = High(Integer);

{ TTestD3BackendScenario }

constructor TTestD3BackendScenario.Create(const AOutput: TStrings; const AShaderPasses: Boolean);
begin
  Create(AOutput, AShaderPasses, False);
end;

constructor TTestD3BackendScenario.Create(const AOutput: TStrings; const AShaderPasses, ASubviews: Boolean);
begin
  inherited Create;
  FOutput := AOutput;
  FShaderPasses := AShaderPasses or ASubviews;
  FSubviews := ASubviews;
  FMaxTextureSize := TD3ImageConfig.Make.MaxTextureSize;
  FImageSettings := TD3ImageSettings.Create;
  FImageSettingsReference := FImageSettings;
  FDynamicSettings := TD3DynamicImageSettings.Create;
  FDynamicSettingsReference := FDynamicSettings;
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLineLog.Create(FRecorder.Lines);
  FSettings := TD3BackendSettings.Create;
  FDrawSettings := TD3BackendDrawSettings.Create;
  // the glConfig of the driver before a config command
  FConfig := TD3GlConfig.Make(640, 480, 4, 16);
  FVertexCache := TD3VertexCache.Create;
  FVertexCacheReference := FVertexCache;
  FImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FMaterials := TDictionary<AnsiString, TTestD3BackendMaterial>.Create;
  FMaterialReferences := TList<ID3BackendMaterial>.Create;
  FSurfaces := TList<TSurfaceSource>.Create;
  FLights := TList<TLightSource>.Create;
  FCommands := TList<TD3BackendCommand>.Create;
  FView := Default(TD3BackendView);
  FView.HasViewEntities := True;
  FShaderSettings := TD3ShaderPassSettings.Create;
  FShaderSettingsReference := FShaderSettings;
  FShaderImages := TTestD3BackendShaderPassImages.Create(FRecorder.Lines, FImages);
  FShaderImagesReference := FShaderImages;
  FCinematics := TTestD3BackendCinematics.Create(FRecorder.Lines);
  FCinematicsReference := FCinematics;
end;

destructor TTestD3BackendScenario.Destroy;
begin
  FCommands.Free;
  FLights.Free;
  FSurfaces.Free;
  FMaterialReferences.Free;
  FMaterials.Free;
  FImages.Free;
  FView := Default(TD3BackendView);
  FDynamicStages := nil;
  FFactory.Free;
  inherited Destroy;
end;

class function TTestD3BackendScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  // strtoul of the driver: 0x80000000 is the negative integer with the same bits
  Result := Integer(StrToInt64(LText));
end;

class function TTestD3BackendScenario.Float(const AText: string): Single;
var
  LBits: Cardinal;
begin
  if AText.StartsWith('#') then
  begin
    LBits := Cardinal(StrToInt64('$' + AText.Substring(1)));
    Result := PSingle(@LBits)^;
  end
  else
    Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

class function TTestD3BackendScenario.Matrix(const AArguments: TArray<string>; const AFirst: Integer): TD3Matrix4;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 15 do
    Result[LIndex] := Float(AArguments[AFirst + LIndex]);
end;

class function TTestD3BackendScenario.Rect(const AArguments: TArray<string>; const AFirst: Integer): TD3ScreenRect;
begin
  Result := TD3ScreenRect.Make(Number(AArguments[AFirst]), Number(AArguments[AFirst + 1]),
    Number(AArguments[AFirst + 2]), Number(AArguments[AFirst + 3]));
end;

function TTestD3BackendScenario.Factory: TD3BackendFactory;
begin
  if not Assigned(FFactory) then
  begin
    FDevice := TD3RecordingGlDevice.Create(FRecorder);
    FFactory := TD3BackendFactory.Create(FDevice, FSettings, FDrawSettings, FLog, FConfig);
    FFactory.ViewState.ViewportOffsetX := FViewportOffsetX;
    FFactory.ViewState.ViewportOffsetY := FViewportOffsetY;
  end;
  Result := FFactory;
end;

function TTestD3BackendScenario.Backend: TD3Backend;
var
  LWhite, LNotch: ID3BackendImage;
  LImages: ID3BackendImages;
  LPasses: ID3BackendViewPasses;
  LLines: TStrings;
begin
  if not Assigned(FBackend) then
  begin
    FImages.TryGetValue('_white', LWhite);
    FImages.TryGetValue('_alphaNotch', LNotch);
    LImages := Factory.CreateImages(LWhite, LNotch);
    if FSubviews then
    begin
      FBackend := Factory.CreateBackend(LImages, FVertexCache, SubviewViewPasses(LImages),
        TTestD3BackendWindow.Create(FRecorder.Lines), FDynamicSettings);
      Exit(FBackend);
    end;
    if FShaderPasses then
    begin
      LLines := FRecorder.Lines;
      LPasses := Factory.CreateViewPasses(LImages, FVertexCache, FShaderImages, TTestD3BackendProgramNumbers.Create,
        FShaderSettings,
        procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
        begin
          // the light loop is the stub of the harness (slices 3 and 5 have their own)
          LLines.Add('PASS RB_ARB2_DrawInteractions');
        end);
    end
    else
      LPasses := TTestD3BackendViewPasses.Create(FRecorder.Lines);
    FBackend := Factory.CreateBackend(LImages, FVertexCache, LPasses, TTestD3BackendWindow.Create(FRecorder.Lines));
  end;
  Result := FBackend;
end;

function TTestD3BackendScenario.RequiredImage(const AName: AnsiString): ID3BackendImage;
begin
  if not FImages.TryGetValue(AName, Result) then
    raise Exception.CreateFmt(SUnknownImage, [string(AName)]);
end;

function TTestD3BackendScenario.DynamicStages: ID3BackendDynamicStageImages;
begin
  // the scratch images are declared before the first capture
  if not Assigned(FDynamicStages) then
    FDynamicStages := TD3DynamicStageImages.Create(RequiredImage('_scratch'), RequiredImage('_scratch2'));
  Result := FDynamicStages;
end;

function TTestD3BackendScenario.SubviewViewPasses(const AImages: ID3BackendImages): ID3BackendViewPasses;
var
  LCurrentRender, LCinematic: ID3BackendCopyImage;
  LLines: TStrings;
begin
  if not Supports(RequiredImage('_currentRender'), ID3BackendCopyImage, LCurrentRender) then
    raise Exception.CreateFmt(SNoCopyImage, ['_currentRender']);
  if not Supports(RequiredImage('_cinematic'), ID3BackendCopyImage, LCinematic) then
    raise Exception.CreateFmt(SNoCopyImage, ['_cinematic']);
  LLines := FRecorder.Lines;
  Result := Factory.CreateViewPasses(AImages, FVertexCache, TD3ShaderPassImages.Create(RequiredImage('_scratch'),
    RequiredImage('_scratch2'), RequiredImage('_fog'), RequiredImage('_fogEnter'), LCurrentRender, FDynamicSettings),
    TTestD3BackendProgramNumbers.Create, FShaderSettings,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
      // the light loop is the stub of the harness (slices 3 and 5 have their own)
      LLines.Add('PASS RB_ARB2_DrawInteractions');
    end,
    FDynamicSettings, TD3VariableStageImages.Create(DynamicStages, FCinematics, RequiredImage('_default'),
    RequiredImage('_black'), LCinematic));
end;

procedure TTestD3BackendScenario.AddGlImage(const AArguments: TArray<string>);
var
  LConfig: TD3ImageConfig;
  LImage: TD3GlImage;
  LReference: ID3BackendImage;
  LWidth, LHeight: Integer;
  LPixels: TBytes;
begin
  // an image loaded as R_RGBA8Image leaves it (high quality, no down size) at the given upload size: the upload is
  // made now and its calls are not written (the driver only sets the members); the texture names are 1, 2, 3...
  LConfig := TD3ImageConfig.Make;
  LConfig.MaxTextureSize := FMaxTextureSize;
  // the factory makes the device
  Factory;
  LImage := TD3GlImage.Create(FDevice, Factory.State, FImageSettings, FLog, LConfig, AnsiString(AArguments[0]), nil);
  LReference := LImage;
  LWidth := Number(AArguments[1]);
  LHeight := Number(AArguments[2]);
  SetLength(LPixels, LWidth * LHeight * 4);
  LImage.GenerateImage(LPixels, LWidth, LHeight, TMaterialTextureFilter.Default, False,
    TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.HighQuality);
  FRecorder.Lines.Clear;
  FImages.AddOrSetValue(AnsiString(AArguments[0]), LReference);
end;

function TTestD3BackendScenario.RunSubviewCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
var
  LStage: TMaterialStage;
  LMaterial: TTestD3BackendMaterial;
  LStageIndex: Integer;
  LImage: ID3BackendImage;
begin
  Result := True;
  if ACommand = 'glimage' then
    AddGlImage(AArguments)
  else if ACommand = 'cinematic' then
  begin
    LStage := FLastMaterial.Stage(FLastMaterial.NumStages - 1);
    LStage.Texture.HasCinematic := True;
    FLastMaterial.ReplaceLastStage(LStage);
    FCinematics.Add(FLastMaterial.Name, FLastMaterial.NumStages - 1, Number(AArguments[0]), Number(AArguments[1]),
      Cardinal(StrToInt64(AArguments[2])));
  end
  else if ACommand = 'time' then
  begin
    FView.FloatTime := Float(AArguments[0]);
    FView.CinematicTimeOffset := Float(AArguments[1]);
  end
  else if ACommand = 'capture' then
  begin
    // the image the stage takes and the copy into it (the end of R_RemoteRender, R_MirrorRender, R_XrayRender)
    LMaterial := Material(AArguments[0]);
    LStageIndex := Number(AArguments[1]);
    LImage := DynamicStages.CaptureImage(LMaterial, LStageIndex, LMaterial.Stage(LStageIndex).Texture.Dynamic);
    FCommands.Add(TD3BackendCommand.MakeCopyRender(0, 0, Number(AArguments[2]), Number(AArguments[3]), LImage));
  end
  else if ACommand = 'copyrender' then
  begin
    LImage := nil;
    if AArguments[0] <> '-' then
      LImage := RequiredImage(AnsiString(AArguments[0]));
    FCommands.Add(TD3BackendCommand.MakeCopyRender(Number(AArguments[1]), Number(AArguments[2]),
      Number(AArguments[3]), Number(AArguments[4]), LImage));
  end
  else
    Result := False;
end;

function TTestD3BackendScenario.Material(const AName: string): TTestD3BackendMaterial;
begin
  if not FMaterials.TryGetValue(AnsiString(AName), Result) then
    raise Exception.CreateFmt(SUnknownMaterial, [AName]);
end;

procedure TTestD3BackendScenario.SetCvar(const AName, AValue: string);
begin
  // GetFloat of the driver is atof, GetBool (int)atof <> 0: the scenarios use plain numbers
  if AName = 'r_useStateCaching' then
    FSettings.SetUseStateCaching(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_useScissor' then
    FSettings.SetUseScissor(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_singleTriangle' then
    FDrawSettings.SetSingleTriangle(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_offsetfactor' then
    FDrawSettings.SetOffsetFactor(Float(AValue))
  else if AName = 'r_offsetunits' then
    FDrawSettings.SetOffsetUnits(Float(AValue))
  else if AName = 'r_lightScale' then
    FDrawSettings.SetLightScale(Float(AValue))
  else if AName = 'r_skipRender' then
    FDrawSettings.SetSkipRender(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_clear' then
    FDrawSettings.SetClearMode(AValue)
  else if AName = 'r_finish' then
    FDrawSettings.SetFinish(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_frontBuffer' then
    FDrawSettings.SetFrontBuffer(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipAmbient' then
    FShaderSettings.SetSkipAmbient(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipPostProcess' then
    FShaderSettings.SetSkipPostProcess(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipNewAmbient' then
    FShaderSettings.SetSkipNewAmbient(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipFogLights' then
    FShaderSettings.SetSkipFogLights(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipBlendLights' then
    FShaderSettings.SetSkipBlendLights(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipLightScale' then
    FShaderSettings.SetSkipLightScale(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipCopyTexture' then
    FDynamicSettings.SetSkipCopyTexture(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipDynamicTextures' then
    FDynamicSettings.SetSkipDynamicTextures(Trunc(Float(AValue)) <> 0)
  else if AName = 'g_lowresFullscreenFX' then
    FDynamicSettings.SetLowResFullscreenFx(Trunc(Float(AValue)) <> 0)
  else
    raise Exception.CreateFmt(SUnknownCvar, [AName]);
end;

procedure TTestD3BackendScenario.Configure(const AArguments: TArray<string>);
var
  LPair: string;
  LKey: string;
  LValue: Integer;
begin
  if Assigned(FFactory) then
    raise Exception.Create(SLateConfig);
  for LPair in AArguments do
  begin
    LKey := LPair.Substring(0, LPair.IndexOf('='));
    LValue := Number(LPair.Substring(LPair.IndexOf('=') + 1));
    if LKey = 'units' then
      FConfig.MaxTextureUnits := LValue
    else if LKey = 'imageunits' then
      FConfig.MaxTextureImageUnits := LValue
    else if LKey = 'width' then
      FConfig.VidWidth := LValue
    else if LKey = 'height' then
      FConfig.VidHeight := LValue
    else if LKey = 'stencil' then
      FConfig.StencilBits := LValue
    else if LKey = 'maxsize' then
      FMaxTextureSize := LValue;
  end;
end;

procedure TTestD3BackendScenario.AddStage(const AArguments: TArray<string>);
var
  LStage: TMaterialStage;
  LImage: ID3BackendImage;
  LRow, LColumn: Integer;
  LIndex: Integer;
begin
  LStage := Default(TMaterialStage);
  LStage.ConditionRegister := Number(AArguments[0]);
  LStage.HasAlphaTest := Number(AArguments[1]) <> 0;
  LStage.AlphaTestRegister := Number(AArguments[2]);
  for LIndex := 0 to 3 do
    LStage.ColorRegisters[LIndex] := Number(AArguments[3 + LIndex]);
  LImage := nil;
  if AArguments[7] <> '-' then
    if not FImages.TryGetValue(AnsiString(AArguments[7]), LImage) then
      raise Exception.CreateFmt(SUnknownImage, [AArguments[7]]);
  LStage.Texture.HasImage := Assigned(LImage);
  LStage.Texture.Texgen := TMaterialTexgen(Number(AArguments[8]));
  LStage.Texture.HasMatrix := Number(AArguments[9]) <> 0;
  for LRow := 0 to 1 do
    for LColumn := 0 to 2 do
      LStage.Texture.Matrix[LRow, LColumn] := Number(AArguments[10 + LRow * 3 + LColumn]);
  LStage.PrivatePolygonOffset := Float(AArguments[16]);
  FLastMaterial.AddStage(LStage, LImage);
end;

procedure TTestD3BackendScenario.ResetView(const AArguments: TArray<string>);
begin
  FView := Default(TD3BackendView);
  FSurfaces.Clear;
  FLights.Clear;
  FView.HasViewEntities := Number(AArguments[0]) <> 0;
  FView.IsMirror := Number(AArguments[1]) <> 0;
  FView.Viewport := Rect(AArguments, 2);
  FView.Scissor := Rect(AArguments, 6);
  FWorldSpace := Default(TD3BackendSpace);
end;

procedure TTestD3BackendScenario.AddSpace(const AArguments: TArray<string>);
var
  LSpace: TD3BackendSpace;
begin
  LSpace := Default(TD3BackendSpace);
  LSpace.WeaponDepthHack := Number(AArguments[0]) <> 0;
  LSpace.ModelDepthHack := Float(AArguments[1]);
  LSpace.ModelMatrix := Matrix(AArguments, 2);
  LSpace.ModelViewMatrix := Matrix(AArguments, 18);
  FView.Spaces := FView.Spaces + [LSpace];
end;

procedure TTestD3BackendScenario.AddLight(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LIndex: Integer;
begin
  LLight.Material := Material(AArguments[0]);
  LLight.Local := Number(AArguments[1]);
  LLight.Global := Number(AArguments[2]);
  LLight.Translucent := Number(AArguments[3]);
  LLight.Fog := Number(AArguments[4]) <> 0;
  LLight.Blend := Number(AArguments[5]) <> 0;
  LLight.Registers := nil;
  LLight.Falloff := nil;
  FillChar(LLight.FogPlane, SizeOf(LLight.FogPlane), 0);
  FillChar(LLight.LightProject, SizeOf(LLight.LightProject), 0);
  LLight.Frustum := False;
  LLight.FrustumVertices := nil;
  LLight.FrustumIndexes := nil;
  LLight.Lit := nil;
  for LIndex := 6 to High(AArguments) do
    LLight.Registers := LLight.Registers + [Float(AArguments[LIndex])];
  FLights.Add(LLight);
end;

procedure TTestD3BackendScenario.AddSurface(const AArguments: TArray<string>);
var
  LSurface: TSurfaceSource;
begin
  LSurface := Default(TSurfaceSource);
  LSurface.Space := Number(AArguments[0]);
  LSurface.Material := Material(AArguments[1]);
  LSurface.Scissor := Rect(AArguments, 2);
  LSurface.Cache := Number(AArguments[6]) <> 0;
  FSurfaces.Add(LSurface);
end;

function TTestD3BackendScenario.LastSurface: TSurfaceSource;
begin
  Result := FSurfaces.Last;
end;

procedure TTestD3BackendScenario.SetLastSurface(const ASurface: TSurfaceSource);
begin
  FSurfaces[FSurfaces.Count - 1] := ASurface;
end;

procedure TTestD3BackendScenario.AddVertex(const AArguments: TArray<string>);
var
  LSurface: TSurfaceSource;
  LVertex: TD3DrawVert;
begin
  LVertex := Default(TD3DrawVert);
  LVertex.Xyz[0] := Float(AArguments[0]);
  LVertex.Xyz[1] := Float(AArguments[1]);
  LVertex.Xyz[2] := Float(AArguments[2]);
  LVertex.St[0] := Float(AArguments[3]);
  LVertex.St[1] := Float(AArguments[4]);
  if Length(AArguments) >= 8 then
  begin
    LVertex.Normal[0] := Float(AArguments[5]);
    LVertex.Normal[1] := Float(AArguments[6]);
    LVertex.Normal[2] := Float(AArguments[7]);
  end;
  LSurface := LastSurface;
  LSurface.Vertices := LSurface.Vertices + [LVertex];
  SetLastSurface(LSurface);
end;

procedure TTestD3BackendScenario.AddWholeVertex(const AArguments: TArray<string>);
var
  LSurface: TSurfaceSource;
  LVertex: TD3DrawVert;
  LIndex: Integer;
begin
  LVertex := Default(TD3DrawVert);
  LVertex.Xyz[0] := Float(AArguments[0]);
  LVertex.Xyz[1] := Float(AArguments[1]);
  LVertex.Xyz[2] := Float(AArguments[2]);
  LVertex.St[0] := Float(AArguments[3]);
  LVertex.St[1] := Float(AArguments[4]);
  LVertex.Normal[0] := Float(AArguments[5]);
  LVertex.Normal[1] := Float(AArguments[6]);
  LVertex.Normal[2] := Float(AArguments[7]);
  for LIndex := 0 to 2 do
  begin
    LVertex.Tangents[0, LIndex] := Float(AArguments[8 + LIndex]);
    LVertex.Tangents[1, LIndex] := Float(AArguments[11 + LIndex]);
  end;
  for LIndex := 0 to 3 do
    LVertex.Color[LIndex] := Byte(Number(AArguments[14 + LIndex]));
  LSurface := LastSurface;
  LSurface.Vertices := LSurface.Vertices + [LVertex];
  SetLastSurface(LSurface);
end;

procedure TTestD3BackendScenario.SetStageMembers(const AArguments: TArray<string>);
var
  LStage: TMaterialStage;
begin
  LStage := FLastMaterial.Stage(FLastMaterial.NumStages - 1);
  LStage.Lighting := TMaterialLighting(Number(AArguments[0]));
  LStage.DrawStateBits := Number(AArguments[1]);
  LStage.VertexColor := TMaterialVertexColor(Number(AArguments[2]));
  LStage.Texture.Dynamic := TMaterialDynamicImage(Number(AArguments[3]));
  FLastMaterial.ReplaceLastStage(LStage);
end;

procedure TTestD3BackendScenario.SetNewStage(const AArguments: TArray<string>);
var
  LStage: TMaterialStage;
  LIndex, LColumn, LNext: Integer;
  LImage: ID3BackendImage;
begin
  LStage := FLastMaterial.Stage(FLastMaterial.NumStages - 1);
  LStage.HasNewStage := True;
  LStage.NewStage.VertexProgram := AnsiString(AArguments[0]);
  LStage.NewStage.FragmentProgram := AnsiString(AArguments[1]);
  LStage.NewStage.NumVertexParms := Number(AArguments[2]);
  LNext := 3;
  for LIndex := 0 to LStage.NewStage.NumVertexParms - 1 do
    for LColumn := 0 to 3 do
    begin
      LStage.NewStage.VertexParms[LIndex, LColumn] := Number(AArguments[LNext]);
      Inc(LNext);
    end;
  LStage.NewStage.NumFragmentImages := Number(AArguments[LNext]);
  Inc(LNext);
  FLastMaterial.ReplaceLastStage(LStage);
  for LIndex := 0 to LStage.NewStage.NumFragmentImages - 1 do
  begin
    LImage := nil;
    if AArguments[LNext] <> '-' then
      if not FImages.TryGetValue(AnsiString(AArguments[LNext]), LImage) then
        raise Exception.CreateFmt(SUnknownImage, [AArguments[LNext]]);
    FLastMaterial.AddFragmentImage(LImage);
    Inc(LNext);
  end;
end;

procedure TTestD3BackendScenario.SetLightMembers(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LIndex, LColumn: Integer;
begin
  LLight := FLights.Last;
  LLight.Falloff := nil;
  if AArguments[0] <> '-' then
    if not FImages.TryGetValue(AnsiString(AArguments[0]), LLight.Falloff) then
      raise Exception.CreateFmt(SUnknownImage, [AArguments[0]]);
  for LIndex := 0 to 3 do
    LLight.FogPlane[LIndex] := Float(AArguments[1 + LIndex]);
  for LIndex := 0 to 3 do
    for LColumn := 0 to 3 do
      LLight.LightProject[LIndex, LColumn] := Float(AArguments[5 + LIndex * 4 + LColumn]);
  FLights[FLights.Count - 1] := LLight;
end;

procedure TTestD3BackendScenario.AddLitSurface(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LLit: TLitSource;
begin
  LLit := Default(TLitSource);
  LLit.Global := AArguments[0] = 'global';
  LLit.Space := Number(AArguments[1]);
  LLit.Material := Material(AArguments[2]);
  LLit.Scissor := Rect(AArguments, 3);
  LLit.Ambient := Number(AArguments[7]);
  LLight := FLights.Last;
  LLight.Lit := LLight.Lit + [LLit];
  FLights[FLights.Count - 1] := LLight;
end;

function TTestD3BackendScenario.RunShaderCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
var
  LLight: TLightSource;
  LVertex: TD3DrawVert;
  LArgument: string;
  LSpace: TD3BackendSpace;
  LIndex: Integer;
begin
  Result := True;
  if ACommand = 'upload' then
  begin
    // only the upload size of _currentRender is read (RB_SetProgramEnvironment)
    if AArguments[0] = '_currentRender' then
      FShaderImages.SetUpload(Number(AArguments[1]), Number(AArguments[2]));
  end
  else if ACommand = 'shader' then
    FLastMaterial.SetShaderMembers(Number(AArguments[0]) <> 0, Number(AArguments[1]) <> 0,
      Number(AArguments[2]) <> 0, TMaterialCullType(Number(AArguments[3])), Number(AArguments[4]))
  else if ACommand = 'texgenregs' then
    FLastMaterial.SetTexGenRegisters(Number(AArguments[0]), Number(AArguments[1]), Number(AArguments[2]))
  else if ACommand = 'stagex' then
    SetStageMembers(AArguments)
  else if ACommand = 'newstage' then
    SetNewStage(AArguments)
  else if ACommand = 'vertx' then
    AddWholeVertex(AArguments)
  else if ACommand = 'eye' then
  begin
    FView.ViewOrigin.X := Float(AArguments[0]);
    FView.ViewOrigin.Y := Float(AArguments[1]);
    FView.ViewOrigin.Z := Float(AArguments[2]);
  end
  else if ACommand = 'xray' then
    FView.IsXraySubview := True
  else if ACommand = 'world' then
  begin
    FWorldSpace.ModelMatrix := Matrix(AArguments, 0);
    FWorldSpace.ModelViewMatrix := Matrix(AArguments, 16);
  end
  else if ACommand = 'entity' then
  begin
    LSpace := FView.Spaces[High(FView.Spaces)];
    LSpace.HasEntityDef := True;
    LSpace.XrayIndex := Number(AArguments[0]);
    FView.Spaces[High(FView.Spaces)] := LSpace;
  end
  else if ACommand = 'lightx' then
    SetLightMembers(AArguments)
  else if ACommand = 'frustum' then
  begin
    LLight := FLights.Last;
    LLight.Frustum := True;
    FLights[FLights.Count - 1] := LLight;
  end
  else if ACommand = 'fvert' then
  begin
    LLight := FLights.Last;
    LVertex := Default(TD3DrawVert);
    for LIndex := 0 to 2 do
      LVertex.Xyz[LIndex] := Float(AArguments[LIndex]);
    LLight.FrustumVertices := LLight.FrustumVertices + [LVertex];
    FLights[FLights.Count - 1] := LLight;
  end
  else if ACommand = 'fidx' then
  begin
    LLight := FLights.Last;
    for LArgument in AArguments do
      LLight.FrustumIndexes := LLight.FrustumIndexes + [Number(LArgument)];
    FLights[FLights.Count - 1] := LLight;
  end
  else if ACommand = 'litsurf' then
    AddLitSurface(AArguments)
  else if (ACommand = 'litregs') or (ACommand = 'litidx') then
  begin
    LLight := FLights.Last;
    for LArgument in AArguments do
      if ACommand = 'litregs' then
        LLight.Lit[High(LLight.Lit)].Registers := LLight.Lit[High(LLight.Lit)].Registers + [Float(LArgument)]
      else
        LLight.Lit[High(LLight.Lit)].Indexes := LLight.Lit[High(LLight.Lit)].Indexes + [Number(LArgument)];
    FLights[FLights.Count - 1] := LLight;
  end
  else
    Result := False;
end;

function TTestD3BackendScenario.SkyTexCoords(const ASurface: TD3BackendSurface;
  const AVertices: TArray<TD3DrawVert>): Integer;
var
  LIndex: Integer;
  LTexgen: TMaterialTexgen;
begin
  // R_AddDrawSurf: the dynamic texgen of a skybox (idMaterial::Texgen, the first stage that has one)
  Result := D3_NO_VERTEX_CACHE;
  LTexgen := TMaterialTexgen.Explicit;
  for LIndex := 0 to ASurface.Material.NumStages - 1 do
    if ASurface.Material.Stage(LIndex).Texture.Texgen <> TMaterialTexgen.Explicit then
    begin
      LTexgen := ASurface.Material.Stage(LIndex).Texture.Texgen;
      Break;
    end;
  if LTexgen = TMaterialTexgen.WobbleSkyCube then
    raise Exception.Create(SNoWobbleSky);
  if LTexgen = TMaterialTexgen.SkyboxCube then
    Result := FVertexCache.AllocFrameTemp(TD3SkyTexGen.Pack(TD3SkyTexGen.Skybox(AVertices,
      FView.Spaces[ASurface.Space].ModelMatrix, FView.ViewOrigin)));
end;

procedure TTestD3BackendScenario.BuildView;
var
  LView: TD3BackendView;
  LScene: TD3SceneResult;
  LSource: TSurfaceSource;
  LLightSource: TLightSource;
  LSurface: TD3BackendSurface;
  LLight: TD3BackendLight;
  LSceneLight: TD3SceneLight;
  LIndex: Integer;
  LHandles: TArray<Integer>;
  LLit: TLitSource;
  LLitSurface: TD3BackendSurface;
  LPlane: Integer;
begin
  LView := FView;
  // the world space of the view (viewDef->worldSpace): a space of its own after the others
  if FShaderPasses then
  begin
    LView.Spaces := LView.Spaces + [FWorldSpace];
    LView.HasWorldSpace := True;
    LView.WorldSpace := High(LView.Spaces);
  end;
  SetLength(LHandles, FSurfaces.Count);
  LView.DrawSurfs := nil;
  LView.Lights := nil;
  LScene := Default(TD3SceneResult);
  if LView.HasViewEntities then
    SetLength(LScene.ViewEntities, 1);
  SetLength(LScene.DrawSurfs, FSurfaces.Count);
  for LIndex := 0 to FSurfaces.Count - 1 do
  begin
    LSource := FSurfaces[LIndex];
    LSurface.Space := LSource.Space;
    LSurface.Material := LSource.Material;
    LSurface.ShaderRegisters := LSource.Registers;
    LSurface.ScissorRect := LSource.Scissor;
    LSurface.Geometry.NumVerts := Length(LSource.Vertices);
    LSurface.Geometry.Indexes := LSource.Indexes;
    if not LSource.Cache then
      LSurface.Geometry.AmbientCache := D3_NO_VERTEX_CACHE
    else if Length(LSource.Vertices) = 0 then
      LSurface.Geometry.AmbientCache := NO_VERTEX_HANDLE
    else
      LSurface.Geometry.AmbientCache := FVertexCache.AllocFrameTemp(LSource.Vertices);
    LHandles[LIndex] := LSurface.Geometry.AmbientCache;
    LSurface.DynamicTexCoords := D3_NO_VERTEX_CACHE;
    if FShaderPasses then
      LSurface.DynamicTexCoords := SkyTexCoords(LSurface, LSource.Vertices);
    LView.DrawSurfs := LView.DrawSurfs + [LSurface];
    LScene.DrawSurfs[LIndex].Sort := LSource.Material.Sort;
  end;
  SetLength(LScene.ViewLights, FLights.Count);
  for LIndex := 0 to FLights.Count - 1 do
  begin
    LLightSource := FLights[LIndex];
    LLight.Material := LLightSource.Material;
    LLight.ShaderRegisters := LLightSource.Registers;
    LLight.HasInteractions := LLightSource.Local + LLightSource.Global + LLightSource.Translucent > 0;
    LLight.Parms := Default(TD3BackendLightParms);
    LLight.Parms.FogLight := LLightSource.Fog;
    LLight.Parms.BlendLight := LLightSource.Blend;
    LLight.FalloffImage := LLightSource.Falloff;
    LLight.Parms.FogPlane := TGeoPlane.Make(LLightSource.FogPlane[0], LLightSource.FogPlane[1],
      LLightSource.FogPlane[2], LLightSource.FogPlane[3]);
    for LPlane := 0 to 3 do
      LLight.Parms.LightProject[LPlane] := TGeoPlane.Make(LLightSource.LightProject[LPlane, 0],
        LLightSource.LightProject[LPlane, 1], LLightSource.LightProject[LPlane, 2], LLightSource.LightProject[LPlane, 3]);
    if LLightSource.Frustum and (Length(LLightSource.FrustumVertices) > 0) then
    begin
      LLight.Parms.FrustumTrisCache := FVertexCache.AllocFrameTemp(LLightSource.FrustumVertices);
      LLight.Parms.FrustumTrisNumVerts := Length(LLightSource.FrustumVertices);
      LLight.Parms.FrustumTrisIndexes := LLightSource.FrustumIndexes;
    end;
    LLight.GlobalInteractions := nil;
    LLight.LocalInteractions := nil;
    for LLit in LLightSource.Lit do
    begin
      LLitSurface := Default(TD3BackendSurface);
      LLitSurface.Space := LLit.Space;
      LLitSurface.Material := LLit.Material;
      LLitSurface.ShaderRegisters := LLit.Registers;
      LLitSurface.ScissorRect := LLit.Scissor;
      LLitSurface.Geometry.Indexes := LLit.Indexes;
      LLitSurface.Geometry.AmbientCache := D3_NO_VERTEX_CACHE;
      if LLit.Ambient >= 0 then
      begin
        LLitSurface.Geometry.NumVerts := Length(FSurfaces[LLit.Ambient].Vertices);
        LLitSurface.Geometry.AmbientCache := LHandles[LLit.Ambient];
      end;
      if LLit.Global then
        LLight.GlobalInteractions := LLight.GlobalInteractions + [LLitSurface]
      else
        LLight.LocalInteractions := LLight.LocalInteractions + [LLitSurface];
    end;
    LView.Lights := LView.Lights + [LLight];
    LSceneLight := Default(TD3SceneLight);
    SetLength(LSceneLight.LocalInteractions, LLightSource.Local);
    SetLength(LSceneLight.GlobalInteractions, LLightSource.Global);
    SetLength(LSceneLight.TranslucentInteractions, LLightSource.Translucent);
    LSceneLight.FogLight := LLightSource.Fog;
    LSceneLight.BlendLight := LLightSource.Blend;
    LScene.ViewLights[LIndex] := LSceneLight;
  end;
  LView.Passes := TD3DrawViewPlan.Plan(LScene);
  FCommands.Add(TD3BackendCommand.MakeDrawView(LView));
end;

procedure TTestD3BackendScenario.Execute;
begin
  try
    Backend.ExecuteCommands(FCommands.ToArray);
  finally
    FCommands.Clear;
    FVertexCache.EndFrame;
  end;
end;

procedure TTestD3BackendScenario.Dump;
var
  LTypes: string;
  LUnit: Integer;
begin
  LTypes := '';
  for LUnit := 0 to MAX_MULTITEXTURE_UNITS - 1 do
  begin
    if LUnit > 0 then
      LTypes := LTypes + ',';
    LTypes := LTypes + IntToStr(Ord(Factory.State.TextureType(LUnit)));
  end;
  FRecorder.Lines.Add(Format('STATE tmu=%d bits=%.8X types=%s', [Factory.State.CurrentTextureUnit,
    Factory.State.StateBits, LTypes]));
end;

procedure TTestD3BackendScenario.Run(const ACommand: string; const AArguments: TArray<string>; const ARest: string);
var
  LSurface: TSurfaceSource;
  LArgument: string;
  LImage: ID3BackendImage;
  LMaterial: TTestD3BackendMaterial;
  LPlane: Integer;
  LValues: array[0..3] of Single;
begin
  if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'cvar' then
    SetCvar(AArguments[0], Trim(ARest.Substring(Length(AArguments[0]))))
  else if ACommand = 'offset' then
  begin
    FViewportOffsetX := Number(AArguments[0]);
    FViewportOffsetY := Number(AArguments[1]);
    if Assigned(FFactory) then
    begin
      FFactory.ViewState.ViewportOffsetX := FViewportOffsetX;
      FFactory.ViewState.ViewportOffsetY := FViewportOffsetY;
    end;
  end
  else if ACommand = 'image' then
  begin
    LImage := Factory.CreateImage(AnsiString(AArguments[0]), TD3TextureType(Number(AArguments[1])),
      Cardinal(Number(AArguments[2])));
    FImages.AddOrSetValue(AnsiString(AArguments[0]), LImage);
  end
  else if ACommand = 'material' then
  begin
    LMaterial := TTestD3BackendMaterial.Create(AnsiString(AArguments[0]), Number(AArguments[1]) <> 0,
      TMaterialCoverage(Number(AArguments[2])), Float(AArguments[3]), Number(AArguments[4]), Float(AArguments[5]));
    FMaterialReferences.Add(LMaterial);
    FMaterials.AddOrSetValue(AnsiString(AArguments[0]), LMaterial);
    FLastMaterial := LMaterial;
  end
  else if ACommand = 'stage' then
    AddStage(AArguments)
  else if ACommand = 'view' then
    ResetView(AArguments)
  else if ACommand = 'projection' then
    FView.ProjectionMatrix := Matrix(AArguments, 0)
  else if ACommand = 'clip' then
  begin
    for LPlane := 0 to 3 do
      LValues[LPlane] := Float(AArguments[LPlane]);
    FView.NumClipPlanes := 1;
    FView.ClipPlane.A := LValues[0];
    FView.ClipPlane.B := LValues[1];
    FView.ClipPlane.C := LValues[2];
    FView.ClipPlane.D := LValues[3];
  end
  else if ACommand = 'space' then
    AddSpace(AArguments)
  else if ACommand = 'light' then
    AddLight(AArguments)
  else if ACommand = 'surf' then
    AddSurface(AArguments)
  else if ACommand = 'regs' then
  begin
    LSurface := LastSurface;
    for LArgument in AArguments do
      LSurface.Registers := LSurface.Registers + [Float(LArgument)];
    SetLastSurface(LSurface);
  end
  else if ACommand = 'idx' then
  begin
    LSurface := LastSurface;
    for LArgument in AArguments do
      LSurface.Indexes := LSurface.Indexes + [Number(LArgument)];
    SetLastSurface(LSurface);
  end
  else if ACommand = 'vert' then
    AddVertex(AArguments)
  else if ACommand = 'drawview' then
    BuildView
  else if ACommand = 'setbuffer' then
    FCommands.Add(TD3BackendCommand.MakeSetBuffer(Cardinal(Number(AArguments[0])), Number(AArguments[1])))
  else if ACommand = 'swap' then
    FCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers))
  else if ACommand = 'nop' then
    FCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.Nop))
  else if ACommand = 'execute' then
    Execute
  else if ACommand = 'default' then
    Factory.State.SetDefaultState
  else if ACommand = 'dump' then
    Dump
  else if not ((FSubviews and RunSubviewCommand(ACommand, AArguments)) or
    (FShaderPasses and RunShaderCommand(ACommand, AArguments))) then
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3BackendScenario.Flush;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendScenario.ExecuteScenario(const AScenario: TStrings);
var
  LLine: string;
  LText: string;
  LTokens: TArray<string>;
  LRest: string;
begin
  for LLine in AScenario do
  begin
    LText := Trim(LLine);
    if (LText = '') or LText.StartsWith('#') then
      Continue;
    // only the commands that call the backend are written, as the driver does
    if LText.StartsWith('execute') or LText.StartsWith('default') or LText.StartsWith('dump') then
      FOutput.Add('> ' + LText);
    LTokens := LText.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    LRest := Trim(LText.Substring(Length(LTokens[0])));
    try
      Run(LTokens[0], Copy(LTokens, 1, Length(LTokens) - 1), LRest);
      Flush;
    except
      on LError: ED3BackendException do
      begin
        // common->Error of the driver: the calls made before the error, then its text
        Flush;
        FOutput.Add('ERROR ' + LError.Message);
      end;
    end;
  end;
end;

end.
