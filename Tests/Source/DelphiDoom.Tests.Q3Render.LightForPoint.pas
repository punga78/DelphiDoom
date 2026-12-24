{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - R_LightForPoint       }
{                                                                              }
{  The light of the grid at a point (R_SetupEntityLightingGrid of an entity     }
{  there): by hand on a grid of two by two by two cells, against the C         }
{  (Tools\Verifica\254\lightgen.c, the real tr_light.c and tr_bsp.c) on the     }
{  544 points of oa_dm1, and through the host adapter into the memory of the   }
{  module. oa_ctf2 has no light grid that fits its bounds: the C answers 0     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.LightForPoint;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3LightForPoint = class
  public
    [Test]
    procedure DovrebbeDareFalsoSenzaGriglia;
    [Test]
    procedure DovrebbeLeggereLaCellaSenzaMinimoNeLuciDinamiche;
    [Test]
    procedure DovrebbeRinormalizzareSeUnCampioneEInUnMuro;
    [Test]
    [Category('OpenArena')]
    procedure DovrebbeDareLaLuceDelCSuOaDm1;
    [Test]
    [Category('OpenArena')]
    procedure DovrebbeDareFalsoComeIlCSuOaCtf2;
    [Test]
    [Category('OpenArena')]
    procedure LAdattatoreDovrebbeScrivereLaLuceNellaMemoriaDelModulo;
    [Test]
    procedure LAdattatoreSenzaMondoDovrebbeRispondereZero;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Zip, System.Generics.Collections,
  DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.FuncTables, DelphiDoom.Decl.Q3Shader.Calc.FloatMask,
  DelphiDoom.MapFile.Bsp.RenderTypes,
  DelphiDoom.Qvm.Intf, DelphiDoom.Q3Host.Arguments, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientRecordingRenderer, DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Scene.EntityLighting, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Factory, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.Q3Render.Support;

const
  AMBIENT_ADDRESS = 1024;
  DIRECTED_ADDRESS = 1036;
  DIRECTION_ADDRESS = 1048;

function Bits(AValue: Single): Cardinal;
begin
  Result := PCardinal(@AValue)^;
end;

function FromHex(const AText: string): Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt('$' + AText));
  Result := PSingle(@LBits)^;
end;

function NoTime: Integer;
begin
  Result := 0;
end;

/// <summary>A grid of 2 x 2 x 2 cells of 64 units from the origin: every cell ambient A, directed D, straight up</summary>
function SmallGrid(AAmbient, ADirected: Byte): TBspLightGrid;
var
  LCell: Integer;
begin
  Result := Default(TBspLightGrid);
  Result.Size[0] := 64;
  Result.Size[1] := 64;
  Result.Size[2] := 64;
  Result.InverseSize[0] := 1 / 64;
  Result.InverseSize[1] := 1 / 64;
  Result.InverseSize[2] := 1 / 64;
  Result.Bounds[0] := 2;
  Result.Bounds[1] := 2;
  Result.Bounds[2] := 2;
  SetLength(Result.Data, 8 * 8);
  for LCell := 0 to 7 do
  begin
    Result.Data[8 * LCell] := AAmbient;
    Result.Data[8 * LCell + 1] := AAmbient;
    Result.Data[8 * LCell + 2] := AAmbient;
    Result.Data[8 * LCell + 3] := ADirected;
    Result.Data[8 * LCell + 4] := ADirected;
    Result.Data[8 * LCell + 5] := ADirected;
    // longitude 0: the normal is (0, 0, 1) whatever the latitude
    Result.Data[8 * LCell + 6] := 0;
    Result.Data[8 * LCell + 7] := 0;
  end;
end;

function Point(AX, AY, AZ: Single): TQ3Vec3;
begin
  Result[0] := AX;
  Result[1] := AY;
  Result[2] := AZ;
end;

/// <summary>A map of pak1-maps.pk3 (the one of the golden) in a system over files in memory</summary>
function MapSystem(const AMap: string; out AFiles: IQ3RenderFiles): IQ3RenderSystem;
var
  LZip: TZipFile;
  LBytes: TBytes;
  LFiles: TMemoryFiles;
begin
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(TTestSupport.OpenArenaFolder, 'baseoa\pak1-maps.pk3'), zmRead);
    LZip.Read('maps/' + AMap + '.bsp', LBytes);
  finally
    LZip.Free;
  end;
  LFiles := TMemoryFiles.Create;
  AFiles := LFiles;
  LFiles.Add('maps/' + AMap + '.bsp', LBytes);
  Result := TTestSupport.BuildSystem(AFiles, nil);
end;

function LightingOf(const AWorld: IQ3RenderWorld): TQ3EntityLighting;
var
  LTables: TQ3FuncTables;
begin
  LTables := TQ3FuncTables.Create;
  try
    Result := TQ3EntityLighting.Create(LTables.SinTable);
  finally
    LTables.Free;
  end;
  if Assigned(AWorld) and (Length(AWorld.GetLightGrid.Data) > 0) then
    Result.SetGrid(AWorld.GetLightGrid);
end;

