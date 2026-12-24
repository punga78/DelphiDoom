{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the MD4 skeletal      }
{  models: parity with the C (md4.golden.txt, Tools\Verifica\254\md4gen.c) and }
{  their way through the model table, the front end and the backend            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Md4;
{$I DelphiDoom.Tests.inc}

{$Q-}
{$R-}

interface

uses
  DUnitX.TestFramework, System.Classes, DelphiDoom.Models.Md4.Intf, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Tests.Q3Render.Support;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3Md4 = class
  strict private
    FFiles: TMemoryFiles;
    FKeep: IQ3RenderFiles;
    FSystem: IQ3RenderSystem;
    procedure AddData(const AName: string);
    procedure LoadLines(const AName: string; ALines: TStrings; out AModel: IMd4Model);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareEDeformareComeIlCDiQuake;
    [Test]
    procedure DovrebbeRegistrareLeShaderDiTuttiILivelliDiDettaglio;
    [Test]
    procedure UnMd4ConIlNomeDiUnMd3DovrebbeEssereRiconosciutoDallIdentificativo;
    [Test]
    procedure DovrebbeSpostareGliIndiciDeiVerticiGiaPresenti;
    [Test]
    procedure DovrebbeMettereNellaListaLeSuperficiDelPrimoLivelloEDisegnarle;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, DelphiDoom.Decl.Q3Shader.Calc.Types,
  DelphiDoom.Decl.Q3Shader.Calc.FuncTables, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Factory,
  DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Q3Render.Types,
  DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Frame.Renderer,
  DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Backend.Surfaces, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden;

const
  SHADER_MAX_VERTEXES = 1000;

function Bits(const AValue: Single): Cardinal;
begin
  Result := PCardinal(@AValue)^;
end;

function FromBits(AValue: Cardinal): Single;
begin
  Result := PSingle(@AValue)^;
end;

function Hex(AValue: Cardinal): string;
begin
  Result := LowerCase(IntToHex(AValue, 8));
end;

procedure Hash(var AHash: Cardinal; AValue: Cardinal);
var
  LByte: Integer;
begin
  for LByte := 0 to 3 do
    AHash := (AHash xor ((AValue shr (8 * LByte)) and $FF)) * 16777619;
end;

function NewTess: TQ3ShaderTess;
begin
  Result := Default(TQ3ShaderTess);
  SetLength(Result.Xyz, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.Normal, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.TexCoords, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.VertexColors, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.Indexes, SHADER_MAX_VERTEXES * 6);
end;

function SkinLine(ATessellator: TQ3SurfaceTessellator; const AModel: IMd4Model; const AWords: TStrings): string;
var
  LTess: TQ3ShaderTess;
  LSurface, LFrame, LOldFrame, LBase, LVertex, LAxis, LIndex: Integer;
  LBackLerp: Cardinal;
  LXyz, LNormal, LSt, LIndexes: Cardinal;
begin
  LSurface := StrToInt(AWords[1]);
  LFrame := StrToInt(AWords[2]);
  LOldFrame := StrToInt(AWords[3]);
  LBackLerp := StrToUInt('$' + AWords[4]);
  LBase := StrToInt(AWords[5]);
  LTess := NewTess;
  LTess.NumVertexes := LBase;
  LTess.NumIndexes := LBase;
  ATessellator.SkinnedMesh(LTess, AModel, LSurface, LFrame, LOldFrame, FromBits(LBackLerp));
  LXyz := 2166136261;
  LNormal := 2166136261;
  LSt := 2166136261;
  LIndexes := 2166136261;
  for LVertex := LBase to LTess.NumVertexes - 1 do
  begin
    for LAxis := 0 to 2 do
    begin
      Hash(LXyz, Bits(LTess.Xyz[LVertex * 4 + LAxis]));
      Hash(LNormal, Bits(LTess.Normal[LVertex * 4 + LAxis]));
    end;
    for LAxis := 0 to 1 do
      Hash(LSt, Bits(LTess.TexCoords[LVertex * 4 + LAxis]));
  end;
  for LIndex := LBase to LTess.NumIndexes - 1 do
    Hash(LIndexes, Cardinal(LTess.Indexes[LIndex]));
  Result := Format('skin %d %d %d %s %d -> %d %d %s %s %s %s', [LSurface, LFrame, LOldFrame, Hex(LBackLerp), LBase,
    LTess.NumVertexes, LTess.NumIndexes, Hex(LXyz), Hex(LNormal), Hex(LSt), Hex(LIndexes)]);
end;

procedure TTestQ3Md4.Setup;
begin
  FFiles := TMemoryFiles.Create;
  FKeep := FFiles;
  AddData('small.md4');
  AddData('big.md4');
  AddData('version.md4');
  AddData('noframes.md4');
  FSystem := TTestSupport.BuildSystem(FKeep, []);
end;

procedure TTestQ3Md4.TearDown;
begin
  FSystem := nil;
  FKeep := nil;
end;

procedure TTestQ3Md4.AddData(const AName: string);
begin
  FFiles.Add(AName, TFile.ReadAllBytes(TTestFiles.DataFile('Q3Render', 'md4' + PathDelim + AName)));
end;

procedure TTestQ3Md4.LoadLines(const AName: string; ALines: TStrings; out AModel: IMd4Model);
var
  LHandle, LLod, LSurface: Integer;
  LLevel: TMd4Lod;
  LMins, LMaxs: TQ3RenderVec3;
  LOrigin: TQ3RenderVec3;
  LAxis: TQ3RenderAxis;
begin
  AModel := nil;
  LHandle := FSystem.Models.Register(AnsiString(AName));
  if LHandle = 0 then
  begin
    ALines.Add('load ' + AName + ' failed');
    Exit;
  end;
  AModel := FSystem.Models.GetMd4(LHandle);
  Assert.IsNotNull(AModel, AName);
  ALines.Add(Format('load %s frames %d bones %d lods %d', [AName, AModel.NumFrames, AModel.NumBones,
    AModel.NumLods]));
  for LLod := 0 to AModel.NumLods - 1 do
  begin
    LLevel := AModel.Lods[LLod];
    for LSurface := 0 to High(LLevel.Surfaces) do
      ALines.Add(Format('surface %d %d %s %s verts %d triangles %d', [LLod, LSurface,
        string(LLevel.Surfaces[LSurface].Name), string(LLevel.Surfaces[LSurface].Shader),
        Length(LLevel.Surfaces[LSurface].Vertexes), Length(LLevel.Surfaces[LSurface].Triangles) div 3]));
  end;
  Assert.IsFalse(FSystem.Models.ModelBounds(LHandle, LMins, LMaxs));
  ALines.Add(Format('bounds %s %s %s %s %s %s', [Hex(Bits(LMins[0])), Hex(Bits(LMins[1])), Hex(Bits(LMins[2])),
    Hex(Bits(LMaxs[0])), Hex(Bits(LMaxs[1])), Hex(Bits(LMaxs[2]))]));
  ALines.Add(Format('tag %d', [Ord(FSystem.Models.LerpTag(LHandle, 0, 0, 0.5, 'tag_weapon', LOrigin, LAxis))]));
end;

procedure TTestQ3Md4.DovrebbeCaricareEDeformareComeIlCDiQuake;
var
  LCases, LGolden, LExpected, LActual, LWords: TStringList;
  LLine: string;
  LModel: IMd4Model;
  LTables: TQ3FuncTables;
  LTessellator: TQ3SurfaceTessellator;
begin
  LCases := nil;
  LGolden := nil;
  LExpected := TStringList.Create;
  LActual := TStringList.Create;
  LWords := TStringList.Create;
  LTables := TQ3FuncTables.Create;
  LTessellator := TQ3SurfaceTessellator.Create(
    procedure
    begin
    end,
    procedure
    begin
    end, LTables.SinTable, TMd4Factory.CreateSkinner);
  try
    LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'md4.cases.txt'));
    LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'md4.golden.txt'));
    // the draw surfaces are checked on the front end by their own test
    for LLine in LGolden do
      if not LLine.StartsWith('drawsurf ') then
        LExpected.Add(LLine);
    LWords.Delimiter := ' ';
    LModel := nil;
    for LLine in LCases do
    begin
      LWords.DelimitedText := LLine;
      if LWords[0] = 'load' then
        LoadLines(LWords[1], LActual, LModel)
      else
        LActual.Add(SkinLine(LTessellator, LModel, LWords));
    end;
    TTestGolden.AssertSameLines(LExpected, LActual);
  finally
    LTessellator.Free;
    LTables.Free;
    LWords.Free;
    LActual.Free;
    LExpected.Free;
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3Md4.DovrebbeRegistrareLeShaderDiTuttiILivelliDiDettaglio;
var
  LName: string;
  LFound: Integer;
