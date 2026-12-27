{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the scene adapter of the Doom 3 backend - mars_city1   }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 (the real data, read only  }
{  if they are there: DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3), 100     }
{  frames, then the eight views of the render summary from the eye of the      }
{  player go through TD3BackendSceneAdapter (entities, lights, particles,      }
{  decals) and TD3Backend with the recording device. The commands are written  }
{  as a scenario of the parity harness of the backend and replayed by          }
{  TTestD3BackendScenario: the two runs must give the same lines (the scenario }
{  carries everything the backend reads).                                      }
{                                                                              }
{  With DD_D3BACKEND_SCENE_FOLDER=<folder> (outside the repository: the files  }
{  have the commercial data) the test writes there the scenario, the .proc,    }
{  the flags of the materials, the inputs of the spaces and what the Delphi    }
{  side made of them (the whole vertexes of the _areaN surfaces, the view and  }
{  space matrices). Build-Harness-Backend.ps1 -NoBuild -External <folder>      }
{  writes the golden of the real backend, Build-Harness-BackendScene.ps1       }
{  -External <folder> the vertexes and matrices of the real C++; the test      }
{  compares them at its next run.                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SceneMarsCity;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.D3Render.Types,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  [TestFixture]
  [Category('D3Backend')]
  [Category('RealData')]
  TTestD3BackendSceneMarsCity = class
  strict private
    class function Base: string; static;
    class function CompareLines(const AExpected, AActual: TStrings; const AWhat: string): Integer; static;
    class function CompareShaderLines(const AExpected, AActual: TStrings): Integer; static;
    class function CompareVertexLines(const AExpected, AActual: TStrings): Integer; static;
    class function CompareSpaceLines(const AExpected, AActual: TStrings): Integer; static;
    class procedure DumpProcVertexes(const AScenes: ID3RenderScenes; const ALines: TStrings); static;
    class procedure RunShaderPasses(const AEngine: TObject; const AScenes: ID3RenderScenes; const ADefs: ID3RenderDefs;
      const AEye: TIdVec3); static;
  public
    /// <summary>
    ///   The views of the start of mars_city1 with entities and lights, from the adapter to the backend, and the
    ///   comparisons with the real C++ when its answers are in the folder
    /// </summary>
    [Test]
    procedure DovrebbeDisegnareLeVisteDellaPartenzaConEntitaELuci;
  end;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Math,
  System.Zip,
  System.Generics.Collections,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Material.Intf,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.ParticleModel.Intf,
  DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.D3Backend.DeclMaterials,
  DelphiDoom.D3Backend.DrawVertConverter,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeViewPasses,
  DelphiDoom.Tests.D3Backend.FakeWindow,
  DelphiDoom.Tests.D3Backend.FakeShadowAdapter,
  DelphiDoom.Tests.D3Backend.FakeImageNumbers,
  DelphiDoom.Tests.D3Backend.ScenarioWriter,
  DelphiDoom.Tests.D3Backend.BackendScenario,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.Tests.D3Backend.FakeShaderPassImages,
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SProc = 'maps/game/mars_city1.proc';
  SFolderVariable = 'DD_D3BACKEND_SCENE_FOLDER';
  SScenario = 'mars_city1_scene.scn';
  SGolden = 'mars_city1_scene.golden.txt';
  SDelphiLines = 'mars_city1_scene.delphi.txt';
  SProcFile = 'mars_city1.proc';
  SMaterialsFile = 'materials.txt';
  SSpacesIn = 'spaces.in.txt';
  SSpacesDelphi = 'spaces.delphi.txt';
  SSpacesCpp = 'spaces.cpp.txt';
  SVertexesDelphi = 'proc_vertexes.delphi.txt';
  SVertexesCpp = 'proc_vertexes.cpp.txt';
  SConfig = 'config units=8 imageunits=16 width=640 height=480 stencil=8';
  // slice 6: the shader passes of the same views, with DD_D3SHADERPASSES_FOLDER (a folder of its own: the harness of
  // the shader passes runs every scenario of its folder)
  SShaderFolderVariable = 'DD_D3SHADERPASSES_FOLDER';
  SShaderScenario = 'mars_city1_shaderpasses.scn';
  SShaderGolden = 'mars_city1_shaderpasses.golden.txt';
  SShaderDelphiLines = 'mars_city1_shaderpasses.delphi.txt';
  // the images of globalImages of the shader passes (texnum) and the upload size of _currentRender for 640x480
  SHADER_IMAGE_NAMES: array[0..4] of AnsiString = ('_currentRender', '_scratch', '_scratch2', '_fog', '_fogEnter');
  FIRST_SHADER_TEXTURE = 7;
  CURRENT_RENDER_WIDTH = 1024;
  CURRENT_RENDER_HEIGHT = 512;
  // the origin of light_5610 (fogs/basicfog, radius 18 20 38) of mars_city1.map, and the views from it
  FOG_EYE_X = -2401;
  FOG_EYE_Y = -2680;
  FOG_EYE_Z = 254;
  FOG_EYE_DISTANCE = 120;
  FOG_VIEWS = 4;
  // the player is spawned and the scripts of the start have run (as the tests of D3Game)
  START_FRAMES = 100;
  // the render summary of Doom3 -headless: eight views, fov 90, 640x480, the eye of the player
  NUM_VIEWS = 8;
  EYE_HEIGHT = 68;
  WHITE_TEXTURE = 5;
  ALPHA_NOTCH_TEXTURE = 6;
  // the tangents of the C++ are x87 sums: the last bits may differ (as the parity of R_DeriveTangents)
  TANGENT_ULPS = 4;
  TANGENT_ABSOLUTE = 1E-6;
  // four ULP of a float of 4096 (the products of the translations of the views of mars_city1)
  SPACE_TOLERANCE = 4 / 2048;

function Bits(const AValue: Single): string;
begin
  Result := TTestD3BackendScenarioWriter.Bits(AValue);
end;

function MatrixText(const AMatrix: TD3Matrix4): string;
begin
  Result := TTestD3BackendScenarioWriter.MatrixText(AMatrix);
end;

function AxisText(const AOrigin: TIdVec3; const AAxis: TIdMat3): string;
var
  LRow: Integer;
begin
  Result := Bits(AOrigin.X) + ' ' + Bits(AOrigin.Y) + ' ' + Bits(AOrigin.Z);
  for LRow := 0 to 2 do
    Result := Result + ' ' + Bits(AAxis.Rows[LRow].X) + ' ' + Bits(AAxis.Rows[LRow].Y) + ' ' + Bits(AAxis.Rows[LRow].Z);
end;

{ TTestD3BackendSceneMarsCity }

class function TTestD3BackendSceneMarsCity.Base: string;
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

class function TTestD3BackendSceneMarsCity.CompareLines(const AExpected, AActual: TStrings;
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

class function TTestD3BackendSceneMarsCity.CompareShaderLines(const AExpected, AActual: TStrings): Integer;
const
  // PP 5 of RB_SetProgramEnvironmentSpace (the eye in the space of an entity) and the S plane of RB_T_BasicFog (the
  // falloff plane of the view in the space of a surface): sums of products of the size of the coordinates of mars_city1
  // (thousands), where the x87 of Delphi and the code of bcc32c differ in the last bits (measured with a print: the
  // distance of the plane by 1 to 3 ULP, the eye by up to 2.4E-5). The lines are fixed by the data: no more than these
  SLocalEye = 'glProgramEnvParameter4fvARB($8620,5,';
  SFogPlane = 'glTexGenfv($2000,$2501,';
  MAX_LOCAL_EYES = 34;
  MAX_FOG_PLANES = 11;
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
          System.Writeln(Format('real shader passes: first difference at line %d: [%s] [%s]', [LIndex + 1,
            AExpected[LIndex], AActual[LIndex]]));
        Inc(Result);
      end;
  System.Writeln(Format('real shader passes against the adapter: %d and %d lines, %d different, %d eyes in local ' +
    'space and %d fog planes with other bits', [AExpected.Count, AActual.Count, Result, LEyes, LPlanes]));
  if LEyes > MAX_LOCAL_EYES then
    Inc(Result, LEyes - MAX_LOCAL_EYES);
  if LPlanes > MAX_FOG_PLANES then
    Inc(Result, LPlanes - MAX_FOG_PLANES);
end;

class function TTestD3BackendSceneMarsCity.CompareVertexLines(const AExpected, AActual: TStrings): Integer;
var
  LIndex, LField, LUlps, LMaxUlps: Integer;
  LExpected, LActual: TArray<string>;
  LA, LB: Cardinal;
  LFloatA, LFloatB: Single;
  LDifferent: Boolean;
begin
  // the C++ writes the floats without '#': the fields are compared as bits; tangents (fields 9..14) within the
  // tolerance, every other field exact
  Result := 0;
  LMaxUlps := 0;
  for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
  begin
    if AExpected[LIndex] = AActual[LIndex] then
      Continue;
    LExpected := AExpected[LIndex].Split([' ']);
    LActual := AActual[LIndex].Split([' ']);
    LDifferent := (Length(LExpected) <> Length(LActual)) or (LExpected[0] <> 'v');
    if not LDifferent then
      for LField := 1 to High(LExpected) do
      begin
        if LExpected[LField] = LActual[LField] then
          Continue;
        if (LField < 9) or (LField > 14) then
        begin
          LDifferent := True;
          Break;
        end;
        LA := Cardinal(StrToInt64('$' + LExpected[LField]));
        LB := Cardinal(StrToInt64('$' + LActual[LField]));
        LFloatA := PSingle(@LA)^;
        LFloatB := PSingle(@LB)^;
        LUlps := Abs(Int64(LA) - Int64(LB));
        if (LA xor LB) and $80000000 <> 0 then
          LUlps := MaxInt;
        if Abs(LFloatA - LFloatB) > TANGENT_ABSOLUTE then
          if LUlps > TANGENT_ULPS then
          begin
            LDifferent := True;
            Break;
          end;
        if (LUlps < MaxInt) and (LUlps > LMaxUlps) then
          LMaxUlps := LUlps;
      end;
    if LDifferent then
    begin
      if Result = 0 then
        System.Writeln(Format('vertexes: first difference at line %d: [%s] [%s]', [LIndex + 1, AExpected[LIndex],
          AActual[LIndex]]));
      Inc(Result);
    end;
  end;
  Inc(Result, Abs(AExpected.Count - AActual.Count));
  System.Writeln(Format('vertexes: %d and %d lines, %d different, largest tangent difference %d ULP', [AExpected.Count,
    AActual.Count, Result, LMaxUlps]));
end;

class function TTestD3BackendSceneMarsCity.CompareSpaceLines(const AExpected, AActual: TStrings): Integer;
var
  LIndex, LField, LFirstModelView, LInexact: Integer;
  LExpected, LActual: TArray<string>;
  LA, LB: Cardinal;
  LDifference, LMax: Double;
  LDifferent: Boolean;
begin
  // the model matrices exact; the view matrix and the model view matrices within SPACE_TOLERANCE (the translation of
  // a view not aligned to the axes cancels products of thousands: bcc32c rounds the first one to a float)
  Result := 0;
  LInexact := 0;
  LMax := 0;
  for LIndex := 0 to Min(AExpected.Count, AActual.Count) - 1 do
  begin
    if AExpected[LIndex] = AActual[LIndex] then
      Continue;
    LExpected := AExpected[LIndex].Split([' ']);
    LActual := AActual[LIndex].Split([' ']);
    LDifferent := (Length(LExpected) <> Length(LActual)) or (LExpected[0] <> LActual[0]);
    if LExpected[0] = 'view' then
      LFirstModelView := 1
    else
      LFirstModelView := 18;
    if not LDifferent then
      for LField := 1 to High(LExpected) do
      begin
        if LExpected[LField] = LActual[LField] then
          Continue;
        if LField < LFirstModelView then
        begin
          LDifferent := True;
          Break;
        end;
        LA := Cardinal(StrToInt64('$' + LExpected[LField]));
        LB := Cardinal(StrToInt64('$' + LActual[LField]));
        LDifference := Abs(Double(PSingle(@LA)^) - PSingle(@LB)^);
        if LDifference > LMax then
          LMax := LDifference;
        if LDifference > SPACE_TOLERANCE then
        begin
          LDifferent := True;
          Break;
        end;
      end;
    if LDifferent then
    begin
      if Result = 0 then
        System.Writeln(Format('spaces: first difference at line %d: [%s] [%s]', [LIndex + 1, AExpected[LIndex],
          AActual[LIndex]]));
      Inc(Result);
    end
    else
      Inc(LInexact);
  end;
  Inc(Result, Abs(AExpected.Count - AActual.Count));
  System.Writeln(Format('spaces: %d and %d lines, %d different, %d within the tolerance (largest %g)',
    [AExpected.Count, AActual.Count, Result, LInexact, LMax]));
end;

class procedure TTestD3BackendSceneMarsCity.DumpProcVertexes(const AScenes: ID3RenderScenes; const ALines: TStrings);
var
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTriangles: ID3TriSurface;
  LVerts: TArray<TD3DrawVert>;
  LVertex: TD3DrawVert;
  LWhole: Boolean;
  LArea, LIndex, LValue: Integer;
  LText: TStringBuilder;
begin
  LText := TStringBuilder.Create;
  try
    LArea := 0;
    LModel := AScenes.FindProcModel(AnsiString('_area' + IntToStr(LArea)));
    while Assigned(LModel) do
    begin
      Assert.IsTrue(Supports(LModel, ID3RenderModelSurfaces, LSurfaces));
      Assert.IsTrue(Supports(LModel, ID3RenderModelGeometry, LGeometry));
      for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
      begin
        LTriangles := LGeometry.SurfaceGeometry(LIndex);
        Assert.IsNotNull(LTriangles);
        // the path of the adapter: the vertexes of the cache
        LVerts := TD3DrawVertConverter.FromSurface(LTriangles, LWhole);
        Assert.IsTrue(LWhole, 'a surface of the .proc has its whole vertexes');
        ALines.Add(Format('surf %s %d %s %d %d', [string(LModel.Name), LIndex,
          string(LSurfaces.Surface(LIndex).MaterialName), Length(LVerts), LTriangles.NumIndexes]));
        LText.Clear;
        LText.Append('idx');
        for LValue in LTriangles.Indexes do
          LText.Append(' ').Append(LValue);
        ALines.Add(LText.ToString);
        for LVertex in LVerts do
          ALines.Add(Format('v %s %s %s %s %s %s %s %s %s %s %s %s %s %s %.2X%.2X%.2X%.2X', [Bits(LVertex.Xyz[0]),
            Bits(LVertex.Xyz[1]), Bits(LVertex.Xyz[2]), Bits(LVertex.St[0]), Bits(LVertex.St[1]),
            Bits(LVertex.Normal[0]), Bits(LVertex.Normal[1]), Bits(LVertex.Normal[2]), Bits(LVertex.Tangents[0, 0]),
            Bits(LVertex.Tangents[0, 1]), Bits(LVertex.Tangents[0, 2]), Bits(LVertex.Tangents[1, 0]),
            Bits(LVertex.Tangents[1, 1]), Bits(LVertex.Tangents[1, 2]), LVertex.Color[0], LVertex.Color[1],
            LVertex.Color[2], LVertex.Color[3]]).Replace('#', ''));
      end;
      Inc(LArea);
      LModel := AScenes.FindProcModel(AnsiString('_area' + IntToStr(LArea)));
    end;
  finally
    LText.Free;
  end;
end;

class procedure TTestD3BackendSceneMarsCity.RunShaderPasses(const AEngine: TObject; const AScenes: ID3RenderScenes;
  const ADefs: ID3RenderDefs; const AEye: TIdVec3);
var
  LEngine: TD3Engine;
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LFactory: TD3BackendFactory;
  LImages: TTestD3BackendImageNumbers;
  LImagesReference: IInterface;
  LCache: TD3VertexCache;
  LCacheReference: IInterface;
  LShadows: TTestD3BackendShadowAdapter;
  LShadowsReference: IInterface;
  LAdapter: TD3BackendSceneAdapter;
  LBackend: TD3Backend;
  LShaderImages: TTestD3BackendShaderPassImages;
  LShaderImagesReference: IInterface;
  LNamedImages: TDictionary<AnsiString, ID3BackendImage>;
  LPrograms: ID3BackendProgramNumbers;
  LPasses: ID3BackendViewPasses;
  LViewImages: ID3BackendImages;
  LCommands: TList<TD3BackendCommand>;
  LCommand: TD3BackendCommand;
  LDirect, LScenario, LReplay, LImageLines, LOther: TStringList;
  LWriter: TTestD3BackendScenarioWriter;
  LRunner: TTestD3BackendScenario;
  LStep, LIndex, LSkies, LPostProcess, LCopies, LFogLights, LFogSurfaces: Integer;
  LEyes: array[0..2] of TIdVec3;
  LEye: TIdVec3;
  LYaw, LSin, LCos: Single;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LBackendView: TD3BackendView;
  LLines: TStrings;
  LFolder: string;
begin
  LEngine := AEngine as TD3Engine;
  LFolder := GetEnvironmentVariable(SShaderFolderVariable);
  LCommands := TList<TD3BackendCommand>.Create;
  LNamedImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  LDirect := TStringList.Create;
  LScenario := TStringList.Create;
  LReplay := TStringList.Create;
  LImageLines := TStringList.Create;
  LOther := TStringList.Create;
  LFactory := nil;
  LAdapter := nil;
  try
    // a backend of its own: the images of the materials bind through the GL state of their factory
    LRecorder := TTestD3BackendRecorder.Create;
    LRecorderReference := LRecorder;
    LFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(LRecorder), TD3BackendSettings.Create,
      TD3BackendDrawSettings.Create, TTestD3BackendLineLog.Create(LRecorder.Lines), TD3GlConfig.Make(640, 480, 8, 16));
    LImages := TTestD3BackendImageNumbers.Create(LFactory);
    LImagesReference := LImages;
    LCache := TD3VertexCache.Create;
    LCacheReference := LCache;
    LShadows := TTestD3BackendShadowAdapter.Create;
    LShadowsReference := LShadows;
    LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(LEngine.DeclManager, LImages), ADefs,
      LCache, LShadows);
    for LIndex := 0 to High(SHADER_IMAGE_NAMES) do
    begin
      LNamedImages.Add(SHADER_IMAGE_NAMES[LIndex], LFactory.CreateImage(SHADER_IMAGE_NAMES[LIndex],
        TD3TextureType.Texture2D, FIRST_SHADER_TEXTURE + LIndex));
      LImageLines.Add(Format('image %s 1 %d', [string(SHADER_IMAGE_NAMES[LIndex]), FIRST_SHADER_TEXTURE + LIndex]));
    end;
    LImageLines.Add(Format('upload _currentRender %d %d', [CURRENT_RENDER_WIDTH, CURRENT_RENDER_HEIGHT]));
    LShaderImages := TTestD3BackendShaderPassImages.Create(LRecorder.Lines, LNamedImages);
    LShaderImagesReference := LShaderImages;
    LShaderImages.SetUpload(CURRENT_RENDER_WIDTH, CURRENT_RENDER_HEIGHT);
    LPrograms := TTestD3BackendProgramNumbers.Create;
    LLines := LRecorder.Lines;
    LViewImages := LFactory.CreateImages(LFactory.CreateImage('_white', TD3TextureType.Texture2D, WHITE_TEXTURE),
      LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE));
    LPasses := LFactory.CreateViewPasses(LViewImages, LCache, LShaderImages, LPrograms, TD3ShaderPassSettings.Create,
      procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
      begin
        LLines.Add('PASS RB_ARB2_DrawInteractions');
      end);
    LBackend := LFactory.CreateBackend(LViewImages, LCache, LPasses, TTestD3BackendWindow.Create(LRecorder.Lines));

    // the same eight views as the backend of slice 2, then eight views from the two small fog lights of the map
    // (light_5610 and light_5614, fogs/basicfog): one beside them, one inside the first
    LCommands.Add(TD3BackendCommand.MakeSetBuffer($0405, 1));
    LSkies := 0;
    LPostProcess := 0;
    LCopies := 0;
    LFogLights := 0;
    LFogSurfaces := 0;
    LEyes[0] := AEye;
    LEyes[1] := TIdVec3.Create(FOG_EYE_X, FOG_EYE_Y - FOG_EYE_DISTANCE, FOG_EYE_Z);
    LEyes[2] := TIdVec3.Create(FOG_EYE_X, FOG_EYE_Y, FOG_EYE_Z);
    LAdapter.BeginFrame;
    for LStep := 0 to NUM_VIEWS + 2 * FOG_VIEWS - 1 do
    begin
      if LStep < NUM_VIEWS then
      begin
        LEye := LEyes[0];
        LYaw := DegToRad(LStep * 360 / NUM_VIEWS);
      end
      else
      begin
        LEye := LEyes[1 + (LStep - NUM_VIEWS) div FOG_VIEWS];
        LYaw := DegToRad(((LStep - NUM_VIEWS) mod FOG_VIEWS) * 360 / FOG_VIEWS);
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
      LScene := AScenes.RenderScene(LView);
      for LCommand in LAdapter.Commands(LScene) do
      begin
        if LCommand.Kind = TD3BackendCommandKind.CopyRender then
        begin
          Inc(LCopies);
          Continue;
        end;
        LCommands.Add(LCommand);
      end;
      LBackendView := LCommands.Last.View;
      for LIndex := 0 to High(LBackendView.DrawSurfs) do
      begin
        if LBackendView.DrawSurfs[LIndex].DynamicTexCoords <> D3_NO_VERTEX_CACHE then
          Inc(LSkies);
        if LBackendView.DrawSurfs[LIndex].Material.Sort >= SS_POST_PROCESS then
          Inc(LPostProcess);
      end;
      for LIndex := 0 to High(LBackendView.Lights) do
        if LBackendView.Lights[LIndex].Parms.FogLight or LBackendView.Lights[LIndex].Parms.BlendLight then
        begin
          Inc(LFogLights);
          Inc(LFogSurfaces, Length(LBackendView.Lights[LIndex].GlobalInteractions) +
            Length(LBackendView.Lights[LIndex].LocalInteractions));
        end;
    end;
    LCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers));
    Assert.AreEqual(0, LCopies, 'RC_COPY_RENDER (slice 8)');

    LDirect.Add('> execute');
    LBackend.ExecuteCommands(LCommands.ToArray);
    LDirect.AddStrings(LRecorder.Lines);
    LRecorder.Lines.Clear;

    // the same commands as a scenario of the shader passes, replayed by the runner with the real passes
    LWriter := TTestD3BackendScenarioWriter.Create(LCache, LPrograms);
    try
      LWriter.AddCommands(LCommands.ToArray);
      LImageLines.Insert(0, Format('image _white 1 %d', [WHITE_TEXTURE]));
      LImageLines.Insert(1, Format('image _alphaNotch 1 %d', [ALPHA_NOTCH_TEXTURE]));
      LImageLines.AddStrings(LImages.Lines);
      LScenario.Add('# mars_city1: the shader passes of the eight views of the render summary after 100 frames, written ' +
        'by TTestD3BackendSceneMarsCity (commercial data: never in the repository)');
      LWriter.WriteTo(LScenario, SConfig, LImageLines);
    finally
      LWriter.Free;
    end;
    // the scenario ends with execute and dump: the dump is not in the direct lines
    LScenario.Delete(LScenario.Count - 1);
    LRunner := TTestD3BackendScenario.Create(LReplay, True);
    try
      LRunner.ExecuteScenario(LScenario);
    finally
      LRunner.Free;
    end;
    System.Writeln(Format('mars_city1 shader passes: %d views, %d sky surfaces, %d post process surfaces, %d fog and ' +
      'blend lights in the views with %d lit surfaces, %d GL lines', [NUM_VIEWS + 2 * FOG_VIEWS, LSkies, LPostProcess,
      LFogLights, LFogSurfaces, LDirect.Count]));
    Assert.AreEqual(0, CompareLines(LReplay, LDirect, 'shader passes of the adapter against the scenario'));

    if LFolder = '' then
      Exit;
    ForceDirectories(LFolder);
    LScenario.SaveToFile(TPath.Combine(LFolder, SShaderScenario), TEncoding.ASCII);
    LDirect.SaveToFile(TPath.Combine(LFolder, SShaderDelphiLines), TEncoding.ASCII);
    if TFile.Exists(TPath.Combine(LFolder, SShaderGolden)) then
    begin
      LOther.LoadFromFile(TPath.Combine(LFolder, SShaderGolden));
      System.Writeln(Format('mars_city1 shader passes: the answer of the C++ found in %s', [LFolder]));
      Assert.AreEqual(0, CompareShaderLines(LOther, LDirect));
    end;
  finally
    LScene := Default(TD3SceneResult);
    LBackendView := Default(TD3BackendView);
    LCommand := Default(TD3BackendCommand);
    LCommands.Clear;
    LPasses := nil;
    LViewImages := nil;
    LAdapter.Free;
    LFactory.Free;
    LOther.Free;
    LImageLines.Free;
    LReplay.Free;
    LScenario.Free;
    LDirect.Free;
    LNamedImages.Free;
    LCommands.Free;
  end;
