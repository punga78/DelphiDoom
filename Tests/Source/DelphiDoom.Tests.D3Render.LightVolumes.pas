{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the projected and fog lights in a render world         }
{                                                                              }
{  The four rooms of DelphiDoom.Tests.D3Render.Sample with a projected light   }
{  (its areas and the views that see it) and a fog light that closes a portal. }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.LightVolumes;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>Projected and fog lights in the four rooms; expected values worked out by hand from the rooms</summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderLightVolumes = class
  public
    [Test]
    procedure DovrebbeMettereLaProiettataNelleAreeCheTocca;
    [Test]
    procedure DovrebbeVedereLaProiettataDallaStanza;
    [Test]
    procedure DovrebbeChiudereIlPortaleNellaNebbiaFitta;
    [Test]
    procedure DovrebbeRiaprireIlPortaleQuandoLaNebbiaSeNeVa;
    [Test]
    procedure DovrebbeDareUnVolumeChiusoAllaProiettata;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.FogMaterial.Intf, DelphiDoom.D3Render.FixedMaterial,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Factory, DelphiDoom.D3Render.LightDef,
  DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Render.Sample;

const
  SFogMaterial = 'fogs/test';

type
  TFogMaterial = class(TInterfacedObject, ID3RenderMaterial, ID3RenderFogMaterial)
  public
    function Info: TD3MaterialInfo;
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
    function FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
  end;

  TFogMaterials = class(TInterfacedObject, ID3RenderMaterials)
  public
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
  end;

function TFogMaterial.Info: TD3MaterialInfo;
begin
  Result := TD3FixedMaterial.OpaqueInfo(SFogMaterial);
  Result.IsFogLight := True;
  Result.LightCastsShadows := False;
  Result.LightEffectsBackSides := True;
end;

function TFogMaterial.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
begin
  Result := True;
end;

function TFogMaterial.FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
begin
  // opaque at 100 units
  Result := 100;
end;

function TFogMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  if AName = SFogMaterial then
    Result := TFogMaterial.Create
  else
    Result := TD3FixedMaterial.Create(TD3FixedMaterial.OpaqueInfo(AName));
end;

function Vec(const AX, AY, AZ: Single): TIdVec3;
begin
  Result := TIdVec3.Create(AX, AY, AZ);
end;

// a light that shines down from above the floor of the rooms: 120 units wide at the floor
function ProjectedLight(const AOrigin: TIdVec3): TD3RenderLightParms;
begin
  Result := Default(TD3RenderLightParms);
  Result.Origin := AOrigin;
  Result.Axis := TIdMat3.Identity;
  Result.Target := Vec(0, 0, -110);
  Result.Right := Vec(60, 0, 0);
  Result.Up := Vec(0, 60, 0);
  Result.Start := Vec(0, 0, -2);
  Result.EndPoint := Vec(0, 0, -110);
end;

function FogWorld: ID3RenderWorld;
var
  LFiles: TIdLibMemoryFileSystem;
begin
  LFiles := TD3RenderSample.Files;
  Result := TD3RenderFactory.CreateWorld(LFiles, nil, TFogMaterials.Create);
  Assert.IsTrue(Result.InitFromMap('maps/rooms'));
end;

function FogLight: TD3RenderLightParms;
begin
  // a box from -36 to 164 on every axis: it holds the whole portal between rooms 0 and 1 (x 128)
  Result := Default(TD3RenderLightParms);
  Result.PointLight := True;
  Result.Origin := Vec(64, 64, 64);
  Result.Axis := TIdMat3.Identity;
  Result.LightRadius := Vec(100, 100, 100);
  Result.Shader := SFogMaterial;
end;

function Contains(const AValues: TArray<Integer>; const AValue: Integer): Boolean;
var
  LValue: Integer;
begin
  for LValue in AValues do
    if LValue = AValue then
      Exit(True);
  Result := False;
end;

{ TTestD3RenderLightVolumes }

procedure TTestD3RenderLightVolumes.DovrebbeMettereLaProiettataNelleAreeCheTocca;
var
  LWorld: ID3RenderWorld;
  LLight: Integer;
  LAreas: TArray<Integer>;
