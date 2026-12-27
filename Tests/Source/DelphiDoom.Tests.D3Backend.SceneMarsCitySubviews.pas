{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the subviews and the copies of    }
{  mars_city1                                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 (the real data, read only  }
{  if they are there: DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3), 100     }
{  frames, then the eight views of the render summary from the eye of the      }
{  player (22 post process surfaces: the real copy of _currentRender) and      }
{  views of the washroom mirror (textures/washroom/mirror, sort subview: the   }
{  view in the mirror is drawn before the view, with its clip plane and its    }
{  scissor) go through TD3BackendSceneAdapter and TD3Backend with the real     }
{  shader passes on TD3GlImage (slice 8). The commands are written as a        }
{  scenario of harness_subviews.cpp and replayed by TTestD3BackendScenario.    }
{                                                                              }
{  With DD_D3SUBVIEWS_FOLDER=<folder> (outside the repository: the files have  }
{  the commercial data) the scenario is written there;                         }
{  Build-Harness-Subviews.ps1 -NoBuild -External <folder> writes the golden of }
{  the real backend and the test compares it at its next run.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SceneMarsCitySubviews;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Backend')]
  [Category('RealData')]
  TTestD3BackendSceneMarsCitySubviews = class
  strict private
    class function Base: string; static;
    class function CompareLines(const AExpected, AActual: TStrings; const AWhat: string): Integer; static;
    class function CompareRealLines(const AExpected, AActual: TStrings): Integer; static;
  public
    /// <summary>
    ///   The views of the start and of the washroom mirror of mars_city1 with the real copies, from the adapter to
    ///   the backend, and the comparison with the real C++ when its answer is in the folder
    /// </summary>
    [Test]
    procedure DovrebbeDisegnareLoSpecchioEIlPostProcessDellOriginale;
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
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.DynamicStageImages.Intf,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.VariableStageImages,
  DelphiDoom.D3Backend.ShaderPassImages,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.GlImage,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.D3Backend.DeclMaterials,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeWindow,
  DelphiDoom.Tests.D3Backend.FakeShadowAdapter,
  DelphiDoom.Tests.D3Backend.FakeImageNumbers,
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers,
  DelphiDoom.Tests.D3Backend.ScenarioWriter,
  DelphiDoom.Tests.D3Backend.BackendScenario;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SFolderVariable = 'DD_D3SUBVIEWS_FOLDER';
  SScenario = 'mars_city1_subviews.scn';
  SGolden = 'mars_city1_subviews.golden.txt';
  SDelphiLines = 'mars_city1_subviews.delphi.txt';
  SConfig = 'config units=8 imageunits=16 width=640 height=480 stencil=8';
  // the images whose texture the backend writes: the texture names 1, 2, 3, 4 of the recording device, in this order
  COPY_IMAGE_NAMES: array[0..3] of AnsiString = ('_currentRender', '_scratch', '_scratch2', '_cinematic');
  // as R_RGBA8Image leaves them
  COPY_IMAGE_SIZE = 16;
  WHITE_TEXTURE = 5;
  ALPHA_NOTCH_TEXTURE = 6;
  FOG_TEXTURE = 10;
  FOG_ENTER_TEXTURE = 11;
  DEFAULT_TEXTURE = 12;
  BLACK_TEXTURE = 13;
  START_FRAMES = 100;
  NUM_VIEWS = 8;
  EYE_HEIGHT = 68;
  // textures/washroom/mirror of mars_city1.proc: x -2647.5, y -1162 .. -1066, z 201 .. 257, facing +x; three eyes in
  // front of it, looking at it
  MIRROR_VIEWS: array[0..2, 0..3] of Single = ((-2560, -1114, 229, 180), (-2580, -1150, 229, 165),
    (-2590, -1080, 235, 200));
  // the lines of the eye in the space of an entity and of the planes of the fog, where the x87 of Delphi and bcc32c
  // differ in the last bits (slice 6): measured on these views 27 and 31 lines (Win32), the data are fixed
  SLocalEye = 'glProgramEnvParameter4fvARB($8620,5,';
  SFogPlane = 'glTexGenfv($2000,$2501,';
  MAX_LOCAL_EYES = 27;
  MAX_FOG_PLANES = 31;

{ TTestD3BackendSceneMarsCitySubviews }

class function TTestD3BackendSceneMarsCitySubviews.Base: string;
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

class function TTestD3BackendSceneMarsCitySubviews.CompareLines(const AExpected, AActual: TStrings;
  const AWhat: string): Integer;
var
  LIndex: Integer;
begin
  Result := Abs(AExpected.Count - AActual.Count);
  for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
    if AExpected[LIndex] <> AActual[LIndex] then
    begin
      if Result = 0 then
        System.Writeln(Format('%s: first difference at line %d: [%s] [%s]', [AWhat, LIndex + 1, AExpected[LIndex],
          AActual[LIndex]]));
      Inc(Result);
    end;
end;

class function TTestD3BackendSceneMarsCitySubviews.CompareRealLines(const AExpected, AActual: TStrings): Integer;
var
  LIndex, LEyes, LPlanes: Integer;
begin
  Result := Abs(AExpected.Count - AActual.Count);
  LEyes := 0;
  LPlanes := 0;
  for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
    if AExpected[LIndex] <> AActual[LIndex] then
      if AExpected[LIndex].StartsWith(SLocalEye) and AActual[LIndex].StartsWith(SLocalEye) then
        Inc(LEyes)
      else if AExpected[LIndex].StartsWith(SFogPlane) and AActual[LIndex].StartsWith(SFogPlane) then
        Inc(LPlanes)
      else
      begin
        if Result = 0 then
          System.Writeln(Format('real subviews: first difference at line %d: [%s] [%s]', [LIndex + 1,
            AExpected[LIndex], AActual[LIndex]]));
        Inc(Result);
      end;
  System.Writeln(Format('real subviews against the adapter: %d and %d lines, %d different, %d eyes in local space ' +
    'and %d fog planes with other bits', [AExpected.Count, AActual.Count, Result, LEyes, LPlanes]));
  if LEyes > MAX_LOCAL_EYES then
    Inc(Result, LEyes - MAX_LOCAL_EYES);
  if LPlanes > MAX_FOG_PLANES then
    Inc(Result, LPlanes - MAX_FOG_PLANES);
end;

procedure TTestD3BackendSceneMarsCitySubviews.DovrebbeDisegnareLoSpecchioEIlPostProcessDellOriginale;
var
  LBase, LSave, LFolder: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LScenes: ID3RenderScenes;
  LDefs: ID3RenderDefs;
  LPlayer: TD3Entity;
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LDevice: ID3GlDevice;
  LFactory: TD3BackendFactory;
  LImages: TTestD3BackendImageNumbers;
  LImagesReference: IInterface;
  LCache: TD3VertexCache;
  LCacheReference: IInterface;
  LShadows: TTestD3BackendShadowAdapter;
  LShadowsReference: IInterface;
  LDynamicSettings: TD3DynamicImageSettings;
  LDynamicSettingsReference: IInterface;
  LCopyImages: array[0..3] of ID3BackendCopyImage;
  LGlImage: TD3GlImage;
  LPixels: TBytes;
  LDynamicStages: ID3BackendDynamicStageImages;
  LPrograms: ID3BackendProgramNumbers;
  LViewImages: ID3BackendImages;
  LPasses: ID3BackendViewPasses;
  LAdapter: TD3BackendSceneAdapter;
  LBackend: TD3Backend;
  LCommands: TList<TD3BackendCommand>;
  LCommand: TD3BackendCommand;
  LDirect, LScenario, LReplay, LImageLines, LOther: TStringList;
  LWriter: TTestD3BackendScenarioWriter;
  LRunner: TTestD3BackendScenario;
  LLines: TStrings;
  LStep, LIndex, LViews, LMirrorViews, LCopies, LPostProcess: Integer;
  LEye: TIdVec3;
  LYaw, LSin, LCos: Single;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LBackendView: TD3BackendView;
  LConfig: TD3ImageConfig;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LFolder := GetEnvironmentVariable(SFolderVariable);
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255subviews' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LCommands := TList<TD3BackendCommand>.Create;
  LDirect := TStringList.Create;
  LScenario := TStringList.Create;
  LReplay := TStringList.Create;
  LImageLines := TStringList.Create;
  LOther := TStringList.Create;
  LFactory := nil;
  LAdapter := nil;
  LEngine := nil;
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

    // the backend on the recording device with the real copies, as the scenario runner makes it in its subview mode
    LRecorder := TTestD3BackendRecorder.Create;
    LRecorderReference := LRecorder;
    LDevice := TD3RecordingGlDevice.Create(LRecorder);
    LFactory := TD3BackendFactory.Create(LDevice, TD3BackendSettings.Create, TD3BackendDrawSettings.Create,
      TTestD3BackendLineLog.Create(LRecorder.Lines), TD3GlConfig.Make(640, 480, 8, 16));
    LImages := TTestD3BackendImageNumbers.Create(LFactory);
    LImagesReference := LImages;
    LCache := TD3VertexCache.Create;
    LCacheReference := LCache;
    LShadows := TTestD3BackendShadowAdapter.Create;
    LShadowsReference := LShadows;
    LDynamicSettings := TD3DynamicImageSettings.Create;
    LDynamicSettingsReference := LDynamicSettings;
    LConfig := TD3ImageConfig.Make;
    SetLength(LPixels, COPY_IMAGE_SIZE * COPY_IMAGE_SIZE * 4);
    for LIndex := 0 to High(COPY_IMAGE_NAMES) do
    begin
      LGlImage := TD3GlImage.Create(LDevice, LFactory.State, TD3ImageSettings.Create,
        TTestD3BackendLineLog.Create(LRecorder.Lines), LConfig, COPY_IMAGE_NAMES[LIndex], nil);
      LCopyImages[LIndex] := LGlImage;
      LGlImage.GenerateImage(LPixels, COPY_IMAGE_SIZE, COPY_IMAGE_SIZE, TMaterialTextureFilter.Default, False,
        TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.HighQuality);
      LImageLines.Add(Format('glimage %s %d %d', [string(COPY_IMAGE_NAMES[LIndex]), COPY_IMAGE_SIZE,
        COPY_IMAGE_SIZE]));
    end;
    LRecorder.Lines.Clear;
    LDynamicStages := TD3DynamicStageImages.Create(LCopyImages[1], LCopyImages[2]);
    LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(LEngine.DeclManager, LImages), LDefs,
      LCache, LShadows, LDynamicStages);
    LPrograms := TTestD3BackendProgramNumbers.Create;
    LLines := LRecorder.Lines;
    LViewImages := LFactory.CreateImages(LFactory.CreateImage('_white', TD3TextureType.Texture2D, WHITE_TEXTURE),
      LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE));
    LPasses := LFactory.CreateViewPasses(LViewImages, LCache, TD3ShaderPassImages.Create(LCopyImages[1],
      LCopyImages[2], LFactory.CreateImage('_fog', TD3TextureType.Texture2D, FOG_TEXTURE),
      LFactory.CreateImage('_fogEnter', TD3TextureType.Texture2D, FOG_ENTER_TEXTURE), LCopyImages[0],
      LDynamicSettings), LPrograms, TD3ShaderPassSettings.Create,
      procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
      begin
        LLines.Add('PASS RB_ARB2_DrawInteractions');
      end,
      LDynamicSettings, TD3VariableStageImages.Create(LDynamicStages, nil, LFactory.CreateImage('_default',
      TD3TextureType.Texture2D, DEFAULT_TEXTURE), LFactory.CreateImage('_black', TD3TextureType.Texture2D,
      BLACK_TEXTURE), LCopyImages[3]));
    LBackend := LFactory.CreateBackend(LViewImages, LCache, LPasses, TTestD3BackendWindow.Create(LRecorder.Lines),
      LDynamicSettings);

    // the eight views of the start, then the three views of the washroom mirror
    LCommands.Add(TD3BackendCommand.MakeSetBuffer($0405, 1));
    LViews := 0;
    LMirrorViews := 0;
    LCopies := 0;
    LPostProcess := 0;
    LAdapter.BeginFrame;
    for LStep := 0 to NUM_VIEWS + Length(MIRROR_VIEWS) - 1 do
    begin
      if LStep < NUM_VIEWS then
      begin
        LEye := TIdVec3.Create(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
          LPlayer.GetPhysics.GetOrigin.Z + EYE_HEIGHT);
        LYaw := DegToRad(LStep * 360 / NUM_VIEWS);
      end
      else
      begin
        LEye := TIdVec3.Create(MIRROR_VIEWS[LStep - NUM_VIEWS, 0], MIRROR_VIEWS[LStep - NUM_VIEWS, 1],
          MIRROR_VIEWS[LStep - NUM_VIEWS, 2]);
        LYaw := DegToRad(MIRROR_VIEWS[LStep - NUM_VIEWS, 3]);
      end;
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
      for LCommand in LAdapter.Commands(LScene) do
      begin
        if LCommand.Kind = TD3BackendCommandKind.CopyRender then
          Inc(LCopies)
        else if LCommand.View.IsMirror then
          Inc(LMirrorViews);
        Inc(LViews);
        LCommands.Add(LCommand);
      end;
      LBackendView := LCommands.Last.View;
      for LIndex := 0 to High(LBackendView.DrawSurfs) do
        if LBackendView.DrawSurfs[LIndex].Material.Sort >= SS_POST_PROCESS then
          Inc(LPostProcess);
    end;
    LCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers));
    System.Writeln(Format('mars_city1 subviews: %d commands of views, %d views in a mirror, %d copies of a stage, ' +
      '%d post process surfaces', [LViews, LMirrorViews, LCopies, LPostProcess]));
    // the data say what there is: the washroom mirror is a surface subview (no stage to copy)
    Assert.IsTrue(LMirrorViews > 0, 'no view in the washroom mirror');
    Assert.AreEqual(0, LCopies, 'a copy of a stage (mars_city1 has none)');

    LDirect.Add('> execute');
    LBackend.ExecuteCommands(LCommands.ToArray);
    LDirect.AddStrings(LRecorder.Lines);
    LRecorder.Lines.Clear;

    // the same commands as a scenario of harness_subviews.cpp, replayed by the runner in its subview mode
    LWriter := TTestD3BackendScenarioWriter.Create(LCache, LPrograms);
    try
      LWriter.AddCommands(LCommands.ToArray);
      LImageLines.Insert(0, Format('image _white 1 %d', [WHITE_TEXTURE]));
      LImageLines.Insert(1, Format('image _alphaNotch 1 %d', [ALPHA_NOTCH_TEXTURE]));
      LImageLines.Add(Format('image _fog 1 %d', [FOG_TEXTURE]));
      LImageLines.Add(Format('image _fogEnter 1 %d', [FOG_ENTER_TEXTURE]));
      LImageLines.Add(Format('image _default 1 %d', [DEFAULT_TEXTURE]));
      LImageLines.Add(Format('image _black 1 %d', [BLACK_TEXTURE]));
      LImageLines.AddStrings(LImages.Lines);
      LScenario.Add('# mars_city1: the start and the washroom mirror with the real copies, written by ' +
        'TTestD3BackendSceneMarsCitySubviews (commercial data: never in the repository)');
      LWriter.WriteTo(LScenario, SConfig, LImageLines);
    finally
      LWriter.Free;
    end;
    // the scenario ends with execute and dump: the dump is not in the direct lines
    LScenario.Delete(LScenario.Count - 1);
    LRunner := TTestD3BackendScenario.Create(LReplay, True, True);
    try
      LRunner.ExecuteScenario(LScenario);
    finally
      LRunner.Free;
    end;
    System.Writeln(Format('mars_city1 subviews: %d GL lines', [LDirect.Count]));
    Assert.AreEqual(0, CompareLines(LReplay, LDirect, 'subviews of the adapter against the scenario'));

    if LFolder = '' then
      Exit;
    ForceDirectories(LFolder);
    LScenario.SaveToFile(TPath.Combine(LFolder, SScenario), TEncoding.ASCII);
    LDirect.SaveToFile(TPath.Combine(LFolder, SDelphiLines), TEncoding.ASCII);
    if TFile.Exists(TPath.Combine(LFolder, SGolden)) then
    begin
      LOther.LoadFromFile(TPath.Combine(LFolder, SGolden));
      System.Writeln(Format('mars_city1 subviews: the answer of the C++ found in %s', [LFolder]));
      Assert.AreEqual(0, CompareRealLines(LOther, LDirect));
    end;
  finally
    LScene := Default(TD3SceneResult);
    LBackendView := Default(TD3BackendView);
    LCommand := Default(TD3BackendCommand);
    LCommands.Clear;
    LPasses := nil;
    LViewImages := nil;
    LDynamicStages := nil;
    for LIndex := 0 to High(LCopyImages) do
      LCopyImages[LIndex] := nil;
    LPrograms := nil;
    LAdapter.Free;
    LFactory.Free;
    LScenes := nil;
    LDefs := nil;
    LEngine.Free;
    LOther.Free;
    LImageLines.Free;
    LReplay.Free;
    LScenario.Free;
    LDirect.Free;
    LCommands.Free;
    LOutput.Free;
    if TDirectory.Exists(LSave) then
      TDirectory.Delete(LSave, True);
  end;
end;

end.
