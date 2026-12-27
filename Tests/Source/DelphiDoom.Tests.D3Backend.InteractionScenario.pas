{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the interactions }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\interactions (the grammar is in its README.txt) on
// TD3LightInteractionPass with TD3InteractionPass and the recording device, as harness_interactions.cpp runs it on
// the real RB_ARB2_DrawInteractions: the same lines, in the same order. The passes come from TD3DrawViewPlan.

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Logging.Intf,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.InteractionSettings,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

type
  TTestD3BackendInteractionScenario = class
  strict private
    type
      TShadowSource = record
        Local: Boolean;
        Surface: TD3BackendShadowSurface;
        Cache: Integer;
        Positions: TArray<TIdVec3>;
        Vertexes: TArray<TD3ShadowVertex>;
      end;

      TLitSource = record
        List: Integer;
        Space: Integer;
        Material: TTestD3BackendMaterial;
        Scissor: TD3ScreenRect;
        Cache: Integer;
        Registers: TArray<Single>;
        Indexes: TArray<Integer>;
        Vertices: TArray<TD3DrawVert>;
      end;

      TLightSource = record
        Light: TD3BackendLight;
        Shadows: TArray<TShadowSource>;
        Lits: TArray<Integer>;
      end;
  strict private
    FOutput: TStrings;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: ILog;
    FSettings: ID3BackendSettings;
    FDrawSettings: ID3BackendDrawSettings;
    FLightSettings: ID3LightPassSettings;
    FInteractionSettings: TD3InteractionSettings;
    FInteractionSettingsReference: IInterface;
    FConfig: TD3GlConfig;
    FFactory: TD3BackendFactory;
    FLightPass: TD3LightInteractionPass;
    FShadowCache: TD3ShadowCache;
    FShadowCacheReference: IInterface;
    FVertexCache: TD3VertexCache;
    FVertexCacheReference: IInterface;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    FMaterials: TDictionary<AnsiString, TTestD3BackendMaterial>;
    FMaterialReferences: TList<IInterface>;
    FLastMaterial: TTestD3BackendMaterial;
    FView: TD3BackendView;
    FLights: TList<TLightSource>;
    FLits: TList<TLitSource>;
    function Factory: TD3BackendFactory;
    function LightPass: TD3LightInteractionPass;
    function Material(const AName: string): TTestD3BackendMaterial;
    function Image(const AName: string): ID3BackendImage;
    procedure SetCvar(const AName, AValue: string);
    procedure Configure(const AArguments: TArray<string>);
    procedure AddStage(const AArguments: TArray<string>);
    procedure AddLight(const AArguments: TArray<string>);
    procedure AddLit(const AArguments: TArray<string>);
    procedure AddLitVertex(const AArguments: TArray<string>);
    procedure AddShadow(const AArguments: TArray<string>);
    procedure SetLastShadow(const AShadow: TShadowSource);
    function LastShadow: TShadowSource;
    procedure SetLastLit(const ALit: TLitSource);
    function LastLit: TLitSource;
    procedure Draw;
    procedure Dump;
    procedure Run(const ACommand: string; const AArguments: TArray<string>; const ARest: string);
    procedure Flush;
    class function Number(const AText: string): Integer; static;
    class function Float(const AText: string): Single; static;
    class function Matrix(const AArguments: TArray<string>; const AFirst: Integer): TD3Matrix4; static;
    class function Rect(const AArguments: TArray<string>; const AFirst: Integer): TD3ScreenRect; static;
  public
    /// <summary>The lines of the scenario go to AOutput (not owned)</summary>
    constructor Create(const AOutput: TStrings);
    destructor Destroy; override;
    /// <summary>Runs every command of the scenario</summary>
    procedure ExecuteScenario(const AScenario: TStrings);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Render.DrawViewPlan,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.LightScale,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeInteractionImages;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SUnknownCvar = 'cvar sconosciuta: %s';
  SUnknownMaterial = 'materiale sconosciuto: %s';
  SUnknownImage = 'immagine sconosciuta: %s';
  SLateConfig = 'config deve venire prima del backend';
  SNoShadow = 'nessuna ombra prima di %s';
  SNoLit = 'nessuna superficie illuminata prima di %s';
  SNoLight = 'nessuna luce prima di %s';
  // the texnum of the images of every view (BindNull reads only the kind of the current unit)
  WHITE_TEXTURE = 5;
  ALPHA_NOTCH_TEXTURE = 6;
  // the cache of a lit surface: none, its own vertexes (litvert), otherwise the index of a lit surface
  LIT_NO_CACHE = -2;
  LIT_OWN_CACHE = -1;