begin
  LWorld := TD3RenderSample.LoadRooms;
  // over the wall between rooms 0 and 1 (x 128): the floor of the volume goes from x 68 to 188
  LLight := LWorld.Defs.AddLightDef(ProjectedLight(Vec(128, 40, 120)));
  LAreas := LWorld.Defs.LightAreas(LLight);
  Assert.AreEqual(2, Integer(Length(LAreas)));
  Assert.IsTrue(Contains(LAreas, 0) and Contains(LAreas, 1));
  // in the middle of room 2 it is only there
  LWorld.Defs.UpdateLightDef(LLight, ProjectedLight(Vec(320, 64, 120)));
  LAreas := LWorld.Defs.LightAreas(LLight);
  Assert.AreEqual(1, Integer(Length(LAreas)));
  Assert.AreEqual(2, LAreas[0]);
end;

procedure TTestD3RenderLightVolumes.DovrebbeVedereLaProiettataDallaStanza;
var
  LWorld: ID3RenderWorld;
  LLight: Integer;
  LView: TD3ViewResult;
  LDef: TD3ViewDef;
  LFound: Boolean;
begin
  LWorld := TD3RenderSample.LoadRooms;
  LLight := LWorld.Defs.AddLightDef(ProjectedLight(Vec(64, 64, 120)));
  LView := LWorld.Views.FindView(TD3RenderSample.View(Vec(10, 64, 64), 0));
  LFound := False;
  for LDef in LView.Lights do
    LFound := LFound or (LDef.Handle = LLight);
  Assert.IsTrue(LFound);
end;

procedure TTestD3RenderLightVolumes.DovrebbeChiudereIlPortaleNellaNebbiaFitta;
var
  LWorld: ID3RenderWorld;
  LView: TD3ViewResult;
begin
  LWorld := FogWorld;
  // from the end of room 2 looking back: rooms 1 and 0 through the portals at x 256 and x 128
  LView := LWorld.Views.FindView(TD3RenderSample.View(Vec(370, 64, 64), 180));
  Assert.IsTrue(Contains(LView.Areas, 0), 'senza nebbia');
  // the fog is opaque at 100 units and the portal at x 128 is 242 units away
  LWorld.Defs.AddLightDef(FogLight);
  LView := LWorld.Views.FindView(TD3RenderSample.View(Vec(370, 64, 64), 180));
  Assert.IsTrue(Contains(LView.Areas, 1));
  Assert.IsFalse(Contains(LView.Areas, 0), 'con la nebbia');
  // from close by the fog does not hide it
  LView := LWorld.Views.FindView(TD3RenderSample.View(Vec(200, 64, 64), 180));
  Assert.IsTrue(Contains(LView.Areas, 0), 'da vicino');
end;

procedure TTestD3RenderLightVolumes.DovrebbeRiaprireIlPortaleQuandoLaNebbiaSeNeVa;
var
  LWorld: ID3RenderWorld;
  LLight: Integer;
  LView: TD3ViewResult;
begin
  LWorld := FogWorld;
  LLight := LWorld.Defs.AddLightDef(FogLight);
  LWorld.Defs.FreeLightDef(LLight);
  LView := LWorld.Views.FindView(TD3RenderSample.View(Vec(370, 64, 64), 180));
  Assert.IsTrue(Contains(LView.Areas, 0));
end;

procedure TTestD3RenderLightVolumes.DovrebbeDareUnVolumeChiusoAllaProiettata;
var
  LLight: TD3RenderLightLocal;
  LIndex, LFace: Integer;
begin
  // every vertex of the volume is on the inner side (within the epsilon) of every plane, and every face has one
  LLight := TD3RenderLightLocal.Create(0);
  try
    LLight.Parms := ProjectedLight(Vec(-200, 330, 150));
    LLight.Derive;
    Assert.IsTrue(LLight.HasVolume);
    Assert.AreEqual(1, Integer(Length(LLight.ShadowFrustums)));
    Assert.IsTrue(LLight.ShadowFrustums[0].MakeClippedPlanes);
    Assert.AreEqual(24, Integer(Length(LLight.FrustumVerts)));
    Assert.AreEqual(36, Integer(Length(LLight.FrustumIndexes)));
    for LIndex := 0 to High(LLight.FrustumVerts) do
      for LFace := 0 to 5 do
        Assert.IsFalse(LLight.FrustumPlanes[LFace].Distance(LLight.FrustumVerts[LIndex]) > 0.2,
          Format('vertice %d fuori dal piano %d', [LIndex, LFace]));
    for LFace := 0 to 5 do
      Assert.IsNotNull(LLight.FrustumWindings[LFace], 'faccia ' + LFace.ToString);
    Assert.IsFalse(LLight.FrustumBounds.IsCleared);
  finally
    LLight.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderLightVolumes);

end.
