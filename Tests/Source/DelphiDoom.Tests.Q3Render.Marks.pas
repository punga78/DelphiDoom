{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the marks on the      }
{  walls (RE_MarkFragments)                                                    }
{                                                                              }
{  Tests\Data\Q3Render\marks.oa_dm1.golden.txt and marks.oa_ctf2.golden.txt    }
{  are the output of the REAL R_MarkFragments of tr_marks.c of Quake III over  }
{  the world loaded by the real loaders of tr_bsp.c (Tools\Verifica\254\       }
{  build-marks.sh, bcc32c with SSE floats) for the cases of the files          }
{  marks.<map>.cases.txt (the same ones the C reads). The shaders are made up  }
{  in the same way on both sides (flags from the index of the shader). The     }
{  maps are oa_dm1 (planar faces) and oa_ctf2 (patch grids) of pak1-maps.pk3   }
{  of OpenArena: those two tests are ignored when OpenArena is not there. The  }
{  others use the BSP sample of the map file tests                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Marks;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3MarkFragments = class
  public
    [Test]
    procedure DovrebbeRifiutareUnMondoNullo;
    [Test]
    procedure DovrebbeNonDareFrammentiSenzaPunti;
    [Test]
    procedure DovrebbeTagliareIlSegnoSulPavimentoDellaStanza;
    [Test]
    procedure DovrebbeSaltareLeSuperficiSenzaSegni;
    [Test]
    procedure DovrebbeFermarsiAlNumeroMassimoDiFrammenti;
    [Test]
    procedure DovrebbeLasciareFuoriUnFrammentoCheNonStaNeiPunti;
    [Test]
    procedure DovrebbeMettereIlSegnoAncheSulleGriglie;
    [Test]
    procedure DovrebbeLeggereIFlagDagliShaderDelMondo;
    [Test]
    [Category('OpenArena')]
    procedure DovrebbeDareGliStessiFrammentiDelCSuOaDm1;
    [Test]
    [Category('OpenArena')]
    procedure DovrebbeDareGliStessiFrammentiDelCSulleGriglieDiOaCtf2;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Zip, System.Generics.Collections,
  DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Types, DelphiDoom.Decl.Q3Shader.Calc.FloatMask,
  DelphiDoom.MathCore.Patch.Intf,
  DelphiDoom.MathCore.Patch.Types, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Mark.Types,
  DelphiDoom.Q3Render.Mark.Fragments,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden, DelphiDoom.Tests.Q3Render.Support,
  DelphiDoom.Tests.MapFile.BspSample;

const
  ROOM_FACE = 0;
  ROOM_FIRST_PATCH = 3;

type
  /// <summary>The room of the BSP sample (variant 0) with the files and the system that keep it</summary>
  TMarkRoom = record
    Files: IQ3RenderFiles;
    System: IQ3RenderSystem;
    World: IQ3RenderWorld;
  end;

function LoadRoom(const AScripts: TArray<TPair<string, string>>): TMarkRoom;
var
  LFiles: TMemoryFiles;
  LBuilder: TBspSampleBuilder;
begin
  LFiles := TMemoryFiles.Create;
  Result.Files := LFiles;
  LBuilder := TBspSampleBuilder.Create;
  try
    LFiles.Add('maps/room.bsp', LBuilder.Build(0));
  finally
    LBuilder.Free;
  end;
  Result.System := TTestSupport.BuildSystem(Result.Files, AScripts);
  Result.World := Result.System.WorldLoader.Load('maps/room.bsp');
  Assert.IsTrue(Assigned(Result.World), 'the room must load');
end;

function Vec(AX, AY, AZ: Single): TQ3Vec3;
begin
  Result[0] := AX;
  Result[1] := AY;
  Result[2] := AZ;
end;

/// <summary>The polygon of CG_ImpactMark for a mark on the floor (the normal straight up, no rotation)</summary>
function FloorSquare(AX, AY, ARadius: Single): TArray<TQ3Vec3>;
begin
  // the order of CG_ImpactMark for the normal (0, 0, 1): axis[1] is y and axis[2] is x, so the polygon turns
  // clockwise seen from above (the other way the planes of its sides would keep what is outside)
  Result := [Vec(AX - ARadius, AY - ARadius, 0), Vec(AX - ARadius, AY + ARadius, 0),
    Vec(AX + ARadius, AY + ARadius, 0), Vec(AX + ARadius, AY - ARadius, 0)];
end;

/// <summary>Flags for every surface of the world: AFlags on the ones of the kind given, none on the others</summary>
function FlagsFor(const AWorld: IQ3RenderWorld; AKind: TQ3SurfaceKind; AFlags: Integer): TArray<TQ3MarkSurfaceFlags>;
var
  LSurfaces: TArray<TQ3WorldSurface>;
  LIndex: Integer;
begin
  LSurfaces := AWorld.GetSurfaces;
  SetLength(Result, Length(LSurfaces));
  for LIndex := 0 to High(LSurfaces) do
  begin
    Result[LIndex] := Default(TQ3MarkSurfaceFlags);
    if LSurfaces[LIndex].Kind = AKind then
      Result[LIndex].SurfaceFlags := AFlags;
  end;
end;

/// <summary>
///   The flags of the made up shaders of marksgen.c: shader k (the first one of the lump with that name) has
///   SURF_NOIMPACT when k mod 5 = 1, SURF_NOMARKS when k mod 5 = 4 and CONTENTS_FOG when k mod 7 = 4; a face of too
///   many points has the default shader, with no flags
/// </summary>
function MadeUpFlags(const AWorld: IQ3RenderWorld): TArray<TQ3MarkSurfaceFlags>;
var
  LNames: TArray<AnsiString>;
  LSurfaces: TArray<TQ3WorldSurface>;
  LFirst: TArray<Integer>;
  LIndex, LOther, LShader: Integer;
begin
  LNames := AWorld.ShaderNames;
  SetLength(LFirst, Length(LNames));
  for LIndex := 0 to High(LNames) do
  begin
    LFirst[LIndex] := LIndex;
    for LOther := 0 to LIndex - 1 do
      if LNames[LOther] = LNames[LIndex] then
      begin
        LFirst[LIndex] := LOther;
        Break;
      end;
  end;
  LSurfaces := AWorld.GetSurfaces;
  SetLength(Result, Length(LSurfaces));
  for LIndex := 0 to High(LSurfaces) do
  begin
    Result[LIndex] := Default(TQ3MarkSurfaceFlags);
    LShader := LSurfaces[LIndex].ShaderNum;
    if LSurfaces[LIndex].UsesDefaultShader or (LShader < 0) or (LShader >= Length(LFirst)) then
      Continue;
    if LFirst[LShader] mod 5 = 1 then
      Result[LIndex].SurfaceFlags := Result[LIndex].SurfaceFlags or SURF_NOIMPACT;
    if LFirst[LShader] mod 5 = 4 then
      Result[LIndex].SurfaceFlags := Result[LIndex].SurfaceFlags or SURF_NOMARKS;
    if LFirst[LShader] mod 7 = 4 then
      Result[LIndex].ContentFlags := Result[LIndex].ContentFlags or CONTENTS_FOG;
  end;
end;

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

function Fnv(AHash, AValue: Cardinal): Cardinal;
var
  LByte: Integer;
begin
  Result := AHash;
  for LByte := 0 to 3 do
    Result := (Result xor ((AValue shr (8 * LByte)) and 255)) * 16777619;
end;

/// <summary>The cases of marksgen.c run through the library, written as marksgen.c writes them</summary>
procedure RunCases(AMarks: TQ3MarkFragments; const ACasesFile: string; AOutput: TStrings);
var
  LCases: TStringList;
  LWords: TArray<string>;
  LLine: string;
  LPoints: TArray<TQ3Vec3>;
  LProjection: TQ3Vec3;
  LResult: TQ3MarkResult;
  LNumber, LMaxPoints, LMaxFragments, LCount, LIndex, LAxis, LTotal, LPoint: Integer;
  LHash, LFragmentHash: Cardinal;
begin
  LCases := TTestFiles.Lines(ACasesFile);
  try
    LNumber := 0;
    for LLine in LCases do
    begin
      LWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) < 7) or (LWords[0] <> 'mark') then
        Continue;
      LMaxPoints := StrToInt(LWords[1]);
      LMaxFragments := StrToInt(LWords[2]);
      LCount := StrToInt(LWords[3]);
      for LAxis := 0 to 2 do
        LProjection[LAxis] := FromHex(LWords[4 + LAxis]);
      SetLength(LPoints, LCount);
      for LIndex := 0 to LCount - 1 do
        for LAxis := 0 to 2 do
          LPoints[LIndex][LAxis] := FromHex(LWords[7 + 3 * LIndex + LAxis]);
      LResult := AMarks.Mark(LPoints, LProjection, LMaxPoints, LMaxFragments);
      LTotal := 0;
      for LIndex := 0 to LResult.FragmentCount - 1 do
        if LResult.Fragments[LIndex].FirstPoint + LResult.Fragments[LIndex].NumPoints > LTotal then
          LTotal := LResult.Fragments[LIndex].FirstPoint + LResult.Fragments[LIndex].NumPoints;
      LHash := 2166136261;
      for LIndex := 0 to LTotal - 1 do
        for LAxis := 0 to 2 do
          LHash := Fnv(LHash, Bits(LResult.Points[LIndex][LAxis]));
      AOutput.Add(Format('case %d %d %d %.8x', [LNumber, LResult.FragmentCount, LTotal, LHash]).ToLower);
      for LIndex := 0 to LResult.FragmentCount - 1 do
      begin
        LFragmentHash := 2166136261;
        for LPoint := 0 to LResult.Fragments[LIndex].NumPoints - 1 do
          for LAxis := 0 to 2 do
            LFragmentHash := Fnv(LFragmentHash,
              Bits(LResult.Points[LResult.Fragments[LIndex].FirstPoint + LPoint][LAxis]));
        AOutput.Add(Format('f %d %d %.8x', [LResult.Fragments[LIndex].FirstPoint, LResult.Fragments[LIndex].NumPoints,
          LFragmentHash]).ToLower);
      end;
      Inc(LNumber);
    end;
  finally
    LCases.Free;
  end;
