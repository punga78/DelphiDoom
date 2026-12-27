{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the volume of a light of the Doom 3 render world       }
{                                                                              }
{  Parity with the real R_SetLightProject, R_SetLightFrustum,                 }
{  R_PolytopeSurface, R_CreateLightRefs, the light scissors and                }
{  PortalIsFoggedOut of Doom 3, compiled with bcc32c by                         }
{  Tools\Verifica\255\Build-Harness-Light.ps1 (Tests\Data\D3Render\light).    }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.LightParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Render\light\scenarios run by the classes of IdTech4\D3Render gives the lines
  ///   the real C++ wrote in the golden: counts, areas and rectangles the same, floats within 4 ULP or 1e-6 (the
  ///   vertices, faces and bounds of the polytope within 1/16 of a unit). For a point light
  ///   the vertices are the box of TD3RenderLightLocal (eight corners, not the 24 vertices of R_PolytopeSurface): its
  ///   vertices and faces are not compared, its planes, bounds, areas and rectangles are
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderLightParity = class
  public
    [Test]
    [TestCase('proiettata verso il basso', 'proj_down')]
    [TestCase('proiettata girata, occhio dentro', 'proj_turned')]
    [TestCase('proiettata con il piano vicino sul vertice', 'proj_apex')]
    [TestCase('proiettata di nebbia', 'proj_fog')]
    [TestCase('puntiforme girata', 'point_box')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Math,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding,
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.FogMaterial.Intf,
  DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.AreaTree, DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.LightScissor, DelphiDoom.D3Render.PortalFog;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\light';
  MAX_ULPS = 4;
  // a component that should be zero (the falloff plane of a turned light) is rounding noise in both
  MAX_ABSOLUTE = 1e-6;
  // the vertices of R_PolytopeSurface come from clipping a winding as large as the world (BaseForPlane, 128k units
  // from the center on both axes, so coordinates and differences up to 2^18): a float there has a step of 1/32, and
  // the C++ (bcc32c, 53 bit x87) and Delphi (64 bit x87, or SSE at Win64, which agree here) round the
  // intersections a step or two apart; the corners of a point light are exact here
  MAX_POLYTOPE = 0.0625;

type
  TFogMaterial = class(TInterfacedObject, ID3RenderMaterial, ID3RenderFogMaterial)
  strict private
    FAlpha: Single;
  public
    constructor Create(const AAlpha: Single);
    function Info: TD3MaterialInfo;
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
    function FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
  end;

  TScenario = record
    Light: TD3RenderLightParms;
    FogAlpha: Single;
    NumAreas: Integer;
    Nodes: TArray<TD3AreaNode>;
    Views: TArray<TArray<Single>>;
    Windings: TArray<TArray<TIdVec3>>;
  end;

{ TFogMaterial }

constructor TFogMaterial.Create(const AAlpha: Single);
begin
  inherited Create;
  FAlpha := AAlpha;
end;

function TFogMaterial.Info: TD3MaterialInfo;
begin
  Result := Default(TD3MaterialInfo);
  Result.Name := 'fog';
end;

function TFogMaterial.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
begin
  Result := True;
end;

function TFogMaterial.FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
begin
  Result := FAlpha;
end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Num(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

function Vec(const AParts: TArray<string>; const AFirst: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Num(AParts[AFirst]), Num(AParts[AFirst + 1]), Num(AParts[AFirst + 2]));
end;

function LoadScenario(const AFileName: string): TScenario;
var
  LLines: TStringList;
  LLine: string;
  LParts: TArray<string>;
  LNode: TD3AreaNode;
  LPoints: TArray<TIdVec3>;
  LIndex: Integer;
begin
  Result := Default(TScenario);
  Result.Light.Axis := TIdMat3.Identity;
  Result.FogAlpha := 1;
  LLines := TStringList.Create;
  try
    LLines.LoadFromFile(AFileName);
    for LLine in LLines do
    begin
      LParts := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LParts) = 0) or LParts[0].StartsWith('#') then
        Continue;
      if LParts[0] = 'point' then
        Result.Light.PointLight := LParts[1] <> '0'
      else if LParts[0] = 'parallel' then
        Result.Light.Parallel := LParts[1] <> '0'
      else if LParts[0] = 'fogalpha' then
        Result.FogAlpha := Num(LParts[1])
      else if LParts[0] = 'axis' then
        Result.Light.Axis := TIdMat3.Create(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]), Num(LParts[4]),
          Num(LParts[5]), Num(LParts[6]), Num(LParts[7]), Num(LParts[8]), Num(LParts[9]))
      else if LParts[0] = 'origin' then
        Result.Light.Origin := Vec(LParts, 1)
      else if LParts[0] = 'radius' then
        Result.Light.LightRadius := Vec(LParts, 1)
      else if LParts[0] = 'center' then
        Result.Light.LightCenter := Vec(LParts, 1)
      else if LParts[0] = 'target' then
        Result.Light.Target := Vec(LParts, 1)
      else if LParts[0] = 'right' then
        Result.Light.Right := Vec(LParts, 1)
      else if LParts[0] = 'up' then
        Result.Light.Up := Vec(LParts, 1)
      else if LParts[0] = 'start' then
        Result.Light.Start := Vec(LParts, 1)
      else if LParts[0] = 'end' then
        Result.Light.EndPoint := Vec(LParts, 1)
      else if LParts[0] = 'areas' then
        Result.NumAreas := StrToInt(LParts[1])
      else if LParts[0] = 'node' then
      begin
        LNode := Default(TD3AreaNode);
        LNode.Plane := TGeoPlane.Make(Num(LParts[1]), Num(LParts[2]), Num(LParts[3]), Num(LParts[4]));
        LNode.Children[0] := StrToInt(LParts[5]);
        LNode.Children[1] := StrToInt(LParts[6]);
        Result.Nodes := Result.Nodes + [LNode];
      end
      else if LParts[0] = 'view' then
        Result.Views := Result.Views + [[Num(LParts[1]), Num(LParts[2]), Num(LParts[3]), Num(LParts[4])]]
      else if LParts[0] = 'winding' then
      begin
        SetLength(LPoints, StrToInt(LParts[1]));
        for LIndex := 0 to High(LPoints) do
          LPoints[LIndex] := Vec(LParts, 2 + LIndex * 3);
        Result.Windings := Result.Windings + [LPoints];
      end;
    end;
  finally
    LLines.Free;
  end;