{ TTestD3BackendInteractionScenario }

constructor TTestD3BackendInteractionScenario.Create(const AOutput: TStrings);
begin
  inherited Create;
  FOutput := AOutput;
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLineLog.Create(FRecorder.Lines);
  FSettings := TD3BackendSettings.Create;
  FDrawSettings := TD3BackendDrawSettings.Create;
  FLightSettings := TD3LightPassSettings.Create;
  FInteractionSettings := TD3InteractionSettings.Create;
  FInteractionSettingsReference := FInteractionSettings;
  // the glConfig of the driver before a config command
  FConfig := TD3GlConfig.Make(640, 480, 4, 16);
  FShadowCache := TD3ShadowCache.Create;
  FShadowCacheReference := FShadowCache;
  FVertexCache := TD3VertexCache.Create;
  FVertexCacheReference := FVertexCache;
  FImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FMaterials := TDictionary<AnsiString, TTestD3BackendMaterial>.Create;
  FMaterialReferences := TList<IInterface>.Create;
  FLights := TList<TLightSource>.Create;
  FLits := TList<TLitSource>.Create;
  FView := Default(TD3BackendView);
  FView.HasViewEntities := True;
end;

destructor TTestD3BackendInteractionScenario.Destroy;
begin
  FLits.Free;
  FLights.Free;
  FView := Default(TD3BackendView);
  FFactory.Free;
  FMaterialReferences.Free;
  FMaterials.Free;
  FImages.Free;
  inherited Destroy;
end;

class function TTestD3BackendInteractionScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  Result := Integer(StrToInt64(LText));
end;

class function TTestD3BackendInteractionScenario.Float(const AText: string): Single;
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

class function TTestD3BackendInteractionScenario.Matrix(const AArguments: TArray<string>;
  const AFirst: Integer): TD3Matrix4;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 15 do
    Result[LIndex] := Float(AArguments[AFirst + LIndex]);
end;

class function TTestD3BackendInteractionScenario.Rect(const AArguments: TArray<string>;
  const AFirst: Integer): TD3ScreenRect;
begin
  Result := TD3ScreenRect.Make(Number(AArguments[AFirst]), Number(AArguments[AFirst + 1]),
    Number(AArguments[AFirst + 2]), Number(AArguments[AFirst + 3]));
end;

function TTestD3BackendInteractionScenario.Factory: TD3BackendFactory;
begin
  if not Assigned(FFactory) then
    FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), FSettings, FDrawSettings, FLog,
      FConfig);
  Result := FFactory;
end;

function TTestD3BackendInteractionScenario.LightPass: TD3LightInteractionPass;
var
  LImages: ID3BackendImages;
begin
  if not Assigned(FLightPass) then
  begin
    LImages := Factory.CreateImages(Factory.CreateImage('_white', TD3TextureType.Texture2D, WHITE_TEXTURE),
      Factory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE));
    FLightPass := Factory.CreateLightInteractionPass(LImages, FShadowCache, FLightSettings,
      Factory.CreateInteractionPass(LImages, TTestD3BackendInteractionImages.Create(FImages), FVertexCache,
      FInteractionSettings));
  end;
  Result := FLightPass;
end;

function TTestD3BackendInteractionScenario.Material(const AName: string): TTestD3BackendMaterial;
begin
  if not FMaterials.TryGetValue(AnsiString(AName), Result) then
    raise Exception.CreateFmt(SUnknownMaterial, [AName]);
end;

function TTestD3BackendInteractionScenario.Image(const AName: string): ID3BackendImage;
begin
  Result := nil;
  if AName = '-' then
    Exit;
  if not FImages.TryGetValue(AnsiString(AName), Result) then
    raise Exception.CreateFmt(SUnknownImage, [AName]);
end;

procedure TTestD3BackendInteractionScenario.SetCvar(const AName, AValue: string);
var
  LFlag: Boolean;