end;

/// <summary>A map of pak1-maps.pk3 of OpenArena against the golden of the C</summary>
procedure CompareWithTheC(const AMap: string; AExpectGrids: Boolean);
var
  LFolder, LCasesFile, LGoldenFile: string;
  LZip: TZipFile;
  LBytes: TBytes;
  LFiles: TMemoryFiles;
  LKeep: IQ3RenderFiles;
  LSystem: IQ3RenderSystem;
  LWorld: IQ3RenderWorld;
  LMarks: TQ3MarkFragments;
  LActual, LGolden: TStringList;
  LMask: IInterface;
begin
  // the patches of oa_ctf2 give an invalid operation of the FPU while the map loads: the C goes on, so does the test
  LMask := TQ3FloatMask.Enter;
  LFolder := TTestSupport.OpenArenaFolder;
  LCasesFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\marks.' + AMap + '.cases.txt');
  LGoldenFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\marks.' + AMap + '.golden.txt');
  Assert.IsTrue((LCasesFile <> '') and (LGoldenFile <> ''), 'the cases and the golden of ' + AMap + ' must be there');
  // the map of pak1-maps.pk3, the one the golden was made with (pak6-patch088 has another oa_ctf2)
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'baseoa\pak1-maps.pk3'), zmRead);
    LZip.Read('maps/' + AMap + '.bsp', LBytes);
  finally
    LZip.Free;
  end;
  LFiles := TMemoryFiles.Create;
  LKeep := LFiles;
  LFiles.Add('maps/' + AMap + '.bsp', LBytes);
  LSystem := TTestSupport.BuildSystem(LKeep, nil);
  LWorld := LSystem.WorldLoader.Load(AnsiString('maps/' + AMap + '.bsp'));
  Assert.IsTrue(Assigned(LWorld), AMap + ' must load');
  Assert.AreEqual(AExpectGrids, LWorld.PatchCount > 0, 'the grids of ' + AMap);
  LMarks := TQ3MarkFragments.Create(LWorld, MadeUpFlags(LWorld));
  LActual := TStringList.Create;
  try
    RunCases(LMarks, LCasesFile, LActual);
    if GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_MARKS_OUT') <> '' then
      LActual.SaveToFile(GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_MARKS_OUT') + '.' + AMap);
    LGolden := TTestFiles.Lines(LGoldenFile);
    try
      TTestGolden.AssertSameLines(LGolden, LActual);
    finally
      LGolden.Free;
    end;
  finally
    LActual.Free;
    LMarks.Free;
  end;
end;

{ TTestQ3MarkFragments }

procedure TTestQ3MarkFragments.DovrebbeRifiutareUnMondoNullo;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3MarkFragments.Create(nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3MarkFragments.DovrebbeNonDareFrammentiSenzaPunti;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LResult: TQ3MarkResult;
begin
  LRoom := LoadRoom([]);
  LMarks := TQ3MarkFragments.Create(LRoom.World, nil);
  try
    LResult := LMarks.Mark(nil, Vec(0, 0, -20), 384, 128);
    Assert.AreEqual(0, LResult.FragmentCount);
    Assert.AreEqual(0, LResult.PointCount);
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeTagliareIlSegnoSulPavimentoDellaStanza;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LResult: TQ3MarkResult;
  LIndex: Integer;
begin
  LRoom := LoadRoom([]);
  // the grids take no marks here: only the floor (two triangles cut along the diagonal); the mark is on the front
  // side of the plane of the only node, where the leaf with the surfaces is
  LMarks := TQ3MarkFragments.Create(LRoom.World, FlagsFor(LRoom.World, skGrid, SURF_NOMARKS));
  try
    LResult := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 128);
    Assert.AreEqual(2, LResult.FragmentCount, 'one fragment for each triangle of the floor');
    Assert.AreEqual(0, LResult.Fragments[0].FirstPoint);
    Assert.AreEqual(LResult.Fragments[0].NumPoints, LResult.Fragments[1].FirstPoint);
    Assert.AreEqual(LResult.PointCount, LResult.Fragments[0].NumPoints + LResult.Fragments[1].NumPoints);
    Assert.IsTrue(LResult.PointCount >= 6, 'two triangles at least');
    for LIndex := 0 to LResult.PointCount - 1 do
    begin
      Assert.AreEqual(Single(0), LResult.Points[LIndex][2], 'on the floor');
      Assert.IsTrue((LResult.Points[LIndex][0] >= 3.5) and (LResult.Points[LIndex][0] <= 36.5), 'inside the mark');
      Assert.IsTrue((LResult.Points[LIndex][1] >= 3.5) and (LResult.Points[LIndex][1] <= 36.5), 'inside the mark');
    end;
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeSaltareLeSuperficiSenzaSegni;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LFlags: TArray<TQ3MarkSurfaceFlags>;
begin
  LRoom := LoadRoom([]);
  LFlags := FlagsFor(LRoom.World, skGrid, SURF_NOMARKS);
  LFlags[ROOM_FACE].SurfaceFlags := SURF_NOIMPACT;
  LMarks := TQ3MarkFragments.Create(LRoom.World, LFlags);
  try
    Assert.AreEqual(0, LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 128).FragmentCount, 'noimpact');
    LFlags[ROOM_FACE].SurfaceFlags := 0;
    LFlags[ROOM_FACE].ContentFlags := CONTENTS_FOG;
  finally
    LMarks.Free;
  end;
  LMarks := TQ3MarkFragments.Create(LRoom.World, LFlags);
  try
    Assert.AreEqual(0, LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 128).FragmentCount, 'fog');
    // a projection that goes along the floor makes a sharp angle with it: no mark
    Assert.AreEqual(0, LMarks.Mark(FloorSquare(20, 20, 16), Vec(20, 0, 0), 384, 128).FragmentCount, 'angle');
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeFermarsiAlNumeroMassimoDiFrammenti;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LResult: TQ3MarkResult;
begin
  LRoom := LoadRoom([]);
  LMarks := TQ3MarkFragments.Create(LRoom.World, FlagsFor(LRoom.World, skGrid, SURF_NOMARKS));
  try
    LResult := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 1);
    Assert.AreEqual(1, LResult.FragmentCount);
    // as the C: 0 is looked at only after a fragment is written, so it does not stop the writing
    LResult := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 0);
    Assert.AreEqual(2, LResult.FragmentCount);
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeLasciareFuoriUnFrammentoCheNonStaNeiPunti;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LWhole, LResult: TQ3MarkResult;
begin
  LRoom := LoadRoom([]);
  LMarks := TQ3MarkFragments.Create(LRoom.World, FlagsFor(LRoom.World, skGrid, SURF_NOMARKS));
  try
    LWhole := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 384, 128);
    // room for the first fragment only: the second is left out
    LResult := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), LWhole.Fragments[0].NumPoints, 128);
    Assert.AreEqual(1, LResult.FragmentCount);
    Assert.AreEqual(LWhole.Fragments[0].NumPoints, LResult.PointCount);
    LResult := LMarks.Mark(FloorSquare(20, 20, 16), Vec(0, 0, -20), 2, 128);
    Assert.AreEqual(0, LResult.FragmentCount, 'no triangle fits in two points');
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeMettereIlSegnoAncheSulleGriglie;
var
  LRoom: TMarkRoom;
  LMarks: TQ3MarkFragments;
  LFlags: TArray<TQ3MarkSurfaceFlags>;
  LResult: TQ3MarkResult;
  LGrid: IPatchGrid;
  LCenter: TPatchVertex;
  LSquare: TArray<TQ3Vec3>;
  LIndex: Integer;
