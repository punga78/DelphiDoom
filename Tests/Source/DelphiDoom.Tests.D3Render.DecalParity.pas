{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the decals and overlays of the Doom 3 frontend         }
{                                                                              }
{  Parity with the real idRenderModelDecal and idRenderModelOverlay of Doom 3, }
{  compiled with bcc32c by Tools\Verifica\255\Build-Harness-Decal.ps1          }
{  (Tests\Data\D3Render\decal). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.DecalParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Render\decal\scenarios run by the classes of IdTech4\D3Render gives the lines the
  ///   real C++ wrote in the golden: indexes, colors, counts and times the same, floats within 4 ULP (or 1e-6 near 0)
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderDecalParity = class
  public
    [Test]
    [TestCase('muro, proiezione parallela, rampa, due materiali', 'wall_parallel')]
    [TestCase('muro, proiezione da un punto, forzata', 'wall_point')]
    [TestCase('cubo di un''entita girata', 'cube_turned')]
    [TestCase('overlay su un cubo', 'overlay_cube')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Math,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TexturedWinding, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.SurfaceModel,
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.DecalProjection,
  DelphiDoom.D3Render.RenderModelDecal,
  DelphiDoom.D3Render.RenderModelOverlay, DelphiDoom.Tests.D3Render.FakeMaterials;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\decal';
  MAX_ULPS = 4;
  NEAR_ZERO = 1e-6;
  SBadLine = 'bad line: %s';

type
  TSurfaceData = record
    MaterialName: AnsiString;
    Verts: TArray<TIdVec3>;
    Indexes: TArray<Integer>;
  end;

  /// <summary>The state of a scenario run by the Delphi classes</summary>
  TRunner = class
  strict private
    FLines: TStrings;
    FMaterials: TD3FakeMaterials;
    FMaterialsRef: IInterface;
    FDecalInfos: TDictionary<AnsiString, TD3DecalInfo>;
    FSurfaces: TList<TSurfaceData>;
    FEntityOrigin: TIdVec3;
    FQuarter: Integer;
    FForce: Boolean;
    FWinding: TGeoTexturedWinding;
    FDecals: TD3RenderModelDecal;
    FOverlay: TD3RenderModelOverlay;
    function Model: ID3RenderModel;
    procedure PrintInfo(const APrefix: string; const AInfo: TD3DecalProjectionInfo);
    procedure PrintChain;
    procedure PrintOverlay;
    procedure Project(const AParts: TArray<string>);
    procedure Draw(const ATime: Integer);
    procedure AddOverlay;
  public
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
    procedure Run(const AFileName: string);
  end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Num(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

function PlaneText(const ATag: string; const AIndex: Integer; const APlane: TGeoPlane): string;
begin
  Result := Format('%s %d %s %s %s %s', [ATag, AIndex, Bits(APlane.A), Bits(APlane.B), Bits(APlane.C), Bits(APlane.D)]);
end;

function BoundsText(const ATag: string; const ABounds: TGeoBounds): string;
begin
  Result := Format('%s %s %s %s %s %s %s', [ATag, Bits(ABounds.Mins.X), Bits(ABounds.Mins.Y), Bits(ABounds.Mins.Z),
    Bits(ABounds.Maxs.X), Bits(ABounds.Maxs.Y), Bits(ABounds.Maxs.Z)]);
end;

function VertText(const ATag: string; const AVert: TD3DecalVertex): string;
begin
  Result := Format('%s %s %s %s %s %s %d %d %d %d', [ATag, Bits(AVert.Xyz.X), Bits(AVert.Xyz.Y), Bits(AVert.Xyz.Z),
    Bits(AVert.S), Bits(AVert.T), AVert.Color[0], AVert.Color[1], AVert.Color[2], AVert.Color[3]]);
end;

function QuarterAxis(const AQuarter: Integer): TIdMat3;
var
  LIndex: Integer;
begin
  Result := TIdMat3.Identity;
  for LIndex := 1 to AQuarter do
    Result := Result * TIdMat3.Create(0, 1, 0, -1, 0, 0, 0, 0, 1);
end;

{ TRunner }

constructor TRunner.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
  FMaterials := TD3FakeMaterials.Create;
  FMaterialsRef := FMaterials;
  FDecalInfos := TDictionary<AnsiString, TD3DecalInfo>.Create;
  FSurfaces := TList<TSurfaceData>.Create;
  FWinding := TGeoTexturedWinding.Create;
  FOverlay := TD3RenderModelOverlay.Create;
end;

destructor TRunner.Destroy;
begin
  TD3RenderModelDecal.FreeChain(FDecals);
  FOverlay.Free;
  FWinding.Free;
  FSurfaces.Free;
  FDecalInfos.Free;
  FMaterialsRef := nil;
  inherited Destroy;
end;

function TRunner.Model: ID3RenderModel;
var
  LSurfaces: TArray<TD3ModelSurface>;
  LGeometries: TArray<ID3TriSurface>;
  LIndex: Integer;
begin
  SetLength(LSurfaces, FSurfaces.Count);
  SetLength(LGeometries, FSurfaces.Count);
  for LIndex := 0 to FSurfaces.Count - 1 do
  begin
    LGeometries[LIndex] := TD3TriSurface.Create(FSurfaces[LIndex].Verts, FSurfaces[LIndex].Indexes,
      FSurfaces[LIndex].Indexes, nil, False);
    LSurfaces[LIndex].MaterialName := FSurfaces[LIndex].MaterialName;
    LSurfaces[LIndex].Bounds := LGeometries[LIndex].Bounds;
    LSurfaces[LIndex].NumIndexes := LGeometries[LIndex].NumIndexes;
  end;
  Result := TD3SurfaceModel.Create('model', LSurfaces, LGeometries);
end;

procedure TRunner.PrintInfo(const APrefix: string; const AInfo: TD3DecalProjectionInfo);
var
  LIndex: Integer;
begin
  FLines.Add(BoundsText(APrefix + 'BOUNDS', AInfo.ProjectionBounds));
  for LIndex := 0 to D3_NUM_DECAL_BOUNDING_PLANES - 1 do
    FLines.Add(PlaneText(APrefix + 'PLANE', LIndex, AInfo.BoundingPlanes[LIndex]));
  FLines.Add(PlaneText(APrefix + 'FADE', 0, AInfo.FadePlanes[0]));
  FLines.Add(PlaneText(APrefix + 'FADE', 1, AInfo.FadePlanes[1]));
  FLines.Add(PlaneText(APrefix + 'AXIS', 0, AInfo.TextureAxis[0]));
  FLines.Add(PlaneText(APrefix + 'AXIS', 1, AInfo.TextureAxis[1]));
  FLines.Add(Format('%sORIGIN %s %s %s', [APrefix, Bits(AInfo.ProjectionOrigin.X), Bits(AInfo.ProjectionOrigin.Y),
    Bits(AInfo.ProjectionOrigin.Z)]));
end;

procedure TRunner.PrintChain;
var
  LDecal: TD3RenderModelDecal;
  LCount, LIndex: Integer;
  LText, LMaterial: string;
begin
  LCount := 0;
  LDecal := FDecals;
  while Assigned(LDecal) do
  begin
    Inc(LCount);
    LDecal := LDecal.Next;
  end;
  FLines.Add(Format('CHAIN %d', [LCount]));
  LCount := 0;
  LDecal := FDecals;
  while Assigned(LDecal) do
  begin
    if LDecal.HasMaterial then
      LMaterial := string(LDecal.MaterialName)
    else
      LMaterial := '-';
    FLines.Add(Format('DECAL %d %s %d %d', [LCount, LMaterial, LDecal.NumVerts, LDecal.NumIndexes]));
    for LIndex := 0 to LDecal.NumVerts - 1 do
    begin
      FLines.Add(VertText('V', LDecal.Verts[LIndex]));
      FLines.Add('FADE ' + Bits(LDecal.VertDepthFade[LIndex]));
    end;
    LText := 'I';
    for LIndex := 0 to LDecal.NumIndexes - 1 do
      LText := LText + ' ' + IntToStr(LDecal.Indexes[LIndex]);
    FLines.Add(LText);
    LText := 'TIME';
    for LIndex := 0 to LDecal.NumIndexes - 1 do
      LText := LText + ' ' + IntToStr(LDecal.IndexStartTime[LIndex]);
    FLines.Add(LText);
    Inc(LCount);
    LDecal := LDecal.Next;
  end;
end;

procedure TRunner.PrintOverlay;
var
  LMaterial, LSurfaceIndex, LIndex: Integer;
  LSurfaces: TArray<TD3OverlaySurface>;
  LSurface: TD3OverlaySurface;
  LText: string;
begin
  FLines.Add(Format('OVERLAY %d', [FOverlay.MaterialCount]));
  for LMaterial := 0 to FOverlay.MaterialCount - 1 do
  begin
    LSurfaces := FOverlay.Surfaces[LMaterial];
    FLines.Add(Format('OMAT %d %s %d', [LMaterial, string(FOverlay.MaterialNames[LMaterial]), Length(LSurfaces)]));
    for LSurfaceIndex := 0 to High(LSurfaces) do
    begin
      LSurface := LSurfaces[LSurfaceIndex];
      FLines.Add(Format('OSURF %d %d %d %d', [LSurface.SurfaceNum, LSurface.SurfaceId, Length(LSurface.Verts),
        Length(LSurface.Indexes)]));
      for LIndex := 0 to High(LSurface.Verts) do
        FLines.Add(Format('OV %d %s %s', [LSurface.Verts[LIndex].VertexNum, Bits(LSurface.Verts[LIndex].S),
          Bits(LSurface.Verts[LIndex].T)]));
      LText := 'OI';
      for LIndex := 0 to High(LSurface.Indexes) do
        LText := LText + ' ' + IntToStr(LSurface.Indexes[LIndex]);
      FLines.Add(LText);
    end;
  end;
end;

procedure TRunner.Project(const AParts: TArray<string>);
var
  LInfo, LLocal: TD3DecalProjectionInfo;
  LName: AnsiString;
begin
  LName := AnsiString(AParts[7]);
  if not TD3DecalProjection.CreateProjectionInfo(LInfo, FWinding, TIdVec3.Create(Num(AParts[2]), Num(AParts[3]),
    Num(AParts[4])), AParts[1] <> '0', Num(AParts[5]), LName, FDecalInfos[LName], StrToInt(AParts[6])) then
    FLines.Add('PROJ FAIL')
  else
  begin
    FLines.Add('PROJ OK');
    PrintInfo('', LInfo);
    LLocal := TD3DecalProjection.GlobalProjectionInfoToLocal(LInfo, FEntityOrigin, QuarterAxis(FQuarter));
    LLocal.Force := FForce;
    PrintInfo('L', LLocal);
    if not Assigned(FDecals) then
      FDecals := TD3RenderModelDecal.Create;
    FDecals.CreateDecal(Model, FMaterials, LLocal);
    PrintChain;
  end;
  FWinding.Clear;
end;

procedure TRunner.Draw(const ATime: Integer);
var
  LDecal: TD3RenderModelDecal;
  LSurfaces: TList<TD3DrawSurf>;
  LDrawSurf: TD3DrawSurf;
  LIndex, LVert: Integer;
  LText: string;
begin
  LSurfaces := TList<TD3DrawSurf>.Create;
  try
    LDecal := FDecals;
    while Assigned(LDecal) do
    begin
      LDrawSurf := Default(TD3DrawSurf);
      if LDecal.MakeDrawSurf(ATime, LDrawSurf) then
        LSurfaces.Add(LDrawSurf);
      LDecal := LDecal.Next;
    end;
    FLines.Add(Format('DRAW %d %d', [ATime, LSurfaces.Count]));
    for LIndex := 0 to LSurfaces.Count - 1 do
    begin
      LDrawSurf := LSurfaces[LIndex];
      FLines.Add(Format('SURF %d %d %d', [LIndex, Length(LDrawSurf.DecalVerts), Length(LDrawSurf.DecalIndexes)]));
      for LVert := 0 to High(LDrawSurf.DecalVerts) do
        FLines.Add(VertText('DV', LDrawSurf.DecalVerts[LVert]));
      LText := 'DI';
      for LVert := 0 to High(LDrawSurf.DecalIndexes) do
        LText := LText + ' ' + IntToStr(LDrawSurf.DecalIndexes[LVert]);
      FLines.Add(LText);
    end;
  finally
    LSurfaces.Free;
  end;
end;

procedure TRunner.AddOverlay;
var
  LGeometries: TArray<TD3OverlayGeometry>;
  LGeometry: TD3OverlayGeometry;
  LIndex: Integer;
  LVert: TD3DecalVertex;
  LText: string;
begin
  LGeometries := FOverlay.AddOverlaySurfaces(Model);
  FLines.Add(Format('ADDED %d %d', [Length(LGeometries), FSurfaces.Count + Length(LGeometries)]));
  for LGeometry in LGeometries do
  begin
    FLines.Add(Format('NSURF %d %s %d %d', [LGeometry.Id, string(LGeometry.MaterialName), Length(LGeometry.Verts),
      Length(LGeometry.Indexes)]));
    FLines.Add(BoundsText('NBOUNDS', LGeometry.Bounds));
    for LIndex := 0 to High(LGeometry.Verts) do
    begin
      LVert := Default(TD3DecalVertex);
      LVert.Xyz := LGeometry.Verts[LIndex];
      LVert.S := LGeometry.St[LIndex].S;
      LVert.T := LGeometry.St[LIndex].T;
      FLines.Add(VertText('NV', LVert));
    end;
    LText := 'NI';
    for LIndex := 0 to High(LGeometry.Indexes) do
      LText := LText + ' ' + IntToStr(LGeometry.Indexes[LIndex]);
    FLines.Add(LText);
  end;
end;

procedure TRunner.Run(const AFileName: string);
var
  LInput: TStringList;
  LLine: string;
  LParts: TArray<string>;
  LInfo: TD3MaterialInfo;
  LDecalInfo: TD3DecalInfo;
  LIndex: Integer;
  LSurface: TSurfaceData;
  LAxes: TD3OverlayAxes;
begin
  LInput := TStringList.Create;
  try
    LInput.LoadFromFile(AFileName);
    for LLine in LInput do
    begin
      LParts := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LParts) = 0) or LParts[0].StartsWith('#') then
        Continue;
      if LParts[0] = 'material' then
      begin
        LInfo := TD3FakeMaterials.Info(AnsiString(LParts[1]), 0, TD3MaterialCoverage.Opaque);
        LInfo.AllowOverlays := LParts[2] <> '0';
        FMaterials.SetMaterial(LInfo);
        LDecalInfo.StayTime := StrToInt(LParts[3]);
        LDecalInfo.FadeTime := StrToInt(LParts[4]);
        for LIndex := 0 to 3 do
        begin
          LDecalInfo.Start[LIndex] := Num(LParts[5 + LIndex]);
          LDecalInfo.Finish[LIndex] := Num(LParts[9 + LIndex]);
        end;
        FDecalInfos.AddOrSetValue(AnsiString(LParts[1]), LDecalInfo);
      end
      else if LParts[0] = 'surface' then
      begin
        LSurface := Default(TSurfaceData);
        LSurface.MaterialName := AnsiString(LParts[1]);
        FSurfaces.Add(LSurface);
      end
      else if LParts[0] = 'v' then
      begin
        LSurface := FSurfaces.Last;
        LSurface.Verts := LSurface.Verts + [TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]))];
        FSurfaces[FSurfaces.Count - 1] := LSurface;
      end
      else if LParts[0] = 't' then
      begin
        LSurface := FSurfaces.Last;
        LSurface.Indexes := LSurface.Indexes + [StrToInt(LParts[1]), StrToInt(LParts[2]), StrToInt(LParts[3])];
        FSurfaces[FSurfaces.Count - 1] := LSurface;
      end
      else if LParts[0] = 'entity' then
      begin
        FEntityOrigin := TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]));
        FQuarter := StrToInt(LParts[4]);
      end
      else if LParts[0] = 'force' then
        FForce := LParts[1] <> '0'
      else if LParts[0] = 'winding' then
        FWinding.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3])),
          Num(LParts[4]), Num(LParts[5])))
      else if LParts[0] = 'project' then
        Project(LParts)
      else if LParts[0] = 'draw' then
        Draw(StrToInt(LParts[1]))
      else if LParts[0] = 'remove' then
      begin
        FDecals := TD3RenderModelDecal.RemoveFadedDecals(FDecals, StrToInt(LParts[1]));
        FLines.Add('REMOVE ' + LParts[1]);
        PrintChain;
      end
      else if LParts[0] = 'overlay' then
      begin
        LAxes[0] := TGeoPlane.Make(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]), Num(LParts[4]));
        LAxes[1] := TGeoPlane.Make(Num(LParts[5]), Num(LParts[6]), Num(LParts[7]), Num(LParts[8]));
        FOverlay.CreateOverlay(Model, FMaterials, LAxes, AnsiString(LParts[9]));
        PrintOverlay;
      end
      else if LParts[0] = 'pose' then
      begin
        LSurface := FSurfaces[StrToInt(LParts[1])];
        LSurface.Verts := Copy(LSurface.Verts);
        LSurface.Verts[StrToInt(LParts[2])] := TIdVec3.Create(Num(LParts[3]), Num(LParts[4]), Num(LParts[5]));
        FSurfaces[StrToInt(LParts[1])] := LSurface;
      end
      else if LParts[0] = 'addoverlay' then
        AddOverlay
      else
        raise Exception.CreateFmt(SBadLine, [LLine]);
    end;
  finally
    LInput.Free;
  end;
