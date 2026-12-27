{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend - the whole vertexes of a model  }
{  of the .proc (normals of the file, back sides, tangents of the material)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ProcAreaModelDrawVerts;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Render.Types;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderProcAreaModelDrawVerts = class
  strict private
    FModel: ID3RenderModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLeNormaliDelFile;
    [Test]
    procedure DovrebbeRovesciareLeNormaliDelLatoPosterioreSenzaZeriNegativi;
    [Test]
    procedure DovrebbeScegliereLeTangentiDalMateriale;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.MapFile.Proc.Types,
  DelphiDoom.MapFile.Proc.Model,
  DelphiDoom.MapFile.Proc.Surface,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.D3Render.DrawVertsCleanup.Types,
  DelphiDoom.D3Render.DrawVertTriSurface,
  DelphiDoom.D3Render.ModelsSurfaceCleanup,
  DelphiDoom.D3Render.ProcAreaModel;

type
  /// <summary>
  ///   Materials whose name says their flags: "two..." makes back sides, "unsmoothed..." has unsmoothed tangents
  /// </summary>
  TTestD3RenderNamedMaterials = class(TInterfacedObject, ID3RenderMaterials, ID3RenderMaterial)
  strict private
    FInfo: TD3MaterialInfo;
  public
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
    function Info: TD3MaterialInfo;
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
  end;

{ TTestD3RenderNamedMaterials }

function TTestD3RenderNamedMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  FInfo := Default(TD3MaterialInfo);
  FInfo.Name := AName;
  FInfo.IsDrawn := True;
  FInfo.ShouldCreateBackSides := Copy(AName, 1, 3) = 'two';
  FInfo.UseUnsmoothedTangents := Copy(AName, 1, 10) = 'unsmoothed';
  Result := Self;
end;

function TTestD3RenderNamedMaterials.Info: TD3MaterialInfo;
begin
  Result := FInfo;
end;

function TTestD3RenderNamedMaterials.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
begin
  Result := True;
end;

function Surface(const AMaterial: AnsiString): TProcSurface;
const
  POSITIONS: array[0..2, 0..1] of Single = ((0, 0), (64, 0), (0, 64));
var
  LVerts: TArray<TProcVertex>;
  LIndex: Integer;
begin
  SetLength(LVerts, 3);
  for LIndex := 0 to 2 do
  begin
    LVerts[LIndex] := Default(TProcVertex);
    LVerts[LIndex].Position := TIdVec3.Create(POSITIONS[LIndex, 0], POSITIONS[LIndex, 1], 8);
    LVerts[LIndex].S := POSITIONS[LIndex, 0] / 64;
    LVerts[LIndex].T := POSITIONS[LIndex, 1] / 64;
    LVerts[LIndex].Normal := TIdVec3.Create(0, 0, 1);
  end;
  Result := TProcSurface.Create;
  Result.Material := AMaterial;
  Result.Vertices := LVerts;
  Result.Indexes := [0, 1, 2];
end;

function DrawVertsOf(const AModel: ID3RenderModel; const AIndex: Integer): TArray<TStaticDrawVert>;
begin
  Result := ((AModel as ID3RenderModelGeometry).SurfaceGeometry(AIndex) as ID3SurfaceVertexes).DrawVerts;
end;

function SingleBits(const AValue: Single): Cardinal;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := PCardinal(@LValue)^;
end;

{ TTestD3RenderProcAreaModelDrawVerts }

procedure TTestD3RenderProcAreaModelDrawVerts.Setup;
var
  LModel: TProcModel;
begin
  LModel := TProcModel.Create('_area0');
  try
    LModel.AddSurface(Surface('twosided'));
    LModel.AddSurface(Surface('unsmoothed'));
    FModel := TD3ProcAreaModel.Create(LModel, True, TD3ModelsSurfaceCleanup.Create(nil),
      TTestD3RenderNamedMaterials.Create);
  finally
    LModel.Free;
  end;
end;

procedure TTestD3RenderProcAreaModelDrawVerts.TearDown;
begin
  FModel := nil;
end;

procedure TTestD3RenderProcAreaModelDrawVerts.DovrebbeDareLeNormaliDelFile;
var
  LVerts: TArray<TStaticDrawVert>;
begin
  // the originals, then the back side of the two sided surface
  Assert.AreEqual(3, (FModel as ID3RenderModelSurfaces).NumSurfaces);
  LVerts := DrawVertsOf(FModel, 0);
  Assert.AreEqual(3, Integer(Length(LVerts)));
  Assert.AreEqual(Single(1), LVerts[0].Normal.Z);
  Assert.AreEqual(Single(64), LVerts[1].Xyz.X);
  Assert.AreEqual(Single(1), LVerts[2].St.Y);
end;

procedure TTestD3RenderProcAreaModelDrawVerts.DovrebbeRovesciareLeNormaliDelLatoPosterioreSenzaZeriNegativi;
var
  LVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
begin
  LVerts := DrawVertsOf(FModel, 2);
  for LIndex := 0 to High(LVerts) do
  begin
    // vec3_origin - normal: 0 - 0 is +0 (a negation would give -0, as dcc64 does with a literal zero)
    Assert.AreEqual(Cardinal(0), SingleBits(LVerts[LIndex].Normal.X), 'x');
    Assert.AreEqual(Cardinal(0), SingleBits(LVerts[LIndex].Normal.Y), 'y');
    Assert.AreEqual(Single(-1), LVerts[LIndex].Normal.Z, 'z');
  end;
end;

procedure TTestD3RenderProcAreaModelDrawVerts.DovrebbeScegliereLeTangentiDalMateriale;
var
  LGeometry: ID3RenderModelGeometry;
begin
  LGeometry := FModel as ID3RenderModelGeometry;
  Assert.AreEqual(Ord(TD3SurfaceTangents.WithoutNormals),
    Ord((LGeometry.SurfaceGeometry(0) as TD3DrawVertTriSurface).Tangents));
  Assert.AreEqual(Ord(TD3SurfaceTangents.Unsmoothed),
    Ord((LGeometry.SurfaceGeometry(1) as TD3DrawVertTriSurface).Tangents));
end;

end.
