{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the shadows in the    }
{  backend: cg_shadows 2 (the stencil volume of a model, the clear of the      }
{  stencil, RB_ShadowFinish once per view, the batch of the shadow drawn again  }
{  by the swap as in the C, the cache of the culling passed over as in the C),  }
{  cg_shadows read at every frame and cg_shadows 3                             }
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
    [Test]
    procedure DovrebbeScavalcareLaCacheDelCullingComeIlC;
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
    FPoly: Integer;
  public
    constructor Create(AShadows: Integer; ATwoSided: Boolean = False);
    destructor Destroy; override;
    function Model(AShadowPlane: Single = 0; ARenderFx: Integer = 0): TQ3RefEntity;
    procedure Draw(const AEntity: TQ3RefEntity; APoly: Boolean = False);
    function Calls: TStringList;
    property Renderer: TQ3Renderer read FRenderer;
  end;

constructor TShadowScene.Create(AShadows: Integer; ATwoSided: Boolean);
var
  LTable: TQ3ShaderTable;
  LIdentity: TQ3HandleMapper;
  LSettings: TQ3RenderSettings;
  LScript: string;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  FFiles.Add('models/test.md3', TTestSupport.Md3Bytes('textures/test/surf'));
  // the shader of pak0.pk3 of OpenArena, a two sided blended one for the polygon and, if asked, a two sided opaque
  // one for the model (without it the model has the default shader)
  LScript := 'projectionShadow' + sLineBreak + '{' + sLineBreak + 'polygonoffset' + sLineBreak +
    'deformvertexes projectionshadow' + sLineBreak + '{' + sLineBreak + 'map $whiteimage' + sLineBreak +
    'blendfunc filter' + sLineBreak + 'rgbGen wave square 0 0 0 0' + sLineBreak + '}' + sLineBreak + '}' + sLineBreak +
    'textures/test/poly' + sLineBreak + '{' + sLineBreak + 'cull none' + sLineBreak + '{ map $whiteimage' + sLineBreak +
    'blendFunc add }' + sLineBreak + '}' + sLineBreak;
  if ATwoSided then
    LScript := LScript + 'textures/test/surf' + sLineBreak + '{' + sLineBreak + 'cull none' + sLineBreak +
      '{ map $whiteimage }' + sLineBreak + '}' + sLineBreak;
  FSystem := TTestSupport.BuildSystem(FFiles as IQ3RenderFiles,
    [TPair<string, string>.Create('scripts/test.shader', LScript)]);
  FModel := FSystem.Models.Register('models/test.md3');
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTableKeeper := LTable;
  LTable.RegisterExternalShaders;
  FPoly := LTable.FindShader('textures/test/poly', LIGHTMAP_NONE);
  // the shader of the model now, as R_LoadMD3 does: a shader made while the scene is sorted moves the sorted index of
  // the ones after it, and the drawSurfs already in the list would point at another shader (the C fixes them with
  // FixRenderCommandList, this library does not)
  LTable.FindShader('textures/test/surf', LIGHTMAP_NONE);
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

procedure TShadowScene.Draw(const AEntity: TQ3RefEntity; APoly: Boolean);
var
  LRefDef: TQ3RefDef;
  LVerts: TArray<TQ3PolyVert>;
  LIndex: Integer;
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
  if APoly then
  begin
    SetLength(LVerts, 3);
    for LIndex := 0 to 2 do
    begin
      LVerts[LIndex] := Default(TQ3PolyVert);
      LVerts[LIndex].Xyz[0] := 100 + LIndex * 10;
      LVerts[LIndex].Xyz[1] := LIndex;
      LVerts[LIndex].Modulate[3] := 255;
    end;
    FRenderer.AddPolys(FPoly, 3, LVerts, 1);
  end;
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

procedure TTestQ3BackendShadows.DovrebbeScavalcareLaCacheDelCullingComeIlC;
var
  LScene: TShadowScene;
  LCalls: TStringList;
  LIndex, LVolumeEnd, LPolyDraw: Integer;
begin
  // a two sided model (GL_Cull disables the culling), its shadow (tr_shadows.c enables it without GL_Cull) and a two
  // sided polygon after them: the cache says two sided, so GL_Cull disables nothing and the polygon is culled, as in
  // the C
  LScene := TShadowScene.Create(2, True);
  try
    LScene.Draw(LScene.Model, True);
    LCalls := LScene.Calls;
    try
      LVolumeEnd := -1;
      for LIndex := 0 to LCalls.Count - 1 do
        if LCalls[LIndex] = 'glColorMask(1,1,1,1)' then
        begin
          LVolumeEnd := LIndex;
          Break;
        end;
      Assert.IsTrue(LVolumeEnd > 0, LCalls.Text);
      Assert.AreEqual<Integer>(1, LScene.Renderer.Backend.Stats.PolysDrawn, LCalls.Text);
      LPolyDraw := -1;
      for LIndex := LVolumeEnd + 1 to LCalls.Count - 1 do
        if LCalls[LIndex].StartsWith('glDrawElements(') then
        begin
          LPolyDraw := LIndex;
          Break;
        end;
      Assert.IsTrue(LPolyDraw > LVolumeEnd, 'the polygon is drawn after the volume: ' + LCalls.Text);
      for LIndex := LVolumeEnd + 1 to LPolyDraw do
        Assert.AreNotEqual('glDisable($0B44)', LCalls[LIndex], LCalls.Text);
      // the model before the volume did disable it
      Assert.IsTrue(CountOf(LCalls, 'glDisable($0B44)') >= 1, LCalls.Text);
    finally
      LCalls.Free;
    end;
  finally
    LScene.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3BackendShadows);

end.