begin
  // GetFloat of the driver is atof, GetInteger (int)atof, GetBool GetInteger <> 0: the scenarios use plain numbers
  LFlag := Trunc(Float(AValue)) <> 0;
  if AName = 'r_useStateCaching' then
    FSettings.SetUseStateCaching(LFlag)
  else if AName = 'r_useScissor' then
    FSettings.SetUseScissor(LFlag)
  else if AName = 'r_singleTriangle' then
    FDrawSettings.SetSingleTriangle(LFlag)
  else if AName = 'r_lightScale' then
    FDrawSettings.SetLightScale(Float(AValue))
  else if AName = 'r_shadows' then
    FLightSettings.SetShadows(LFlag)
  else if AName = 'r_useExternalShadows' then
    FLightSettings.SetUseExternalShadows(Trunc(Float(AValue)))
  else if AName = 'r_showShadows' then
    FLightSettings.SetShowShadows(Trunc(Float(AValue)))
  else if AName = 'r_shadowPolygonFactor' then
    FLightSettings.SetShadowPolygonFactor(Float(AValue))
  else if AName = 'r_shadowPolygonOffset' then
    FLightSettings.SetShadowPolygonOffset(Float(AValue))
  else if AName = 'r_useDepthBoundsTest' then
    FLightSettings.SetUseDepthBoundsTest(LFlag)
  else if AName = 'r_useShadowVertexProgram' then
    FLightSettings.SetUseShadowVertexProgram(LFlag)
  else if AName = 'r_useTwoSidedStencil' then
    FLightSettings.SetUseTwoSidedStencil(LFlag)
  else if AName = 'r_skipTranslucent' then
    FLightSettings.SetSkipTranslucent(LFlag)
  else if AName = 'r_skipInteractions' then
    FInteractionSettings.SetSkipInteractions(LFlag)
  else if AName = 'r_skipDiffuse' then
    FInteractionSettings.SetSkipDiffuse(LFlag)
  else if AName = 'r_skipSpecular' then
    FInteractionSettings.SetSkipSpecular(LFlag)
  else if AName = 'r_skipBump' then
    FInteractionSettings.SetSkipBump(LFlag)
  else if AName = 'r_testARBProgram' then
    FInteractionSettings.SetTestArbProgram(LFlag)
  else
    raise Exception.CreateFmt(SUnknownCvar, [AName]);
end;

procedure TTestD3BackendInteractionScenario.Configure(const AArguments: TArray<string>);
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
    else if LKey = 'stencil' then
      FConfig.StencilBits := LValue
    else if LKey = 'depthbounds' then
      FConfig.DepthBoundsTestAvailable := LValue <> 0
    else if LKey = 'wrap' then
      FConfig.StencilWrapAvailable := LValue <> 0;
  end;
end;

procedure TTestD3BackendInteractionScenario.AddStage(const AArguments: TArray<string>);
var
  LStage: TMaterialStage;
  LImage: ID3BackendImage;
  LRow, LColumn, LIndex: Integer;
begin
  LStage := Default(TMaterialStage);
  LStage.ConditionRegister := Number(AArguments[0]);
  LStage.Lighting := TMaterialLighting(Number(AArguments[1]));
  LStage.VertexColor := TMaterialVertexColor(Number(AArguments[2]));
  for LIndex := 0 to 3 do
    LStage.ColorRegisters[LIndex] := Number(AArguments[3 + LIndex]);
  LImage := Image(AArguments[7]);
  LStage.Texture.HasImage := Assigned(LImage);
  LStage.Texture.HasMatrix := Number(AArguments[8]) <> 0;
  for LRow := 0 to 1 do
    for LColumn := 0 to 2 do
      LStage.Texture.Matrix[LRow, LColumn] := Number(AArguments[9 + LRow * 3 + LColumn]);
  FLastMaterial.AddStage(LStage, LImage);
end;

