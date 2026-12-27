{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the interactions of the Doom 3 backend - mars_city1    }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 (the real data, read only  }
{  if they are there: DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3), 100     }
{  frames, then the eight views of the render summary from the eye of the      }
{  player through TD3BackendSceneAdapter with the shadows of                   }
{  TD3BackendShadowAdapter, and the light loop of every view (stencil shadows  }
{  and interactions) on the recording device. The views are written as a       }
{  scenario of the parity harness of the interactions and replayed by          }
{  TTestD3BackendInteractionScenario: the two runs must give the same lines.   }
{                                                                              }
{  With DD_D3INTERACTIONS_FOLDER=<folder> (outside the repository: the files   }
{  have the commercial data) the test writes there the scenario and the lines  }
{  of the Delphi side; Build-Harness-Interactions.ps1 -NoBuild -External       }
{  <folder> writes the golden of the real C++ and the test compares it at its  }
{  next run.                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionMarsCity;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Backend')]
  [Category('RealData')]
  TTestD3BackendInteractionMarsCity = class
  strict private
    class function Base: string; static;
    class function CompareLines(const AExpected, AActual: TStrings; const AWhat: string): Integer; static;
    class function CompareInteractionLines(const AExpected, AActual: TStrings): Integer; static;
  public
    /// <summary>
    ///   The light loops of the views of the start of mars_city1, from the adapter to the backend, and the comparison
    ///   with the real C++ when its answer is in the folder
    /// </summary>
    [Test]
    procedure DovrebbeDisegnareLeInterazioniDelleVisteDellaPartenza;
  end;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Math,
  System.Generics.Collections,
  DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.InteractionSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.ShadowAdapter,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.D3Backend.LightScale,
  DelphiDoom.D3Backend.DeclMaterials,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.InteractionImageNames,
  DelphiDoom.Tests.D3Backend.InteractionScenarioWriter,
  DelphiDoom.Tests.D3Backend.InteractionScenario;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SFolderVariable = 'DD_D3INTERACTIONS_FOLDER';
  SScenario = 'mars_city1_interactions.scn';
  SGolden = 'mars_city1_interactions.golden.txt';
  SDelphiLines = 'mars_city1_interactions.delphi.txt';
  SConfig = 'config units=8 imageunits=16 stencil=8 wrap=1 depthbounds=0';
  // the player is spawned and the scripts of the start have run (as the tests of D3Game)
  START_FRAMES = 100;
  // the render summary of Doom3 -headless: eight views, fov 90, 640x480, the eye of the player
  NUM_VIEWS = 8;
  EYE_HEIGHT = 68;
  WHITE_TEXTURE = 5;
  ALPHA_NOTCH_TEXTURE = 6;
  // r_lightScale of the original
  LIGHT_SCALE = 2;

// The lines of a parameter of the vertex program whose bits differ from those of the real C++ on mars_city1, as
// measured with a print of the values (2026-12-20): PP_LIGHT_ORIGIN (4, of the interactions and of the shadows) up to
// 1.5E-5 on 147, PP_VIEW_ORIGIN (5) up to 3.1E-5 on 349, PP_LIGHT_PROJECT_S/T/Q (6..8) up to 3.4E-6 on 0.41 (the
// distance of the plane, a sum of products of the translation of the entity), 6.1E-5 on 340 and 4.9E-4 on 5687 (1 ULP)
function MaxDifferences(const ACategory: string): Integer;
const
  CATEGORIES: array[0..4] of string = ('glProgramEnvParameter4fvARB($8620,4', 'glProgramEnvParameter4fvARB($8620,5',
    'glProgramEnvParameter4fvARB($8620,6', 'glProgramEnvParameter4fvARB($8620,7',
    'glProgramEnvParameter4fvARB($8620,8');
  LIMITS: array[0..4] of Integer = (117, 50, 6, 10, 4);
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(CATEGORIES) do
    if ACategory = CATEGORIES[LIndex] then
      Exit(LIMITS[LIndex]);
end;

{ TTestD3BackendInteractionMarsCity }

class function TTestD3BackendInteractionMarsCity.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

class function TTestD3BackendInteractionMarsCity.CompareLines(const AExpected, AActual: TStrings;
  const AWhat: string): Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
    if AExpected[LIndex] <> AActual[LIndex] then
    begin
      if Result = 0 then
        System.Writeln(Format('%s: first difference at line %d: [%s] [%s]', [AWhat, LIndex + 1, AExpected[LIndex],
          AActual[LIndex]]));
      Inc(Result);
    end;
  Inc(Result, Abs(AExpected.Count - AActual.Count));
  System.Writeln(Format('%s: %d and %d lines, %d different', [AWhat, AExpected.Count, AActual.Count, Result]));
end;

class function TTestD3BackendInteractionMarsCity.CompareInteractionLines(const AExpected, AActual: TStrings): Integer;
var
  LIndex: Integer;
  LCategories: TDictionary<string, Integer>;
  LCategory: string;
  LPair: TPair<string, Integer>;
begin
  // the differences of the program parameters of the vertex program are counted by parameter: they are sums of
  // products of the coordinates of mars_city1 (R_GlobalPointToLocal, R_GlobalPlaneToLocal), where the x87 of Delphi
  // and the code of bcc32c may differ in the last bits; every other difference is a failure
  Result := Abs(AExpected.Count - AActual.Count);
  LCategories := TDictionary<string, Integer>.Create;
  try
    for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
      if AExpected[LIndex] <> AActual[LIndex] then
      begin
        LCategory := '';
        if AExpected[LIndex].StartsWith('glProgramEnvParameter4fvARB(') and
          (AExpected[LIndex].Substring(0, AExpected[LIndex].LastIndexOf(',')) =
          AActual[LIndex].Substring(0, AActual[LIndex].LastIndexOf(','))) then
          LCategory := AExpected[LIndex].Substring(0, AExpected[LIndex].LastIndexOf(','));
        if LCategory = '' then
        begin
          if Result = 0 then
            System.Writeln(Format('real interactions: first difference at line %d: [%s] [%s]', [LIndex + 1,
              AExpected[LIndex], AActual[LIndex]]));
          Inc(Result);
        end
        else if LCategories.ContainsKey(LCategory) then
          LCategories[LCategory] := LCategories[LCategory] + 1
        else
          LCategories.Add(LCategory, 1);
      end;
    for LPair in LCategories do
    begin
      System.Writeln(Format('real interactions: %d lines %s) with other bits', [LPair.Value, LPair.Key]));
      // the lines are fixed by the data: no more than those measured (2026-12-20, Win32 and Win64)
      LIndex := MaxDifferences(LPair.Key);
      if LPair.Value > LIndex then
        Inc(Result, LPair.Value - LIndex);
    end;
    System.Writeln(Format('real interactions against the adapter: %d and %d lines, %d different out of the program ' +
      'parameters', [AExpected.Count, AActual.Count, Result]));
  finally
    LCategories.Free;
  end;
end;

procedure TTestD3BackendInteractionMarsCity.DovrebbeDisegnareLeInterazioniDelleVisteDellaPartenza;
var
  LBase, LSave, LFolder: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LScenes: ID3RenderScenes;
  LDefs: ID3RenderDefs;
  LPlayer: TD3Entity;
  LEye: TIdVec3;
  LYaw, LSin, LCos: Single;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LBackendView: TD3BackendView;
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LFactory: TD3BackendFactory;
  LImages: TTestD3BackendInteractionImageNames;
  LImagesReference: IInterface;
  LCache: TD3VertexCache;
  LCacheReference: IInterface;
  LShadowCache: TD3ShadowCache;
  LShadowCacheReference: IInterface;
  LShadows: TD3BackendShadowAdapter;
  LShadowsReference: IInterface;
  LAdapter: TD3BackendSceneAdapter;
  LViewImages: ID3BackendImages;
  LLightPass: TD3LightInteractionPass;
  LPasses: TArray<TD3DrawPass>;
  LPass: TD3DrawPass;
  LScales: TD3LightScale.TScales;
  LWriter: TTestD3BackendInteractionScenarioWriter;
  LRunner: TTestD3BackendInteractionScenario;
  LDirect, LScenario, LReplay, LOther: TStringList;
  LStep, LIndex, LLights, LDrawnLights, LLit, LShadowCount: Integer;
  LTypes: string;
  LUnit: Integer;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LFolder := GetEnvironmentVariable(SFolderVariable);
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255interactions' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LDirect := TStringList.Create;
  LScenario := TStringList.Create;
  LReplay := TStringList.Create;
  LOther := TStringList.Create;
  LFactory := nil;
  LAdapter := nil;
  LEngine := nil;
  LWriter := nil;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
    for LIndex := 1 to START_FRAMES do
      LEngine.RunFrame;
    Assert.IsNotNull(LEngine.Game, LOutput.ToString);
    Assert.IsTrue(Supports(LEngine.Game.Game.RenderWorld, ID3RenderScenes, LScenes));
    Assert.IsTrue(Supports(LEngine.Game.Game.RenderWorld, ID3RenderDefs, LDefs));
    LPlayer := LEngine.Game.Game.GetLocalPlayer;
    Assert.IsNotNull(LPlayer, 'player');
    LEye := TIdVec3.Create(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
      LPlayer.GetPhysics.GetOrigin.Z + EYE_HEIGHT);

    // the light loop on the recording device, with the production shadows and interactions
    LRecorder := TTestD3BackendRecorder.Create;
    LRecorderReference := LRecorder;
    LFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(LRecorder), TD3BackendSettings.Create,
      TD3BackendDrawSettings.Create, TTestD3BackendLineLog.Create(LRecorder.Lines), TD3GlConfig.Make(640, 480, 8, 16));
    LImages := TTestD3BackendInteractionImageNames.Create(LFactory);
    LImagesReference := LImages;
    LCache := TD3VertexCache.Create;
    LCacheReference := LCache;
    LShadowCache := TD3ShadowCache.Create;
    LShadowCacheReference := LShadowCache;
    LShadows := TD3BackendShadowAdapter.Create(LShadowCache);
    LShadowsReference := LShadows;
    LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(LEngine.DeclManager, LImages), LDefs,
      LCache, LShadows);
    LViewImages := LFactory.CreateImages(LFactory.CreateImage('_white', TD3TextureType.Texture2D, WHITE_TEXTURE),
      LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE));
    LLightPass := LFactory.CreateLightInteractionPass(LViewImages, LShadowCache, TD3LightPassSettings.Create,
      LFactory.CreateInteractionPass(LViewImages, LImages, LCache, TD3InteractionSettings.Create));
    LWriter := TTestD3BackendInteractionScenarioWriter.Create(LCache, LShadowCache, LImages);

    LDirect.Add('> default');
    LFactory.State.SetDefaultState;
    LDirect.AddStrings(LRecorder.Lines);
    LRecorder.Lines.Clear;
    LLights := 0;
    LDrawnLights := 0;
    LLit := 0;
    LShadowCount := 0;
    LAdapter.BeginFrame;
    for LStep := 0 to NUM_VIEWS - 1 do
    begin
      LYaw := DegToRad(LStep * 360 / NUM_VIEWS);
      LSin := Sin(LYaw);
      LCos := Cos(LYaw);
      LView := Default(TD3RenderView);
      LView.ViewOrigin := LEye;
      LView.InitialViewAreaOrigin := LEye;
      LView.ViewAxis := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
      LView.FovX := 90;
      LView.FovY := 90;
      LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
      LView.ZNear := D3_DEFAULT_ZNEAR;
      LView.Time := LEngine.Game.Game.GetTime;
      LScene := LScenes.RenderScene(LView);
      LBackendView := LAdapter.View(LScene);
      LPasses := nil;
      for LPass in LBackendView.Passes do
        if LPass.Kind in [TD3DrawPassKind.BeginLight, TD3DrawPassKind.StencilShadows, TD3DrawPassKind.Interactions,
          TD3DrawPassKind.TranslucentInteractions] then
        begin
          LPasses := LPasses + [LPass];
          if LPass.Kind = TD3DrawPassKind.BeginLight then
            Inc(LDrawnLights);
        end;
      Inc(LLights, Length(LBackendView.Lights));
      for LIndex := 0 to High(LBackendView.Lights) do
      begin
        Inc(LLit, Length(LBackendView.Lights[LIndex].LocalInteractions) +
          Length(LBackendView.Lights[LIndex].GlobalInteractions) +
          Length(LBackendView.Lights[LIndex].TranslucentInteractions));
        Inc(LShadowCount, Length(LBackendView.Lights[LIndex].Shadows.GlobalShadows) +
          Length(LBackendView.Lights[LIndex].Shadows.LocalShadows));
      end;

      // as RB_STD_DrawView leaves the backend before the light loop
      LDirect.Add('> draw');
      LFactory.ViewState.View := LBackendView;
      LScales := TD3LightScale.Determine(LBackendView, LIGHT_SCALE, D3_ARB2_MAX_LIGHT);
      LFactory.ViewState.LightScale := LScales.LightScale;
      LFactory.ViewState.OverBright := LScales.OverBright;
      LFactory.ViewState.CurrentSpace := D3_NO_SPACE;
      LFactory.ViewState.CurrentScissor := LBackendView.Scissor;
      LFactory.ViewState.DepthFunc := GLS_DEPTHFUNC_EQUAL;
      LFactory.State.SetMirrorView(LBackendView.IsMirror);
      LLightPass.Draw(LBackendView, LPasses);
      LDirect.AddStrings(LRecorder.Lines);
      LRecorder.Lines.Clear;
      LWriter.AddView(LBackendView);
    end;
    LDirect.Add('> dump');
    LTypes := '';
    for LUnit := 0 to MAX_MULTITEXTURE_UNITS - 1 do
    begin
      if LUnit > 0 then
        LTypes := LTypes + ',';
      LTypes := LTypes + IntToStr(Ord(LFactory.State.TextureType(LUnit)));
    end;
    LDirect.Add(Format('STATE tmu=%d bits=%.8X types=%s', [LFactory.State.CurrentTextureUnit,
      LFactory.State.StateBits, LTypes]));

    // the same views as a scenario of the interactions (while the vertexes are in the caches), replayed by the runner
    LScenario.Add('# mars_city1: the light loops of the eight views of the render summary after 100 frames, written by ' +
      'TTestD3BackendInteractionMarsCity (commercial data: never in the repository)');
    LWriter.WriteTo(LScenario, SConfig);
    LRunner := TTestD3BackendInteractionScenario.Create(LReplay);
    try
      LRunner.ExecuteScenario(LScenario);
    finally
      LRunner.Free;
    end;
    System.Writeln(Format('mars_city1 interactions: %d views, %d lights (%d in the light loop), %d lit surfaces, %d ' +
      'shadows (%d left out by the shadow adapter), %d vertex lines in the scenario, %d GL lines', [NUM_VIEWS, LLights,
      LDrawnLights, LLit, LShadowCount, LShadows.Skipped, LWriter.VertexLines, LDirect.Count]));
    Assert.IsTrue(LDrawnLights > 0, 'luci nel ciclo');
    Assert.IsTrue(LShadowCount > 0, 'ombre nelle viste');
    Assert.AreEqual(0, CompareLines(LReplay, LDirect, 'interactions of the adapter against the scenario'));

    if LFolder = '' then
      Exit;
    ForceDirectories(LFolder);
    LScenario.SaveToFile(TPath.Combine(LFolder, SScenario), TEncoding.ASCII);
    LDirect.SaveToFile(TPath.Combine(LFolder, SDelphiLines), TEncoding.ASCII);
    if TFile.Exists(TPath.Combine(LFolder, SGolden)) then
    begin
      LOther.LoadFromFile(TPath.Combine(LFolder, SGolden));
      System.Writeln(Format('mars_city1 interactions: the answer of the C++ found in %s', [LFolder]));
      Assert.AreEqual(0, CompareInteractionLines(LOther, LDirect));
    end;
  finally
    // everything that holds a surface, a material or a declaration of the engine goes before the engine
    LScene := Default(TD3SceneResult);
    LBackendView := Default(TD3BackendView);
    LWriter.Free;
    LViewImages := nil;
    LAdapter.Free;
    LFactory.Free;
    LScenes := nil;
    LDefs := nil;
    LEngine.Free;
    LOther.Free;
    LReplay.Free;
    LScenario.Free;
    LDirect.Free;
    LOutput.Free;
    if TDirectory.Exists(LSave) then
      TDirectory.Delete(LSave, True);
  end;
end;

end.
