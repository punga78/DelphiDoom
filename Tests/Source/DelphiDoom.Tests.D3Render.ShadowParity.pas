{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the light and shadow geometry of the Doom 3 frontend   }
{                                                                              }
{  Parity with the real R_CreateLightTris, R_CreateShadowVolume, the turbo     }
{  shadows, R_MakeShadowFrustums and the silhouette functions of Doom 3,       }
{  compiled with bcc32c by Tools\Verifica\255\Build-Harness-Shadow.ps1         }
{  (Tests\Data\D3Render\shadow). Written for the repository.                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ShadowParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Render\shadow\scenarios run by the classes of IdTech4\D3Render gives the lines
  ///   the real C++ wrote in the golden: indexes, bytes and counts the same, floats within 4 ULP
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderShadowParity = class
  public
    [Test]
    [TestCase('cubo dentro la luce', 'cube_inside')]
    [TestCase('cubo a meta', 'cube_partial')]
    [TestCase('cubo illuminato sul retro', 'cube_backfaces')]
    [TestCase('stanza con la luce dentro', 'room_inside')]
    [TestCase('cubo girato e centro fuori', 'cube_rotated')]
    [TestCase('due cubi uno fuori', 'two_cubes')]
    [TestCase('quadrato verso la luce', 'quad_front')]
    [TestCase('quadrato di spalle', 'quad_back')]
    [TestCase('quadrato rovesciato (lato posteriore)', 'quad_reversed')]
    [TestCase('cubo md5 in posa', 'md5_cube_posed')]
    [TestCase('md5 con vertici separati dalla posa', 'md5_split')]
    [TestCase('md5 con texture specchiata', 'md5_mirror')]
    [TestCase('md5 con tangenti non levigate', 'md5_unsmoothed')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
    [Test]
    procedure DovrebbeChiudereIlVolumeDelCubo;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.SurfaceCleanup.Intf,
  DelphiDoom.D3Render.InteractionCull,
  DelphiDoom.D3Render.LightTrisBuilder, DelphiDoom.D3Render.TurboShadowBuilder,
  DelphiDoom.D3Render.ShadowVolumeBuilder, DelphiDoom.D3Render.ModelsSurfaceCleanup,
  DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Deform.Types, DelphiDoom.Models.Static.DeformBuilder,
  DelphiDoom.D3Render.DeformedSurface, DelphiDoom.D3Render.ProcAreaModel, DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.IdLib.Math.Vec2;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\shadow';
  MAX_ULPS = 4;

type
  TScenario = record
    Light: TD3RenderLightParms;
    EntityOrigin: TIdVec3;
    Quarter: Integer;
    BackFaces: Boolean;
    Reverse: Boolean;
    Deform: Boolean;
    // deform 2: the material asks for unsmoothed tangents (the dominant triangles)
    Unsmoothed: Boolean;
    Verts: TArray<TD3SourceVertex>;
    Posed: TArray<TIdVec3>;
    Indexes: TArray<Integer>;
  end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Num(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

function LoadScenario(const AFileName: string): TScenario;
var
  LLines: TStringList;
  LLine: string;
  LParts: TArray<string>;
  LVerts: TList<TD3SourceVertex>;
  LPosed: TList<TIdVec3>;
  LIndexes: TList<Integer>;
  LVertex: TD3SourceVertex;
begin
  Result := Default(TScenario);
  Result.Light.PointLight := True;
  Result.Light.Axis := TIdMat3.Identity;
  LLines := TStringList.Create;
  LVerts := TList<TD3SourceVertex>.Create;
  LPosed := TList<TIdVec3>.Create;
  LIndexes := TList<Integer>.Create;
  try
    LLines.LoadFromFile(AFileName);
    for LLine in LLines do
    begin
      LParts := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LParts) = 0) or LParts[0].StartsWith('#') then
        Continue;
      if LParts[0] = 'light' then
      begin
        Result.Light.Origin := TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]));
        Result.Light.LightRadius := TIdVec3.Create(Num(LParts[4]), Num(LParts[5]), Num(LParts[6]));
        Result.Light.LightCenter := TIdVec3.Create(Num(LParts[7]), Num(LParts[8]), Num(LParts[9]));
      end
      else if LParts[0] = 'entity' then
      begin
        Result.EntityOrigin := TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]));
        Result.Quarter := StrToInt(LParts[4]);
      end
      else if LParts[0] = 'backfaces' then
        Result.BackFaces := LParts[1] <> '0'
      else if LParts[0] = 'reverse' then
        Result.Reverse := LParts[1] <> '0'
      else if LParts[0] = 'deform' then
      begin
        Result.Deform := LParts[1] <> '0';
        Result.Unsmoothed := LParts[1] = '2';
      end
      else if LParts[0] = 'p' then
        LPosed.Add(TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3])))
      else if LParts[0] = 'v' then
      begin
        LVertex.Xyz := TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]));
        LVertex.S := Num(LParts[4]);
        LVertex.T := Num(LParts[5]);
        LVerts.Add(LVertex);
      end
      else if LParts[0] = 't' then
      begin
        LIndexes.Add(StrToInt(LParts[1]));
        LIndexes.Add(StrToInt(LParts[2]));
        LIndexes.Add(StrToInt(LParts[3]));
      end;
    end;
    Result.Verts := LVerts.ToArray;
    Result.Posed := LPosed.ToArray;
    Result.Indexes := LIndexes.ToArray;
  finally
    LIndexes.Free;
    LPosed.Free;
    LVerts.Free;
    LLines.Free;
  end;