begin
  LRoom := LoadRoom([]);
  // the patch of 128 x 128 at (128, 0), the second one: a mark from above on the point in its middle
  LGrid := LRoom.World.GetGrids[ROOM_FIRST_PATCH + 1];
  Assert.IsTrue(Assigned(LGrid), 'the room has patches');
  LCenter := LGrid.Vertices[(LGrid.Height div 2) * LGrid.Width + LGrid.Width div 2];
  LSquare := FloorSquare(LCenter.Position.X, LCenter.Position.Y, 8);
  for LIndex := 0 to High(LSquare) do
    LSquare[LIndex][2] := LCenter.Position.Z;
  LFlags := FlagsFor(LRoom.World, skFace, SURF_NOMARKS);
  LMarks := TQ3MarkFragments.Create(LRoom.World, LFlags);
  try
    LResult := LMarks.Mark(LSquare, Vec(0, 0, -20), 384, 128);
    Assert.IsTrue(LResult.FragmentCount > 0, 'fragments on the grid');
  finally
    LMarks.Free;
  end;
  LFlags := FlagsFor(LRoom.World, skGrid, SURF_NOMARKS);
  LMarks := TQ3MarkFragments.Create(LRoom.World, LFlags);
  try
    LResult := LMarks.Mark(LSquare, Vec(0, 0, -20), 384, 128);
    Assert.AreEqual(0, LResult.FragmentCount, 'a grid with nomarks takes none');
  finally
    LMarks.Free;
  end;
