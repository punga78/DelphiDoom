{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity with the real C++ of  }
{  the trace against the triangles of a render model (R_LocalTrace with       }
{  R_DeriveFacePlanes, idMD5Mesh::NearestJoint)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TraceParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The scenario of Tests\Data\D3Game\trace\scenarios runs on TD3LocalTrace (on a TD3TriSurface of D3Render) and on
  ///   TMd5Mesh.NearestJoint and must write the golden file that the real C++ wrote
  ///   (Tools\Verifica\255\Build-Harness-Trace.ps1), bit for bit
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTraceParity = class
  public
    [Test]
    [TestCase('TracciaETriangoliEGiunti', 'trace')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Models.Md5.Intf, DelphiDoom.Models.Md5.Mesh, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.LocalTrace, DelphiDoom.Tests.Shared.Files;

type
  /// <summary>The commands of harness_trace.cpp on the Delphi classes</summary>
  TD3TraceScenarioRunner = class
  strict private
    FLines: TStringList;
    FWords: TArray<string>;
    FVerts: TArray<TGeoVec3>;
    FIndexes: TArray<Integer>;
    FSurface: ID3TriSurface;
    FNumMeshVerts: Integer;
    FWeights: TArray<TIdVec4>;
    FJoints: TArray<Integer>;
    FEnds: TArray<Boolean>;
    class function Bits(const AValue: Single): string; static;
    function Num(const AIndex: Integer): Single;
    function Int(const AIndex: Integer): Integer;
    function Vec(const AIndex: Integer): TGeoVec3;
    procedure RunCommand(const ACommand: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run(const AScenario: TStrings);
    property Lines: TStringList read FLines;
  end;

constructor TD3TraceScenarioRunner.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TD3TraceScenarioRunner.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

class function TD3TraceScenarioRunner.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function TD3TraceScenarioRunner.Num(const AIndex: Integer): Single;
var
  LDouble: Double;
begin
  // atof gives a double, the harness makes it a float
  LDouble := StrToFloat(FWords[AIndex], TFormatSettings.Invariant);
  Result := LDouble;
end;

function TD3TraceScenarioRunner.Int(const AIndex: Integer): Integer;
begin
  Result := StrToInt(FWords[AIndex]);
end;

function TD3TraceScenarioRunner.Vec(const AIndex: Integer): TGeoVec3;
begin
  Result := TGeoVec3.Make(Num(AIndex), Num(AIndex + 1), Num(AIndex + 2));
end;

procedure TD3TraceScenarioRunner.RunCommand(const ACommand: string);
var
  LHit: TD3LocalTraceResult;
  LMesh: IMd5Mesh;
  LTexCoords: TArray<TIdVec2>;
  LWeight: TIdVec4;
begin
  if ACommand = 'surface' then
  begin
    FVerts := nil;
    FIndexes := nil;
    FSurface := nil;
  end
  else if ACommand = 'vert' then
    FVerts := FVerts + [Vec(1)]
  else if ACommand = 'tri' then
    FIndexes := FIndexes + [Int(1), Int(2), Int(3)]
  else if ACommand = 'trace' then
  begin
    // the planes are derived at the first trace and kept (the triangles do not change after)
    if not Assigned(FSurface) then
      FSurface := TD3TriSurface.Create(FVerts, FIndexes, Copy(FIndexes), nil, False);
    LHit := TD3LocalTrace.Trace(Vec(1), Vec(4), Num(7), FSurface);
    if LHit.Fraction < 1.0 then
      FLines.Add('TRACE' + Bits(LHit.Fraction) + Bits(LHit.Point.X) + Bits(LHit.Point.Y) + Bits(LHit.Point.Z) +
        Bits(LHit.Normal.X) + Bits(LHit.Normal.Y) + Bits(LHit.Normal.Z) +
        Format(' %d %d %d', [LHit.Indexes[0], LHit.Indexes[1], LHit.Indexes[2]]))
    else
      FLines.Add('TRACE' + Bits(LHit.Fraction));
  end
  else if ACommand = 'mesh' then
  begin
    FNumMeshVerts := Int(1);
    FWeights := nil;
    FJoints := nil;
    FEnds := nil;
  end
  else if ACommand = 'weight' then
  begin
    LWeight := Default(TIdVec4);
    LWeight.W := Num(2);
    FWeights := FWeights + [LWeight];
    FJoints := FJoints + [Int(1)];
    FEnds := FEnds + [Int(3) <> 0];
  end
  else if ACommand = 'nearest' then
  begin
    SetLength(LTexCoords, FNumMeshVerts);
    LMesh := TMd5Mesh.Create('mesh', 'shader', LTexCoords, nil, FWeights, FJoints, FEnds);
    FLines.Add(Format('NEAREST %d', [LMesh.NearestJoint(Int(1), Int(2), Int(3))]));
  end
  else
    FLines.Add('UNKNOWN ' + ACommand);
end;

procedure TD3TraceScenarioRunner.Run(const AScenario: TStrings);
var
  LIndex: Integer;
  LLine: string;
begin
  for LIndex := 0 to AScenario.Count - 1 do
  begin
    LLine := Trim(AScenario[LIndex]);
    if (LLine = '') or (LLine[1] = '#') then
      Continue;
    FLines.Add('CMD ' + LLine);
    FWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
    RunCommand(FWords[0]);
  end;
end;

{ TTestD3GameTraceParity }

procedure TTestD3GameTraceParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3TraceScenarioRunner;
  LIndex: Integer;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'trace\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'trace\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3TraceScenarioRunner.Create;
  try
    LRunner.Run(LScenario);
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LRunner.Lines.Count, Format('line %d: missing "%s"', [LIndex + 1, LGolden[LIndex]]));
      Assert.AreEqual<string>(LGolden[LIndex], LRunner.Lines[LIndex], Format('line %d', [LIndex + 1]));
    end;
    Assert.AreEqual<Integer>(LGolden.Count, LRunner.Lines.Count, 'number of lines');
  finally
    LRunner.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTraceParity);

end.