end;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

function BoundsText(const ABounds: TGeoBounds): string;
begin
  Result := Format(' %s %s %s %s %s %s', [Bits(ABounds.Mins.X), Bits(ABounds.Mins.Y), Bits(ABounds.Mins.Z),
    Bits(ABounds.Maxs.X), Bits(ABounds.Maxs.Y), Bits(ABounds.Maxs.Z)]);
end;

function IndexesText(const ATag: string; const AIndexes: TArray<Integer>): string;
var
  LIndex: Integer;
begin
  Result := ATag;
  for LIndex := 0 to High(AIndexes) do
    Result := Result + ' ' + IntToStr(AIndexes[LIndex]);
end;

procedure AddCullInfo(const ALines: TStrings; const ATri: ID3TriSurface; const ACullInfo: TD3CullInfo);
var
  LText: string;
  LIndex: Integer;
begin
  if ACullInfo.HasFacing then
  begin
    LText := 'FACING ';
    for LIndex := 0 to High(ACullInfo.Facing) do
      LText := LText + IntToStr(ACullInfo.Facing[LIndex]);
    ALines.Add(LText);
  end
  else
    ALines.Add('FACING NONE');
  if ACullInfo.CullBitsAllFront then
    ALines.Add('CULLBITS ALL')
  else if Length(ACullInfo.CullBits) > 0 then
  begin
    LText := 'CULLBITS';
    for LIndex := 0 to High(ACullInfo.CullBits) do
      LText := LText + ' ' + IntToStr(ACullInfo.CullBits[LIndex]);
    ALines.Add(LText);
  end
  else
    ALines.Add('CULLBITS NONE');
end;

procedure AddLightTris(const ALines: TStrings; const ATag: string; const AMade: Boolean;
  const ALightTris: TD3LightTriangles);
begin
  if not AMade then
  begin
    ALines.Add(ATag + ' NULL');
    Exit;
  end;
  ALines.Add(Format('%s %d BOUNDS', [ATag, Length(ALightTris.Indexes)]) + BoundsText(ALightTris.Bounds));
  ALines.Add(IndexesText('IDX', ALightTris.Indexes));
end;

procedure AddShadow(const ALines: TStrings; const ATag: string; const AMade: Boolean;
  const AVolume: TD3ShadowVolume);
var
  LIndex: Integer;
