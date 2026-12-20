{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the shadows in the    }
{  backend: cg_shadows 2 (the stencil volume of a model, the clear of the      }
{  stencil, RB_ShadowFinish once per view, the batch of the shadow drawn again  }
{  by the swap as in the C), cg_shadows read at every frame and cg_shadows 3   }
{  (the floor of the projection shadow)                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.BackendShadows;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3BackendShadows = class
  public
    [Test]
    procedure ConCgShadows2DovrebbeDisegnareIlVolumeEScurireLaVista;
    [Test]
    procedure ConCgShadows1NonDovrebbeToccareLoStencil;
    [Test]
    procedure DovrebbeLeggereCgShadowsAOgniFotogramma;
    [Test]
    procedure ConCgShadows3DovrebbeSchiacciareIlModelloSulPianoDellOmbra;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Frame.Renderer,
  DelphiDoom.Tests.Q3Render.Support;

const
  // RF_SHADOW_PLANE of tr_types.h
  RF_SHADOW_PLANE = 256;

type
  /// <summary>A renderer over files in memory with one md3 and the projectionShadow shader of OpenArena</summary>
  TShadowScene = class
  strict private
    FFiles: TMemoryFiles;
    FSystem: IQ3RenderSystem;
    FTableKeeper: IQ3ShaderTable;
    FStream: TMemoryStream;
    FRecorder: IGlCallRecorder;
    FRenderer: TQ3Renderer;
    FModel: Integer;
  public
    constructor Create(AShadows: Integer);
    destructor Destroy; override;
    function Model(AShadowPlane: Single = 0; ARenderFx: Integer = 0): TQ3RefEntity;
    procedure Draw(const AEntity: TQ3RefEntity);
    function Calls: TStringList;
    property Renderer: TQ3Renderer read FRenderer;
  end;

constructor TShadowScene.Create(AShadows: Integer);
var
  LTable: TQ3ShaderTable;
  LIdentity: TQ3HandleMapper;
  LSettings: TQ3RenderSettings;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  FFiles.Add('models/test.md3', TTestSupport.Md3Bytes('textures/test/surf'));
  // the shader of pak0.pk3 of OpenArena
  FSystem := TTestSupport.BuildSystem(FFiles as IQ3RenderFiles,
    [TPair<string, string>.Create('scripts/test.shader', 'projectionShadow' + sLineBreak + '{' + sLineBreak +
      'polygonoffset' + sLineBreak + 'deformvertexes projectionshadow' + sLineBreak + '{' + sLineBreak +
      'map $whiteimage' + sLineBreak + 'blendfunc filter' + sLineBreak + 'rgbGen wave square 0 0 0 0' + sLineBreak +
      '}' + sLineBreak + '}' + sLineBreak)]);
  FModel := FSystem.Models.Register('models/test.md3');
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTableKeeper := LTable;
  LTable.RegisterExternalShaders;
  FStream := TMemoryStream.Create;
  FRecorder := TGlCallRecorder.Create(FStream);
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  LSettings := TQ3RenderSettings.Defaults;
  LSettings.Shadows := AShadows;
  FRenderer := TQ3Renderer.Create(FRecorder, FTableKeeper, FSystem.Models, LIdentity, LIdentity, LSettings, 640, 480,
    function: Integer
    begin
      Result := 0;
    end);
end;

destructor TShadowScene.Destroy;
begin
  FRenderer.Free;
  FStream.Free;
  inherited Destroy;
end;

function TShadowScene.Model(AShadowPlane: Single; ARenderFx: Integer): TQ3RefEntity;
begin
  Result := Default(TQ3RefEntity);
  Result.ReType := RT_MODEL;
  Result.HModel := FModel;
  Result.Axis[0][0] := 1;
  Result.Axis[1][1] := 1;
  Result.Axis[2][2] := 1;
  Result.Origin[0] := 150;
  Result.ShaderRGBA[3] := 255;
  Result.ShadowPlane := AShadowPlane;
  Result.RenderFx := ARenderFx;
end;

procedure TShadowScene.Draw(const AEntity: TQ3RefEntity);
var
  LRefDef: TQ3RefDef;
begin
  LRefDef := Default(TQ3RefDef);
  LRefDef.Width := 640;
  LRefDef.Height := 480;
  LRefDef.FovX := 90;
  LRefDef.FovY := 73.74;
  LRefDef.Time := 1000;
  LRefDef.RdFlags := RDF_NOWORLDMODEL;
  LRefDef.ViewAxis[0][0] := 1;
  LRefDef.ViewAxis[1][1] := 1;
  LRefDef.ViewAxis[2][2] := 1;
  FRenderer.BeginFrame;
  FRenderer.ClearScene;
  FRenderer.AddRefEntity(AEntity);
  FRenderer.RenderScene(LRefDef);
  FRenderer.EndFrame('shadows');
end;

function TShadowScene.Calls: TStringList;
var
  LBytes: TBytes;
begin
  SetLength(LBytes, FStream.Size);
  FStream.Position := 0;
  if FStream.Size > 0 then
    FStream.ReadBuffer(LBytes[0], FStream.Size);
  Result := TStringList.Create;
  Result.Text := TEncoding.ANSI.GetString(LBytes);
end;

function CountOf(ALines: TStrings; const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in ALines do
    if LLine.StartsWith(APrefix) then
      Inc(Result);
end;

procedure TTestQ3BackendShadows.ConCgShadows2DovrebbeDisegnareIlVolumeEScurireLaVista;
var
  LScene: TShadowScene;
  LCalls: TStringList;
begin
  LScene := TShadowScene.Create(2);
  try
    LScene.Draw(LScene.Model);
    LCalls := LScene.Calls;
    try
      // the depth and the stencil are cleared: GL_DEPTH_BUFFER_BIT or GL_STENCIL_BUFFER_BIT
      Assert.AreEqual<Integer>(1, CountOf(LCalls, 'glClear(1280)'), LCalls.Text);
      // the last batch of the view is the shadow: the swap ends it again (tess keeps its indexes, as in the C)
      Assert.AreEqual<Integer>(2, LScene.Renderer.Backend.Shadows.Stats.TessEnds, LCalls.Text);
      Assert.AreEqual<Integer>(1, LScene.Renderer.Backend.Shadows.Stats.Finishes, LCalls.Text);
      // the triangle of the test model is degenerate (three points on a line): no silhouette, the strips of real
      // models are in TTestQ3ShadowParity
      Assert.AreEqual<Integer>(0, LScene.Renderer.Backend.Shadows.Stats.SilhouetteEdges, LCalls.Text);
      Assert.AreEqual<Integer>(4, CountOf(LCalls, 'glStencilOp('), LCalls.Text);
      Assert.AreEqual<Integer>(1, CountOf(LCalls, 'glStencilFunc($0205,0,255)'), LCalls.Text);
    finally
      LCalls.Free;
    end;
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3BackendShadows.ConCgShadows1NonDovrebbeToccareLoStencil;
var
  LScene: TShadowScene;
  LCalls: TStringList;
begin
  LScene := TShadowScene.Create(1);
  try
    LScene.Draw(LScene.Model);
    LCalls := LScene.Calls;
    try
      Assert.AreEqual<Integer>(1, CountOf(LCalls, 'glClear(256)'), LCalls.Text);
      Assert.AreEqual<Integer>(0, CountOf(LCalls, 'glStencil'), LCalls.Text);
      Assert.AreEqual<Integer>(0, LScene.Renderer.Backend.Shadows.Stats.TessEnds);
      Assert.AreEqual<Integer>(0, LScene.Renderer.Backend.Shadows.Stats.Finishes);
    finally
      LCalls.Free;
    end;
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3BackendShadows.DovrebbeLeggereCgShadowsAOgniFotogramma;
var
  LScene: TShadowScene;
  LShadows: Integer;
begin
  LScene := TShadowScene.Create(1);
  try
    LShadows := 1;
    LScene.Renderer.ShadowsOf :=
      function: Integer
      begin
        Result := LShadows;
      end;
    LScene.Draw(LScene.Model);
    Assert.AreEqual<Integer>(0, LScene.Renderer.Backend.Shadows.Stats.Finishes);
    // set cg_shadows 2: the next frame has the volume
    LShadows := 2;
    LScene.Draw(LScene.Model);
    Assert.IsTrue(LScene.Renderer.Backend.Shadows.Stats.TessEnds > 0);
    Assert.AreEqual<Integer>(1, LScene.Renderer.Backend.Shadows.Stats.Finishes);
    Assert.AreEqual<Integer>(2, LScene.Renderer.Front.Settings.Shadows);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3BackendShadows.ConCgShadows3DovrebbeSchiacciareIlModelloSulPianoDellOmbra;

  function Elements(AShadowPlane: Single): string;
  var
    LScene: TShadowScene;
    LCalls: TStringList;
    LLine: string;
  begin
    Result := '';
    LScene := TShadowScene.Create(3);
    try
      LScene.Draw(LScene.Model(AShadowPlane, RF_SHADOW_PLANE));
      LCalls := LScene.Calls;
      try
        for LLine in LCalls do
          if LLine.StartsWith('glDrawElements(') then
            Result := Result + LLine + sLineBreak;
      finally
        LCalls.Free;
      end;
      Assert.AreEqual<Integer>(0, LScene.Renderer.Backend.Shadows.Stats.TessEnds);
    finally
      LScene.Free;
    end;
  end;

var
  LHigh, LLow: string;
begin
  // the vertexes of the projection shadow go to the floor under the entity: another floor, other vertexes (the
  // shadowPlane of the entity was not given to the deformation, and every floor was 0)
  LHigh := Elements(-24);
  LLow := Elements(-48);
  Assert.IsTrue(LHigh <> '', 'the model and its shadow are drawn');
  Assert.AreNotEqual(LHigh, LLow);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3BackendShadows);

end.
