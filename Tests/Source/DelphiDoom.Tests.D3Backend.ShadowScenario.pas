{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the shadows      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShadowScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\shadow (the grammar is in its README.txt) on TD3LightInteractionPass with the
// recording device, as harness_stencilshadow.cpp runs it on the real RB_ARB2_DrawInteractions: the same lines, in the
// same order. The passes come from TD3DrawViewPlan, as for the backend.

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Logging.Intf,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.LightParms.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  TTestD3BackendShadowScenario = class
  strict private
    type
      TShadowSource = record
        Local: Boolean;
        Surface: TD3BackendShadowSurface;
        Cache: Integer;
        Positions: TArray<TIdVec3>;
        Vertexes: TArray<TD3ShadowVertex>;
      end;

      TLightSource = record
        Local, Global, Translucent: Integer;
        Fog, Blend: Boolean;
        Shadows: TD3BackendLightShadows;
        Parms: TD3BackendLightParms;
        Sources: TArray<TShadowSource>;
      end;
  strict private
    FOutput: TStrings;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: ILog;
    FSettings: ID3BackendSettings;
    FDrawSettings: ID3BackendDrawSettings;
    FLightSettings: ID3LightPassSettings;
    FConfig: TD3GlConfig;
    FFactory: TD3BackendFactory;
    FLightPass: TD3LightInteractionPass;
    FShadowCache: TD3ShadowCache;
    FShadowCacheReference: IInterface;
    FView: TD3BackendView;
    FLights: TList<TLightSource>;
    function Factory: TD3BackendFactory;
    function LightPass: TD3LightInteractionPass;
    function InteractionCount(const ALightIndex: Integer; const AList: TD3DrawPassList): Integer;
    procedure SetCvar(const AName, AValue: string);
    procedure Configure(const AArguments: TArray<string>);
    procedure AddLight(const AArguments: TArray<string>);
    procedure AddShadow(const AArguments: TArray<string>);
    procedure SetLastShadow(const AShadow: TShadowSource);
    function LastShadow: TShadowSource;
    procedure Draw;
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
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.DrawViewPlan,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeInteractionDrawer;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SUnknownCvar = 'cvar sconosciuta: %s';
  SLateConfig = 'config deve venire prima del backend';
  SNoShadow = 'nessuna ombra prima di %s';
  SNoLight = 'nessuna luce prima di shadow';
  // the texnum of the images of every view (BindNull reads only the kind of the current unit)
  WHITE_TEXTURE = 5;
  ALPHA_NOTCH_TEXTURE = 6;

{ TTestD3BackendShadowScenario }

constructor TTestD3BackendShadowScenario.Create(const AOutput: TStrings);
begin
  inherited Create;
  FOutput := AOutput;
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLineLog.Create(FRecorder.Lines);
  FSettings := TD3BackendSettings.Create;
  FDrawSettings := TD3BackendDrawSettings.Create;
  FLightSettings := TD3LightPassSettings.Create;
  // the glConfig of the driver before a config command
  FConfig := TD3GlConfig.Make(640, 480, 4, 16);
  FShadowCache := TD3ShadowCache.Create;
  FShadowCacheReference := FShadowCache;
  FLights := TList<TLightSource>.Create;
  FView := Default(TD3BackendView);
  FView.HasViewEntities := True;
end;

destructor TTestD3BackendShadowScenario.Destroy;
begin
  FLights.Free;
  FView := Default(TD3BackendView);
  FFactory.Free;
  inherited Destroy;
end;

class function TTestD3BackendShadowScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  Result := Integer(StrToInt64(LText));
end;

class function TTestD3BackendShadowScenario.Float(const AText: string): Single;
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

class function TTestD3BackendShadowScenario.Matrix(const AArguments: TArray<string>;
  const AFirst: Integer): TD3Matrix4;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 15 do
    Result[LIndex] := Float(AArguments[AFirst + LIndex]);
end;

class function TTestD3BackendShadowScenario.Rect(const AArguments: TArray<string>;
  const AFirst: Integer): TD3ScreenRect;
begin
  Result := TD3ScreenRect.Make(Number(AArguments[AFirst]), Number(AArguments[AFirst + 1]),
    Number(AArguments[AFirst + 2]), Number(AArguments[AFirst + 3]));
end;

function TTestD3BackendShadowScenario.Factory: TD3BackendFactory;
begin
  if not Assigned(FFactory) then
    FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), FSettings, FDrawSettings, FLog,
      FConfig);
  Result := FFactory;
end;

function TTestD3BackendShadowScenario.InteractionCount(const ALightIndex: Integer;
  const AList: TD3DrawPassList): Integer;