begin
  if not AMade then
  begin
    ALines.Add(ATag + ' NULL');
    Exit;
  end;
  ALines.Add(Format('%s %d %d %d %d %d CLEARED %d', [ATag, AVolume.NumVerts, Length(AVolume.Indexes),
    AVolume.NumShadowIndexesNoCaps, AVolume.NumShadowIndexesNoFrontCaps, AVolume.ShadowCapPlaneBits,
    Ord(AVolume.Bounds.IsCleared)]));
  for LIndex := 0 to High(AVolume.Verts) do
    ALines.Add(Format('VERT %s %s %s %s', [Bits(AVolume.Verts[LIndex].X), Bits(AVolume.Verts[LIndex].Y),
      Bits(AVolume.Verts[LIndex].Z), Bits(AVolume.Verts[LIndex].W)]));
  ALines.Add(IndexesText('IDX', AVolume.Indexes));
end;

// the tangents of the deformed surface (R_DeriveTangents when the backend draws it)
procedure AddTangents(const ALines: TStrings; const ATri: ID3TriSurface; const AUnsmoothed: Boolean);
var
  LVertexes: ID3SurfaceVertexes;
  LVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
begin
  Assert.IsTrue(Supports(ATri, ID3SurfaceVertexes, LVertexes), 'the posed surface has its vertexes');
  LVerts := LVertexes.DrawVerts;
  ALines.Add(Format('TANGENTS %d %d', [Length(LVerts), Ord(AUnsmoothed)]));
  for LIndex := 0 to High(LVerts) do
    ALines.Add(Format('TANGENT %d %s %s %s %s %s %s %s %s %s', [LIndex, Bits(LVerts[LIndex].Normal.X),
      Bits(LVerts[LIndex].Normal.Y), Bits(LVerts[LIndex].Normal.Z), Bits(LVerts[LIndex].Tangents[0].X),
      Bits(LVerts[LIndex].Tangents[0].Y), Bits(LVerts[LIndex].Tangents[0].Z), Bits(LVerts[LIndex].Tangents[1].X),
      Bits(LVerts[LIndex].Tangents[1].Y), Bits(LVerts[LIndex].Tangents[1].Z)]));
end;

// the deform info on the reference pose and the surface of the pose, as TD3Md5RenderModel makes them
function DeformedSurface(const AScenario: TScenario; const ALines: TStrings): ID3TriSurface;
var
  LVerts: TArray<TStaticDrawVert>;
  LInfo: TStaticDeformInfo;
  LIndex: Integer;
  LTexCoords: TArray<TIdVec2>;
begin
  SetLength(LVerts, Length(AScenario.Verts));
  for LIndex := 0 to High(LVerts) do
  begin
    LVerts[LIndex].Clear;
    LVerts[LIndex].Xyz.X := AScenario.Verts[LIndex].Xyz.X;
    LVerts[LIndex].Xyz.Y := AScenario.Verts[LIndex].Xyz.Y;
    LVerts[LIndex].Xyz.Z := AScenario.Verts[LIndex].Xyz.Z;
    LVerts[LIndex].St.X := AScenario.Verts[LIndex].S;
    LVerts[LIndex].St.Y := AScenario.Verts[LIndex].T;
  end;
  LInfo := TStaticDeformBuilder.Build(LVerts, AScenario.Indexes, AScenario.Unsmoothed);
  ALines.Add(Format('DEFORM %d %d %d %d %d %d', [LInfo.NumSourceVerts, LInfo.NumOutputVerts, LInfo.NumIndexes,
    Length(LInfo.SilEdges), LInfo.NumMirroredVerts, LInfo.NumDupVerts]));
  ALines.Add(IndexesText('MIRROR', LInfo.MirroredVerts));
  ALines.Add(IndexesText('DUP', LInfo.DupVerts));
  SetLength(LTexCoords, Length(AScenario.Verts));
  for LIndex := 0 to High(LTexCoords) do
  begin
    LTexCoords[LIndex].X := AScenario.Verts[LIndex].S;
    LTexCoords[LIndex].Y := AScenario.Verts[LIndex].T;
  end;
  Result := TD3DeformedSurface.Make(LInfo, TD3DeformedSurface.SilEdges(LInfo), AScenario.Posed, LTexCoords);
