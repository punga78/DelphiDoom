{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend - the shadow planes of a light   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ShadowPlaneBits;

{$I DelphiDoom.D3Render.inc}

// viewSeesShadowPlaneBits and globalLightOrigin of the lights of a view (R_SetLightDefViewLight), on the four rooms of
// TD3RenderSample with point lights whose boxes have integer faces: the distances to the far planes of the shadow
// frustums are exact. Expected values worked out by hand from tr_light.cpp (no C++ oracle).

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.World.Intf,
  DelphiDoom.D3Render.Scenes.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderShadowPlaneBits = class
  strict private
    FMaterials: IInterface;
    FWorld: ID3RenderWorld;
    FScenes: ID3RenderScenes;
    function LightSeenFrom(const AEye, AOrigin: TIdVec3; const ARadius: Single): TD3SceneLight;
    class function BitCount(const AValue: Integer): Integer; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareTuttiIBitConLOcchioDentroLaLuce;
    [Test]
    procedure DovrebbeAccendereSoloIlPianoOltreIlQualeStaLOcchio;
    [Test]
    procedure DovrebbeAccendereUnPianoPiuVicinoDiTrentadueUnita;
    [Test]
    procedure DovrebbeNonAccendereUnPianoATrentadueUnitaEsatte;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.Factory,
  DelphiDoom.Tests.D3Render.FakeMaterials,
  DelphiDoom.Tests.D3Render.Sample;

const
  // the eye in area 0, looking along +x at the lights of areas 1 and 2
  EYE_X = 20;
  EYE_Y = 64;
  EYE_Z = 32;

{ TTestD3RenderShadowPlaneBits }

procedure TTestD3RenderShadowPlaneBits.Setup;
var
  LFiles: IIdLibFileSystem;
  LMaterials: TD3FakeMaterials;
begin
  LMaterials := TD3FakeMaterials.Create;
  FMaterials := LMaterials as ID3RenderMaterials;
  LFiles := TD3RenderSample.Files;
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil, LMaterials as ID3RenderMaterials);
  Assert.IsTrue(FWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(FWorld, ID3RenderScenes, FScenes));
end;

procedure TTestD3RenderShadowPlaneBits.TearDown;
begin
  FScenes := nil;
  FWorld := nil;
  FMaterials := nil;
end;

class function TTestD3RenderShadowPlaneBits.BitCount(const AValue: Integer): Integer;
var
  LBit: Integer;
begin
  Result := 0;
  for LBit := 0 to 5 do
    if (AValue and (1 shl LBit)) <> 0 then
      Inc(Result);
end;

function TTestD3RenderShadowPlaneBits.LightSeenFrom(const AEye, AOrigin: TIdVec3;
  const ARadius: Single): TD3SceneLight;
var
  LParms: TD3RenderLightParms;
  LHandle: Integer;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
begin
  LParms := Default(TD3RenderLightParms);
  LParms.Origin := AOrigin;
  LParms.Axis := TIdMat3.Identity;
  LParms.PointLight := True;
  LParms.LightRadius := TIdVec3.Create(ARadius, ARadius, ARadius);
  LHandle := FWorld.Defs.AddLightDef(LParms);
  LScene := FScenes.RenderScene(TD3RenderSample.View(AEye, 0));
  for LLight in LScene.ViewLights do
    if LLight.Handle = LHandle then
      Exit(LLight);
  Assert.Fail('luce non vista');
  Result := Default(TD3SceneLight);
end;

procedure TTestD3RenderShadowPlaneBits.DovrebbeDareTuttiIBitConLOcchioDentroLaLuce;
var
  LLight: TD3SceneLight;
begin
  LLight := LightSeenFrom(TIdVec3.Create(64, 64, 32), TIdVec3.Create(64, 64, 64), 100);
  Assert.IsTrue(LLight.ViewInsideLight);
  // "this should not be referenced in this case"
  Assert.AreEqual(63, LLight.ViewSeesShadowPlaneBits);
  // no light_center: the origin of the light
  Assert.AreEqual(Single(64), LLight.GlobalLightOrigin.X);
  Assert.AreEqual(Single(64), LLight.GlobalLightOrigin.Z);
end;

procedure TTestD3RenderShadowPlaneBits.DovrebbeAccendereSoloIlPianoOltreIlQualeStaLOcchio;
var
  LLight: TD3SceneLight;
begin
  // box 200..400 in x: the eye is 180 units beyond the -x face, 100 or more from the others
  LLight := LightSeenFrom(TIdVec3.Create(EYE_X, EYE_Y, EYE_Z), TIdVec3.Create(300, 64, 64), 100);
  Assert.IsFalse(LLight.ViewInsideLight);
  Assert.AreEqual(1, BitCount(LLight.ViewSeesShadowPlaneBits));
  Assert.AreEqual(Single(300), LLight.GlobalLightOrigin.X);
end;

procedure TTestD3RenderShadowPlaneBits.DovrebbeAccendereUnPianoPiuVicinoDiTrentadueUnita;
var
  LBeyond, LNear: TD3SceneLight;
begin
  LBeyond := LightSeenFrom(TIdVec3.Create(EYE_X, EYE_Y, EYE_Z), TIdVec3.Create(300, 64, 64), 100);
  // box 20..220 in z: the eye is 12 units inside the -z face, which it sees through
  LNear := LightSeenFrom(TIdVec3.Create(EYE_X, EYE_Y, EYE_Z), TIdVec3.Create(300, 64, 120), 100);
  Assert.IsFalse(LNear.ViewInsideLight);
  Assert.AreEqual(2, BitCount(LNear.ViewSeesShadowPlaneBits));
  // the -x face is the same frustum of the other light
  Assert.AreEqual(LBeyond.ViewSeesShadowPlaneBits, LNear.ViewSeesShadowPlaneBits and LBeyond.ViewSeesShadowPlaneBits);
end;

procedure TTestD3RenderShadowPlaneBits.DovrebbeNonAccendereUnPianoATrentadueUnitaEsatte;
var
  LBeyond, LExact: TD3SceneLight;
begin
  LBeyond := LightSeenFrom(TIdVec3.Create(EYE_X, EYE_Y, EYE_Z), TIdVec3.Create(300, 64, 64), 100);
  // box 0..200 in z: the -z face is exactly 32 units below the eye (d < INSIDE_LIGHT_FRUSTUM_SLOP is false)
  LExact := LightSeenFrom(TIdVec3.Create(EYE_X, EYE_Y, EYE_Z), TIdVec3.Create(300, 64, 100), 100);
  Assert.IsFalse(LExact.ViewInsideLight);
  Assert.AreEqual(LBeyond.ViewSeesShadowPlaneBits, LExact.ViewSeesShadowPlaneBits);
end;

end.
