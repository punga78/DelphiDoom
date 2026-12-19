{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the smoke of the game        }
{                                                                              }
{  Parity with the real idSmokeParticles (game\SmokeParticles.cpp) and         }
{  idDeclParticle of Doom 3, compiled with bcc32c by                           }
{  Tools\Verifica\255\Build-Harness-Smoke.ps1 (Tests\Data\D3Game\smoke).       }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SmokeParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Game\smoke\scenarios run by TD3SmokeParticles gives the lines the real C++ wrote
  ///   in the golden: returns, counts, the order of the stages and of their smokes, start times and seeds equal; the
  ///   vertexes of the views equal or within <c>MAX_ULPS</c> or <c>RELATIVE_TOLERANCE</c> of the largest float of the
  ///   line (the particles are made by TParticleGenerator, which has the tolerance of its own golden). The lines
  ///   <c>world</c> of the harness (the render entity of Init and Shutdown) are of TD3SmokeRunner and are skipped
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSmokeParity = class
  public
    [Test]
    [TestCase('scia di due stadi emessa a ogni fotogramma, viste e liberazioni', 'basic')]
    [TestCase('senza dichiarazione, futuro, server, stadi saltati, pool esaurito', 'limits')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Math,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Decl.Intf,
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Particle.Types,
  DelphiDoom.Decl.Particle.Intf, DelphiDoom.Decl.Particle.Generator, DelphiDoom.D3Game.SmokeParticles.Types,
  DelphiDoom.D3Game.SmokeParticles;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Game\smoke';
  MAX_ULPS = 4;
  RELATIVE_TOLERANCE = 2e-6;
  SBadLine = 'scenario: bad line %s';
  SUnknownDecl = 'scenario: no particle %s';
  SWorldLine = 'world ';
  // emit <name> <start> <diversity>, 3 + 9 numbers
  EMIT_WORDS = 1 + 3 + 3 + 9;
  // update <time>|noview <force>, 9 numbers
  UPDATE_WORDS = 1 + 2 + 9;

type
  /// <summary>A scenario run by TD3SmokeParticles: the declarations in a manager, then the commands</summary>
  TSmokeRunner = class
  strict private
    FLines: TStrings;
    FManager: IDeclManager;
    FSmoke: TD3SmokeParticles;
    FTime: Integer;
    function Particle(const AName: string): IDeclParticle;
    procedure Emit(const AWords: TArray<string>);
    procedure Update(const AWords: TArray<string>);
    procedure Dump(const ASmokes: Boolean);
  public
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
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

// atof of the C++ driver: the double of the text, then a float
function Number(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

function Axis(const AWords: TArray<string>; const AFirst: Integer): TIdMat3;
var
  LValues: array[0..8] of Single;
  LIndex: Integer;
begin
  for LIndex := 0 to 8 do
    LValues[LIndex] := Number(AWords[AFirst + LIndex]);
  Result := TIdMat3.Create(TIdVec3.Create(LValues[0], LValues[1], LValues[2]),
    TIdVec3.Create(LValues[3], LValues[4], LValues[5]), TIdVec3.Create(LValues[6], LValues[7], LValues[8]));
end;

function AxisText(const AAxis: TIdMat3): string;
begin
  Result := FloatsText([AAxis.Rows[0].X, AAxis.Rows[0].Y, AAxis.Rows[0].Z, AAxis.Rows[1].X, AAxis.Rows[1].Y,
    AAxis.Rows[1].Z, AAxis.Rows[2].X, AAxis.Rows[2].Y, AAxis.Rows[2].Z]);
end;

{ TSmokeRunner }

constructor TSmokeRunner.Create(const ALines: TStrings);
var
  LSelf: TSmokeRunner;
begin
  inherited Create;
  FLines := ALines;
  LSelf := Self;
  FSmoke := TD3SmokeParticles.Create(TParticleGenerator.Create,
    function: Integer
    begin
      Result := LSelf.FTime;
    end,
    procedure(AText: AnsiString)
    begin
      LSelf.FLines.Add('print ' + string(AText));
    end);
end;

destructor TSmokeRunner.Destroy;
begin
  FSmoke.Free;
  inherited Destroy;
end;

function TSmokeRunner.Particle(const AName: string): IDeclParticle;
begin
  if not Supports(FManager.FindType(DECL_PARTICLE, AnsiString(AName), False), IDeclParticle, Result) then
    raise Exception.CreateFmt(SUnknownDecl, [AName]);
end;

procedure TSmokeRunner.Emit(const AWords: TArray<string>);
var
  LParticle: IDeclParticle;
  LResult: Boolean;
begin
  if Length(AWords) <> EMIT_WORDS then
    raise Exception.CreateFmt(SBadLine, [string.Join(' ', AWords)]);
  LParticle := nil;
  if AWords[1] <> 'null' then
    LParticle := Particle(AWords[1]);
  LResult := FSmoke.EmitSmoke(LParticle, StrToInt(AWords[2]), Number(AWords[3]),
    TIdVec3.Create(Number(AWords[4]), Number(AWords[5]), Number(AWords[6])), Axis(AWords, 7));
  FLines.Add(Format('emit %s %s time=%d ret=%d', [AWords[1], AWords[2], FTime, Ord(LResult)]));
end;

procedure TSmokeRunner.Update(const AWords: TArray<string>);
var
  LHasView, LForce, LResult: Boolean;
  LViewTime, LIndex, LVertex: Integer;
  LSurfaces: TArray<TParticleSurface>;
  LIndexes: TStringBuilder;
  LBounds: TGeoBounds;
  LVert: TParticleVertex;
begin
  if Length(AWords) <> UPDATE_WORDS then
    raise Exception.CreateFmt(SBadLine, [string.Join(' ', AWords)]);
  LHasView := AWords[1] <> 'noview';
  LViewTime := 0;
  if LHasView then
    LViewTime := StrToInt(AWords[1]);
  LForce := StrToInt(AWords[2]) <> 0;
  LResult := FSmoke.UpdateRenderEntity(LHasView, LViewTime, LForce, Axis(AWords, 3), LSurfaces);
  FLines.Add(Format('update %s %d time=%d ret=%d surfaces=%d', [AWords[1], Ord(LForce), FTime, Ord(LResult),
    Length(LSurfaces)]));
  LIndexes := TStringBuilder.Create;
  try
    for LIndex := 0 to High(LSurfaces) do
    begin
      LBounds := LSurfaces[LIndex].Bounds;
      FLines.Add(Format('surf %d mat=%s verts=%d indexes=%d bounds=%s', [LSurfaces[LIndex].StageNum,
        string(LSurfaces[LIndex].MaterialName), Length(LSurfaces[LIndex].Verts), Length(LSurfaces[LIndex].Indexes),
        FloatsText([LBounds.Mins.X, LBounds.Mins.Y, LBounds.Mins.Z, LBounds.Maxs.X, LBounds.Maxs.Y, LBounds.Maxs.Z])]));
      for LVertex := 0 to High(LSurfaces[LIndex].Verts) do
      begin
        LVert := LSurfaces[LIndex].Verts[LVertex];
        FLines.Add(Format(' v %d xyz=%s st=%s col=%d,%d,%d,%d', [LVertex, FloatsText([LVert.Xyz.X, LVert.Xyz.Y,
          LVert.Xyz.Z]), FloatsText([LVert.St[0], LVert.St[1]]), LVert.Color[0], LVert.Color[1], LVert.Color[2],
          LVert.Color[3]]));
      end;
      LIndexes.Clear;
      LIndexes.Append(' idx');
      for LVertex := 0 to High(LSurfaces[LIndex].Indexes) do
        LIndexes.Append(' ').Append(LSurfaces[LIndex].Indexes[LVertex]);
      FLines.Add(LIndexes.ToString);
    end;
  finally
    LIndexes.Free;
  end;
end;

procedure TSmokeRunner.Dump(const ASmokes: Boolean);
var
  LIndex: Integer;
  LParticle: IDeclParticle;
  LStageNum: Integer;
  LSmokes: TArray<TD3SingleSmoke>;
  LSmoke: TD3SingleSmoke;
begin
  FLines.Add(Format('smokes active=%d stages=%d free=%d', [FSmoke.NumActiveSmokes, FSmoke.NumActiveStages,
    FSmoke.NumFreeSmokes]));
  for LIndex := 0 to FSmoke.NumActiveStages - 1 do
  begin
    FSmoke.GetActiveStage(LIndex, LParticle, LStageNum);
    LSmokes := FSmoke.ActiveStageSmokes(LIndex);
    FLines.Add(Format('stage %d %s#%d count=%d', [LIndex, string((LParticle as IDecl).GetName), LStageNum,
      Length(LSmokes)]));
    if not ASmokes then
      Continue;
    for LSmoke in LSmokes do
      FLines.Add(Format(' smoke index=%d start=%d seed=%d origin=%s axis=%s', [LSmoke.Index, LSmoke.PrivateStartTime,
        LSmoke.Seed, FloatsText([LSmoke.Origin.X, LSmoke.Origin.Y, LSmoke.Origin.Z]), AxisText(LSmoke.Axis)]));
  end;
end;

procedure TSmokeRunner.Run(const AFileName: string);
var
  LScenario: TStringList;
  LText: TStringBuilder;
  LDecls: TList<string>;
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LWords: TArray<string>;
  LLine: string;
  LIndex, LDecl: Integer;
  LInDecl: Boolean;
begin
  LScenario := TStringList.Create;
  LText := TStringBuilder.Create;
  LDecls := TList<string>.Create;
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
        LDecls.Add(LWords[1] + ' ' + LWords[2]);
        LText.Append(LWords[1]).Append(' ').Append(LWords[2]).Append(#10);
        LInDecl := True;
      end;
    end;
    LSource := TDeclMemorySource.Create;
    LSourceRef := LSource;
    LSource.Add('particles/scenario.prt', AnsiString(LText.ToString));
    FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
    FManager.GetRegistry.RegisterDeclFolder('particles', '.prt', DECL_PARTICLE);

    LDecl := 0;
    LInDecl := False;
    for LIndex := 0 to LScenario.Count - 1 do
    begin
      LLine := LScenario[LIndex];
      if LInDecl then
      begin
        if LLine = 'end' then
        begin
          LWords := LDecls[LDecl].Split([' ']);
          FLines.Add(Format('decl %s %s ret=%d', [LWords[0], LWords[1],
            Ord((Particle(LWords[1]) as IDecl).GetState <> dsDefaulted)]));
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
      else if LWords[0] = 'init' then
      begin
        FSmoke.Init;
        FLines.Add('init');
      end
      else if LWords[0] = 'shutdown' then
      begin
        FSmoke.Shutdown;
        FLines.Add('shutdown');
      end
      else if LWords[0] = 'time' then
        FTime := StrToInt(LWords[1])
      else if LWords[0] = 'newframe' then
        FSmoke.IsNewFrame := StrToInt(LWords[1]) <> 0
      else if LWords[0] = 'client' then
        FSmoke.HasLocalClient := StrToInt(LWords[1]) >= 0
      else if LWords[0] = 'emit' then
        Emit(LWords)
      else if LWords[0] = 'free' then
      begin
        FSmoke.FreeSmokes;
        FLines.Add(Format('free time=%d', [FTime]));
      end
      else if LWords[0] = 'update' then
        Update(LWords)
      else if LWords[0] = 'dump' then
        Dump(True)
      else if LWords[0] = 'count' then
        Dump(False)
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

// the words of a line split at blanks, '=' and ','; a float is its eight hexadecimal digits, the other words must be
// the same; the scale of the relative tolerance is the largest float of the line, at least 1 (as the particle parity)
function SameLine(const AExpected, AActual: string; var AMaxUlps: Int64): Boolean;
var
  LExpected, LActual: TArray<string>;
  LIndex: Integer;
  LScale: Single;
  LBits, LOther: Cardinal;
  LUlps: Int64;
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
    // only the floats of a vertex may differ: the seeds and the counts are not hexadecimal floats
    if not AExpected.StartsWith(' v ') or not IsFloatWord(LExpected[LIndex]) or not IsFloatWord(LActual[LIndex]) then
      Exit(False);
    LBits := StrToUInt('$' + LExpected[LIndex]);
    LOther := StrToUInt('$' + LActual[LIndex]);
    LUlps := Abs(Ordered(LBits) - Ordered(LOther));
    if LUlps > AMaxUlps then
      AMaxUlps := LUlps;
    if (LUlps > MAX_ULPS) and (Abs(PSingle(@LBits)^ - PSingle(@LOther)^) / LScale > RELATIVE_TOLERANCE) then
      Exit(False);
  end;
  Result := True;
end;

{ TTestD3GameSmokeParity }

procedure TTestD3GameSmokeParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LGolden, LExpected, LActual: TStringList;
  LRunner: TSmokeRunner;
  LLine: string;
  LIndex: Integer;
  LMaxUlps: Int64;
begin
  LGolden := TStringList.Create;
  LExpected := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    for LLine in LGolden do
      if not LLine.StartsWith(SWorldLine) then
        LExpected.Add(LLine);
    LRunner := TSmokeRunner.Create(LActual);
    try
      LRunner.Run(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'));
    finally
      LRunner.Free;
    end;
    LMaxUlps := 0;
    for LIndex := 0 to LExpected.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LActual.Count, Format('riga %d mancante: %s', [LIndex + 1, LExpected[LIndex]]));
      Assert.IsTrue(SameLine(LExpected[LIndex], LActual[LIndex], LMaxUlps), Format('riga %d%satteso: %s%sottenuto: %s',
        [LIndex + 1, sLineBreak, LExpected[LIndex], sLineBreak, LActual[LIndex]]));
    end;
    Assert.AreEqual(LExpected.Count, LActual.Count, 'numero di righe');
    System.Writeln(Format('%s: %d righe uguali, scarto massimo dei vertici %d ULP',
      [AName, LExpected.Count, LMaxUlps]));
  finally
    LActual.Free;
    LExpected.Free;
    LGolden.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSmokeParity);

end.