end;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

function PlaneText(const ATag: string; const AIndex: Integer; const APlane: TGeoPlane): string;
begin
  Result := Format('%s %d %s %s %s %s', [ATag, AIndex, Bits(APlane.A), Bits(APlane.B), Bits(APlane.C), Bits(APlane.D)]);
end;

function VecText(const ATag: string; const AVector: TIdVec3): string;
begin
  Result := Format('%s %s %s %s', [ATag, Bits(AVector.X), Bits(AVector.Y), Bits(AVector.Z)]);
end;

function RectText(const ATag: string; const ARect: TD3ScreenRect): string;
begin
  Result := Format('%s %d %d %d %d', [ATag, ARect.X1, ARect.Y1, ARect.X2, ARect.Y2]);
end;

function MakeView(const AView: TArray<Single>): TD3RenderView;
var
  LYaw, LSin, LCos: Single;
begin
  Result := Default(TD3RenderView);
  Result.ViewOrigin := TIdVec3.Create(AView[0], AView[1], AView[2]);
  Result.InitialViewAreaOrigin := Result.ViewOrigin;
  // DEG2RAD in single precision, then the sine and cosine of the x87 rounded to single
  LYaw := AView[3] * Single(Pi / 180);
  LSin := Sin(LYaw);
  LCos := Cos(LYaw);
  Result.ViewAxis := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
  Result.FovX := 90;
  Result.FovY := 73.739795;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.ZNear := 3;
end;

function CreateLight(const AScenario: TScenario): TD3RenderLightLocal;
begin
  Result := TD3RenderLightLocal.Create(0);
  Result.Parms := AScenario.Light;
  Result.LightShader := TFogMaterial.Create(AScenario.FogAlpha);
  Result.Derive;
end;