procedure TTestQ3LightForPoint.DovrebbeDareFalsoSenzaGriglia;
var
  LLighting: TQ3EntityLighting;
  LAmbient, LDirected, LDirection: TQ3Vec3;
begin
  LLighting := LightingOf(nil);
  try
    Assert.IsFalse(LLighting.LightForPoint(Point(1, 2, 3), LAmbient, LDirected, LDirection));
    Assert.AreEqual<Single>(0, LAmbient[0]);
    Assert.AreEqual<Single>(0, LDirection[2]);
  finally
    LLighting.Free;
  end;
end;

procedure TTestQ3LightForPoint.DovrebbeLeggereLaCellaSenzaMinimoNeLuciDinamiche;
var
  LLighting: TQ3EntityLighting;
  LAmbient, LDirected, LDirection: TQ3Vec3;
begin
  LLighting := LightingOf(nil);
  try
    LLighting.SetGrid(SmallGrid(10, 100));
    Assert.IsTrue(LLighting.LightForPoint(Point(32, 16, 48), LAmbient, LDirected, LDirection));
    // every cell the same: the trilerp is the cell; r_ambientScale 0.6 and r_directedScale 1, no minimum of 32 and
    // no clamp to the identity light (those are of R_SetupEntityLighting)
    Assert.AreEqual(6.0, LAmbient[1], 1E-5);
    Assert.AreEqual(100.0, LDirected[2], 1E-4);
    // the direction in the world, not in the space of an entity
    Assert.AreEqual(0.0, LDirection[0], 1E-6);
    Assert.AreEqual(1.0, LDirection[2], 1E-6);
  finally
    LLighting.Free;
  end;
end;

procedure TTestQ3LightForPoint.DovrebbeRinormalizzareSeUnCampioneEInUnMuro;
var
  LLighting: TQ3EntityLighting;
  LGrid: TBspLightGrid;
  LAmbient, LDirected, LDirection: TQ3Vec3;
begin
  LLighting := LightingOf(nil);
  try
    LGrid := SmallGrid(40, 80);
    // the cell (1, 0, 0) is in a wall: no light at all
    FillChar(LGrid.Data[8], 8, 0);
    LLighting.SetGrid(LGrid);
    // half way on x: the sample in the wall had half of the weight, the others are scaled back to a whole (without
    // that the light would be 40)
    Assert.IsTrue(LLighting.LightForPoint(Point(32, 0, 0), LAmbient, LDirected, LDirection));
    Assert.AreEqual(80.0, LDirected[0], 1E-4);
  finally
    LLighting.Free;
  end;
end;

procedure TTestQ3LightForPoint.DovrebbeDareLaLuceDelCSuOaDm1;
var
  LFiles: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LWorld: IQ3RenderWorld;
  LLighting: TQ3EntityLighting;
  LCases, LActual, LGolden: TStringList;
  LWords: TArray<string>;
  LLine: string;
  LNumber, LAnswer: Integer;
  LAmbient, LDirected, LDirection: TQ3Vec3;