end;

function Ordered(const ABits: Cardinal): Int64;
begin
  if ABits and $80000000 <> 0 then
    Result := -Int64(ABits and $7FFFFFFF)
  else
    Result := ABits;
end;

function SameFloat(const AExpected, AActual: string): Boolean;
var
  LExpected, LActual: Cardinal;
begin
  LExpected := StrToUInt('$' + AExpected);
  LActual := StrToUInt('$' + AActual);
  if Abs(Ordered(LExpected) - Ordered(LActual)) <= MAX_ULPS then
    Exit(True);
  Result := Abs(PSingle(@LExpected)^ - PSingle(@LActual)^) <= NEAR_ZERO;
end;

function SameLine(const AExpected, AActual: string): Boolean;
var
  LExpected, LActual: TArray<string>;
  LIndex: Integer;
begin
  if AExpected = AActual then
    Exit(True);
  LExpected := AExpected.Split([' ']);
  LActual := AActual.Split([' ']);
  if Length(LExpected) <> Length(LActual) then
    Exit(False);
  for LIndex := 0 to High(LExpected) do
  begin
    if LExpected[LIndex] = LActual[LIndex] then
      Continue;
    // a float is written as its eight hexadecimal digits; integers and names must be the same
    if (Length(LExpected[LIndex]) <> 8) or (Length(LActual[LIndex]) <> 8) or (LIndex = 0) then
      Exit(False);
    if not SameFloat(LExpected[LIndex], LActual[LIndex]) then
      Exit(False);
  end;
  Result := True;
end;

{ TTestD3RenderDecalParity }

procedure TTestD3RenderDecalParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LGolden, LActual: TStringList;
  LRunner: TRunner;
  LIndex: Integer;
begin
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    LRunner := TRunner.Create(LActual);
    try
      LRunner.Run(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'));
    finally
      LRunner.Free;
    end;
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

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderDecalParity);

end.
