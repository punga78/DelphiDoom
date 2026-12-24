{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the lighting of the   }
{  entities                                                                    }
{                                                                              }
{  There is no oracle: the expected values are worked out by hand from the     }
{  formulas of R_SetupEntityLighting (tr_light.c). The defect these tests      }
{  pin down: without that lighting the models (rgbGen lightingDiffuse, the     }
{  implicit shader of every skin) came out black. No OpenArena, no world       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.EntityLighting;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3EntityLighting = class
  public
    [Test]
    procedure DovrebbeDareLaLuceFissaSenzaMondo;
    [Test]
    procedure DovrebbeLeggereLaCellaDellaGriglia;
    [Test]
    procedure DovrebbeSaltareICampioniNeiMuriERinormalizzare;
    [Test]
    procedure DovrebbeLimitareLaLuceAmbienteAllaLuceDiIdentita;
    [Test]
    procedure DovrebbeUsareLOrigineDellIlluminazione;
    [Test]
    procedure DovrebbeSommareLeLuciDinamicheNelloSpazioDelModello;
    [Test]
    procedure DovrebbePrendereIlSoleDallaGrigliaCaricata;
    [Test]
    procedure DovrebbeColorareIVerticiDiUnModelloConShaderImplicito;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.Types,
  DelphiDoom.Decl.Q3Shader.Calc.FuncTables, DelphiDoom.MapFile.Bsp.RenderTypes, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Scene.EntityLighting, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Shader.Table,
  DelphiDoom.Q3Render.Frame.Renderer, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Tests.Q3Render.Support;

type
  /// <summary>Keeps the colour array of every glDrawElements</summary>
  TColorSink = class(TInterfacedObject, IQ3GlSink)
  strict private
    FColors: TList<TBytes>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Call(const AName: string; const AArguments: array of TQ3GlArg);
    function ReadDepth(AX, AY: Integer): Single;
    property Colors: TList<TBytes> read FColors;
  end;

function TColorSink.ReadDepth(AX, AY: Integer): Single;
begin
  Result := 1;
end;

constructor TColorSink.Create;
begin
  inherited Create;
  FColors := TList<TBytes>.Create;
end;

destructor TColorSink.Destroy;
begin
  FColors.Free;
  inherited Destroy;
end;

procedure TColorSink.Call(const AName: string; const AArguments: array of TQ3GlArg);
begin
  // the colours are the last block of the call
  if AName = 'glDrawElements' then
    FColors.Add(Copy(AArguments[High(AArguments)].Block));
end;

function WindowSettings: TQ3RenderSettings;
begin
  Result := TQ3RenderSettings.Defaults;
  Result.OverBrightBits := Q3_WINDOWED_OVERBRIGHT_BITS;
end;

// a grid of 2 x 2 x 2 cells of 64 units from the origin, every cell in a wall
function EmptyGrid: TBspLightGrid;
var
  LAxis: Integer;
begin
  Result := Default(TBspLightGrid);
  for LAxis := 0 to 2 do
  begin
    Result.Origin[LAxis] := 0;
    Result.Size[LAxis] := 64;
    Result.InverseSize[LAxis] := 1 / 64;
    Result.Bounds[LAxis] := 2;
  end;
  SetLength(Result.Data, 8 * 8);
end;

// ambient and directed light of a cell; the direction is a quarter turn from +z towards +x
procedure SetCell(var AGrid: TBspLightGrid; ACell: Integer; const AAmbient, ADirected: array of Byte);
var
  LAxis: Integer;
begin
  for LAxis := 0 to 2 do
  begin
    AGrid.Data[ACell * 8 + LAxis] := AAmbient[LAxis];
    AGrid.Data[ACell * 8 + 3 + LAxis] := ADirected[LAxis];
  end;
  AGrid.Data[ACell * 8 + 6] := 64;
  AGrid.Data[ACell * 8 + 7] := 0;
end;

function Model: TQ3RefEntity;
begin
  Result := Default(TQ3RefEntity);
  Result.ReType := RT_MODEL;
  Result.Axis[0][0] := 1;
  Result.Axis[1][1] := 1;
  Result.Axis[2][2] := 1;
end;

// the grid is nil when the test wants no world
function Light(const ASettings: TQ3RenderSettings; const AGrid: TBspLightGrid; const AEntity: TQ3RefEntity;
  const ADlights: TArray<TQ3DynamicLight>; ARdFlags: Integer = 0): TQ3EntityShading;
var
  LTables: TQ3FuncTables;
  LLighting: TQ3EntityLighting;
  LRefDef: TQ3RefDef;
begin
  LTables := TQ3FuncTables.Create;
  LLighting := nil;
  try
    LLighting := TQ3EntityLighting.Create(LTables.SinTable);
    LLighting.SetSettings(ASettings);
    if Length(AGrid.Data) > 0 then
      LLighting.SetGrid(AGrid);
    LRefDef := Default(TQ3RefDef);
    LRefDef.RdFlags := ARdFlags;
    Result := Default(TQ3EntityShading);
    LLighting.Compute(LRefDef, AEntity, ADlights, Result);
  finally
    LLighting.Free;
    LTables.Free;
  end;
end;

procedure CheckVector(AFirst, ASecond, AThird: Single; const AActual: TQ3Vec3; const AMessage: string);
begin
  Assert.AreEqual(Double(AFirst), Double(AActual[0]), 0.01, AMessage + ' [0]');
  Assert.AreEqual(Double(ASecond), Double(AActual[1]), 0.01, AMessage + ' [1]');
  Assert.AreEqual(Double(AThird), Double(AActual[2]), 0.01, AMessage + ' [2]');
end;

procedure TTestQ3EntityLighting.DovrebbeDareLaLuceFissaSenzaMondo;
var
  LShading: TQ3EntityShading;
begin
  // 150 + 32 of minimum add, identity light 1; no world was loaded, so there is no sun
  LShading := Light(WindowSettings, Default(TBspLightGrid), Model, nil, RDF_NOWORLDMODEL);
  CheckVector(182, 182, 182, LShading.AmbientLight, 'ambient');
  CheckVector(150, 150, 150, LShading.DirectedLight, 'directed');
  CheckVector(0, 0, 0, LShading.LightDirection, 'direction');
  // alpha 255, or the vertices that face away are transparent
  Assert.AreEqual(Cardinal($FFB6B6B6), LShading.AmbientLightInt);
end;

procedure TTestQ3EntityLighting.DovrebbeLeggereLaCellaDellaGriglia;
var
  LGrid: TBspLightGrid;
  LShading: TQ3EntityShading;
begin
  LGrid := EmptyGrid;
  SetCell(LGrid, 0, [10, 20, 30], [100, 110, 120]);
  LShading := Light(WindowSettings, LGrid, Model, nil);
  // r_ambientScale 0.6, then the minimum add of 32
  CheckVector(38, 44, 50, LShading.AmbientLight, 'ambient');
  CheckVector(100, 110, 120, LShading.DirectedLight, 'directed');
  CheckVector(1, 0, 0, LShading.LightDirection, 'direction');
  Assert.AreEqual(Cardinal($FF322C26), LShading.AmbientLightInt);
end;

procedure TTestQ3EntityLighting.DovrebbeSaltareICampioniNeiMuriERinormalizzare;
var
  LGrid: TBspLightGrid;
  LEntity: TQ3RefEntity;
  LShading: TQ3EntityShading;
begin
  // half way between a cell in a wall and a lit one: the lit one counts in full
  LGrid := EmptyGrid;
  SetCell(LGrid, 1, [100, 100, 100], [50, 50, 50]);
  LEntity := Model;
  LEntity.Origin[0] := 32;
  LShading := Light(WindowSettings, LGrid, LEntity, nil);
  CheckVector(92, 92, 92, LShading.AmbientLight, 'ambient');
  CheckVector(50, 50, 50, LShading.DirectedLight, 'directed');
end;

procedure TTestQ3EntityLighting.DovrebbeLimitareLaLuceAmbienteAllaLuceDiIdentita;
var
  LGrid: TBspLightGrid;
  LShading: TQ3EntityShading;
begin
  // one overbright bit: 0.6 * 200 + 16 goes over the identity light byte 127
  LGrid := EmptyGrid;
  SetCell(LGrid, 0, [200, 100, 0], [1, 1, 1]);
  LShading := Light(TQ3RenderSettings.Defaults, LGrid, Model, nil);
  CheckVector(127, 76, 16, LShading.AmbientLight, 'ambient');
end;

procedure TTestQ3EntityLighting.DovrebbeUsareLOrigineDellIlluminazione;
var
  LGrid: TBspLightGrid;
  LEntity: TQ3RefEntity;
  LShading: TQ3EntityShading;
begin
  LGrid := EmptyGrid;
  SetCell(LGrid, 0, [100, 100, 100], [50, 50, 50]);
  LEntity := Model;
  // the origin is in the far cell (a wall), the lighting origin in the lit one
  LEntity.Origin[0] := 64;
  LEntity.Origin[1] := 64;
  LEntity.Origin[2] := 64;
  LShading := Light(WindowSettings, LGrid, LEntity, nil);
  CheckVector(32, 32, 32, LShading.AmbientLight, 'in the wall only the minimum add');
  LEntity.RenderFx := RF_LIGHTING_ORIGIN;
  LShading := Light(WindowSettings, LGrid, LEntity, nil);
  CheckVector(92, 92, 92, LShading.AmbientLight, 'from the lighting origin');
end;

procedure TTestQ3EntityLighting.DovrebbeSommareLeLuciDinamicheNelloSpazioDelModello;
var
  LEntity: TQ3RefEntity;
  LDlights: TArray<TQ3DynamicLight>;
  LShading: TQ3EntityShading;
begin
  // 16 * 16^2 / 32^2 = 4 times the colour of the light, from +x
  SetLength(LDlights, 1);
  LDlights[0] := Default(TQ3DynamicLight);
  LDlights[0].Origin[0] := 32;
  LDlights[0].Radius := 16;
  LDlights[0].Color[0] := 1;
  // the model is turned a quarter turn: its left is the world -x
  LEntity := Model;
  LEntity.Axis[0] := Default(TQ3Vec3);
  LEntity.Axis[1] := Default(TQ3Vec3);
  LEntity.Axis[0][1] := 1;
  LEntity.Axis[1][0] := -1;
  LShading := Light(WindowSettings, Default(TBspLightGrid), LEntity, LDlights, RDF_NOWORLDMODEL);
  CheckVector(154, 150, 150, LShading.DirectedLight, 'directed');
  CheckVector(0, -1, 0, LShading.LightDirection, 'direction');
end;

procedure TTestQ3EntityLighting.DovrebbePrendereIlSoleDallaGrigliaCaricata;
var
  LShading: TQ3EntityShading;
begin
  // a world is loaded but the scene has none: the fixed light, from the default sun (0.45 0.3 0.9) normalized
  LShading := Light(WindowSettings, EmptyGrid, Model, nil, RDF_NOWORLDMODEL);
  CheckVector(182, 182, 182, LShading.AmbientLight, 'ambient');
  CheckVector(0.4286, 0.2857, 0.8571, LShading.LightDirection, 'direction');
end;

// an uncompressed 32 bit TGA of 2 x 2 white texels
function WhiteTga: TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 18 + 2 * 2 * 4);
  Result[2] := 2;
  Result[12] := 2;
  Result[14] := 2;
  Result[16] := 32;
  for LIndex := 18 to High(Result) do
    Result[LIndex] := $FF;