end;

procedure RunScenario(const AScenario: TScenario; const ALines: TStrings; out ACpuVolume: TD3ShadowVolume);
var
  LLight: TD3RenderLightLocal;
  LAxis: TIdMat3;
  LMatrix: TD3Matrix4;
  LCleanup: ID3SurfaceCleanup;
  LTri: ID3TriSurface;
  LCullInfo: TD3CullInfo;
  LLightTris: TD3LightTriangles;
  LVolume: TD3ShadowVolume;
  LStatic: TD3ShadowVolumeBuilder;
  LIndex, LPlane: Integer;
  LText: string;
  LFrustum: TD3ShadowFrustum;
  LEdges: TArray<TD3SilEdge>;
  LMade: Boolean;
begin
  LLight := TD3RenderLightLocal.Create(0);
  LStatic := TD3ShadowVolumeBuilder.Create;
  try
    LLight.Parms := AScenario.Light;
    LLight.Derive;
    for LIndex := 0 to High(LLight.ShadowFrustums) do
    begin
      LFrustum := LLight.ShadowFrustums[LIndex];
      LText := Format('FRUSTUM %d %d %d', [LIndex, LFrustum.NumPlanes, Ord(LFrustum.MakeClippedPlanes)]);
      for LPlane := 0 to 5 do
        LText := LText + Format(' %s %s %s %s', [Bits(LFrustum.Planes[LPlane].A), Bits(LFrustum.Planes[LPlane].B),
          Bits(LFrustum.Planes[LPlane].C), Bits(LFrustum.Planes[LPlane].D)]);
      ALines.Add(LText);
    end;

    LAxis := TIdMat3.Identity;
    for LIndex := 1 to AScenario.Quarter do
      LAxis := LAxis * TIdMat3.Create(0, 1, 0, -1, 0, 0, 0, 0, 1);
    LMatrix := TD3Transform.AxisToModelMatrix(LAxis, AScenario.EntityOrigin);

    if AScenario.Deform then
      LTri := DeformedSurface(AScenario, ALines)
    else
    begin
      LCleanup := TD3ModelsSurfaceCleanup.Create(nil);
      if AScenario.Reverse then
        LTri := LCleanup.Cleanup(AScenario.Verts, TD3ProcAreaModel.ReverseTriangles(AScenario.Indexes))
      else
        LTri := LCleanup.Cleanup(AScenario.Verts, AScenario.Indexes);
    end;
    LEdges := LTri.SilEdges;
    ALines.Add(Format('CLEAN %d %d %d %d', [LTri.NumVerts, LTri.NumIndexes, Length(LEdges), Ord(LTri.PerfectHull)]));
    ALines.Add(IndexesText('IDX', LTri.Indexes));
    ALines.Add(IndexesText('SIL', LTri.SilIndexes));
    for LIndex := 0 to High(LEdges) do
      ALines.Add(Format('EDGE %d %d %d %d', [LEdges[LIndex].P1, LEdges[LIndex].P2, LEdges[LIndex].V1,
        LEdges[LIndex].V2]));
    ALines.Add('BOUNDS' + BoundsText(LTri.Bounds));

    LCullInfo := Default(TD3CullInfo);
    TD3InteractionCull.CalcFacing(LMatrix, LTri, LLight, LCullInfo);
    TD3InteractionCull.CalcCullBits(LMatrix, LTri, LLight, LCullInfo);
    AddCullInfo(ALines, LTri, LCullInfo);

    LCullInfo := Default(TD3CullInfo);
    LMade := TD3LightTrisBuilder.CreateLightTris(LMatrix, LTri, LLight, AScenario.BackFaces, LCullInfo, LLightTris);
    AddLightTris(ALines, 'LIGHT', LMade, LLightTris);

    LCullInfo := Default(TD3CullInfo);
    LMade := TD3TurboShadowBuilder.CreateVertexProgram(LMatrix, LTri, LLight, LCullInfo, LVolume);
    AddShadow(ALines, 'VPTURBO', LMade, LVolume);

    LCullInfo := Default(TD3CullInfo);
    LMade := TD3TurboShadowBuilder.CreateCpu(LMatrix, LTri, LLight, LCullInfo, ACpuVolume);
    AddShadow(ALines, 'CPUTURBO', LMade, ACpuVolume);

    LCullInfo := Default(TD3CullInfo);
    LMade := LStatic.CreateShadowVolume(LMatrix, LTri, LLight, LCullInfo, LVolume);
    AddShadow(ALines, 'STATIC', LMade, LVolume);

    // a deferred light surface: the shadow first, then the light triangles on the same cull info
    LCullInfo := Default(TD3CullInfo);
    LMade := TD3TurboShadowBuilder.CreateVertexProgram(LMatrix, LTri, LLight, LCullInfo, LVolume);
    AddShadow(ALines, 'DEFERRED', LMade, LVolume);
    AddCullInfo(ALines, LTri, LCullInfo);
    LMade := TD3LightTrisBuilder.CreateLightTris(LMatrix, LTri, LLight, AScenario.BackFaces, LCullInfo, LLightTris);
    AddLightTris(ALines, 'LIGHTAFTER', LMade, LLightTris);
    if AScenario.Deform then
      AddTangents(ALines, LTri, AScenario.Unsmoothed);
  finally
    LStatic.Free;
    LLight.Free;
  end;