begin
  LSystem := MapSystem('oa_dm1', LFiles);
  LWorld := LSystem.WorldLoader.Load('maps/oa_dm1.bsp');
  Assert.IsTrue(Assigned(LWorld), 'oa_dm1 must load');
  LLighting := LightingOf(LWorld);
  LActual := TStringList.Create;
  LCases := TTestFiles.Lines(TTestFiles.FindFileUp('Tests\Data\Q3Render\light.oa_dm1.cases.txt'));
  try
    LNumber := 0;
    for LLine in LCases do
    begin
      LWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) < 4) or (LWords[0] <> 'point') then
        Continue;
      if LLighting.LightForPoint(Point(FromHex(LWords[1]), FromHex(LWords[2]), FromHex(LWords[3])), LAmbient,
        LDirected, LDirection) then
        LAnswer := 1
      else
        LAnswer := 0;
      LActual.Add(Format('case %d %d %.8x %.8x %.8x %.8x %.8x %.8x %.8x %.8x %.8x', [LNumber, LAnswer, Bits(LAmbient[0]),
        Bits(LAmbient[1]), Bits(LAmbient[2]), Bits(LDirected[0]), Bits(LDirected[1]), Bits(LDirected[2]),
        Bits(LDirection[0]), Bits(LDirection[1]), Bits(LDirection[2])]).ToLower);
      Inc(LNumber);
    end;
    Assert.IsTrue(LNumber > 500, 'the cases of the golden');
    if GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_LIGHT_OUT') <> '' then
      LActual.SaveToFile(GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_LIGHT_OUT'));
    LGolden := TTestFiles.Lines(TTestFiles.FindFileUp('Tests\Data\Q3Render\light.oa_dm1.golden.txt'));
    try
      TTestGolden.AssertSameLines(LGolden, LActual);
    finally
      LGolden.Free;
    end;
  finally
    LCases.Free;
    LActual.Free;
    LLighting.Free;
  end;
end;

procedure TTestQ3LightForPoint.DovrebbeDareFalsoComeIlCSuOaCtf2;
var
  LFiles: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LWorld: IQ3RenderWorld;
  LLighting: TQ3EntityLighting;
  LAmbient, LDirected, LDirection: TQ3Vec3;
  LMask: IInterface;
begin
  // the patches of oa_ctf2 give an invalid operation of the FPU while the map loads: the C goes on, so does the test
  LMask := TQ3FloatMask.Enter;
  LSystem := MapSystem('oa_ctf2', LFiles);
  LWorld := LSystem.WorldLoader.Load('maps/oa_ctf2.bsp');
  Assert.IsTrue(Assigned(LWorld), 'oa_ctf2 must load');
  LLighting := LightingOf(LWorld);
  try
    // lightgen run on oa_ctf2: "case 0 0 ..." (light grid mismatch: lightGridData is NULL)
    Assert.IsFalse(LLighting.LightForPoint(Point(0, 0, 0), LAmbient, LDirected, LDirection));
  finally
    LLighting.Free;
  end;
end;

procedure TTestQ3LightForPoint.LAdattatoreDovrebbeScrivereLaLuceNellaMemoriaDelModulo;
var
  LFiles: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LRecorder: TQ3RecordingRenderer;
  LRecorderIntf: IQ3HostRenderer;
  LMemory: TFlatMemory;
  LMemoryIntf: IQvmMemory;
  LStream: TMemoryStream;
  LRenderer: IQ3HostRenderer;
  LCases, LGolden: TStringList;
  LWords, LExpected: TArray<string>;
  LPoint: TQ3HostVec3;
  LIndex: Integer;
begin
  LSystem := MapSystem('oa_dm1', LFiles);
  LRecorder := TQ3RecordingRenderer.Create;
  LRecorderIntf := LRecorder;
  LMemory := TFlatMemory.Create;
  LMemoryIntf := LMemory;
  LStream := TMemoryStream.Create;
  LCases := TTestFiles.Lines(TTestFiles.FindFileUp('Tests\Data\Q3Render\light.oa_dm1.cases.txt'));
  LGolden := TTestFiles.Lines(TTestFiles.FindFileUp('Tests\Data\Q3Render\light.oa_dm1.golden.txt'));
  try
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(LRecorderIntf, LSystem, TGlCallRecorder.Create(LStream),
      nil, NoTime);
    LRenderer.LoadWorld('maps/oa_dm1.bsp');
    // the first case of the golden with some light
    for LIndex := 0 to LGolden.Count - 1 do
      if LGolden[LIndex].Split([' '])[3] <> '00000000' then
        Break;
    Assert.IsTrue(LIndex < LGolden.Count, 'a lit case');
    LWords := LCases[LIndex].Split([' ']);
    LExpected := LGolden[LIndex].Split([' ']);
    LPoint[0] := FromHex(LWords[1]);
    LPoint[1] := FromHex(LWords[2]);
    LPoint[2] := FromHex(LWords[3]);
    Assert.AreEqual(1, LRenderer.LightForPoint(LMemoryIntf, LPoint, AMBIENT_ADDRESS, DIRECTED_ADDRESS,
      DIRECTION_ADDRESS));
    Assert.AreEqual(1, LRecorder.CallCount('LightForPoint'), 'the recorder still counts the call');
    Assert.AreEqual(LExpected[3], IntToHex(Cardinal(LMemory.ReadInt32(AMBIENT_ADDRESS)), 8).ToLower);
    Assert.AreEqual(LExpected[8], IntToHex(Cardinal(LMemory.ReadInt32(DIRECTED_ADDRESS + 8)), 8).ToLower);
    Assert.AreEqual(LExpected[11], IntToHex(Cardinal(LMemory.ReadInt32(DIRECTION_ADDRESS + 8)), 8).ToLower);
    LRenderer := nil;
  finally
    LGolden.Free;
    LCases.Free;
    LStream.Free;
  end;
end;

procedure TTestQ3LightForPoint.LAdattatoreSenzaMondoDovrebbeRispondereZero;
var
  LFiles: TMemoryFiles;
  LKeep: IQ3RenderFiles;
  LRecorderIntf: IQ3HostRenderer;
  LMemory: IQvmMemory;
  LStream: TMemoryStream;
  LRenderer: IQ3HostRenderer;
  LPoint: TQ3HostVec3;
begin
  LFiles := TMemoryFiles.Create;
  LKeep := LFiles;
  LRecorderIntf := TQ3RecordingRenderer.Create;
  LMemory := TFlatMemory.Create;
  LStream := TMemoryStream.Create;
  try
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(LRecorderIntf, TTestSupport.BuildSystem(LKeep, []),
      TGlCallRecorder.Create(LStream), nil, NoTime);
    LPoint[0] := 0;
    LPoint[1] := 0;
    LPoint[2] := 0;
    // tr.world is NULL: the C would crash, the adapter keeps the answer of the recorder
    Assert.AreEqual(0, LRenderer.LightForPoint(LMemory, LPoint, AMBIENT_ADDRESS, DIRECTED_ADDRESS, DIRECTION_ADDRESS));
    Assert.AreEqual(0, LMemory.ReadInt32(AMBIENT_ADDRESS));
    LRenderer := nil;
  finally
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3LightForPoint);

end.