end;

procedure TTestQ3MarkFragments.DovrebbeLeggereIFlagDagliShaderDelMondo;
var
  LRoom: TMarkRoom;
  LTable: IQ3ShaderTable;
  LFlags: TArray<TQ3MarkSurfaceFlags>;
  LCount: Integer;
begin
  LRoom := LoadRoom([TPair<string, string>.Create('scripts/test.shader',
    'textures/test/wall' + sLineBreak + '{' + sLineBreak + '  surfaceparm nomarks' + sLineBreak +
    '  surfaceparm fog' + sLineBreak + '}' + sLineBreak)]);
  LTable := TQ3ShaderTable.Create(LRoom.System.Shaders);
  LFlags := TQ3MarkFragments.SurfaceFlagsOf(LRoom.World, LTable, TQ3RenderSettings.Defaults);
  Assert.AreEqual(Length(LRoom.World.GetSurfaces), Length(LFlags));
  Assert.AreEqual(SURF_NOMARKS, LFlags[ROOM_FACE].SurfaceFlags and SURF_NOMARKS, 'the floor has the wall shader');
  Assert.AreEqual(CONTENTS_FOG, LFlags[ROOM_FACE].ContentFlags and CONTENTS_FOG);
  Assert.AreEqual(0, LFlags[ROOM_FIRST_PATCH].SurfaceFlags, 'the curve shader has no script');
  // a second reading adds nothing to the table (the keys are there)
  LCount := LTable.Count;
  TQ3MarkFragments.SurfaceFlagsOf(LRoom.World, LTable, TQ3RenderSettings.Defaults);
  Assert.AreEqual(LCount, LTable.Count);
end;

procedure TTestQ3MarkFragments.DovrebbeDareGliStessiFrammentiDelCSuOaDm1;
begin
  CompareWithTheC('oa_dm1', False);
end;

procedure TTestQ3MarkFragments.DovrebbeDareGliStessiFrammentiDelCSulleGriglieDiOaCtf2;
begin
  CompareWithTheC('oa_ctf2', True);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MarkFragments);

end.
