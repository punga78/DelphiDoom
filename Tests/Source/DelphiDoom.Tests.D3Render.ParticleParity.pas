{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the particle systems of the Doom 3 render world        }
{                                                                              }
{  Parity with the real idRenderModelPrt::InstantiateDynamicModel and          }
{  idDeclParticle of Doom 3, compiled with bcc32c by                           }
{  Tools\Verifica\255\Build-Harness-Particle.ps1                               }
{  (Tests\Data\D3Render\particle). Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ParticleParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Render\particle\scenarios run by the classes of IdTech4\D3Render (the model
  ///   found by name, its snapshot for the view) gives the lines the real C++ wrote in the golden: counts, indexes,
  ///   colours and names the same, floats within <c>MAX_ULPS</c> units in the last place or <c>RELATIVE_TOLERANCE</c> of the largest float of the line (at least of 1).
  ///   With <c>DD_D3RENDER_PARTICLE_FOLDER</c> the particles of mars_city1 (commercial data, never in the repository)
  ///   are written there as a scenario and, once the harness has written its golden beside it, compared too
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderParticleParity = class
  public
    [Test]
    [TestCase('due stadi, vista e z, gravita del mondo', 'basic')]
    [TestCase('tabella, scie, strisce animate, colore dell''entita, elica e mosche', 'effects')]
    [TestCase('spostamenti del tempo del gioco, diversita e tempo di arresto', 'offsets')]
    [TestCase('vite non esatte in un float: cicli di 1049 ms', 'rounding')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
    [Test]
    procedure DovrebbeDareLeParticelleVereDiMarsCity;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Zip, System.Generics.Collections, System.Math,
  Winapi.Windows,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Types, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Decl.Factory, DelphiDoom.Decl.Particle.Types, DelphiDoom.Decl.Particle.Intf,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.ModelResolver.Intf,
  DelphiDoom.D3Render.ViewDynamicModel.Intf, DelphiDoom.D3Render.ParticleSurface.Intf, DelphiDoom.D3Render.ParticleFactory,
  DelphiDoom.Tests.D3Render.MarsCity;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\particle';
  MAX_ULPS = 4;
  // the reference is built for the x87 (wider intermediate results), Delphi keeps every step in a Single: a chain
  // with a cancellation differs by more than a few ULP; the same tolerance as the golden of the particles of
  // IdTech4\Decl (TTestDeclEffectsGolden): 2E-6 of the largest float of the line, at least of 1
  RELATIVE_TOLERANCE = 2e-6;
  SPARTICLE_FOLDER_VARIABLE = 'DD_D3RENDER_PARTICLE_FOLDER';
  SMARS_SCENARIO = 'mars_city1';
  SMARS_MAP = 'maps/game/mars_city1.map';
  SBadLine = 'scenario: bad line %s';
  SUnknownDecl = 'scenario: no particle %s';
  // inst <name> <time>, 12 shader parms, 9 + 9 axis numbers
  INST_WORDS = 1 + 1 + 1 + 12 + 9 + 9;

type
  /// <summary>A scenario run by the Delphi classes: the declarations in a manager, then the snapshots</summary>
  TParticleRunner = class
  strict private
    FLines: TStrings;
    FManager: IDeclManager;
    FResolver: ID3RenderModelResolver;
    procedure PrintDecl(const AType, AName: string);
    procedure Instantiate(const AWords: TArray<string>);
  public
    constructor Create(const ALines: TStrings);
    procedure Run(const AFileName: string);
  end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

function FloatsText(const AValues: array of Single): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AValues) do
  begin
    if LIndex > 0 then
      Result := Result + ',';
    Result := Result + Bits(AValues[LIndex]);
  end;
end;

function BoundsText(const ABounds: TGeoBounds): string;
begin
  Result := FloatsText([ABounds.Mins.X, ABounds.Mins.Y, ABounds.Mins.Z, ABounds.Maxs.X, ABounds.Maxs.Y,
    ABounds.Maxs.Z]);
end;

// atof of the C++ driver: the double of the text, then a float
function Number(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

{ TParticleRunner }

constructor TParticleRunner.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TParticleRunner.PrintDecl(const AType, AName: string);
var
  LDecl: IDecl;
  LParticle: IDeclParticle;
  LStage: TParticleStage;
  LIndex: Integer;
  LMaterial: string;
begin
  if AType = 'table' then
    LDecl := FManager.FindType(DECL_TABLE, AnsiString(AName), False)
  else
    LDecl := FManager.FindType(DECL_PARTICLE, AnsiString(AName), False);
  Assert.IsNotNull(LDecl, AName);
  FLines.Add(Format('decl %s %s ret=%d', [AType, AName, Ord(LDecl.GetState <> dsDefaulted)]));
  if not Supports(LDecl, IDeclParticle, LParticle) then
    Exit;
  FLines.Add(Format('particle %s stages=%d depth=%s bounds=%s', [AName, LParticle.GetNumStages,
    Bits(LParticle.GetDepthHack), BoundsText(LParticle.GetBounds)]));
  for LIndex := 0 to LParticle.GetNumStages - 1 do
  begin
    LStage := LParticle.GetStage(LIndex);
    if Assigned(LStage.Material) then
      LMaterial := string(LStage.Material.GetName)
    else
      LMaterial := '(null)';
    FLines.Add(Format('stage %d mat=%s count=%d cycleMsec=%d bounds=%s', [LIndex, LMaterial, LStage.TotalParticles,
      LStage.CycleMsec, BoundsText(LStage.Bounds)]));
  end;
end;

procedure TParticleRunner.Instantiate(const AWords: TArray<string>);
var
  LParms: TD3RenderEntityParms;
  LView: TD3RenderView;
  LModel, LSnapshot: ID3RenderModel;
  LViewModel: ID3ViewDynamicRenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTris: ID3TriSurface;
  LParticles: ID3ParticleSurface;
  LVerts: TArray<TParticleVertex>;
  LSurface: TD3ModelSurface;
  LIndex, LVertex: Integer;
  LAxis: array[0..8] of Single;
  LIndexes: TStringBuilder;
begin
  if Length(AWords) <> INST_WORDS then
    raise Exception.CreateFmt(SBadLine, [string.Join(' ', AWords)]);
  LModel := FResolver.FindModel(AnsiString(AWords[1] + '.prt'));
  if not Supports(LModel, ID3ViewDynamicRenderModel, LViewModel) then
    raise Exception.CreateFmt(SUnknownDecl, [AWords[1]]);
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := LModel;
  LView := Default(TD3RenderView);
  LView.Time := StrToInt(AWords[2]);
  for LIndex := 0 to 11 do
    LParms.ShaderParms[LIndex] := Number(AWords[3 + LIndex]);
  for LIndex := 0 to 8 do
    LAxis[LIndex] := Number(AWords[15 + LIndex]);
  LParms.Axis := TIdMat3.Create(LAxis[0], LAxis[1], LAxis[2], LAxis[3], LAxis[4], LAxis[5], LAxis[6], LAxis[7],
    LAxis[8]);
  for LIndex := 0 to 8 do
    LAxis[LIndex] := Number(AWords[24 + LIndex]);
  LView.ViewAxis := TIdMat3.Create(LAxis[0], LAxis[1], LAxis[2], LAxis[3], LAxis[4], LAxis[5], LAxis[6], LAxis[7],
    LAxis[8]);
  LSnapshot := LViewModel.InstantiateForView(LParms, LView);
  Assert.IsTrue(Supports(LSnapshot, ID3RenderModelSurfaces, LSurfaces));
  Assert.IsTrue(Supports(LSnapshot, ID3RenderModelGeometry, LGeometry));
  FLines.Add(Format('inst %s %d surfaces=%d', [AWords[1], LView.Time, LSurfaces.NumSurfaces]));
  LIndexes := TStringBuilder.Create;
  try
    for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
    begin
      LSurface := LSurfaces.Surface(LIndex);
      LTris := LGeometry.SurfaceGeometry(LIndex);
      Assert.IsTrue(Supports(LTris, ID3ParticleSurface, LParticles));
      LVerts := LParticles.ParticleVerts;
      FLines.Add(Format('surf %d mat=%s verts=%d indexes=%d bounds=%s', [LParticles.StageNum,
        string(LSurface.MaterialName), LTris.NumVerts, LTris.NumIndexes, BoundsText(LTris.Bounds)]));
      for LVertex := 0 to High(LVerts) do
        FLines.Add(Format(' v %d xyz=%s st=%s col=%d,%d,%d,%d', [LVertex,
          FloatsText([LVerts[LVertex].Xyz.X, LVerts[LVertex].Xyz.Y, LVerts[LVertex].Xyz.Z]),
          FloatsText([LVerts[LVertex].St[0], LVerts[LVertex].St[1]]), LVerts[LVertex].Color[0],
          LVerts[LVertex].Color[1], LVerts[LVertex].Color[2], LVerts[LVertex].Color[3]]));
      LIndexes.Clear;
      LIndexes.Append(' idx');
      for LVertex := 0 to LTris.NumIndexes - 1 do
        LIndexes.Append(' ').Append(LTris.Indexes[LVertex]);
      FLines.Add(LIndexes.ToString);
    end;
  finally
    LIndexes.Free;
  end;
end;

procedure TParticleRunner.Run(const AFileName: string);
var
  LScenario: TStringList;
  LText: TStringBuilder;
  LDecls: TList<TPair<string, string>>;
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LWords: TArray<string>;
  LLine: string;
  LIndex, LDecl: Integer;
  LInDecl: Boolean;
begin
  LScenario := TStringList.Create;
  LText := TStringBuilder.Create;
  LDecls := TList<TPair<string, string>>.Create;
  try
    LScenario.LoadFromFile(AFileName);
    // the declarations, as the driver gives them to Parse: "<type> <name>" then their lines
    LInDecl := False;
    for LLine in LScenario do
    begin
      if LInDecl then
      begin
        if LLine = 'end' then
          LInDecl := False
        else
          LText.Append(LLine).Append(#10);
        Continue;
      end;
      LWords := LLine.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) = 3) and (LWords[0] = 'decl') then
      begin
        LDecls.Add(TPair<string, string>.Create(LWords[1], LWords[2]));
        LText.Append(LWords[1]).Append(' ').Append(LWords[2]).Append(#10);
        LInDecl := True;
      end;
    end;
    LSource := TDeclMemorySource.Create;
    LSourceRef := LSource;
    LSource.Add('particles/scenario.prt', AnsiString(LText.ToString));
    FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
    FManager.GetRegistry.RegisterDeclFolder('particles', '.prt', DECL_PARTICLE);
    FResolver := TD3ParticleFactory.CreateModelResolver(FManager, nil);

    // the same order as the driver: every declaration where its 'end' is, every snapshot where its line is
    LDecl := 0;
    LInDecl := False;
    for LIndex := 0 to LScenario.Count - 1 do
    begin
      LLine := LScenario[LIndex];
      if LInDecl then
      begin
        if LLine = 'end' then
        begin
          PrintDecl(LDecls[LDecl].Key, LDecls[LDecl].Value);
          Inc(LDecl);
          LInDecl := False;
        end;
        Continue;
      end;
      if (LLine = '') or LLine.StartsWith('#') then
        Continue;
      LWords := LLine.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
      if Length(LWords) = 0 then
        Continue;
      if LWords[0] = 'decl' then
        LInDecl := True
      else if LWords[0] = 'inst' then
        Instantiate(LWords)
      else
        raise Exception.CreateFmt(SBadLine, [LLine]);
    end;
  finally
    LDecls.Free;
    LText.Free;
    LScenario.Free;
  end;
end;

function Ordered(const ABits: Cardinal): Int64;
begin
  if ABits and $80000000 <> 0 then
    Result := -Int64(ABits and $7FFFFFFF)
  else
    Result := ABits;
end;

function SameFloat(const AExpected, AActual: string; const AScale: Single; var AMaxUlps: Int64;
  var ARelative: Integer; var AMaxRatio: Double): Boolean;
var
  LExpected, LActual: Cardinal;
  LUlps: Int64;
  LRatio: Double;
begin
  LExpected := StrToUInt('$' + AExpected);
  LActual := StrToUInt('$' + AActual);
  // the largest differences of all the floats compared, also those that pass only by the relative tolerance
  LUlps := Abs(Ordered(LExpected) - Ordered(LActual));
  if LUlps > AMaxUlps then
    AMaxUlps := LUlps;
  LRatio := Abs(PSingle(@LExpected)^ - PSingle(@LActual)^) / AScale;
  if LRatio > AMaxRatio then
    AMaxRatio := LRatio;
  if LUlps <= MAX_ULPS then
    Exit(True);
  Result := LRatio <= RELATIVE_TOLERANCE;
  if Result then
    Inc(ARelative);
end;

function IsFloatWord(const AWord: string): Boolean;
var
  LChar: Char;
begin
  if Length(AWord) <> 8 then
    Exit(False);
  for LChar in AWord do
    if not CharInSet(LChar, ['0'..'9', 'A'..'F']) then
      Exit(False);
  Result := True;
end;

// the words of a line split at blanks, '=' and ','; a float is written as its eight hexadecimal digits, the other
// words (names, counts, colours, indexes) must be the same. The scale of the relative tolerance is the largest float of
// the line, at least 1: a vertex is origin +- left * size, so a small component carries the error of the large ones
function SameLine(const AExpected, AActual: string; var AMaxUlps: Int64; var ARelative: Integer;
  var AMaxRatio: Double): Boolean;
var
  LExpected, LActual: TArray<string>;
  LIndex: Integer;
  LScale: Single;
  LBits: Cardinal;
begin
  if AExpected = AActual then
    Exit(True);
  LExpected := AExpected.Split([' ', '=', ',']);
  LActual := AActual.Split([' ', '=', ',']);
  if Length(LExpected) <> Length(LActual) then
    Exit(False);
  LScale := 1.0;
  for LIndex := 0 to High(LExpected) do
    if IsFloatWord(LExpected[LIndex]) then
    begin
      LBits := StrToUInt('$' + LExpected[LIndex]);
      LScale := Max(LScale, Abs(PSingle(@LBits)^));
    end;
  for LIndex := 0 to High(LExpected) do
  begin
    if LExpected[LIndex] = LActual[LIndex] then
      Continue;
    if not IsFloatWord(LExpected[LIndex]) or not IsFloatWord(LActual[LIndex]) then
      Exit(False);
    if not SameFloat(LExpected[LIndex], LActual[LIndex], LScale, AMaxUlps, ARelative, AMaxRatio) then
      Exit(False);
  end;
  Result := True;
end;

procedure CompareWithGolden(const AScenario, AGolden: string);
var
  LGolden, LActual: TStringList;
  LRunner: TParticleRunner;
  LIndex, LRelative: Integer;
  LMaxUlps: Int64;
  LMaxRatio: Double;
begin
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(AGolden);
    LRunner := TParticleRunner.Create(LActual);
    try
      LRunner.Run(AScenario);
    finally
      LRunner.Free;
    end;
    LMaxUlps := 0;
    LRelative := 0;
    LMaxRatio := 0;
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LActual.Count, Format('riga %d mancante: %s', [LIndex + 1, LGolden[LIndex]]));
      Assert.IsTrue(SameLine(LGolden[LIndex], LActual[LIndex], LMaxUlps, LRelative, LMaxRatio), Format('riga %d%satteso: %s%sottenuto: %s',
        [LIndex + 1, sLineBreak, LGolden[LIndex], sLineBreak, LActual[LIndex]]));
    end;
    Assert.AreEqual(LGolden.Count, LActual.Count, 'numero di righe');
    System.Writeln(Format('%s: %d righe uguali; scarto massimo %d ULP e %.3g della riga; %d valori oltre %d ULP ' +
      '(entro %g della riga)', [TPath.GetFileNameWithoutExtension(AScenario), LGolden.Count, LMaxUlps, LMaxRatio,
      LRelative, MAX_ULPS, RELATIVE_TOLERANCE], TFormatSettings.Invariant));
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

/// <summary>
///   The .prt names of the models of the map and the tables their stages read, as a scenario: every declaration with
///   its text, then four snapshots of each with the parms of the game (a func_static: RandomInt( 32767 ) seconds; a
///   func_emitter: -spawn time, a diversity) under two axes
/// </summary>
procedure WriteMarsScenario(const AManager: IDeclManager; const AMapText: AnsiString; const AFileName: string);
const
  TIMES: array[0..3] of Integer = (16, 1616, 5216, 30016);
  PARMS: array[0..1] of string = ('1 1 1 1 12345 0 0 0 0 0 0 0', '1 1 1 1 -0.5 0.37 0 0 0 0 0 0');
  AXES: array[0..1] of string = ('1 0 0 0 1 0 0 0 1 0.6 0.8 0 -0.8 0.6 0 0 0 1',
    '0 1 0 -1 0 0 0 0 1 0.48 0.64 -0.6 -0.8 0.6 0 0.36 0.48 0.8');
var
  LNames, LTables, LOut: TStringList;
  LLine, LName, LWord: string;
  LStart, LEnd, LIndex, LTime, LParm: Integer;
  LParticle: IDeclParticle;
  LDecl: IDecl;
  LStage: TParticleStage;

  procedure AddTable(const AParm: TParticleParm);
  var
    LTable: IDecl;
  begin
    if Supports(AParm.Table, IDecl, LTable) and (LTables.IndexOf(string(LTable.GetName)) < 0) then
      LTables.Add(string(LTable.GetName));
  end;

  // the text from the first brace: the driver and the runner write "<type> <name>" themselves
  procedure AddText(const AType, ADeclName: string; const AText: AnsiString);
  var
    LTextLine, LBody: string;
  begin
    LOut.Add(Format('decl %s %s', [AType, ADeclName]));
    LBody := string(AText);
    LBody := LBody.Substring(LBody.IndexOf('{'));
    for LTextLine in LBody.Replace(#13, '').Split([#10]) do
      if LTextLine <> 'end' then
        LOut.Add(LTextLine);
    LOut.Add('end');
  end;

begin
  LNames := TStringList.Create;
  LTables := TStringList.Create;
  LOut := TStringList.Create;
  try
    LNames.Sorted := True;
    LNames.Duplicates := dupIgnore;
    for LLine in string(AMapText).Split([#10]) do
    begin
      LStart := LLine.IndexOf('"model"');
      if (LStart < 0) or (LLine.ToLower.IndexOf('.prt"') < 0) then
        Continue;
      LStart := LLine.IndexOf('"', LStart + 7) + 1;
      LEnd := LLine.IndexOf('"', LStart);
      LNames.Add(LLine.Substring(LStart, LEnd - LStart).ToLower);
    end;
    for LName in LNames do
    begin
      Assert.IsTrue(Supports(AManager.FindType(DECL_PARTICLE, AnsiString(LName)), IDeclParticle, LParticle), LName);
      for LIndex := 0 to LParticle.GetNumStages - 1 do
      begin
        LStage := LParticle.GetStage(LIndex);
        AddTable(LStage.Speed);
        AddTable(LStage.RotationSpeed);
        AddTable(LStage.Size);
        AddTable(LStage.Aspect);
      end;
    end;
    for LWord in LTables do
    begin
      LDecl := AManager.FindType(DECL_TABLE, AnsiString(LWord), False);
      AddText('table', LWord, LDecl.GetText);
    end;
    for LName in LNames do
    begin
      LWord := ChangeFileExt(LName, '');
      AddText('particle', LWord, AManager.FindType(DECL_PARTICLE, AnsiString(LName)).GetText);
      for LTime in TIMES do
        for LParm := 0 to High(PARMS) do
          LOut.Add(Format('inst %s %d %s %s', [LWord, LTime, PARMS[LParm], AXES[LParm]]));
    end;
    LOut.SaveToFile(AFileName);
  finally
    LOut.Free;
    LTables.Free;
    LNames.Free;
  end;
end;

{ TTestD3RenderParticleParity }

procedure TTestD3RenderParticleParity.DovrebbeDareLeRigheDelCpp(const AName: string);
begin
  CompareWithGolden(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'),
    TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
end;

procedure TTestD3RenderParticleParity.DovrebbeDareLeParticelleVereDiMarsCity;
var
  LFolder, LBase, LScenario, LGolden, LSave: string;
  LSettings: TGameFsSettings;
  LManager: IDeclManager;
  LZip: TZipFile;
  LBytes: TBytes;
  LMapText: AnsiString;
begin
  LFolder := GetEnvironmentVariable(SPARTICLE_FOLDER_VARIABLE);
  LBase := TTestD3RenderMarsCity.Base;
  if (LFolder = '') or (LBase = '') then
  begin
    System.Writeln('particelle di mars_city1: ' + SPARTICLE_FOLDER_VARIABLE + ' o i dati mancano, saltato');
    Exit;
  end;
  LScenario := TPath.Combine(LFolder, SMARS_SCENARIO + '.scn');
  LGolden := TPath.Combine(LFolder, SMARS_SCENARIO + '.golden.txt');
  if not TFile.Exists(LScenario) then
  begin
    LSave := TPath.Combine(TPath.GetTempPath, 'dd_d3particle_' + IntToStr(GetCurrentProcessId));
    LSettings := Default(TGameFsSettings);
    LSettings.BasePath := ExtractFileDir(ExcludeTrailingPathDelimiter(LBase));
    LSettings.SavePath := LSave;
    LManager := TDeclFactory.CreateStandardManagerOnDisk(LSettings);
    LManager.GetRegistry.RegisterDeclFolder('particles', '.prt', DECL_PARTICLE);
    LZip := TZipFile.Create;
    try
      LZip.Open(TPath.Combine(LBase, 'pak000.pk4'), zmRead);
      LZip.Read(SMARS_MAP, LBytes);
    finally
      LZip.Free;
    end;
    SetString(LMapText, PAnsiChar(@LBytes[0]), Length(LBytes));
    WriteMarsScenario(LManager, LMapText, LScenario);
    LManager := nil;
    if TDirectory.Exists(LSave) then
      TDirectory.Delete(LSave, True);
    System.Writeln('particelle di mars_city1: scenario scritto in ' + LScenario +
      ' (Build-Harness-Particle.ps1 -NoBuild -External per il golden)');
  end;
  if not TFile.Exists(LGolden) then
    Exit;
  CompareWithGolden(LScenario, LGolden);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderParticleParity);

end.
