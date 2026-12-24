{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the stencil shadows   }
{  against the real C                                                          }
{                                                                              }
{  Tests\Data\Q3Render\shadow.<name>.golden.txt is the output of the REAL      }
{  tr_shadows.c of Quake III (Tools\Verifica\254\build-shadow.sh, bcc32c, x87  }
{  at 24 bits) for the cases of shadow.<name>.cases.txt: synthetic shapes      }
{  (closed, open, degenerate, a vertex with more than MAX_EDGE_DEFS edges, the }
{  limits of the vertexes and of the stencil bits, RB_ShadowFinish), the md3    }
{  surfaces of sarge of OpenArena 0.8.8 tessellated by RB_SurfaceMesh, batches  }
{  of the faces of oa_dm1 and oa_ctf2 (pak1-maps.pk3) and the shadow batches of }
{  a game between two programs (Tests.Quake3.NetShadow). The replays need only  }
{  the files; the cases that come from OpenArena are made again and compared    }
{  with the files when OpenArena is there                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.ShadowParity;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, System.Classes;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3ShadowParity = class
  strict private
    procedure Replay(const AName: string);
    procedure CompareCases(const AName: string; ACases: TStrings);
  public
    [Test]
    procedure ICasiSinteticiDovrebberoEssereQuelliDelFile;
    [Test]
    procedure DovrebbeDareLeChiamateDelCSuiCasiSintetici;
    [Test]
    procedure DovrebbeDareLeChiamateDelCSuiModelliDiSarge;
    [Test]
    procedure DovrebbeDareLeChiamateDelCSulleFacceDiOaDm1;
    [Test]
    procedure DovrebbeDareLeChiamateDelCSulleFacceDiOaCtf2;
    [Test]
    procedure DovrebbeDareLeChiamateDelCSuiBatchDiUnaPartita;
    [Test]
    [Category('OpenArena')]
    procedure ICasiDeiModelliDiSargeDovrebberoEssereQuelliDelFile;
    [Test]
    [Category('OpenArena')]
    procedure ICasiDelleFacceDelleMappeDovrebberoEssereQuelliDelFile;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Zip, DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.Types,
  DelphiDoom.Decl.Q3Shader.Calc.FuncTables, DelphiDoom.Decl.Q3Shader.Calc.FloatMask,
  DelphiDoom.Models.Static.Md3.Types, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Static.Factory,
  DelphiDoom.MapFile.Bsp.RenderTypes, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Backend.Surfaces,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden, DelphiDoom.Tests.Q3Render.Support,
  DelphiDoom.Tests.Q3Render.ShadowCases, DelphiDoom.Models.Md4.Factory;

const
  SARGE_MODELS: array[0..2] of string = ('lower', 'upper', 'head');
  // the batches of faces: at most so many vertexes (RB_ShadowTessEnd wants fewer than 500) and faces
  WORLD_BATCHES = 24;
  WORLD_BATCH_VERTEXES = 400;
  WORLD_BATCH_FACES = 40;

function Vec(AX, AY, AZ: Single): TQ3Vec3;
begin
  Result[0] := AX;
  Result[1] := AY;
  Result[2] := AZ;
end;

/// <summary>
///   The light directions of the cases, one after the other: numbers that a float holds exactly, so that the cases
///   made at 32 and at 64 bits are the same (the length need not be one)
/// </summary>
function LightOf(AIndex: Integer): TQ3Vec3;
begin
  case AIndex mod 5 of
    0:
      Result := Vec(0.4375, -0.3125, 0.84375);
    1:
      Result := Vec(-0.6875, 0.5, 0.53125);
    2:
      Result := Vec(0, 0, 1);
    3:
      Result := Vec(0.125, 0.90625, -0.21875);
  else
    Result := Vec(-0.328125, -0.765625, 0.203125);
  end;
end;

procedure AddPoint(var ATess: TQ3ShaderTess; const APoint: TQ3Vec3);
var
  LAxis: Integer;
begin
  for LAxis := 0 to 2 do
    ATess.Xyz[ATess.NumVertexes * 4 + LAxis] := APoint[LAxis];
  Inc(ATess.NumVertexes);
end;

procedure AddTriangle(var ATess: TQ3ShaderTess; AFirst, ASecond, AThird: Integer);
begin
  ATess.Indexes[ATess.NumIndexes] := AFirst;
  ATess.Indexes[ATess.NumIndexes + 1] := ASecond;
  ATess.Indexes[ATess.NumIndexes + 2] := AThird;
  Inc(ATess.NumIndexes, 3);
end;

function Cube(AOffset: Single): TQ3ShaderTess;
const
  FACES: array[0..11, 0..2] of Integer = ((0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7), (0, 1, 5), (0, 5, 4),
    (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7));
var
  LIndex: Integer;
begin
  Result := TQ3ShadowCases.EmptyTess;
  AddPoint(Result, Vec(AOffset - 8.25, AOffset - 8.25, -3.5));
  AddPoint(Result, Vec(AOffset + 8.25, AOffset - 8.25, -3.5));
  AddPoint(Result, Vec(AOffset + 8.25, AOffset + 8.25, -3.5));
  AddPoint(Result, Vec(AOffset - 8.25, AOffset + 8.25, -3.5));
  AddPoint(Result, Vec(AOffset - 8.25, AOffset - 8.25, 13.125));
  AddPoint(Result, Vec(AOffset + 8.25, AOffset - 8.25, 13.125));
  AddPoint(Result, Vec(AOffset + 8.25, AOffset + 8.25, 13.125));
  AddPoint(Result, Vec(AOffset - 8.25, AOffset + 8.25, 13.125));
  for LIndex := 0 to High(FACES) do
    AddTriangle(Result, FACES[LIndex][0], FACES[LIndex][1], FACES[LIndex][2]);
end;

function Tetrahedron: TQ3ShaderTess;
begin
  Result := TQ3ShadowCases.EmptyTess;
  AddPoint(Result, Vec(0.125, 0.25, 0.375));
  AddPoint(Result, Vec(17.75, -3.25, 1.875));
  AddPoint(Result, Vec(-4.375, 12.625, 2.25));
  AddPoint(Result, Vec(3.25, 4.5, 19.875));
  AddTriangle(Result, 0, 2, 1);
  AddTriangle(Result, 0, 1, 3);
  AddTriangle(Result, 1, 2, 3);
  AddTriangle(Result, 2, 0, 3);
end;

/// <summary>A fan of ACount triangles around vertex 0: the centre has ACount edges (MAX_EDGE_DEFS is 32)</summary>
function Fan(ACount: Integer; AClosed: Boolean): TQ3ShaderTess;
var
  LIndex: Integer;
begin
  Result := TQ3ShadowCases.EmptyTess;
  AddPoint(Result, Vec(1.5, -2.5, 6.75));
  // the ring: binary fractions only, the same at 32 and at 64 bits
  for LIndex := 0 to ACount do
    AddPoint(Result, Vec(LIndex * 1.25 - 25, ((LIndex * LIndex) mod 17) * 0.5, 0.125 * (LIndex mod 3)));
  for LIndex := 1 to ACount do
    if AClosed or (LIndex <> ACount) then
      AddTriangle(Result, 0, LIndex, LIndex + 1);
end;

/// <summary>Degenerate triangles: a vertex twice, three on a line, and one triangle seen edge on by the light</summary>
function Degenerate: TQ3ShaderTess;
begin
  Result := TQ3ShadowCases.EmptyTess;
  AddPoint(Result, Vec(0, 0, 0));
  AddPoint(Result, Vec(10, 0, 0));
  AddPoint(Result, Vec(20, 0, 0));
  AddPoint(Result, Vec(10, 10, 0));
  AddPoint(Result, Vec(10, 10, 10));
  AddTriangle(Result, 0, 1, 2);
  AddTriangle(Result, 0, 0, 3);
  AddTriangle(Result, 1, 3, 4);
  AddTriangle(Result, 3, 1, 0);
  AddTriangle(Result, 0, 3, 1);
end;

/// <summary>A strip of AVertexes vertexes on a wave (AVertexes - 2 triangles)</summary>
function Strip(AVertexes: Integer): TQ3ShaderTess;
var
  LIndex: Integer;
begin
  Result := TQ3ShadowCases.EmptyTess;
  for LIndex := 0 to AVertexes - 1 do
    AddPoint(Result, Vec(LIndex * 1.75 - 300.25, 9.125 * (LIndex mod 2) + 0.015625 * LIndex,
      ((LIndex * 13) mod 7) * 0.6875));
  for LIndex := 0 to AVertexes - 3 do
    if LIndex mod 2 = 0 then
      AddTriangle(Result, LIndex, LIndex + 1, LIndex + 2)
    else
      AddTriangle(Result, LIndex + 1, LIndex, LIndex + 2);
end;

function SyntheticCases: TStringList;
begin
  Result := TStringList.Create;
  Result.Add(TQ3ShadowCases.TessCase('cube', 8, False, Cube(0), LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('cube-mirror', 8, True, Cube(0), LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('cube-far', 8, False, Cube(1234.5), LightOf(1)));
  Result.Add(TQ3ShadowCases.TessCase('cube-down', 8, False, Cube(-77.75), Vec(0, 0, -1)));
  Result.Add(TQ3ShadowCases.TessCase('tetrahedron', 8, False, Tetrahedron, LightOf(3)));
  Result.Add(TQ3ShadowCases.TessCase('tetrahedron-mirror', 4, True, Tetrahedron, LightOf(4)));
  Result.Add(TQ3ShadowCases.TessCase('fan-open', 8, False, Fan(20, False), LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('fan-overflow', 8, False, Fan(40, True), LightOf(1)));
  Result.Add(TQ3ShadowCases.TessCase('fan-overflow-mirror', 8, True, Fan(40, True), LightOf(2)));
  Result.Add(TQ3ShadowCases.TessCase('degenerate', 8, False, Degenerate, LightOf(2)));
  Result.Add(TQ3ShadowCases.TessCase('degenerate-side', 8, False, Degenerate, Vec(0, 1, 0)));
  Result.Add(TQ3ShadowCases.TessCase('strip-499', 8, False, Strip(499), LightOf(4)));
  // the counters beyond the vertexes of the next case are not cleared: what the strip left is there
  Result.Add(TQ3ShadowCases.TessCase('tetrahedron-after', 8, False, Tetrahedron, LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('strip-500', 8, False, Strip(500), LightOf(4)));
  Result.Add(TQ3ShadowCases.TessCase('stencil-3', 3, False, Cube(0), LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('stencil-0', 0, True, Cube(0), LightOf(0)));
  Result.Add(TQ3ShadowCases.TessCase('empty', 8, False, TQ3ShadowCases.EmptyTess, LightOf(0)));
  Result.Add(TQ3ShadowCases.FinishCase('finish-2-8', 2, 8));
  Result.Add(TQ3ShadowCases.FinishCase('finish-2-4', 2, 4));
  Result.Add(TQ3ShadowCases.FinishCase('finish-2-3', 2, 3));
  Result.Add(TQ3ShadowCases.FinishCase('finish-1-8', 1, 8));
  Result.Add(TQ3ShadowCases.FinishCase('finish-3-8', 3, 8));
  Result.Add(TQ3ShadowCases.FinishCase('finish-0-8', 0, 8));
end;

function ReadZip(const AFolder, APak, AName: string): TBytes;
var
  LZip: TZipFile;
begin
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(AFolder, 'baseoa\' + APak), zmRead);
    LZip.Read(AName, Result);
  finally
    LZip.Free;
  end;
end;

/// <summary>
///   The surfaces of the md3 of sarge of pak0.pk3 as RB_SurfaceMesh puts them in tess: three frames for each (at 0,
///   1/3 and 2/3 of the animation, with the next as the old frame and a back lerp of 0, 1/4 and 1/2)
/// </summary>
function ModelCases(const AFolder: string): TStringList;
var
  LTables: TQ3FuncTables;
  LTessellator: TQ3SurfaceTessellator;
  LModel: IMd3Model;
  LTess: TQ3ShaderTess;
  LName: string;
  LSurface, LStep, LFrame, LCase: Integer;
  LBackLerp: Single;
  LMask: IInterface;
begin
  LMask := TQ3FloatMask.Enter;
  Result := TStringList.Create;
  LTables := TQ3FuncTables.Create;
  LTessellator := TQ3SurfaceTessellator.Create(
    procedure
    begin
    end,
    procedure
    begin
    end, LTables.SinTable, TMd4Factory.CreateSkinner);
  try
    LCase := 0;
    for LName in SARGE_MODELS do
    begin
      LModel := TStaticModelFactory.CreateMd3Reader.Read(
        ReadZip(AFolder, 'pak0.pk3', 'models/players/sarge/' + LName + '.md3'), LName);
      for LSurface := 0 to LModel.NumSurfaces - 1 do
        for LStep := 0 to 2 do
        begin
          LFrame := LStep * LModel.NumFrames div 3;
          LBackLerp := LStep * 0.25;
          LTess := TQ3ShadowCases.EmptyTess;
          LTessellator.Mesh(LTess, LModel.Surfaces[LSurface], LFrame, (LFrame + 1) mod LModel.NumFrames, LBackLerp);
          Result.Add(TQ3ShadowCases.TessCase(Format('sarge-%s-%d-%d-%d', [LName, LSurface, LFrame, LCase]), 8,
            LCase mod 4 = 3, LTess, LightOf(LCase)));
          Inc(LCase);
        end;
    end;
    Result.Add(TQ3ShadowCases.FinishCase('finish', 2, 8));
  finally
    LTessellator.Free;
    LTables.Free;
  end;
end;

/// <summary>
///   Batches of consecutive faces of a map of pak1-maps.pk3 as RB_SurfaceFace puts them in tess (the faces share
///   their edges with their neighbours: the silhouettes cross the faces)
/// </summary>
function WorldCases(const AFolder, AMap: string): TStringList;
var
  LFiles: TMemoryFiles;
  LKeep: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LWorld: IQ3RenderWorld;
  LFaces: TArray<TBspFaceSurface>;
  LTess: TQ3ShaderTess;
  LBatch, LFace, LFirst, LCount, LIndex, LBase: Integer;
  LMask: IInterface;
begin
  LMask := TQ3FloatMask.Enter;
  LFiles := TMemoryFiles.Create;
  LKeep := LFiles;
  LFiles.Add('maps/' + AMap + '.bsp', ReadZip(AFolder, 'pak1-maps.pk3', 'maps/' + AMap + '.bsp'));
  LSystem := TTestSupport.BuildSystem(LKeep, nil);
  LWorld := LSystem.WorldLoader.Load(AnsiString('maps/' + AMap + '.bsp'));
  Assert.IsTrue(Assigned(LWorld), AMap + ' must load');
  LFaces := LWorld.GetFaces;
  Result := TStringList.Create;
  for LBatch := 0 to WORLD_BATCHES - 1 do
  begin
    LTess := TQ3ShadowCases.EmptyTess;
    LFirst := LBatch * (Length(LFaces) div WORLD_BATCHES);
    LCount := 0;
    LFace := LFirst;
    while (LFace < Length(LFaces)) and (LCount < WORLD_BATCH_FACES) and
      (LTess.NumVertexes + Length(LFaces[LFace].Points) <= WORLD_BATCH_VERTEXES) do
    begin
      LBase := LTess.NumVertexes;
      for LIndex := 0 to High(LFaces[LFace].Points) do
        AddPoint(LTess, Vec(LFaces[LFace].Points[LIndex].Xyz[0], LFaces[LFace].Points[LIndex].Xyz[1],
          LFaces[LFace].Points[LIndex].Xyz[2]));
      for LIndex := 0 to High(LFaces[LFace].Indexes) do
      begin
        LTess.Indexes[LTess.NumIndexes] := LBase + LFaces[LFace].Indexes[LIndex];
        Inc(LTess.NumIndexes);
      end;
      Inc(LCount);
      Inc(LFace);
    end;
    Result.Add(TQ3ShadowCases.TessCase(Format('%s-%d-%d', [AMap, LFirst, LCount]), 8, LBatch mod 5 = 4, LTess,
      LightOf(LBatch)));
  end;
  Result.Add(TQ3ShadowCases.FinishCase('finish', 2, 8));
end;

procedure TTestQ3ShadowParity.CompareCases(const AName: string; ACases: TStrings);
var
  LFile, LOut: string;
  LStored: TStringList;
begin
  // DELPHIDOOM_Q3RENDER_SHADOW_OUT=<folder>: the cases are written there, for build-shadow.sh
  LOut := GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_SHADOW_OUT');
  if LOut <> '' then
    TFile.WriteAllText(TPath.Combine(LOut, 'shadow.' + AName + '.cases.txt'), ACases.Text, TEncoding.ASCII);
  LFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\shadow.' + AName + '.cases.txt');
  Assert.IsTrue(LFile <> '', 'shadow.' + AName + '.cases.txt must be there');
  LStored := TTestFiles.Lines(LFile);
  try
    TTestGolden.AssertSameLines(LStored, ACases);
  finally
    LStored.Free;
  end;
end;

procedure TTestQ3ShadowParity.Replay(const AName: string);
var
  LCasesFile, LGoldenFile: string;
  LCases, LGolden, LActual: TStringList;
begin
  LCasesFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\shadow.' + AName + '.cases.txt');
  LGoldenFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\shadow.' + AName + '.golden.txt');
  Assert.IsTrue((LCasesFile <> '') and (LGoldenFile <> ''), 'the cases and the golden of ' + AName + ' must be there');
  LCases := TTestFiles.Lines(LCasesFile);
  LGolden := TTestFiles.Lines(LGoldenFile);
  LActual := TStringList.Create;
  try
    TQ3ShadowCases.Run(LCases, LActual);
    if GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_SHADOW_OUT') <> '' then
      LActual.SaveToFile(TPath.Combine(GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_SHADOW_OUT'),
        'shadow.' + AName + '.delphi.txt'));
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LActual.Free;
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3ShadowParity.ICasiSinteticiDovrebberoEssereQuelliDelFile;
var
  LCases: TStringList;
begin
  LCases := SyntheticCases;
  try
    CompareCases('synthetic', LCases);
  finally
    LCases.Free;
  end;
end;

procedure TTestQ3ShadowParity.DovrebbeDareLeChiamateDelCSuiCasiSintetici;
begin
  Replay('synthetic');
end;

procedure TTestQ3ShadowParity.DovrebbeDareLeChiamateDelCSuiModelliDiSarge;
begin
  Replay('sarge');
end;

procedure TTestQ3ShadowParity.DovrebbeDareLeChiamateDelCSulleFacceDiOaDm1;
begin
  Replay('oa_dm1');
end;

procedure TTestQ3ShadowParity.DovrebbeDareLeChiamateDelCSulleFacceDiOaCtf2;
begin
  Replay('oa_ctf2');
end;

procedure TTestQ3ShadowParity.DovrebbeDareLeChiamateDelCSuiBatchDiUnaPartita;
begin
  Replay('oa_dm1.live');
end;

procedure TTestQ3ShadowParity.ICasiDeiModelliDiSargeDovrebberoEssereQuelliDelFile;
var
  LCases: TStringList;
begin
  LCases := ModelCases(TTestSupport.OpenArenaFolder);
  try
    CompareCases('sarge', LCases);
  finally
    LCases.Free;
  end;
end;

procedure TTestQ3ShadowParity.ICasiDelleFacceDelleMappeDovrebberoEssereQuelliDelFile;
var
  LFolder, LMap: string;
  LCases: TStringList;
begin
  LFolder := TTestSupport.OpenArenaFolder;
  for LMap in ['oa_dm1', 'oa_ctf2'] do
  begin
    LCases := WorldCases(LFolder, LMap);
    try
      CompareCases(LMap, LCases);
    finally
      LCases.Free;
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ShadowParity);

end.