begin
  Assert.AreEqual(1, FSystem.Models.Register('small.md4'));
  LFound := 0;
  for LName in FSystem.Shaders.DefectiveNames do
    if SameText(LName, 'models/md4/torso') or SameText(LName, 'models/md4/head') or
      SameText(LName, 'models/md4/low') then
      Inc(LFound);
  Assert.AreEqual(3, LFound);
  Assert.IsNull(FSystem.Models.GetModel(1));
  Assert.AreEqual(0, FSystem.Models.LodCount(1));
end;

procedure TTestQ3Md4.UnMd4ConIlNomeDiUnMd3DovrebbeEssereRiconosciutoDallIdentificativo;
begin
  FFiles.Add('models/skeleton.md3', TFile.ReadAllBytes(TTestFiles.DataFile('Q3Render', 'md4\small.md4')));
  FFiles.Add('models/skeleton_1.md3', TTestSupport.Md3Bytes('models/md4/lower'));
  Assert.AreEqual(1, FSystem.Models.Register('models/skeleton.md3'));
  Assert.IsNotNull(FSystem.Models.GetMd4(1));
  Assert.IsNull(FSystem.Models.GetModel(1));
  Assert.IsNull(FSystem.Models.GetModelLod(1, 1));
end;

procedure TTestQ3Md4.DovrebbeSpostareGliIndiciDeiVerticiGiaPresenti;
var
  LTables: TQ3FuncTables;
  LTessellator: TQ3SurfaceTessellator;
  LTess: TQ3ShaderTess;
  LModel: IMd4Model;
  LSurface: TMd4Surface;
  LIndex: Integer;
