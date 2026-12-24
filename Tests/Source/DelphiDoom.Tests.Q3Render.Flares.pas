{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the light flares      }
{                                                                              }
{  Tests\Data\Q3Render\flares.golden.txt is the output of the REAL             }
{  tr_flares.c of Quake III (Tools\Verifica\254\build-flares.sh, bcc32c, x87   }
{  at 24 bits, glReadPixels simulated) for the cases of flares.cases.txt.      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Flares;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3Flares = class
  public
    [Test]
    procedure DovrebbeFareComeIlCDiTrFlares;
    [Test]
    procedure ConRFlares0NonDovrebbeAggiungereNeLeggereNulla;
    [Test]
    procedure ConRFlares1IlRendererNonDovrebbeAggiungereFlareDaSoloComeIlC;
    [Test]
    procedure IlBackendDovrebbeProvareEDisegnareUnFlareAllaFineDellaVista;
    [Test]
    procedure IlRiavvioDovrebbeDimenticareIFlare;
    [Test]
    procedure LaLetturaDellaProfonditaDovrebbeArrivareAllaApiEAlContatore;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Collision.Q3.Types,
  DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Q3Render.Backend.Gl.DispatchSink,
  DelphiDoom.Q3Render.Backend.Gl.CountingSink, DelphiDoom.Q3Render.Backend.Flares,
  DelphiDoom.Q3Render.Backend.Executor, DelphiDoom.Q3Render.Frame.Commands, DelphiDoom.Q3Render.Frame.Renderer,
  DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden, DelphiDoom.Tests.Q3Render.Support, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>Keeps every call of a sink as a line</summary>
  TFlareRecorder = class(TInterfacedObject, IGlCallRecorder)
  strict private
    FLines: TStrings;
  public
    constructor Create(ALines: TStrings);
    procedure BeginFrame;
    procedure EndFrame(const ALabel: string);
    procedure DiscardFrame;
    procedure Call(const ALine: string);
    function Stream: TStream;
    function FrameCount: Integer;
    function InFrame: Boolean;
  end;

  /// <summary>Runs the cases of flaresgen.c and writes the lines it prints</summary>
  TFlareCaseRunner = class
  strict private
    FLines: TStrings;
    FWords: TArray<string>;
    FNext: Integer;
    FSink: IQ3GlSink;
    FFlares: TQ3Flares;
    FView: TQ3FlareView;
    FDepths: TQueue<Single>;
    FSettings: TQ3FlareSettings;
    function NextWord: string;
    function NextInteger: Integer;
    function NextSingle: Single;
    function NextVector: TQ3Vec3;
    class function Bits(AValue: Single): string; static;
    procedure Draw(const AQuad: TQ3FlareQuad);
    procedure ViewCase;
    procedure AddCase;
    procedure DlightCase;
    procedure RenderCase;
  public
    constructor Create(ALines: TStrings);
    destructor Destroy; override;
    procedure Run(ACases: TStrings);
  end;

constructor TFlareRecorder.Create(ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TFlareRecorder.BeginFrame;
begin
end;

procedure TFlareRecorder.EndFrame(const ALabel: string);
begin
end;

procedure TFlareRecorder.DiscardFrame;
begin
end;

procedure TFlareRecorder.Call(const ALine: string);
begin
  FLines.Add(ALine);
end;

function TFlareRecorder.Stream: TStream;
begin
  Result := nil;
end;

function TFlareRecorder.FrameCount: Integer;
begin
  Result := 0;
end;

function TFlareRecorder.InFrame: Boolean;
begin
  Result := True;
end;

constructor TFlareCaseRunner.Create(ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
  FDepths := TQueue<Single>.Create;
  FSink := TQ3GlRecordingSink.Create(TFlareRecorder.Create(ALines),
    function(AX, AY: Integer): Single
    begin
      if FDepths.Count = 0 then
        Exit(1);
      Result := FDepths.Dequeue;
    end);
  FFlares := TQ3Flares.Create(FSink, Draw);
end;

destructor TFlareCaseRunner.Destroy;
begin
  FFlares.Free;
  FSink := nil;
  FDepths.Free;
  inherited Destroy;
end;

function TFlareCaseRunner.NextWord: string;
begin
  Result := FWords[FNext];
  Inc(FNext);
end;

function TFlareCaseRunner.NextInteger: Integer;
begin
  Result := StrToInt(NextWord);
end;

function TFlareCaseRunner.NextSingle: Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt64('$' + NextWord));
  Result := PSingle(@LBits)^;
end;

function TFlareCaseRunner.NextVector: TQ3Vec3;
var
  LAxis: Integer;
begin
  for LAxis := 0 to 2 do
    Result[LAxis] := NextSingle;
end;

class function TFlareCaseRunner.Bits(AValue: Single): string;
var
  LCopy: Single;
begin
  LCopy := AValue;
  Result := '#' + IntToHex(PCardinal(@LCopy)^, 8);
end;

procedure TFlareCaseRunner.Draw(const AQuad: TQ3FlareQuad);
var
  LLine: string;
  LVertex: Integer;
begin
  LLine := Format('quad fog=%d vertexes=4', [AQuad.FogNumber]);
  for LVertex := 0 to 3 do
    LLine := LLine + Format(' %s %s %s %s %d %d %d 255', [Bits(AQuad.Corners[LVertex][0]),
      Bits(AQuad.Corners[LVertex][1]), Bits(AQuad.TexCoords[LVertex][0]), Bits(AQuad.TexCoords[LVertex][1]),
      AQuad.Color[0], AQuad.Color[1], AQuad.Color[2]]);
  FLines.Add(LLine + ' indexes 0 1 2 0 2 3');
end;

procedure TFlareCaseRunner.ViewCase;
var
  LIndex: Integer;
begin
  FView.FrameCount := NextInteger;
  FView.SceneNumber := NextInteger;
  FView.IsPortal := NextInteger <> 0;
  FView.ViewportX := NextInteger;
  FView.ViewportY := NextInteger;
  FView.ViewportWidth := NextInteger;
  FView.ViewportHeight := NextInteger;
  FView.Time := NextInteger;
  FView.IdentityLight := NextSingle;
  FView.ViewOrigin := NextVector;
  for LIndex := 0 to 15 do
    FView.ModelMatrix[LIndex] := NextSingle;
  for LIndex := 0 to 15 do
    FView.ProjectionMatrix[LIndex] := NextSingle;
end;

procedure TFlareCaseRunner.AddCase;
var
  LSurface, LFog: Integer;
  LPoint, LColor, LNormal: TQ3Vec3;
  LHasNormal: Boolean;
begin
  LSurface := NextInteger;
  LFog := NextInteger;
  LPoint := NextVector;
  LColor := NextVector;
  LHasNormal := NextInteger <> 0;
  LNormal := NextVector;
  if LHasNormal then
    FFlares.AddFlare(FView, LSurface, LFog, LPoint, LColor, LNormal)
  else
    FFlares.AddFlare(FView, LSurface, LFog, LPoint, LColor);
end;

procedure TFlareCaseRunner.DlightCase;
var
  LFogs: TArray<TQ3WorldFog>;
  LLights: TArray<TQ3DynamicLight>;
  LIndex: Integer;
begin
  SetLength(LFogs, NextInteger);
  for LIndex := 1 to High(LFogs) do
  begin
    LFogs[LIndex].Mins := NextVector;
    LFogs[LIndex].Maxs := NextVector;
  end;
  SetLength(LLights, NextInteger);
  for LIndex := 0 to High(LLights) do
  begin
    LLights[LIndex] := Default(TQ3DynamicLight);
    LLights[LIndex].Origin := NextVector;
    LLights[LIndex].Color := NextVector;
  end;
  FFlares.AddDlightFlares(FView, LLights, LFogs);
end;

procedure TFlareCaseRunner.RenderCase;
var
  LIndex, LCount, LTests: Integer;
  LFlare: TQ3Flare;
begin
  FDepths.Clear;
  LCount := NextInteger;
  for LIndex := 1 to LCount do
    FDepths.Enqueue(NextSingle);
  LTests := FFlares.Render(FView);
  for LFlare in FFlares.ActiveFlares do
    FLines.Add(Format('flare %d %d %d %d %d %d %s %d %d %s %s %s %s %d', [LFlare.Surface, LFlare.AddedFrame,
      LFlare.SceneNumber, Ord(LFlare.InPortal), LFlare.FogNumber, Ord(LFlare.Visible), Bits(LFlare.DrawIntensity),
      LFlare.WindowX, LFlare.WindowY, Bits(LFlare.EyeZ), Bits(LFlare.Color[0]), Bits(LFlare.Color[1]),
      Bits(LFlare.Color[2]), LFlare.FadeTime]));
  // glState.finishCalled, set before the call: a read of the depth clears it
  FLines.Add(Format('stats %d %d %d finish=%d', [FFlares.Stats.Adds, FFlares.Stats.Tests, FFlares.Stats.Renders,
    Ord(LTests = 0)]));
end;

procedure TFlareCaseRunner.Run(ACases: TStrings);
var
  LLine, LKind: string;
begin
  for LLine in ACases do
  begin
    FWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(FWords) = 0 then
      Continue;
    FNext := 0;
    LKind := NextWord;
    FLines.Add('case ' + LKind);
    if LKind = 'clear' then
      FFlares.Clear
    else if LKind = 'cvars' then
    begin
      FSettings.Enabled := NextInteger <> 0;
      FSettings.Size := NextSingle;
      FSettings.Fade := NextSingle;
      FFlares.SetSettings(FSettings);
    end
    else if LKind = 'view' then
      ViewCase
    else if LKind = 'add' then
      AddCase
    else if LKind = 'dlights' then
      DlightCase
    else if LKind = 'render' then
      RenderCase
    else
      Assert.Fail('unknown case ' + LKind);
  end;
end;

function FlareSettings(AEnabled: Boolean): TQ3FlareSettings;
begin
  Result := TQ3FlareSettings.Defaults;
  Result.Enabled := AEnabled;
end;

// a viewer at the origin looking along x: eye = (-y, z, -x)
function TestView(AFrame: Integer): TQ3FrontViewParms;
begin
  Result := Default(TQ3FrontViewParms);
  Result.FrameCount := AFrame;
  Result.FrameSceneNumber := 1;
  Result.ViewportWidth := 640;
  Result.ViewportHeight := 480;
  Result.World.ModelMatrix[4] := -1;
  Result.World.ModelMatrix[9] := 1;
  Result.World.ModelMatrix[2] := -1;
  Result.World.ModelMatrix[15] := 1;
  Result.ProjectionMatrix[0] := 1;
  Result.ProjectionMatrix[5] := 1;
  Result.ProjectionMatrix[10] := -1;
  Result.ProjectionMatrix[11] := -1;
  Result.ProjectionMatrix[14] := -8;
end;

function FlareViewOf(const AView: TQ3FrontViewParms): TQ3FlareView;
var
  LIndex: Integer;
begin
  Result := Default(TQ3FlareView);
  Result.FrameCount := AView.FrameCount;
  Result.SceneNumber := AView.FrameSceneNumber;
  Result.ViewportWidth := AView.ViewportWidth;
  Result.ViewportHeight := AView.ViewportHeight;
  for LIndex := 0 to 15 do
  begin
    Result.ModelMatrix[LIndex] := AView.World.ModelMatrix[LIndex];
    Result.ProjectionMatrix[LIndex] := AView.ProjectionMatrix[LIndex];
  end;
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

/// <summary>A backend over an empty shader table that writes its calls to a list</summary>
function CreateBackend(ALines: TStrings; out ATable: IQ3ShaderTable): TQ3Backend;
var
  LFiles: TMemoryFiles;
  LSystem: IQ3RenderSystem;
  LTable: TQ3ShaderTable;
begin
  LFiles := TMemoryFiles.Create;
  LSystem := TTestSupport.BuildSystem(LFiles as IQ3RenderFiles, []);
  LTable := TQ3ShaderTable.Create(LSystem.Shaders);
  ATable := LTable;
  LTable.RegisterExternalShaders;
  Result := TQ3Backend.Create(TQ3GlRecordingSink.Create(TFlareRecorder.Create(ALines)), ATable, nil, nil, 640, 480,
    function: Integer
    begin
      Result := 0;
    end);
end;

procedure DrawView(ABackend: TQ3Backend; const AView: TQ3FrontViewParms);
var
  LCommands: TQ3CommandList;
begin
  LCommands := TQ3CommandList.Create;
  try
    LCommands.AddDrawSurfs(AView, Default(TQ3RefDef), nil, nil, nil, nil);
    ABackend.Execute(LCommands);
  finally
    LCommands.Free;
  end;
end;

procedure TTestQ3Flares.DovrebbeFareComeIlCDiTrFlares;
var
  LCases, LGolden, LActual: TStringList;
  LRunner: TFlareCaseRunner;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'flares.cases.txt'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'flares.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TFlareCaseRunner.Create(LActual);
  try
    LRunner.Run(LCases);
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3Flares.ConRFlares0NonDovrebbeAggiungereNeLeggereNulla;
var
  LLines: TStringList;
  LFlares: TQ3Flares;
  LView: TQ3FlareView;
  LLights: TArray<TQ3DynamicLight>;
begin
  LLines := TStringList.Create;
  LFlares := TQ3Flares.Create(TQ3GlRecordingSink.Create(TFlareRecorder.Create(LLines)),
    procedure(const AQuad: TQ3FlareQuad)
    begin
      Assert.Fail('nessun quadrato');
    end);
  try
    SetLength(LLights, 1);
    LLights[0] := Default(TQ3DynamicLight);
    LLights[0].Origin[0] := 100;
    LView := FlareViewOf(TestView(1));
    LFlares.AddDlightFlares(LView, LLights, nil);
    Assert.AreEqual<Integer>(0, LFlares.Render(LView));
    Assert.AreEqual<Integer>(0, LFlares.Stats.Adds);
    Assert.AreEqual<Integer>(0, LLines.Count, LLines.Text);
  finally
    LFlares.Free;
    LLines.Free;
  end;
end;

procedure TTestQ3Flares.ConRFlares1IlRendererNonDovrebbeAggiungereFlareDaSoloComeIlC;
var
  LFiles: TMemoryFiles;
  LSystem: IQ3RenderSystem;
  LTable: TQ3ShaderTable;
  LKeeper: IQ3ShaderTable;
  LStreams: array[Boolean] of TStringList;
  LRenderer: TQ3Renderer;
  LIdentity: TQ3HandleMapper;
  LRefDef: TQ3RefDef;
  LEnabled: Boolean;
  LOrigin: TQ3Vec3;
begin
  LFiles := TMemoryFiles.Create;
  LSystem := TTestSupport.BuildSystem(LFiles as IQ3RenderFiles, []);
  LTable := TQ3ShaderTable.Create(LSystem.Shaders);
  LKeeper := LTable;
  LTable.RegisterExternalShaders;
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  LRefDef := Default(TQ3RefDef);
  LRefDef.Width := 640;
  LRefDef.Height := 480;
  LRefDef.FovX := 90;
  LRefDef.FovY := 73.74;
  LRefDef.RdFlags := RDF_NOWORLDMODEL;
  LRefDef.ViewAxis[0][0] := 1;
  LRefDef.ViewAxis[1][1] := 1;
  LRefDef.ViewAxis[2][2] := 1;
  LOrigin := Default(TQ3Vec3);
  LOrigin[0] := 100;
  LStreams[False] := TStringList.Create;
  LStreams[True] := TStringList.Create;
  try
    for LEnabled := False to True do
    begin
      LRenderer := TQ3Renderer.Create(TFlareRecorder.Create(LStreams[LEnabled]), LKeeper, LSystem.Models, LIdentity,
        LIdentity, TQ3RenderSettings.Defaults, 640, 480,
        function: Integer
        begin
          Result := 0;
        end);
      try
        LRenderer.FlaresOf :=
          function: TQ3FlareSettings
          begin
            Result := FlareSettings(LEnabled);
          end;
        LRenderer.BeginFrame;
        LRenderer.ClearScene;
        LRenderer.AddLight(LOrigin, 200, 1, 1, 1, False);
        LRenderer.RenderScene(LRefDef);
        LRenderer.EndFrame('flares');
        Assert.AreEqual<Integer>(0, LRenderer.Backend.Flares.Stats.Adds);
        Assert.AreEqual<Integer>(0, Length(LRenderer.Backend.Flares.ActiveFlares));
      finally
        LRenderer.Free;
      end;
    end;
    Assert.IsTrue(LStreams[False].Count > 0);
    Assert.AreEqual(LStreams[False].Text, LStreams[True].Text);
  finally
    LStreams[False].Free;
    LStreams[True].Free;
  end;
end;

procedure TTestQ3Flares.IlBackendDovrebbeProvareEDisegnareUnFlareAllaFineDellaVista;
var
  LLines: TStringList;
  LBackend: TQ3Backend;
  LTable: IQ3ShaderTable;
  LView: TQ3FrontViewParms;
  LPoint, LColor: TQ3Vec3;
begin
  LLines := TStringList.Create;
  LBackend := CreateBackend(LLines, LTable);
  try
    LBackend.SetFlares(FlareSettings(True));
    LView := TestView(5);
    LPoint := Default(TQ3Vec3);
    LPoint[0] := 100;
    LColor[0] := 1;
    LColor[1] := 1;
    LColor[2] := 1;
    LBackend.Flares.AddFlare(FlareViewOf(LView), 1, 0, LPoint, LColor);
    DrawView(LBackend, LView);
    // the depth of the cleared buffer is farther than the point: visible, drawn at the middle of the view
    Assert.AreEqual<Integer>(1, CountOf(LLines, 'glReadPixels(320,240,1,1,$1902,$1406)'), LLines.Text);
    Assert.AreEqual<Integer>(1, CountOf(LLines, 'glOrtho('), LLines.Text);
    Assert.AreEqual<Integer>(1, CountOf(LLines, 'glDrawElements($0004,6,'), LLines.Text);
    Assert.AreEqual<Integer>(1, LBackend.Flares.Stats.Renders);
  finally
    LBackend.Free;
    LLines.Free;
  end;
end;

procedure TTestQ3Flares.IlRiavvioDovrebbeDimenticareIFlare;
var
  LLines: TStringList;
  LBackend: TQ3Backend;
  LTable: IQ3ShaderTable;
  LPoint, LColor: TQ3Vec3;
begin
  LLines := TStringList.Create;
  LBackend := CreateBackend(LLines, LTable);
  try
    LPoint := Default(TQ3Vec3);
    LPoint[0] := 100;
    LColor := Default(TQ3Vec3);
    LBackend.Flares.AddFlare(FlareViewOf(TestView(1)), 1, 0, LPoint, LColor);
    Assert.AreEqual<Integer>(1, Length(LBackend.Flares.ActiveFlares));
    LBackend.Restart(LTable, nil, nil);
    Assert.AreEqual<Integer>(0, Length(LBackend.Flares.ActiveFlares));
  finally
    LBackend.Free;
    LLines.Free;
  end;
end;

procedure TTestQ3Flares.LaLetturaDellaProfonditaDovrebbeArrivareAllaApiEAlContatore;
var
  LApi: TQ3FakeGlApi;
  LApiKeeper: IQ3GlApi;
  LSink: IQ3GlSink;
  LCounter: IQ3GlCallCounter;
begin
  LApi := TQ3FakeGlApi.Create;
  LApiKeeper := LApi;
  LApi.Depth := 0.25;
  LCounter := TQ3RenderFactory.CreateGlCallCounter;
  LSink := TQ3GlCountingSink.Create(TQ3GlDispatchSink.Create(LApiKeeper), LCounter);
  LCounter.BeginFrame;
  Assert.AreEqual(Single(0.25), LSink.ReadDepth(3, 4));
  LCounter.EndFrame('depth');
  Assert.AreEqual<Integer>(1, LApi.Count('ReadDepth'));
  Assert.AreEqual<Int64>(1, LCounter.CallCount);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Flares);

end.
