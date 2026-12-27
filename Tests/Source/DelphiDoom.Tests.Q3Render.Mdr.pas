{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the MDR skeletal      }
{  models of ioquake3: parity with the C (mdr.golden.txt,                      }
{  Tools\Verifica\288\mdrgen.c) and their way through the model table, the     }
{  front end and the backend                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Mdr;
{$I DelphiDoom.Tests.inc}

{$Q-}
{$R-}

interface

uses
  DUnitX.TestFramework, System.Classes, System.SysUtils, System.Generics.Collections, DelphiDoom.Models.Mdr.Intf,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Tests.Q3Render.Support;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3Mdr = class
  strict private
    FFiles: TMemoryFiles;
    FKeep: IQ3RenderFiles;
    FSystem: IQ3RenderSystem;
    FSamples: TDictionary<string, TBytes>;
    procedure BuildSamples(ALines: TStrings; AOutput: TStrings);
    function LoadLines(const AName: string; ALines: TStrings): IMdrModel;
    function DrawnSurfaces(const AEntity: TQ3RefEntity; const ASettings: TQ3RenderSettings;
      out ADrawn, ASkipped: Integer): TList<Integer>;
    function PlainEntity: TQ3RefEntity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCostruireGliStessiByteDelGeneratoreDelC;
    [Test]
    procedure DovrebbeCaricareDeformareELeggereITagComeIoquake3;
    [Test]
    procedure DovrebbeRegistrareLeShaderDiTuttiILivelliDiDettaglio;
    [Test]
    procedure UnMdrMancanteDovrebbeProvareLoStessoNomeConMd3;
    [Test]
    procedure UnMd3MancanteDovrebbeProvareLoStessoNomeConMdr;
    [Test]
    procedure UnFileMdrSenzaIdentificativoDovrebbeMancare;
    [Test]
    procedure DovrebbeDisegnareIlLivelloDiDettaglioScelto;
    [Test]
    procedure UnModelloInPrimaPersonaOSenzaLivelliNonDovrebbeAggiungereSuperfici;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.Decl.Q3Shader.Calc.FuncTables,
  DelphiDoom.Models.Mdr.Types,
  DelphiDoom.Models.Mdr.Factory, DelphiDoom.Models.Mdr.BoneDecompressor, DelphiDoom.Models.MdrReader.Intf,
  DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Q3Render.Types,
  DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Frame.Renderer, DelphiDoom.Q3Render.Scene.FrontEnd,
  DelphiDoom.Q3Render.Backend.Surfaces, DelphiDoom.Models.Md4.Factory, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden, DelphiDoom.Tests.Q3Render.MdrSamples;

const
  SHADER_MAX_VERTEXES = 1000;
  REASONS: array[TMdrLoadError] of string = ('version', 'filesize', 'structure', 'noframes', 'vertexes',
    'triangles', 'outoffile', 'badindex');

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

function FileName(const AName: string): string;
begin
  Result := 'models/mdr/' + AName + '.mdr';
end;

function SizesLine: string;
var
  LScale: TMdrBoneMatrix;
  LComp: TMdrCompressedBone;
begin
  // MC_SCALE_VECT: the rotation of a compressed number 32769 (1 more than the middle) is one step
  FillChar(LComp, SizeOf(LComp), 0);
  LComp[6] := 1;
  LComp[7] := $80;
  TMdrBoneDecompressor.UnCompress(LComp, LScale);
  Result := Format('sizes header %d surface %d frame %d compframe %d vertex %d weight %d tag %d lod %d scale %s',
    [SizeOf(TMdrFileHeader), SizeOf(TMdrFileSurface), SizeOf(TMdrFileFrameHeader) + MDR_FRAME_NAME_SIZE +
    SizeOf(TMdrBoneMatrix), SizeOf(TMdrFileFrameHeader) + SizeOf(TMdrCompressedBone), SizeOf(TMdrFileVertex) +
    SizeOf(TMdrFileWeight), SizeOf(TMdrFileWeight), SizeOf(TMdrFileTag), SizeOf(TMdrFileLod), Hex(Bits(LScale[0]))]);
end;

function SkinLine(ATessellator: TQ3SurfaceTessellator; const AModel: IMdrModel; const AWords: TStrings): string;
var
  LTess: TQ3ShaderTess;
  LLod, LSurface, LFrame, LOldFrame, LBase, LVertex, LAxis, LIndex: Integer;
  LBackLerp: Cardinal;
  LXyz, LNormal, LSt, LIndexes: Cardinal;
begin
  LLod := StrToInt(AWords[2]);
  LSurface := StrToInt(AWords[3]);
  LFrame := StrToInt(AWords[4]);
  LOldFrame := StrToInt(AWords[5]);
  LBackLerp := StrToUInt('$' + AWords[6]);
  LBase := StrToInt(AWords[7]);
  LTess := NewTess;
  LTess.NumVertexes := LBase;
  LTess.NumIndexes := LBase;
  ATessellator.MdrMesh(LTess, AModel, LLod, LSurface, LFrame, LOldFrame, FromBits(LBackLerp));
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
  Result := Format('skin %s %d %d %d %d %s %d -> %d %d %s %s %s %s %s', [AWords[1], LLod, LSurface, LFrame,
    LOldFrame, Hex(LBackLerp), LBase, LTess.NumVertexes, LTess.NumIndexes, Hex(Bits(LTess.Xyz[LBase * 4])), Hex(LXyz),
    Hex(LNormal), Hex(LSt), Hex(LIndexes)]);
end;

function UncompressLine(const AHex: string): string;
var
  LComp: TMdrCompressedBone;
  LMatrix: TMdrBoneMatrix;
  LIndex: Integer;
begin
  for LIndex := 0 to High(LComp) do
    LComp[LIndex] := StrToInt('$' + Copy(AHex, LIndex * 2 + 1, 2));
  TMdrBoneDecompressor.UnCompress(LComp, LMatrix);
  Result := 'uncompress ' + AHex + ' ->';
  for LIndex := 0 to High(LMatrix) do
    Result := Result + ' ' + Hex(Bits(LMatrix[LIndex]));
end;

{ TTestQ3Mdr }

procedure TTestQ3Mdr.Setup;
begin
  FFiles := TMemoryFiles.Create;
  FKeep := FFiles;
  FSystem := TTestSupport.BuildSystem(FKeep, []);
  FSamples := TDictionary<string, TBytes>.Create;
end;

procedure TTestQ3Mdr.TearDown;
begin
  FSamples.Free;
  FSystem := nil;
  FKeep := nil;
end;

procedure TTestQ3Mdr.BuildSamples(ALines: TStrings; AOutput: TStrings);
var
  LLine: string;
  LWords: TStringList;
  LBuilder: TMdrSampleBuilder;
  LData: TBytes;
begin
  LWords := TStringList.Create;
  LBuilder := TMdrSampleBuilder.Create;
  try
    LWords.Delimiter := ' ';
    LWords.StrictDelimiter := True;
    for LLine in ALines do
    begin
      LWords.DelimitedText := LLine;
      if LWords.Count = 0 then
        Continue;
      if LWords[0] = 'model' then
        LData := LBuilder.Build(AnsiString(LWords[1]), StrToInt(LWords[3]), StrToInt(LWords[5]),
          StrToInt(LWords[7]), LWords[9] = '1', StrToInt(LWords[11]), StrToInt(LWords[13]), LWords[15] = '1')
      else if LWords[0] = 'variant' then
        LData := TMdrSampleBuilder.MakeVariant(FSamples[LWords[2]], LWords[3], StrToInt(LWords[4]))
      else
        Continue;
      FSamples.AddOrSetValue(LWords[1], LData);
      FFiles.Add(FileName(LWords[1]), LData);
      if Assigned(AOutput) then
        AOutput.Add(Format('model %s size %d fnv %s', [LWords[1], Length(LData),
          Hex(TMdrSampleBuilder.Fnv(LData))]));
    end;
  finally
    LBuilder.Free;
    LWords.Free;
  end;
end;

function TTestQ3Mdr.LoadLines(const AName: string; ALines: TStrings): IMdrModel;
var
  LReader: IMdrReader;
  LHandle, LIndex, LLod, LSurface, LVertex, LWeight: Integer;
  LFrame: TMdrFrame;
  LLevel: TMdrLod;
  LVert: TMdrVertex;
  LData, LTriangles: Cardinal;
  LMins, LMaxs: TQ3RenderVec3;
begin
  Result := nil;
  LReader := TMdrFactory.CreateReader;
  try
    LReader.Read(FSamples[AName], AnsiString(AName));
  except
    on E: EMdrException do
    begin
      ALines.Add(Format('load %s fail %s', [AName, REASONS[E.Reason]]));
      Exit;
    end;
  end;
  LHandle := FSystem.Models.Register(AnsiString(FileName(AName)));
  Assert.IsTrue(LHandle > 0, AName);
  Result := FSystem.Models.GetMdr(LHandle);
  Assert.IsNotNull(Result, AName);
  ALines.Add(Format('load %s ok name=%s frames %d bones %d lods %d tags %d', [AName, string(Result.Name),
    Result.NumFrames, Result.NumBones, Result.NumLods, Result.NumTags]));
  for LIndex := 0 to Result.NumFrames - 1 do
  begin
    LFrame := Result.Frames[LIndex];
    LData := 2166136261;
    for LVertex := 0 to High(LFrame.Bones) do
      Hash(LData, Bits(LFrame.Bones[LVertex]));
    ALines.Add(Format('frame %d %s %s %s %s %s %s %s %s %s %s name=%s bones %s', [LIndex,
      Hex(Bits(LFrame.BoundsMin[0])), Hex(Bits(LFrame.BoundsMin[1])), Hex(Bits(LFrame.BoundsMin[2])),
      Hex(Bits(LFrame.BoundsMax[0])), Hex(Bits(LFrame.BoundsMax[1])), Hex(Bits(LFrame.BoundsMax[2])),
      Hex(Bits(LFrame.LocalOrigin[0])), Hex(Bits(LFrame.LocalOrigin[1])), Hex(Bits(LFrame.LocalOrigin[2])),
      Hex(Bits(LFrame.Radius)), string(LFrame.Name), Hex(LData)]));
  end;
  for LLod := 0 to Result.NumLods - 1 do
  begin
    LLevel := Result.Lods[LLod];
    for LSurface := 0 to High(LLevel.Surfaces) do
    begin
      LData := 2166136261;
      for LVertex := 0 to High(LLevel.Surfaces[LSurface].Vertexes) do
      begin
        LVert := LLevel.Surfaces[LSurface].Vertexes[LVertex];
        Hash(LData, Bits(LVert.Normal[0]));
        Hash(LData, Bits(LVert.Normal[1]));
        Hash(LData, Bits(LVert.Normal[2]));
        Hash(LData, Bits(LVert.S));
        Hash(LData, Bits(LVert.T));
        Hash(LData, Cardinal(LVert.NumWeights));
        for LWeight := LVert.FirstWeight to LVert.FirstWeight + LVert.NumWeights - 1 do
        begin
            Hash(LData, Cardinal(LLevel.Surfaces[LSurface].Weights[LWeight].BoneIndex));
            Hash(LData, Bits(LLevel.Surfaces[LSurface].Weights[LWeight].BoneWeight));
            Hash(LData, Bits(LLevel.Surfaces[LSurface].Weights[LWeight].Offset[0]));
            Hash(LData, Bits(LLevel.Surfaces[LSurface].Weights[LWeight].Offset[1]));
            Hash(LData, Bits(LLevel.Surfaces[LSurface].Weights[LWeight].Offset[2]));
          end;
        end;
      LTriangles := 2166136261;
      for LVertex := 0 to High(LLevel.Surfaces[LSurface].Triangles) do
        Hash(LTriangles, Cardinal(LLevel.Surfaces[LSurface].Triangles[LVertex]));
      ALines.Add(Format('surface %d %d name=%s shader=%s verts %d triangles %d data %s %s', [LLod, LSurface,
        string(LLevel.Surfaces[LSurface].Name), string(LLevel.Surfaces[LSurface].Shader),
        Length(LLevel.Surfaces[LSurface].Vertexes), Length(LLevel.Surfaces[LSurface].Triangles) div 3, Hex(LData),
        Hex(LTriangles)]));
    end;
  end;
  for LIndex := 0 to Result.NumTags - 1 do
    ALines.Add(Format('tagdef %d bone %d name=%s', [LIndex, Result.Tags[LIndex].BoneIndex,
      string(Result.Tags[LIndex].Name)]));
  Assert.IsTrue(FSystem.Models.ModelBounds(LHandle, LMins, LMaxs));
  ALines.Add(Format('bounds %s %s %s %s %s %s', [Hex(Bits(LMins[0])), Hex(Bits(LMins[1])), Hex(Bits(LMins[2])),
    Hex(Bits(LMaxs[0])), Hex(Bits(LMaxs[1])), Hex(Bits(LMaxs[2]))]));
end;

procedure TTestQ3Mdr.DovrebbeCostruireGliStessiByteDelGeneratoreDelC;
var
  LCases, LGolden, LExpected, LActual: TStringList;
  LLine: string;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.cases.txt'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.golden.txt'));
  LExpected := TStringList.Create;
  LActual := TStringList.Create;
  try
    for LLine in LGolden do
      if LLine.StartsWith('model ') then
        LExpected.Add(LLine);
    BuildSamples(LCases, LActual);
    Assert.AreEqual<Integer>(17, LExpected.Count);
    TTestGolden.AssertSameLines(LExpected, LActual);
  finally
    LActual.Free;
    LExpected.Free;
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3Mdr.DovrebbeCaricareDeformareELeggereITagComeIoquake3;
var
  LCases, LGolden, LActual, LWords: TStringList;
  LLine: string;
  LModels: TDictionary<string, IMdrModel>;
  LTables: TQ3FuncTables;
  LTessellator: TQ3SurfaceTessellator;
  LHandle, LIndex: Integer;
  LOrigin: TQ3RenderVec3;
  LAxis: TQ3RenderAxis;
  LResult: Boolean;
  LText: string;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.cases.txt'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.golden.txt'));
  LActual := TStringList.Create;
  LWords := TStringList.Create;
  LModels := TDictionary<string, IMdrModel>.Create;
  LTables := TQ3FuncTables.Create;
  LTessellator := TQ3SurfaceTessellator.Create(
    procedure
    begin
    end,
    procedure
    begin
    end, LTables.SinTable, TMd4Factory.CreateSkinner, TMdrFactory.CreateSkinner);
  try
    LActual.Add(SizesLine);
    BuildSamples(LCases, LActual);
    LWords.Delimiter := ' ';
    LWords.StrictDelimiter := True;
    for LLine in LCases do
    begin
      LWords.DelimitedText := LLine;
      if LWords[0] = 'load' then
        LModels.AddOrSetValue(LWords[1], LoadLines(LWords[1], LActual))
      else if LWords[0] = 'skin' then
        LActual.Add(SkinLine(LTessellator, LModels[LWords[1]], LWords))
      else if LWords[0] = 'tag' then
      begin
        LHandle := FSystem.Models.Register(AnsiString(FileName(LWords[1])));
        LResult := FSystem.Models.LerpTag(LHandle, StrToInt(LWords[2]), StrToInt(LWords[3]),
          FromBits(StrToUInt('$' + LWords[4])), AnsiString(LWords[5]), LOrigin, LAxis);
        LText := Format('tag %s %s %s %s %s -> %d %s %s %s', [LWords[1], LWords[2], LWords[3], LWords[4], LWords[5],
          Ord(LResult), Hex(Bits(LOrigin[0])), Hex(Bits(LOrigin[1])), Hex(Bits(LOrigin[2]))]);
        for LIndex := 0 to 2 do
          LText := LText + Format(' %s %s %s', [Hex(Bits(LAxis[LIndex][0])), Hex(Bits(LAxis[LIndex][1])),
            Hex(Bits(LAxis[LIndex][2]))]);
        LActual.Add(LText);
      end
      else if LWords[0] = 'uncompress' then
        LActual.Add(UncompressLine(LWords[1]));
    end;
    // the lines of the library, to compare with the C by hand
    if GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_MDR_OUT') <> '' then
      LActual.SaveToFile(GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_MDR_OUT'));
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LTessellator.Free;
    LTables.Free;
    LModels.Free;
    LWords.Free;
    LActual.Free;
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3Mdr.DovrebbeRegistrareLeShaderDiTuttiILivelliDiDettaglio;
var
  LCases: TStringList;
  LName: string;
  LFound: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.cases.txt'));
  try
    BuildSamples(LCases, nil);
  finally
    LCases.Free;
  end;
  Assert.AreEqual(1, FSystem.Models.Register(AnsiString(FileName('packed'))));
  LFound := 0;
  for LName in FSystem.Shaders.DefectiveNames do
    if LName.StartsWith('models/mdr/packed/') then
      Inc(LFound);
  Assert.AreEqual(4, LFound, 'the four surfaces of the three levels of detail');
  Assert.IsNull(FSystem.Models.GetModel(1));
  Assert.IsNull(FSystem.Models.GetMd4(1));
  Assert.IsNotNull(FSystem.Models.GetMdr(1));
end;

procedure TTestQ3Mdr.UnMdrMancanteDovrebbeProvareLoStessoNomeConMd3;
begin
  FFiles.Add('models/thing.md3', TTestSupport.Md3Bytes('models/thing'));
  Assert.AreEqual(1, FSystem.Models.Register('models/thing.mdr'));
  Assert.IsNotNull(FSystem.Models.GetModel(1));
  Assert.IsNull(FSystem.Models.GetMdr(1));
end;

procedure TTestQ3Mdr.UnMd3MancanteDovrebbeProvareLoStessoNomeConMdr;
var
  LBuilder: TMdrSampleBuilder;
begin
  LBuilder := TMdrSampleBuilder.Create;
  try
    FFiles.Add('models/bones.mdr', LBuilder.Build('bones', 5, 1, 1, False, 1, 0, False));
  finally
    LBuilder.Free;
  end;
  Assert.AreEqual(1, FSystem.Models.Register('models/bones.md3'));
  Assert.IsNotNull(FSystem.Models.GetMdr(1));
  Assert.AreEqual(0, FSystem.Models.Register('models/nothing.md3'));
end;

procedure TTestQ3Mdr.UnFileMdrSenzaIdentificativoDovrebbeMancare;
begin
  // R_RegisterMDR wants "RDM5": an md3 with the name of an mdr is not read as an mdr, and there is no .md3
  FFiles.Add('models/fake.mdr', TTestSupport.Md3Bytes('models/fake'));
  Assert.AreEqual(0, FSystem.Models.Register('models/fake.mdr'));
  Assert.AreEqual<Integer>(1, Length(FSystem.Models.MissingNames));
end;

function TTestQ3Mdr.PlainEntity: TQ3RefEntity;
begin
  Result := Default(TQ3RefEntity);
  Result.ReType := RT_MODEL;
  Result.Axis[0][0] := 1;
  Result.Axis[1][1] := 1;
  Result.Axis[2][2] := 1;
  Result.Origin[0] := 150;
  Result.Frame := 1;
  Result.OldFrame := 2;
  Result.BackLerp := 0.5;
end;

function TTestQ3Mdr.DrawnSurfaces(const AEntity: TQ3RefEntity; const ASettings: TQ3RenderSettings;
  out ADrawn, ASkipped: Integer): TList<Integer>;
var
  LTable: TQ3ShaderTable;
  LTableKeeper: IQ3ShaderTable;
  LStream: TMemoryStream;
  LRecorder: IGlCallRecorder;
  LRenderer: TQ3Renderer;
  LIdentity: TQ3HandleMapper;
  LRefDef: TQ3RefDef;
  LItem: TQ3DrawSurf;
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
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  LTableKeeper := LTable;
  LTable.RegisterExternalShaders;
  LStream := TMemoryStream.Create;
  Result := TList<Integer>.Create;
  LRenderer := nil;
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    LIdentity :=
      function(AHandle: Integer): Integer
      begin
        Result := AHandle;
      end;
    LRenderer := TQ3Renderer.Create(LRecorder, LTableKeeper, FSystem.Models, LIdentity, LIdentity, ASettings, 640,
      480,
      function: Integer
      begin
        Result := 0;
      end);
    LRenderer.BeginFrame;
    LRenderer.ClearScene;
    LRenderer.AddRefEntity(AEntity);
    LRenderer.RenderScene(LRefDef);
    LRenderer.EndFrame('mdr');
    for LIndex := LRenderer.Front.LastResult.FirstDrawSurf to LRenderer.Front.LastResult.FirstDrawSurf +
      LRenderer.Front.LastResult.NumDrawSurfs - 1 do
    begin
      LItem := LRenderer.Front.DrawList.Item(LIndex);
      if LItem.Surface.Kind = skMdr then
        Result.Add(LItem.Surface.Lod * 100 + LItem.Surface.Sub);
    end;
    ADrawn := LRenderer.Backend.Stats.MdrDrawn;
    ASkipped := LRenderer.Backend.Stats.SkippedMdr;
  finally
    LRenderer.Free;
    LStream.Free;
  end;
end;

procedure TTestQ3Mdr.DovrebbeDisegnareIlLivelloDiDettaglioScelto;
var
  LCases: TStringList;
  LEntity: TQ3RefEntity;
  LSettings: TQ3RenderSettings;
  LSurfaces: TList<Integer>;
  LDrawn, LSkipped: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.cases.txt'));
  try
    BuildSamples(LCases, nil);
  finally
    LCases.Free;
  end;
  LEntity := PlainEntity;
  LEntity.HModel := FSystem.Models.Register(AnsiString(FileName('packed')));
  // the entity at the eye: ProjectRadius is 0 and R_ComputeLOD gives 0 before the bias. r_lodbias 1: the second
  // level (one surface); 5: past the last, the last one
  LEntity.Origin[0] := 0;
  LSettings := TQ3RenderSettings.Defaults;
  LSettings.LodBias := 1;
  LSurfaces := DrawnSurfaces(LEntity, LSettings, LDrawn, LSkipped);
  try
    Assert.AreEqual<Integer>(1, LSurfaces.Count);
    Assert.AreEqual<Integer>(100, LSurfaces[0]);
    Assert.AreEqual(1, LDrawn);
    Assert.AreEqual(0, LSkipped);
  finally
    LSurfaces.Free;
  end;
  LSettings.LodBias := 5;
  LSurfaces := DrawnSurfaces(LEntity, LSettings, LDrawn, LSkipped);
  try
    Assert.AreEqual<Integer>(1, LSurfaces.Count);
    Assert.AreEqual<Integer>(200, LSurfaces[0]);
  finally
    LSurfaces.Free;
  end;
  // a frame the model does not have is reset to 0; without the bias the first level: both surfaces
  LEntity.Frame := 40;
  LEntity.OldFrame := -1;
  LSettings.LodBias := 0;
  LSurfaces := DrawnSurfaces(LEntity, LSettings, LDrawn, LSkipped);
  try
    Assert.AreEqual<Integer>(2, LSurfaces.Count);
    Assert.IsTrue(LSurfaces.Contains(0) and LSurfaces.Contains(1));
    Assert.AreEqual(2, LDrawn);
  finally
    LSurfaces.Free;
  end;
end;

procedure TTestQ3Mdr.UnModelloInPrimaPersonaOSenzaLivelliNonDovrebbeAggiungereSuperfici;
var
  LCases: TStringList;
  LEntity: TQ3RefEntity;
  LSurfaces: TList<Integer>;
  LDrawn, LSkipped: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Render', 'mdr.cases.txt'));
  try
    BuildSamples(LCases, nil);
  finally
    LCases.Free;
  end;
  LEntity := PlainEntity;
  LEntity.HModel := FSystem.Models.Register(AnsiString(FileName('plain')));
  // personalModel: not in the main view
  LEntity.RenderFx := RF_THIRD_PERSON;
  LSurfaces := DrawnSurfaces(LEntity, TQ3RenderSettings.Defaults, LDrawn, LSkipped);
  try
    Assert.AreEqual<Integer>(0, LSurfaces.Count);
  finally
    LSurfaces.Free;
  end;
  // numLODs 0: R_MDRAddAnimSurfaces returns
  LEntity := PlainEntity;
  LEntity.HModel := FSystem.Models.Register(AnsiString(FileName('nolods')));
  LSurfaces := DrawnSurfaces(LEntity, TQ3RenderSettings.Defaults, LDrawn, LSkipped);
  try
    Assert.AreEqual<Integer>(0, LSurfaces.Count);
    Assert.AreEqual(0, LDrawn);
  finally
    LSurfaces.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Mdr);

end.