begin
  LModel := FSystem.Models.GetMd4(FSystem.Models.Register('small.md4'));
  LSurface := LModel.Lods[0].Surfaces[0];
  LTables := TQ3FuncTables.Create;
  LTessellator := TQ3SurfaceTessellator.Create(
    procedure
    begin
    end,
    procedure
    begin
    end, LTables.SinTable, TMd4Factory.CreateSkinner);
  try
    LTess := NewTess;
    // a batch that already has a quad: four vertexes, six indexes. The C would add 6 to the vertex numbers
    LTess.NumVertexes := 4;
    LTess.NumIndexes := 6;
    LTessellator.SkinnedMesh(LTess, LModel, 0, 0, 0, 0);
    for LIndex := 0 to High(LSurface.Triangles) do
      Assert.AreEqual(4 + LSurface.Triangles[LIndex], LTess.Indexes[6 + LIndex]);
    Assert.AreEqual(4 + Integer(Length(LSurface.Vertexes)), LTess.NumVertexes);
  finally
    LTessellator.Free;
    LTables.Free;
  end;
end;

procedure TTestQ3Md4.DovrebbeMettereNellaListaLeSuperficiDelPrimoLivelloEDisegnarle;
var
  LTable: TQ3ShaderTable;
  LTableKeeper: IQ3ShaderTable;
  LStream: TMemoryStream;
  LRecorder: IGlCallRecorder;
  LRenderer: TQ3Renderer;
  LIdentity: TQ3HandleMapper;
  LEntity: TQ3RefEntity;
  LRefDef: TQ3RefDef;
  LItem: TQ3DrawSurf;
  LIndex, LFirst, LCount: Integer;
  LSubs: TList<Integer>;
begin
  LEntity := Default(TQ3RefEntity);
  LEntity.ReType := RT_MODEL;
  LEntity.HModel := FSystem.Models.Register('small.md4');
  LEntity.Axis[0][0] := 1;
  LEntity.Axis[1][1] := 1;
  LEntity.Axis[2][2] := 1;
  LEntity.Origin[0] := 150;
  // R_AddAnimSurfaces does not look at RF_THIRD_PERSON, and frames the model does not have are reset
  LEntity.RenderFx := RF_THIRD_PERSON;
  LEntity.Frame := 40;
  LEntity.OldFrame := -1;
  LEntity.BackLerp := 0.5;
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
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  LTableKeeper := LTable;
  LTable.RegisterExternalShaders;
  LStream := TMemoryStream.Create;
  LSubs := TList<Integer>.Create;
  LRenderer := nil;
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    LIdentity :=
      function(AHandle: Integer): Integer
      begin
        Result := AHandle;
      end;
    LRenderer := TQ3Renderer.Create(LRecorder, LTableKeeper, FSystem.Models, LIdentity, LIdentity,
      TQ3RenderSettings.Defaults, 640, 480,
      function: Integer
      begin
        Result := 0;
      end);
    LRenderer.BeginFrame;
    LRenderer.ClearScene;
    LRenderer.AddRefEntity(LEntity);
    LRenderer.RenderScene(LRefDef);
    LRenderer.EndFrame('md4');
    LFirst := LRenderer.Front.LastResult.FirstDrawSurf;
    LCount := LRenderer.Front.LastResult.NumDrawSurfs;
    for LIndex := LFirst to LFirst + LCount - 1 do
    begin
      LItem := LRenderer.Front.DrawList.Item(LIndex);
      if LItem.Surface.Kind = skMd4 then
        LSubs.Add(LItem.Surface.Sub);
    end;
    Assert.AreEqual<Integer>(2, LSubs.Count, 'the two surfaces of the first level of detail');
    Assert.IsTrue(LSubs.Contains(0) and LSubs.Contains(1));
    Assert.AreEqual<Integer>(2, LRenderer.Backend.Stats.Md4Drawn);
    Assert.AreEqual<Integer>(0, LRenderer.Backend.Stats.SkippedMd4);
  finally
    LRenderer.Free;
    LSubs.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Md4);

end.