end;

function Ordered(const ABits: Cardinal): Int64;
begin
  if ABits and $80000000 <> 0 then
    Result := -Int64(ABits and $7FFFFFFF)
  else
    Result := ABits;
end;

function SameLine(const AExpected, AActual: string): Boolean;
var
  LExpected, LActual: TArray<string>;
  LIndex: Integer;
  LFloats: Boolean;
begin
  if AExpected = AActual then
    Exit(True);
  LExpected := AExpected.Split([' ']);
  LActual := AActual.Split([' ']);
  if Length(LExpected) <> Length(LActual) then
    Exit(False);
  LFloats := (LExpected[0] = 'FRUSTUM') or (LExpected[0] = 'BOUNDS') or (LExpected[0] = 'LIGHT') or
    (LExpected[0] = 'LIGHTAFTER') or (LExpected[0] = 'VERT') or (LExpected[0] = 'TANGENT');
  for LIndex := 0 to High(LExpected) do
  begin
    if LExpected[LIndex] = LActual[LIndex] then
      Continue;
    if not LFloats or (Length(LExpected[LIndex]) <> 8) or (Length(LActual[LIndex]) <> 8) then
      Exit(False);
    if Abs(Ordered(StrToUInt('$' + LExpected[LIndex])) - Ordered(StrToUInt('$' + LActual[LIndex]))) > MAX_ULPS then
      Exit(False);
  end;
  Result := True;
end;

// Edges with the same two planes (the dangling edges of one triangle) are sorted by qsort in the C++, which does not
// keep their order (and bcc32c and MSVC differ); Framework\Models keeps the order of definition. So the runs of EDGE
// lines and the silhouette quads of the volumes (the first noCaps indexes, six for every edge) are compared sorted
procedure Canonicalize(const ALines: TStringList);
var
  LIndex, LStart, LNoCaps, LQuad, LValue: Integer;
  LRun, LQuads: TStringList;
  LParts, LIndexes: TArray<string>;
  LText: string;