end;

procedure TTestQ3EntityLighting.DovrebbeColorareIVerticiDiUnModelloConShaderImplicito;
var
  LFiles: TMemoryFiles;
  LFilesKeeper: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LTableKeeper: IQ3ShaderTable;
  LStream: TMemoryStream;
  LRecorder: IGlCallRecorder;
  LSink: TColorSink;
  LSinkKeeper: IQ3GlSink;
  LRenderer: TQ3Renderer;
  LIdentity: TQ3HandleMapper;
  LEntity: TQ3RefEntity;
  LRefDef: TQ3RefDef;
  LColors: TBytes;
  LIndex, LModel: Integer;
begin
  // the model of a player: a shader that is only an image, so R_FindShader gives it rgbGen lightingDiffuse
  LFiles := TMemoryFiles.Create;
  LFilesKeeper := LFiles;
  LFiles.Add('textures/test/lit.tga', WhiteTga);
  LFiles.Add('models/lit.md3', TTestSupport.Md3Bytes('textures/test/lit'));
  LSystem := TTestSupport.BuildSystem(LFilesKeeper, []);
  LModel := LSystem.Models.Register('models/lit.md3');
  LTableKeeper := TQ3ShaderTable.Create(LSystem.Shaders);
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  LSink := TColorSink.Create;
  LSinkKeeper := LSink;
  LStream := TMemoryStream.Create;
  LRenderer := nil;
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    LRenderer := TQ3Renderer.Create(LRecorder, LTableKeeper, LSystem.Models, LIdentity, LIdentity, WindowSettings,
      640, 480,
      function: Integer
      begin
        Result := 0;
      end, LSinkKeeper);
    LEntity := Model;
    LEntity.HModel := LModel;
    LEntity.Origin[0] := 150;
    LRefDef := Default(TQ3RefDef);
    LRefDef.Width := 640;
    LRefDef.Height := 480;
    LRefDef.FovX := 90;
    LRefDef.FovY := 73.74;
    LRefDef.RdFlags := RDF_NOWORLDMODEL;
    LRefDef.ViewAxis[0][0] := 1;
    LRefDef.ViewAxis[1][1] := 1;
    LRefDef.ViewAxis[2][2] := 1;
    LRenderer.BeginFrame;
    LRenderer.ClearScene;
    LRenderer.AddRefEntity(LEntity);
    LRenderer.RenderScene(LRefDef);
    LRenderer.EndFrame('lit model');
    Assert.AreEqual<Integer>(1, LRenderer.Backend.Stats.Md3Drawn);
    Assert.AreEqual<Integer>(1, LSink.Colors.Count);
    LColors := LSink.Colors[0];
    Assert.AreEqual<Integer>(3 * 4, Length(LColors));
    for LIndex := 0 to 2 do
      Assert.AreEqual('B6B6B6FF', IntToHex(LColors[LIndex * 4], 2) + IntToHex(LColors[LIndex * 4 + 1], 2) +
        IntToHex(LColors[LIndex * 4 + 2], 2) + IntToHex(LColors[LIndex * 4 + 3], 2), 'vertex ' + IntToStr(LIndex));
  finally
    LRenderer.Free;
    LStream.Free;
  end;
end;

end.