end;

procedure TTestD3BackendSceneMarsCity.DovrebbeDisegnareLeVisteDellaPartenzaConEntitaELuci;
var
  LBase, LSave, LFolder: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LStep, LCopies, LSurfaces, LLights, LInteractions, LSpaces, LGolden, LDifferences: Integer;
  LDepthHacked: Integer;
  LParticle: ID3ParticleRenderModel;
  LSurface: TD3DrawSurf;
  LScenes: ID3RenderScenes;
  LDefs: ID3RenderDefs;
  LPlayer: TD3Entity;
  LEye: TIdVec3;
  LYaw, LSin, LCos: Single;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LFactory: TD3BackendFactory;
  LConfig: TD3GlConfig;
  LImages: TTestD3BackendImageNumbers;
  LImagesReference: IInterface;
  LCache: TD3VertexCache;
  LCacheReference: IInterface;
  LShadows: TTestD3BackendShadowAdapter;
  LShadowsReference: IInterface;
  LAdapter: TD3BackendSceneAdapter;
  LBackend: TD3Backend;
  LCommands: TList<TD3BackendCommand>;
  LCommand: TD3BackendCommand;
  LDirect, LScenario, LReplay, LImageLines, LSpacesIn, LSpacesOut, LMaterials, LVertexes, LOther: TStringList;
  LWriter: TTestD3BackendScenarioWriter;
  LRunner: TTestD3BackendScenario;
  LSetup: TD3ViewSetup;
  LParms: TD3RenderEntityParms;
  LBackendView: TD3BackendView;
  LTypes: string;
  LUnit: Integer;
  LZip: TZipFile;
  LBytes: TBytes;
  LMaterialNames: TDictionary<AnsiString, Boolean>;
  LMaterialName: AnsiString;
  LDeclMaterial: IDeclMaterial;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LFolder := GetEnvironmentVariable(SFolderVariable);
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255scene' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LCommands := TList<TD3BackendCommand>.Create;
  LDirect := TStringList.Create;
  LScenario := TStringList.Create;
  LReplay := TStringList.Create;
  LImageLines := TStringList.Create;
  LSpacesIn := TStringList.Create;
  LSpacesOut := TStringList.Create;
  LMaterials := TStringList.Create;
  LVertexes := TStringList.Create;
  LOther := TStringList.Create;
  LMaterialNames := TDictionary<AnsiString, Boolean>.Create;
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
    LEye := TIdVec3.Create(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
      LPlayer.GetPhysics.GetOrigin.Z + EYE_HEIGHT);

    // the backend on the recording device, as the scenario runner makes it
    LRecorder := TTestD3BackendRecorder.Create;
    LRecorderReference := LRecorder;
    LConfig := TD3GlConfig.Make(640, 480, 8, 16);
    LFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(LRecorder), TD3BackendSettings.Create,
      TD3BackendDrawSettings.Create, TTestD3BackendLineLog.Create(LRecorder.Lines), LConfig);
    LImages := TTestD3BackendImageNumbers.Create(LFactory);
    LImagesReference := LImages;
    LCache := TD3VertexCache.Create;
    LCacheReference := LCache;
    LShadows := TTestD3BackendShadowAdapter.Create;
    LShadowsReference := LShadows;
    LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(LEngine.DeclManager, LImages), LDefs,
      LCache, LShadows);
    LBackend := LFactory.CreateBackend(LFactory.CreateImages(LFactory.CreateImage('_white', TD3TextureType.Texture2D,
      WHITE_TEXTURE), LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, ALPHA_NOTCH_TEXTURE)), LCache,
      TTestD3BackendViewPasses.Create(LRecorder.Lines), TTestD3BackendWindow.Create(LRecorder.Lines));

    // the eight views of the render summary, one frame of the backend
    LCommands.Add(TD3BackendCommand.MakeSetBuffer($0405, 1));
    LCopies := 0;
    LSurfaces := 0;
    LLights := 0;
    LInteractions := 0;
    LSpaces := 0;
    LDepthHacked := 0;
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
      // the particle surfaces whose model has a depthHack: the C++ draws them with modelDepthHack (not ported)
      for LSurface in LScene.DrawSurfs do
        if LDefs.GetRenderEntity(LSurface.EntityHandle, LParms) and Supports(LParms.Model, ID3ParticleRenderModel,
          LParticle) and (LParticle.DepthHack <> 0) then
          Inc(LDepthHacked);
      for LCommand in LAdapter.Commands(LScene) do
      begin
        // RC_COPY_RENDER is slice 8 and has no command in the harness
        if LCommand.Kind = TD3BackendCommandKind.CopyRender then
        begin
          Inc(LCopies);
          Continue;
        end;
        LCommands.Add(LCommand);
      end;
      // the inputs of the spaces of the view: the view, then every view entity (the matrices of the adapter)
      LSetup := TD3ViewSetup.Create(LScene.RenderView);
      try
        LSpacesIn.Add('view ' + AxisText(LScene.RenderView.ViewOrigin, LScene.RenderView.ViewAxis));
        LSpacesOut.Add('view' + MatrixText(LSetup.ModelViewMatrix).Replace('#', ''));
      finally
        LSetup.Free;
      end;
      LBackendView := LCommands.Last.View;
      for LIndex := 0 to High(LScene.ViewEntities) do
      begin
        Assert.IsTrue(LDefs.GetRenderEntity(LScene.ViewEntities[LIndex].Handle, LParms));
        LSpacesIn.Add(Format('entity %d %s', [LScene.ViewEntities[LIndex].Handle, AxisText(LParms.Origin,
          LParms.Axis)]));
        LSpacesOut.Add(Format('space %d', [LScene.ViewEntities[LIndex].Handle]) +
          (MatrixText(LBackendView.Spaces[LIndex].ModelMatrix) +
          MatrixText(LBackendView.Spaces[LIndex].ModelViewMatrix)).Replace('#', ''));
      end;
      Inc(LSpaces, Length(LBackendView.Spaces));
      Inc(LSurfaces, Length(LBackendView.DrawSurfs));
      Inc(LLights, Length(LBackendView.Lights));
      for LIndex := 0 to High(LBackendView.Lights) do
        Inc(LInteractions, Length(LBackendView.Lights[LIndex].LocalInteractions) +
          Length(LBackendView.Lights[LIndex].GlobalInteractions) +
          Length(LBackendView.Lights[LIndex].TranslucentInteractions));
    end;
    LCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers));

    // the backend on the commands of the adapter, framed as the scenario runner frames execute and dump
    LDirect.Add('> execute');
    LBackend.ExecuteCommands(LCommands.ToArray);
    LDirect.AddStrings(LRecorder.Lines);
    LRecorder.Lines.Clear;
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

    // the same commands as a scenario (while the vertexes are in the cache), replayed by the runner of the parity
    LWriter := TTestD3BackendScenarioWriter.Create(LCache);
    try
      LWriter.AddCommands(LCommands.ToArray);
      LImageLines.Add(Format('image _white 1 %d', [WHITE_TEXTURE]));
      LImageLines.Add(Format('image _alphaNotch 1 %d', [ALPHA_NOTCH_TEXTURE]));
      LImageLines.AddStrings(LImages.Lines);
      LScenario.Add('# mars_city1: the eight views of the render summary after 100 frames, written by ' +
        'TTestD3BackendSceneMarsCity (commercial data: never in the repository)');
      LWriter.WriteTo(LScenario, SConfig, LImageLines);
    finally
      LWriter.Free;
    end;
    LRunner := TTestD3BackendScenario.Create(LReplay);
    try
      LRunner.ExecuteScenario(LScenario);
    finally
      LRunner.Free;
    end;
    System.Writeln(Format('mars_city1 scene: %d views, %d spaces, %d ambient surfaces (%d with positions only), ' +
      '%d lights, %d interactions, %d shadows not drawn (slice 3), %d copies of a stage left out (slice 8), ' +
      '%d guis not drawn, %d particle surfaces with a depthHack drawn without it, %d vertex blocks, %d GL lines',
      [NUM_VIEWS, LSpaces, LSurfaces, LAdapter.PartialSurfaces, LLights, LInteractions, LShadows.Shadows, LCopies,
      LAdapter.GuiSurfaces, LDepthHacked, LCache.Count, LDirect.Count]));
    Assert.IsTrue(LSurfaces > 0);
    Assert.IsTrue(LLights > 0, 'lights in the views');
    Assert.AreEqual(0, CompareLines(LReplay, LDirect, 'adapter against the scenario'));

    RunShaderPasses(LEngine, LScenes, LDefs, LEye);

    if LFolder = '' then
      Exit;
    ForceDirectories(LFolder);
    LScenario.SaveToFile(TPath.Combine(LFolder, SScenario), TEncoding.ASCII);
    LDirect.SaveToFile(TPath.Combine(LFolder, SDelphiLines), TEncoding.ASCII);
    LSpacesIn.SaveToFile(TPath.Combine(LFolder, SSpacesIn), TEncoding.ASCII);
    LSpacesOut.SaveToFile(TPath.Combine(LFolder, SSpacesDelphi), TEncoding.ASCII);
    // the .proc and the flags of its materials for the harness of the vertexes
    LZip := TZipFile.Create;
    try
      LZip.Open(TPath.Combine(LBase, SPak), zmRead);
      LZip.Read(SProc, LBytes);
      TFile.WriteAllBytes(TPath.Combine(LFolder, SProcFile), LBytes);
    finally
      LZip.Free;
    end;
    DumpProcVertexes(LScenes, LVertexes);
    for LIndex := 0 to LVertexes.Count - 1 do
      if LVertexes[LIndex].StartsWith('surf ') then
        LMaterialNames.AddOrSetValue(AnsiString(LVertexes[LIndex].Split([' '])[3]), True);
    for LMaterialName in LMaterialNames.Keys do
    begin
      Assert.IsTrue(Supports(LEngine.DeclManager.FindType(DECL_MATERIAL, LMaterialName, True), IDeclMaterial,
        LDeclMaterial));
      LMaterials.Add(Format('material %s %d %d', [string(LMaterialName), Ord(LDeclMaterial.ShouldCreateBackSides),
        Ord(LDeclMaterial.UseUnsmoothedTangents)]));
    end;
    LMaterials.SaveToFile(TPath.Combine(LFolder, SMaterialsFile), TEncoding.ASCII);
    LVertexes.SaveToFile(TPath.Combine(LFolder, SVertexesDelphi), TEncoding.ASCII);

    // the answers of the real C++, when the harnesses have run on the folder
    LDifferences := 0;
    LGolden := 0;
    if TFile.Exists(TPath.Combine(LFolder, SGolden)) then
    begin
      Inc(LGolden);
      LOther.LoadFromFile(TPath.Combine(LFolder, SGolden));
      Inc(LDifferences, CompareLines(LOther, LDirect, 'real backend against the adapter'));
    end;
    if TFile.Exists(TPath.Combine(LFolder, SSpacesCpp)) then
    begin
      Inc(LGolden);
      LOther.LoadFromFile(TPath.Combine(LFolder, SSpacesCpp));
      Inc(LDifferences, CompareSpaceLines(LOther, LSpacesOut));
    end;
    if TFile.Exists(TPath.Combine(LFolder, SVertexesCpp)) then
    begin
      Inc(LGolden);
      LOther.LoadFromFile(TPath.Combine(LFolder, SVertexesCpp));
      Inc(LDifferences, CompareVertexLines(LOther, LVertexes));
    end;
    System.Writeln(Format('mars_city1 scene: %d answers of the C++ found in %s', [LGolden, LFolder]));
    Assert.AreEqual(0, LDifferences);
  finally
    // everything that holds a surface, a material or a declaration of the engine goes before the engine
    LScene := Default(TD3SceneResult);
    LBackendView := Default(TD3BackendView);
    LCommand := Default(TD3BackendCommand);
    LDeclMaterial := nil;
    LParticle := nil;
    LSurface := Default(TD3DrawSurf);
    LParms := Default(TD3RenderEntityParms);
    LCommands.Clear;
    LAdapter.Free;
    LFactory.Free;
    LScenes := nil;
    LDefs := nil;
    LEngine.Free;
    LMaterialNames.Free;
    LOther.Free;
    LVertexes.Free;
    LMaterials.Free;
    LSpacesOut.Free;
    LSpacesIn.Free;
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