procedure RunScenario(const AScenario: TScenario; const ALines: TStrings);
var
  LLight: TD3RenderLightLocal;
  LTree: TD3AreaTree;
  LAreas: TList<Integer>;
  LIndex, LPoint, LView, LArea: Integer;
  LText: string;
  LMatrix: TD3Matrix4;
  LBounds: TGeoBounds;
  LSetup: TD3ViewSetup;
  LWinding: TGeoWinding;
  LWindings: TObjectList<TGeoWinding>;
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
begin
  LLight := CreateLight(AScenario);
  LTree := TD3AreaTree.Create(AScenario.Nodes, AScenario.NumAreas);
  LAreas := TList<Integer>.Create;
  LWindings := TObjectList<TGeoWinding>.Create(True);
  try
    for LIndex := 0 to 3 do
      ALines.Add(PlaneText('PROJECT', LIndex, LLight.LightProject[LIndex]));
    for LIndex := 0 to 5 do
      ALines.Add(PlaneText('FRUSTUM', LIndex, LLight.FrustumPlanes[LIndex]));
    ALines.Add(VecText('ORIGIN', LLight.GlobalLightOrigin));
    LMatrix := LLight.ModelMatrix;
    LText := 'MATRIX';
    for LIndex := 0 to 15 do
      LText := LText + ' ' + Bits(LMatrix[LIndex]);
    ALines.Add(LText);
    LVerts := LLight.FrustumVerts;
    LIndexes := LLight.FrustumIndexes;
    ALines.Add(Format('POLY %d %d', [Length(LVerts), Length(LIndexes)]));
    for LIndex := 0 to High(LVerts) do
      ALines.Add(VecText('VERT', LVerts[LIndex]));
    LText := 'IDX';
    for LIndex := 0 to High(LIndexes) do
      LText := LText + ' ' + IntToStr(LIndexes[LIndex]);
    ALines.Add(LText);
    for LIndex := 0 to 5 do
    begin
      LWinding := LLight.FrustumWindings[LIndex];
      if not Assigned(LWinding) then
      begin
        ALines.Add(Format('WINDING %d NULL', [LIndex]));
        Continue;
      end;
      ALines.Add(Format('WINDING %d %d', [LIndex, LWinding.NumPoints]));
      for LPoint := 0 to LWinding.NumPoints - 1 do
        ALines.Add(VecText('P', LWinding[LPoint]));
    end;
    LBounds := LLight.FrustumBounds;
    ALines.Add(Format('BOUNDS %s %s %s %s %s %s', [Bits(LBounds.Mins.X), Bits(LBounds.Mins.Y), Bits(LBounds.Mins.Z),
      Bits(LBounds.Maxs.X), Bits(LBounds.Maxs.Y), Bits(LBounds.Maxs.Z)]));

    // R_CreateLightRefs on the tree of the scenario
    LTree.PushVolumeIntoTree(LVerts, Length(LVerts), LAreas);
    for LArea in LAreas do
      ALines.Add(Format('REF %d', [LArea]));
    LArea := LTree.PointInArea(LLight.GlobalLightOrigin);
    if LArea = -1 then
      LArea := LTree.PointInArea(LLight.Parms.Origin);
    ALines.Add(Format('AREA %d', [LArea]));
    for LIndex := 0 to High(AScenario.Windings) do
    begin
      LWindings.Add(TGeoWinding.Create(AScenario.Windings[LIndex]));
      ALines.Add(Format('INSIDE %d %d', [LIndex, Ord(TD3PortalFog.WindingCompletelyInsideLight(LWindings[LIndex],
        LLight))]));
    end;

    for LView := 0 to High(AScenario.Views) do
    begin
      LSetup := TD3ViewSetup.Create(MakeView(AScenario.Views[LView]));
      try
        ALines.Add(Format('VIEW %d', [LView]));
        for LIndex := 0 to 4 do
          ALines.Add(PlaneText('VFRUSTUM', LIndex, LSetup.FrustumPlanes[LIndex]));
        if not AScenario.Light.PointLight then
          ALines.Add(RectText('SCISSOR', TD3LightScissor.CalcLightScissorRectangle(LLight, LSetup,
            LSetup.ViewFrustum)));
        ALines.Add(RectText('CLIPPED', TD3LightScissor.ClippedLightScissorRectangle(LLight, LSetup)));
        for LIndex := 0 to LWindings.Count - 1 do
          ALines.Add(Format('FOGGED %d %d %d', [LView, LIndex, Ord(TD3PortalFog.WindingIsFoggedOut(LWindings[LIndex],
            LLight, LSetup.ModelViewMatrix, 0))]));
      finally
        LSetup.Free;
      end;
    end;
  finally
    LWindings.Free;
    LAreas.Free;
    LTree.Free;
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