begin
  LRun := TStringList.Create;
  LQuads := TStringList.Create;
  try
    LIndex := 0;
    LNoCaps := -1;
    while LIndex < ALines.Count do
    begin
      LParts := ALines[LIndex].Split([' ']);
      if (LParts[0] = 'EDGE') then
      begin
        LStart := LIndex;
        LRun.Clear;
        while (LIndex < ALines.Count) and ALines[LIndex].StartsWith('EDGE ') do
        begin
          LRun.Add(ALines[LIndex]);
          Inc(LIndex);
        end;
        LRun.Sort;
        for LValue := 0 to LRun.Count - 1 do
          ALines[LStart + LValue] := LRun[LValue];
        Continue;
      end;
      if ((LParts[0] = 'VPTURBO') or (LParts[0] = 'CPUTURBO') or (LParts[0] = 'STATIC') or
        (LParts[0] = 'DEFERRED')) and (Length(LParts) > 3) then
        LNoCaps := StrToInt(LParts[3])
      else if (LParts[0] = 'IDX') and (LNoCaps > 0) then
      begin
        LIndexes := Copy(LParts, 1, Length(LParts) - 1);
        LQuads.Clear;
        for LQuad := 0 to LNoCaps div 6 - 1 do
          LQuads.Add(string.Join(' ', Copy(LIndexes, LQuad * 6, 6)));
        LQuads.Sort;
        LText := 'IDX';
        for LQuad := 0 to LQuads.Count - 1 do
          LText := LText + ' ' + LQuads[LQuad];
        for LValue := (LNoCaps div 6) * 6 to High(LIndexes) do
          LText := LText + ' ' + LIndexes[LValue];
        ALines[LIndex] := LText;
        LNoCaps := -1;
      end
      else if LParts[0] = 'IDX' then
        LNoCaps := -1;
      Inc(LIndex);
    end;
  finally
    LQuads.Free;
    LRun.Free;
  end;
end;

{ TTestD3RenderShadowParity }

procedure TTestD3RenderShadowParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LGolden, LActual: TStringList;
  LIndex: Integer;
  LCpu: TD3ShadowVolume;
begin
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    RunScenario(LoadScenario(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn')), LActual, LCpu);
    Canonicalize(LGolden);
    Canonicalize(LActual);
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LActual.Count, Format('riga %d mancante: %s', [LIndex + 1, LGolden[LIndex]]));
      Assert.IsTrue(SameLine(LGolden[LIndex], LActual[LIndex]), Format('riga %d%satteso: %s%sottenuto: %s',
        [LIndex + 1, sLineBreak, LGolden[LIndex], sLineBreak, LActual[LIndex]]));
    end;
    Assert.AreEqual(LGolden.Count, LActual.Count, 'numero di righe');
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

procedure TTestD3RenderShadowParity.DovrebbeChiudereIlVolumeDelCubo;
var
  LLines: TStringList;
  LCpu: TD3ShadowVolume;
  LEdges: TDictionary<Int64, Integer>;
  LTriangle, LCorner, LFrom, LTo, LCount: Integer;
  LKey: Int64;
begin
  // a closed cube gives a closed volume: every directed edge of a triangle has its reverse in another triangle
  LLines := TStringList.Create;
  LEdges := TDictionary<Int64, Integer>.Create;
  try
    RunScenario(LoadScenario(TPath.Combine(DataFolder, 'scenarios\cube_partial.scn')), LLines, LCpu);
    Assert.IsTrue(Length(LCpu.Indexes) > 0);
    for LTriangle := 0 to Length(LCpu.Indexes) div 3 - 1 do
      for LCorner := 0 to 2 do
      begin
        LFrom := LCpu.Indexes[LTriangle * 3 + LCorner];
        LTo := LCpu.Indexes[LTriangle * 3 + (LCorner + 1) mod 3];
        LKey := Int64(LFrom) shl 32 or LTo;
        if LEdges.TryGetValue(LKey, LCount) then
          LEdges[LKey] := LCount + 1
        else
          LEdges.Add(LKey, 1);
      end;
    for LKey in LEdges.Keys do
    begin
      LFrom := LKey shr 32;
      LTo := LKey and $FFFFFFFF;
      Assert.IsTrue(LEdges.TryGetValue(Int64(LTo) shl 32 or LFrom, LCount),
        Format('il bordo %d-%d non ha il rovescio', [LFrom, LTo]));
      Assert.AreEqual(LEdges[LKey], LCount, Format('bordo %d-%d', [LFrom, LTo]));
    end;
  finally
    LEdges.Free;
    LLines.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderShadowParity);

end.