procedure TTestD3BackendInteractionScenario.AddLight(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LIndex: Integer;
begin
  LLight := Default(TLightSource);
  LLight.Light.Material := Material(AArguments[0]);
  LLight.Light.Parms.ViewInsideLight := Number(AArguments[1]) <> 0;
  LLight.Light.Shadows.ViewSeesShadowPlaneBits := Number(AArguments[2]);
  LLight.Light.Parms.ScissorRect := Rect(AArguments, 3);
  LLight.Light.Parms.GlobalLightOrigin := TIdVec3.Create(Float(AArguments[7]), Float(AArguments[8]),
    Float(AArguments[9]));
  LLight.Light.FalloffImage := Image(AArguments[10]);
  for LIndex := 11 to High(AArguments) do
    LLight.Light.ShaderRegisters := LLight.Light.ShaderRegisters + [Float(AArguments[LIndex])];
  FLights.Add(LLight);
end;

procedure TTestD3BackendInteractionScenario.AddLit(const AArguments: TArray<string>);
var
  LLit: TLitSource;
  LLight: TLightSource;
begin
  if FLights.Count = 0 then
    raise Exception.CreateFmt(SNoLight, ['lit']);
  LLit := Default(TLitSource);
  if AArguments[0] = 'local' then
    LLit.List := 0
  else if AArguments[0] = 'global' then
    LLit.List := 1
  else
    LLit.List := 2;
  LLit.Space := Number(AArguments[1]);
  LLit.Material := Material(AArguments[2]);
  LLit.Scissor := Rect(AArguments, 3);
  if AArguments[7] = 'none' then
    LLit.Cache := LIT_NO_CACHE
  else if AArguments[7] = 'new' then
    LLit.Cache := LIT_OWN_CACHE
  else
    LLit.Cache := Number(AArguments[7]);
  FLits.Add(LLit);
  LLight := FLights.Last;
  LLight.Lits := LLight.Lits + [FLits.Count - 1];
  FLights[FLights.Count - 1] := LLight;
end;

function TTestD3BackendInteractionScenario.LastLit: TLitSource;
begin
  if FLits.Count = 0 then
    raise Exception.CreateFmt(SNoLit, ['litregs/litidx/litvert']);
  Result := FLits.Last;
end;

procedure TTestD3BackendInteractionScenario.SetLastLit(const ALit: TLitSource);
begin
  FLits[FLits.Count - 1] := ALit;
end;

procedure TTestD3BackendInteractionScenario.AddLitVertex(const AArguments: TArray<string>);
var
  LLit: TLitSource;
  LVertex: TD3DrawVert;
  LIndex: Integer;
begin
  LVertex := Default(TD3DrawVert);
  for LIndex := 0 to 2 do
    LVertex.Xyz[LIndex] := Float(AArguments[LIndex]);
  LVertex.St[0] := Float(AArguments[3]);
  LVertex.St[1] := Float(AArguments[4]);
  for LIndex := 0 to 2 do
  begin
    LVertex.Normal[LIndex] := Float(AArguments[5 + LIndex]);
    LVertex.Tangents[0, LIndex] := Float(AArguments[8 + LIndex]);
    LVertex.Tangents[1, LIndex] := Float(AArguments[11 + LIndex]);
  end;
  for LIndex := 0 to 3 do
    LVertex.Color[LIndex] := Byte(Number(AArguments[14 + LIndex]));
  LLit := LastLit;
  LLit.Vertices := LLit.Vertices + [LVertex];
  SetLastLit(LLit);
end;

procedure TTestD3BackendInteractionScenario.AddShadow(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LShadow: TShadowSource;
begin
  if FLights.Count = 0 then
    raise Exception.CreateFmt(SNoLight, ['shadow']);
  LShadow := Default(TShadowSource);
  LShadow.Local := AArguments[0] = 'local';
  LShadow.Surface.Space := Number(AArguments[1]);
  LShadow.Surface.ScissorRect := Rect(AArguments, 2);
  LShadow.Surface.ScissorRect.ZMin := Float(AArguments[6]);
  LShadow.Surface.ScissorRect.ZMax := Float(AArguments[7]);
  LShadow.Surface.ViewInsideShadow := Number(AArguments[8]) <> 0;
  LShadow.Surface.Geometry.ShadowCapPlaneBits := Number(AArguments[9]);
  LShadow.Surface.Geometry.NumShadowIndexesNoCaps := Number(AArguments[10]);
  LShadow.Surface.Geometry.NumShadowIndexesNoFrontCaps := Number(AArguments[11]);
  if AArguments[12] = 'vp' then
    LShadow.Cache := 1
  else if AArguments[12] = 'private' then
    LShadow.Cache := 2
  else
    LShadow.Cache := 0;
  LLight := FLights.Last;
  LLight.Shadows := LLight.Shadows + [LShadow];
  FLights[FLights.Count - 1] := LLight;
end;

function TTestD3BackendInteractionScenario.LastShadow: TShadowSource;
begin
  if (FLights.Count = 0) or (Length(FLights.Last.Shadows) = 0) then
    raise Exception.CreateFmt(SNoShadow, ['shidx/shvert/shsvert']);
  Result := FLights.Last.Shadows[High(FLights.Last.Shadows)];
end;

procedure TTestD3BackendInteractionScenario.SetLastShadow(const AShadow: TShadowSource);
var
  LLight: TLightSource;
begin
  LLight := FLights.Last;
  LLight.Shadows[High(LLight.Shadows)] := AShadow;
  FLights[FLights.Count - 1] := LLight;
end;

procedure TTestD3BackendInteractionScenario.Draw;
var
  LScene: TD3SceneResult;
  LLightIndex, LLitIndex: Integer;
  LSource: TLightSource;
  LLight: TD3BackendLight;
  LShadow: TShadowSource;
  LShadowSurface: TD3BackendShadowSurface;
  LLit: TLitSource;
  LSurface: TD3BackendSurface;
  LHandles: TArray<Integer>;
  LPasses, LLightPasses: TArray<TD3DrawPass>;
  LPass: TD3DrawPass;
  LScales: TD3LightScale.TScales;
  LLightMaterial: ID3BackendLightMaterial;
begin
  // the lit surfaces of the view in the vertex cache of the frame (one block for those that share it)
  SetLength(LHandles, FLits.Count);
  for LLitIndex := 0 to FLits.Count - 1 do
  begin
    LLit := FLits[LLitIndex];
    if LLit.Cache = LIT_NO_CACHE then
      LHandles[LLitIndex] := D3_NO_VERTEX_CACHE
    else if LLit.Cache >= 0 then
      LHandles[LLitIndex] := LHandles[LLit.Cache]
    else if Length(LLit.Vertices) = 0 then
      LHandles[LLitIndex] := D3_NO_VERTEX_CACHE
    else
      LHandles[LLitIndex] := FVertexCache.AllocFrameTemp(LLit.Vertices);
  end;

  // the scene that TD3DrawViewPlan reads: a view with entities, the lights with their lists
  LScene := Default(TD3SceneResult);
  SetLength(LScene.ViewEntities, 1);
  SetLength(LScene.ViewLights, FLights.Count);
  SetLength(FView.Lights, FLights.Count);
  for LLightIndex := 0 to FLights.Count - 1 do
  begin
    LSource := FLights[LLightIndex];
    LLight := LSource.Light;
    if not Supports(LLight.Material, ID3BackendLightMaterial, LLightMaterial) then
      raise Exception.CreateFmt(SUnknownMaterial, [string(LLight.Material.Name)]);
    LLight.Parms.FogLight := LLightMaterial.IsFogLight;
    LLight.Parms.BlendLight := LLightMaterial.IsBlendLight;
    // the shadow caches of the frame, made by the frontend in the original (R_Create*ShadowCache)
    for LShadow in LSource.Shadows do
    begin
      LShadowSurface := LShadow.Surface;
      case LShadow.Cache of
        1:
          LShadowSurface.Geometry.ShadowCache := FShadowCache.CreateVertexProgramShadowCache(LShadow.Positions);
        2:
          LShadowSurface.Geometry.ShadowCache := FShadowCache.CreatePrivateShadowCache(LShadow.Vertexes);
      else
        LShadowSurface.Geometry.ShadowCache := D3_NO_SHADOW_CACHE;
      end;
      if LShadow.Local then
        LLight.Shadows.LocalShadows := LLight.Shadows.LocalShadows + [LShadowSurface]
      else
        LLight.Shadows.GlobalShadows := LLight.Shadows.GlobalShadows + [LShadowSurface];
    end;
    for LLitIndex in LSource.Lits do
    begin
      LLit := FLits[LLitIndex];
      LSurface := Default(TD3BackendSurface);
      LSurface.Space := LLit.Space;
      LSurface.Material := LLit.Material;
      LSurface.ShaderRegisters := LLit.Registers;
      LSurface.ScissorRect := LLit.Scissor;
      LSurface.Geometry.Indexes := LLit.Indexes;
      LSurface.Geometry.AmbientCache := LHandles[LLitIndex];
      if LLit.Cache >= 0 then
        LSurface.Geometry.NumVerts := Length(FLits[LLit.Cache].Vertices)
      else
        LSurface.Geometry.NumVerts := Length(LLit.Vertices);
      case LLit.List of
        0:
          LLight.LocalInteractions := LLight.LocalInteractions + [LSurface];
        1:
          LLight.GlobalInteractions := LLight.GlobalInteractions + [LSurface];
      else
        LLight.TranslucentInteractions := LLight.TranslucentInteractions + [LSurface];
      end;
    end;
    LLight.HasInteractions := Length(LLight.LocalInteractions) + Length(LLight.GlobalInteractions) +
      Length(LLight.TranslucentInteractions) > 0;
    FView.Lights[LLightIndex] := LLight;
    LScene.ViewLights[LLightIndex].FogLight := LLight.Parms.FogLight;
    LScene.ViewLights[LLightIndex].BlendLight := LLight.Parms.BlendLight;
    SetLength(LScene.ViewLights[LLightIndex].LocalInteractions, Length(LLight.LocalInteractions));
    SetLength(LScene.ViewLights[LLightIndex].GlobalInteractions, Length(LLight.GlobalInteractions));
    SetLength(LScene.ViewLights[LLightIndex].TranslucentInteractions, Length(LLight.TranslucentInteractions));
    SetLength(LScene.ViewLights[LLightIndex].GlobalShadows, Length(LLight.Shadows.GlobalShadows));
    SetLength(LScene.ViewLights[LLightIndex].LocalShadows, Length(LLight.Shadows.LocalShadows));
  end;
  LPasses := TD3DrawViewPlan.Plan(LScene);
  LLightPasses := nil;
  for LPass in LPasses do
    if LPass.Kind in [TD3DrawPassKind.BeginLight, TD3DrawPassKind.StencilShadows, TD3DrawPassKind.Interactions,
      TD3DrawPassKind.TranslucentInteractions] then
      LLightPasses := LLightPasses + [LPass];
  FView.Passes := LPasses;

  // as RB_STD_DrawView leaves the backend before the light loop: RB_DetermineLightScale, then no space, the scissor of
  // the view, GLS_DEPTHFUNC_EQUAL
  LightPass;
  Factory.ViewState.View := FView;
  LScales := TD3LightScale.Determine(FView, FDrawSettings.LightScale, D3_ARB2_MAX_LIGHT);
  Factory.ViewState.LightScale := LScales.LightScale;
  Factory.ViewState.OverBright := LScales.OverBright;
  Factory.ViewState.CurrentSpace := D3_NO_SPACE;
  Factory.ViewState.CurrentScissor := FView.Scissor;
  Factory.ViewState.DepthFunc := GLS_DEPTHFUNC_EQUAL;
  Factory.State.SetMirrorView(FView.IsMirror);
  LightPass.Draw(FView, LLightPasses);
end;

procedure TTestD3BackendInteractionScenario.Dump;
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

procedure TTestD3BackendInteractionScenario.Run(const ACommand: string; const AArguments: TArray<string>;
  const ARest: string);
var
  LShadow: TShadowSource;
  LLit: TLitSource;
  LSpace: TD3BackendSpace;
  LVertex: TD3ShadowVertex;
  LArgument: string;
  LMaterial: TTestD3BackendMaterial;
  LLight: TLightSource;
  LPlane: Integer;
begin
  if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'cvar' then
    SetCvar(AArguments[0], Trim(ARest.Substring(Length(AArguments[0]))))
  else if ACommand = 'image' then
    FImages.AddOrSetValue(AnsiString(AArguments[0]), Factory.CreateImage(AnsiString(AArguments[0]),
      TD3TextureType(Number(AArguments[1])), Cardinal(Number(AArguments[2]))))
  else if ACommand = 'material' then
  begin
    LMaterial := TTestD3BackendMaterial.Create(AnsiString(AArguments[0]), True, TMaterialCoverage.Opaque, 0, 0, 0);
    FMaterialReferences.Add(LMaterial);
    LMaterial.SetAmbientLight(Number(AArguments[1]) <> 0);
    LMaterial.SetLightMembers(Number(AArguments[2]) <> 0, Number(AArguments[3]) <> 0, nil);
    FMaterials.AddOrSetValue(AnsiString(AArguments[0]), LMaterial);
    FLastMaterial := LMaterial;
  end
  else if ACommand = 'stage' then
    AddStage(AArguments)
  else if ACommand = 'view' then
  begin
    FView := Default(TD3BackendView);
    FView.HasViewEntities := True;
    FView.Viewport := Rect(AArguments, 0);
    FView.Scissor := Rect(AArguments, 4);
    FView.IsMirror := Number(AArguments[8]) <> 0;
    FLights.Clear;
    FLits.Clear;
  end
  else if ACommand = 'projection' then
    FView.ProjectionMatrix := Matrix(AArguments, 0)
  else if ACommand = 'eye' then
    FView.ViewOrigin := TIdVec3.Create(Float(AArguments[0]), Float(AArguments[1]), Float(AArguments[2]))
  else if ACommand = 'space' then
  begin
    LSpace := Default(TD3BackendSpace);
    LSpace.WeaponDepthHack := Number(AArguments[0]) <> 0;
    LSpace.ModelDepthHack := Float(AArguments[1]);
    LSpace.ModelMatrix := Matrix(AArguments, 2);
    LSpace.ModelViewMatrix := Matrix(AArguments, 18);
    FView.Spaces := FView.Spaces + [LSpace];
  end
  else if ACommand = 'light' then
    AddLight(AArguments)
  else if ACommand = 'lightproject' then
  begin
    if FLights.Count = 0 then
      raise Exception.CreateFmt(SNoLight, [ACommand]);
    LLight := FLights.Last;
    for LPlane := 0 to 3 do
      LLight.Light.Parms.LightProject[LPlane] := TGeoPlane.Make(Float(AArguments[LPlane * 4]),
        Float(AArguments[LPlane * 4 + 1]), Float(AArguments[LPlane * 4 + 2]), Float(AArguments[LPlane * 4 + 3]));
    FLights[FLights.Count - 1] := LLight;
  end
  else if ACommand = 'lit' then
    AddLit(AArguments)
  else if ACommand = 'litregs' then
  begin
    LLit := LastLit;
    for LArgument in AArguments do
      LLit.Registers := LLit.Registers + [Float(LArgument)];
    SetLastLit(LLit);
  end
  else if ACommand = 'litidx' then
  begin
    LLit := LastLit;
    for LArgument in AArguments do
      LLit.Indexes := LLit.Indexes + [Number(LArgument)];
    SetLastLit(LLit);
  end
  else if ACommand = 'litvert' then
    AddLitVertex(AArguments)
  else if ACommand = 'shadow' then
    AddShadow(AArguments)
  else if ACommand = 'shidx' then
  begin
    LShadow := LastShadow;
    for LArgument in AArguments do
      LShadow.Surface.Geometry.Indexes := LShadow.Surface.Geometry.Indexes + [Number(LArgument)];
    SetLastShadow(LShadow);
  end
  else if ACommand = 'shvert' then
  begin
    LShadow := LastShadow;
    LShadow.Positions := LShadow.Positions + [TIdVec3.Create(Float(AArguments[0]), Float(AArguments[1]),
      Float(AArguments[2]))];
    SetLastShadow(LShadow);
  end
  else if ACommand = 'shsvert' then
  begin
    LShadow := LastShadow;
    LVertex.X := Float(AArguments[0]);
    LVertex.Y := Float(AArguments[1]);
    LVertex.Z := Float(AArguments[2]);
    LVertex.W := Float(AArguments[3]);
    LShadow.Vertexes := LShadow.Vertexes + [LVertex];
    SetLastShadow(LShadow);
  end
  else if ACommand = 'draw' then
    Draw
  else if ACommand = 'default' then
    Factory.State.SetDefaultState
  else if ACommand = 'dump' then
    Dump
  else
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3BackendInteractionScenario.Flush;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendInteractionScenario.ExecuteScenario(const AScenario: TStrings);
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
    if LText.StartsWith('draw') or LText.StartsWith('default') or LText.StartsWith('dump') then
      FOutput.Add('> ' + LText);
    LTokens := LText.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    LRest := Trim(LText.Substring(Length(LTokens[0])));
    try
      Run(LTokens[0], Copy(LTokens, 1, Length(LTokens) - 1), LRest);
      Flush;
    except
      on LError: ED3BackendException do
      begin
        // common->Error and common->FatalError of the driver: the calls made before the error, then its text
        Flush;
        FOutput.Add('ERROR ' + LError.Message);
      end;
    end;
  end;
end;

end.