function BitsToSingle(const AText: string): Single;
var
  LBits: Cardinal;
begin
  LBits := StrToUInt('$' + AText);
  Result := PSingle(@LBits)^;
end;

// floats within the ULP, or within the absolute tolerance (the rounding noise of a value that should be zero, or the
// bounds of the 24 vertices of R_PolytopeSurface against the eight corners of a point light)
function SameLine(const AExpected, AActual: string; const AMaxUlps: Integer; const AAbsolute: Single): Boolean;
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
  LFloats := (LExpected[0] = 'PROJECT') or (LExpected[0] = 'FRUSTUM') or (LExpected[0] = 'ORIGIN') or
    (LExpected[0] = 'MATRIX') or (LExpected[0] = 'VERT') or (LExpected[0] = 'P') or (LExpected[0] = 'BOUNDS') or
    (LExpected[0] = 'VFRUSTUM');
  for LIndex := 0 to High(LExpected) do
  begin
    if LExpected[LIndex] = LActual[LIndex] then
      Continue;
    // the index of a plane is not a float
    if not LFloats or (LIndex = 1) and (LExpected[0] <> 'ORIGIN') and (LExpected[0] <> 'MATRIX') and
      (LExpected[0] <> 'VERT') and (LExpected[0] <> 'P') and (LExpected[0] <> 'BOUNDS') then
      Exit(False);
    if (Length(LExpected[LIndex]) <> 8) or (Length(LActual[LIndex]) <> 8) then
      Exit(False);
    if (Abs(Ordered(StrToUInt('$' + LExpected[LIndex])) - Ordered(StrToUInt('$' + LActual[LIndex]))) > AMaxUlps) and
      (Abs(BitsToSingle(LExpected[LIndex]) - BitsToSingle(LActual[LIndex])) > AAbsolute) then
      Exit(False);
  end;
  Result := True;
end;

// a point light has the box of TD3RenderLightLocal: its vertices and faces (the 24 of R_PolytopeSurface) are left out
procedure DropPolytope(const ALines: TStringList);
var
  LIndex: Integer;
  LTag: string;
begin
  for LIndex := ALines.Count - 1 downto 0 do
  begin
    LTag := ALines[LIndex].Split([' '])[0];
    if (LTag = 'POLY') or (LTag = 'VERT') or (LTag = 'IDX') or (LTag = 'WINDING') or (LTag = 'P') then
      ALines.Delete(LIndex);
  end;
end;

{ TTestD3RenderLightParity }

procedure TTestD3RenderLightParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LGolden, LActual: TStringList;
  LScenario: TScenario;
  LIndex: Integer;
  LAbsolute: Single;
begin
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    LScenario := LoadScenario(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'));
    RunScenario(LScenario, LActual);
    if LScenario.Light.PointLight then
    begin
      DropPolytope(LGolden);
      DropPolytope(LActual);
    end;
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LActual.Count, Format('riga %d mancante: %s', [LIndex + 1, LGolden[LIndex]]));
      if LGolden[LIndex].StartsWith('BOUNDS') or LGolden[LIndex].StartsWith('VERT') or
        LGolden[LIndex].StartsWith('P ') then
        LAbsolute := MAX_POLYTOPE
      else
        LAbsolute := MAX_ABSOLUTE;
      Assert.IsTrue(SameLine(LGolden[LIndex], LActual[LIndex], MAX_ULPS, LAbsolute),
        Format('riga %d%satteso: %s%sottenuto: %s', [LIndex + 1, sLineBreak, LGolden[LIndex], sLineBreak,
        LActual[LIndex]]));
    end;
    Assert.AreEqual(LGolden.Count, LActual.Count, 'numero di righe');
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderLightParity);

end.