begin
  case AList of
    TD3DrawPassList.LocalInteractions:
      Result := FLights[ALightIndex].Local;
    TD3DrawPassList.GlobalInteractions:
      Result := FLights[ALightIndex].Global;
    TD3DrawPassList.TranslucentInteractions:
      Result := FLights[ALightIndex].Translucent;
  else
    Result := 0;
  end;
end;

function TTestD3BackendShadowScenario.LightPass: TD3LightInteractionPass;
begin
  if not Assigned(FLightPass) then
    FLightPass := Factory.CreateLightInteractionPass(Factory.CreateImages(
      Factory.CreateImage('_white', TD3TextureType.Texture2D, WHITE_TEXTURE),
      Factory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE)), FShadowCache,
      FLightSettings, TTestD3BackendInteractionDrawer.Create(FRecorder.Lines, Factory.ViewState, InteractionCount));
  Result := FLightPass;
end;

procedure TTestD3BackendShadowScenario.SetCvar(const AName, AValue: string);
begin
  // GetFloat of the driver is atof, GetInteger (int)atof, GetBool GetInteger <> 0: the scenarios use plain numbers
  if AName = 'r_useStateCaching' then
    FSettings.SetUseStateCaching(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_useScissor' then
    FSettings.SetUseScissor(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_singleTriangle' then
    FDrawSettings.SetSingleTriangle(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_shadows' then
    FLightSettings.SetShadows(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_useExternalShadows' then
    FLightSettings.SetUseExternalShadows(Trunc(Float(AValue)))
  else if AName = 'r_showShadows' then
    FLightSettings.SetShowShadows(Trunc(Float(AValue)))
  else if AName = 'r_shadowPolygonFactor' then
    FLightSettings.SetShadowPolygonFactor(Float(AValue))
  else if AName = 'r_shadowPolygonOffset' then
    FLightSettings.SetShadowPolygonOffset(Float(AValue))
  else if AName = 'r_useDepthBoundsTest' then
    FLightSettings.SetUseDepthBoundsTest(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_useShadowVertexProgram' then
    FLightSettings.SetUseShadowVertexProgram(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_useTwoSidedStencil' then
    FLightSettings.SetUseTwoSidedStencil(Trunc(Float(AValue)) <> 0)
  else if AName = 'r_skipTranslucent' then
    FLightSettings.SetSkipTranslucent(Trunc(Float(AValue)) <> 0)
  else
    raise Exception.CreateFmt(SUnknownCvar, [AName]);
end;

procedure TTestD3BackendShadowScenario.Configure(const AArguments: TArray<string>);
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

procedure TTestD3BackendShadowScenario.AddLight(const AArguments: TArray<string>);
var
  LLight: TLightSource;
begin
  LLight := Default(TLightSource);
  LLight.Local := Number(AArguments[0]);
  LLight.Global := Number(AArguments[1]);
  LLight.Translucent := Number(AArguments[2]);
  LLight.Fog := Number(AArguments[3]) <> 0;
  LLight.Blend := Number(AArguments[4]) <> 0;
  LLight.Parms.ViewInsideLight := Number(AArguments[5]) <> 0;
  LLight.Shadows.ViewSeesShadowPlaneBits := Number(AArguments[6]);
  LLight.Parms.ScissorRect := Rect(AArguments, 7);
  LLight.Parms.GlobalLightOrigin := TIdVec3.Create(Float(AArguments[11]), Float(AArguments[12]),
    Float(AArguments[13]));
  FLights.Add(LLight);
end;

procedure TTestD3BackendShadowScenario.AddShadow(const AArguments: TArray<string>);
var
  LLight: TLightSource;
  LShadow: TShadowSource;
begin
  if FLights.Count = 0 then
    raise Exception.Create(SNoLight);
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
  LLight.Sources := LLight.Sources + [LShadow];
  FLights[FLights.Count - 1] := LLight;
end;

function TTestD3BackendShadowScenario.LastShadow: TShadowSource;
begin
  if (FLights.Count = 0) or (Length(FLights.Last.Sources) = 0) then
    raise Exception.CreateFmt(SNoShadow, ['idx/vert']);
  Result := FLights.Last.Sources[High(FLights.Last.Sources)];
end;

procedure TTestD3BackendShadowScenario.SetLastShadow(const AShadow: TShadowSource);
var
  LLight: TLightSource;
begin
  LLight := FLights.Last;
  LLight.Sources[High(LLight.Sources)] := AShadow;
  FLights[FLights.Count - 1] := LLight;
end;

procedure TTestD3BackendShadowScenario.Draw;
var
  LScene: TD3SceneResult;
  LLightIndex: Integer;
  LLight: TLightSource;
  LSource: TShadowSource;
  LSurface: TD3BackendShadowSurface;
  LPasses, LLightPasses: TArray<TD3DrawPass>;
  LPass: TD3DrawPass;
begin
  // the scene that TD3DrawViewPlan reads: a view with entities, the lights with lists of the given sizes
  LScene := Default(TD3SceneResult);
  SetLength(LScene.ViewEntities, 1);
  SetLength(LScene.ViewLights, FLights.Count);
  SetLength(FView.Lights, FLights.Count);
  for LLightIndex := 0 to FLights.Count - 1 do
  begin
    LLight := FLights[LLightIndex];
    LLight.Shadows.GlobalShadows := nil;
    LLight.Shadows.LocalShadows := nil;
    // the shadow caches of the frame, made by the frontend in the original (R_Create*ShadowCache)
    for LSource in LLight.Sources do
    begin
      LSurface := LSource.Surface;
      case LSource.Cache of
        1:
          LSurface.Geometry.ShadowCache := FShadowCache.CreateVertexProgramShadowCache(LSource.Positions);
        2:
          LSurface.Geometry.ShadowCache := FShadowCache.CreatePrivateShadowCache(LSource.Vertexes);
      else
        LSurface.Geometry.ShadowCache := D3_NO_SHADOW_CACHE;
      end;
      if LSource.Local then
        LLight.Shadows.LocalShadows := LLight.Shadows.LocalShadows + [LSurface]
      else
        LLight.Shadows.GlobalShadows := LLight.Shadows.GlobalShadows + [LSurface];
    end;
    FView.Lights[LLightIndex] := Default(TD3BackendLight);
    FView.Lights[LLightIndex].HasInteractions := LLight.Local + LLight.Global + LLight.Translucent > 0;
    FView.Lights[LLightIndex].Shadows := LLight.Shadows;
    FView.Lights[LLightIndex].Parms := LLight.Parms;
    LScene.ViewLights[LLightIndex].FogLight := LLight.Fog;
    LScene.ViewLights[LLightIndex].BlendLight := LLight.Blend;
    SetLength(LScene.ViewLights[LLightIndex].LocalInteractions, LLight.Local);
    SetLength(LScene.ViewLights[LLightIndex].GlobalInteractions, LLight.Global);
    SetLength(LScene.ViewLights[LLightIndex].TranslucentInteractions, LLight.Translucent);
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

  // as RB_STD_DrawView leaves the backend before the light loop: the scissor of the view, GLS_DEPTHFUNC_EQUAL
  LightPass;
  Factory.ViewState.View := FView;
  Factory.ViewState.CurrentScissor := FView.Scissor;
  Factory.ViewState.DepthFunc := $00020000;
  Factory.State.SetMirrorView(FView.IsMirror);
  LightPass.Draw(FView, LLightPasses);
end;

procedure TTestD3BackendShadowScenario.Run(const ACommand: string; const AArguments: TArray<string>;
  const ARest: string);
var
  LShadow: TShadowSource;
  LSpace: TD3BackendSpace;
  LVertex: TD3ShadowVertex;
  LArgument: string;
begin
  if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'cvar' then
    SetCvar(AArguments[0], Trim(ARest.Substring(Length(AArguments[0]))))
  else if ACommand = 'view' then
  begin
    FView := Default(TD3BackendView);
    FView.HasViewEntities := True;
    FView.Viewport := Rect(AArguments, 0);
    FView.Scissor := Rect(AArguments, 4);
    FView.IsMirror := Number(AArguments[8]) <> 0;
    FLights.Clear;
  end
  else if ACommand = 'projection' then
    FView.ProjectionMatrix := Matrix(AArguments, 0)
  else if ACommand = 'overbright' then
    Factory.ViewState.OverBright := Float(AArguments[0])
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
  else if ACommand = 'shadow' then
    AddShadow(AArguments)
  else if ACommand = 'idx' then
  begin
    LShadow := LastShadow;
    for LArgument in AArguments do
      LShadow.Surface.Geometry.Indexes := LShadow.Surface.Geometry.Indexes + [Number(LArgument)];
    SetLastShadow(LShadow);
  end
  else if ACommand = 'vert' then
  begin
    LShadow := LastShadow;
    LShadow.Positions := LShadow.Positions + [TIdVec3.Create(Float(AArguments[0]), Float(AArguments[1]),
      Float(AArguments[2]))];
    SetLastShadow(LShadow);
  end
  else if ACommand = 'svert' then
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
  else
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3BackendShadowScenario.Flush;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendShadowScenario.ExecuteScenario(const AScenario: TStrings);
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
    if LText.StartsWith('draw') or LText.StartsWith('default') then
      FOutput.Add('> ' + LText);
    LTokens := LText.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    LRest := Trim(LText.Substring(Length(LTokens[0])));
    Run(LTokens[0], Copy(LTokens, 1, Length(LTokens) - 1), LRest);
    Flush;
  end;
end;

end.
