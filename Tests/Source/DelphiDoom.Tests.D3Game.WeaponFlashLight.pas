{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the muzzle flash lights of   }
{  idWeapon (TD3WeaponFlashLight) on a fake render world and a fake trace      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponFlashLight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.WeaponFlash.Types, DelphiDoom.D3Game.WeaponFlashLight,
  DelphiDoom.Tests.D3Game.FakeLightDefs, DelphiDoom.Tests.D3Game.FakeFlashTrace;

type
  /// <summary>TD3WeaponFlashLight; the expected values are read from Weapon.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWeaponFlashLight = class
  strict private
    FDefs: TD3FakeLightDefs;
    FDefsRef: ID3RenderDefs;
    FTrace: TD3FakeFlashTrace;
    FTraceRef: ID3ShotWorld;
    FDef: TIdDict;
    FFlash: TD3WeaponFlashLight;
    function Placement: TD3FlashPlacement;
  public
    /// <summary>A pistol-like def (flashRadius 120, flashTime 0.25), a world and a trace with nothing in the way</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the flash and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnColpoDovrebbeAccendereLaLuceDellaVistaEQuellaDelMondo;
    [Test]
    procedure LaLuceDovrebbeSpegnersiDopoFlashTime;
    [Test]
    procedure LArmaNascostaDovrebbeSpegnereLaLuce;
    [Test]
    procedure SenzaFlashRadiusNonDovrebbeAccendereNulla;
    [Test]
    procedure SenzaGiuntoFlashNonDovrebbeAccendereNulla;
    [Test]
    procedure UnMuroVicinoDovrebbeTirareIndietroLaLuce;
    [Test]
    procedure UnSecondoColpoDovrebbeAggiornareLeLuci;
    [Test]
    procedure ClearDovrebbeLiberareLeLuci;
    [Test]
    procedure DopoIlRestoreDovrebbeRiaccendereLaLuceDelColpoESpegnerlaAllaStessaOra;
    [Test]
    procedure DopoIlRestoreDiUnaLuceSpentaNonDovrebbeAccendereNulla;
  end;

implementation

uses
  System.Classes, DelphiDoom.Collision.Types, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  OWNER_NUMBER = 0;
  FIRE_TIME = 1000;
  VIEW_ORIGIN_X = 100;

{ TTestD3GameWeaponFlashLight }

procedure TTestD3GameWeaponFlashLight.Setup;
begin
  FDefs := TD3FakeLightDefs.Create;
  FDefsRef := FDefs;
  FTrace := TD3FakeFlashTrace.Create;
  FTrace.Fraction := 1;
  FTraceRef := FTrace;
  FDef := TIdDict.Create;
  FDef.SetValue('mtr_flashShader', 'muzzleflash');
  FDef.SetValue('flashColor', '1 0.8 0.4');
  FDef.SetValue('flashRadius', '120');
  FFlash := TD3WeaponFlashLight.Create(FTraceRef);
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
end;

procedure TTestD3GameWeaponFlashLight.TearDown;
begin
  FFlash.Free;
  FDef.Free;
  FTraceRef := nil;
  FDefsRef := nil;
end;

function TTestD3GameWeaponFlashLight.Placement: TD3FlashPlacement;
begin
  Result.ViewOrigin := TIdVec3.Create(VIEW_ORIGIN_X, 0, 50);
  Result.ViewAxis := TIdMat3.Identity;
  Result.WorldOrigin := TIdVec3.Create(90, 0, 40);
  Result.WorldAxis := TIdMat3.Identity;
  Result.PlayerViewAxis := TIdMat3.Identity;
  Result.Owner := FDef;
end;

procedure TTestD3GameWeaponFlashLight.UnColpoDovrebbeAccendereLaLuceDellaVistaEQuellaDelMondo;
var
  LView, LWorld: TD3RenderLightParms;
begin
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0.25, Placement);
  Assert.AreEqual(2, FDefs.LiveCount);
  Assert.AreEqual(2, FFlash.Added);
  LView := FDefs.Lights[0];
  LWorld := FDefs.Lights[1];
  // the view light: only in the view of the player, lightId LIGHTID_VIEW_MUZZLE_FLASH + entity number
  Assert.AreEqual(1, LView.AllowLightInViewId);
  Assert.AreEqual(100, LView.LightId);
  Assert.AreEqual(0, LView.SuppressLightInViewId);
  // the world light: hidden to the player
  Assert.AreEqual(0, LWorld.AllowLightInViewId);
  Assert.AreEqual(1, LWorld.SuppressLightInViewId);
  Assert.AreEqual(1, LWorld.LightId);
  Assert.IsTrue(LView.PointLight);
  Assert.AreEqual('muzzleflash', string(LView.Shader));
  Assert.AreEqual(Single(120), LView.LightRadius.X);
  Assert.AreEqual(Single(0.8), LView.ShaderParms[1]);
  Assert.AreEqual(Single(1), LView.ShaderParms[3], 'SHADERPARM_TIMESCALE');
  Assert.AreEqual(Single(-1), LView.ShaderParms[4], 'SHADERPARM_TIMEOFFSET = -MS2SEC( time )');
  Assert.AreEqual(Single(0.25), LView.ShaderParms[5], 'SHADERPARM_DIVERSITY');
  // the trace from 16 behind to 8 ahead finds nothing: the light is back at the joint
  Assert.AreEqual(Single(VIEW_ORIGIN_X - 16), FTrace.LastStart.X);
  Assert.AreEqual(Single(VIEW_ORIGIN_X + 8), FTrace.LastEnd.X);
  Assert.AreEqual(CONTENTS_SOLID or CONTENTS_RENDERMODEL, FTrace.LastMask);
  Assert.AreSame(TObject(FDef), FTrace.LastPass, 'the owner is skipped');
  Assert.AreEqual(Single(VIEW_ORIGIN_X), LView.Origin.X);
  Assert.AreEqual(Single(90), LWorld.Origin.X);
end;

procedure TTestD3GameWeaponFlashLight.LaLuceDovrebbeSpegnersiDopoFlashTime;
begin
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  // flashTime 0.25 s: still on 249 ms later, moved with the gun
  FFlash.Present(FDefsRef, False, False, FIRE_TIME + 249, Placement);
  Assert.AreEqual(2, FDefs.LiveCount);
  Assert.AreEqual(2, FDefs.Updates);
  FFlash.Present(FDefsRef, False, False, FIRE_TIME + 250, Placement);
  Assert.AreEqual(0, FDefs.LiveCount);
  Assert.AreEqual(2, FFlash.Freed);
  Assert.AreEqual(-1, FFlash.MuzzleFlashHandle);
end;

procedure TTestD3GameWeaponFlashLight.LArmaNascostaDovrebbeSpegnereLaLuce;
begin
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  FFlash.Present(FDefsRef, True, False, FIRE_TIME + 16, Placement);
  Assert.AreEqual(0, FDefs.LiveCount);
end;

procedure TTestD3GameWeaponFlashLight.SenzaFlashRadiusNonDovrebbeAccendereNulla;
begin
  FDef.SetValue('flashRadius', '0');
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  Assert.AreEqual(0, FDefs.Lights.Count);
end;

procedure TTestD3GameWeaponFlashLight.SenzaGiuntoFlashNonDovrebbeAccendereNulla;
begin
  FFlash.MuzzleFlashLight(FDefsRef, False, False, FIRE_TIME, 0, Placement);
  Assert.AreEqual(0, FDefs.Lights.Count);
end;

procedure TTestD3GameWeaponFlashLight.UnMuroVicinoDovrebbeTirareIndietroLaLuce;
begin
  // the wall is at a quarter of the 24 units: 10 units behind the joint, the light 8 units before it
  FTrace.Fraction := 0.25;
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  Assert.AreEqual(Single(VIEW_ORIGIN_X - 16 + 6 - 8), FDefs.Lights[0].Origin.X);
end;

procedure TTestD3GameWeaponFlashLight.UnSecondoColpoDovrebbeAggiornareLeLuci;
begin
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME + 100, 0, Placement);
  Assert.AreEqual(2, FDefs.Lights.Count, 'no new definitions');
  Assert.AreEqual(2, FDefs.Updates);
  // the end moves with the second shot
  FFlash.Present(FDefsRef, False, False, FIRE_TIME + 300, Placement);
  Assert.AreEqual(2, FDefs.LiveCount);
end;

procedure TTestD3GameWeaponFlashLight.ClearDovrebbeLiberareLeLuci;
begin
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
  FFlash.Clear(FDefsRef);
  Assert.AreEqual(0, FDefs.LiveCount);
  Assert.AreEqual(-1, FFlash.MuzzleFlashHandle);
end;

procedure TTestD3GameWeaponFlashLight.DopoIlRestoreDovrebbeRiaccendereLaLuceDelColpoESpegnerlaAllaStessaOra;
var
  LStream: TMemoryStream;
  LRestored: TD3WeaponFlashLight;
  LDefs: TD3FakeLightDefs;
  LDefsRef: ID3RenderDefs;
begin
  LStream := TMemoryStream.Create;
  LDefs := TD3FakeLightDefs.Create;
  LDefsRef := LDefs;
  LRestored := TD3WeaponFlashLight.Create(FTraceRef);
  try
    FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0.25, Placement);
    FFlash.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    // the weapon of the map populated again: the def read again, no light in its render world
    LRestored.ReadWeaponDef(FDef, OWNER_NUMBER);
    LRestored.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream), LDefsRef);
    Assert.AreEqual(2, LDefs.LiveCount, 'the two lights of the shot');
    Assert.AreEqual(Single(0.25), LDefs.Lights[0].ShaderParms[5], 'SHADERPARM_DIVERSITY of the shot');
    Assert.AreEqual(Single(-1), LDefs.Lights[1].ShaderParms[4], 'SHADERPARM_TIMEOFFSET of the shot');
    Assert.AreEqual(Single(VIEW_ORIGIN_X), LDefs.Lights[0].Origin.X);
    Assert.AreEqual(Single(90), LDefs.Lights[1].Origin.X);
    // muzzleFlashEnd: on 249 ms after the shot, off at flashTime
    LRestored.Present(LDefsRef, False, False, FIRE_TIME + 249, Placement);
    Assert.AreEqual(2, LDefs.LiveCount);
    LRestored.Present(LDefsRef, False, False, FIRE_TIME + 250, Placement);
    Assert.AreEqual(0, LDefs.LiveCount);
  finally
    LRestored.Free;
    LDefsRef := nil;
    LStream.Free;
  end;
end;

procedure TTestD3GameWeaponFlashLight.DopoIlRestoreDiUnaLuceSpentaNonDovrebbeAccendereNulla;
var
  LStream: TMemoryStream;
  LRestored: TD3WeaponFlashLight;
  LDefs: TD3FakeLightDefs;
  LDefsRef: ID3RenderDefs;
begin
  LStream := TMemoryStream.Create;
  LDefs := TD3FakeLightDefs.Create;
  LDefsRef := LDefs;
  LRestored := TD3WeaponFlashLight.Create(FTraceRef);
  try
    FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0, Placement);
    FFlash.Present(FDefsRef, False, False, FIRE_TIME + 250, Placement);
    FFlash.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LRestored.ReadWeaponDef(FDef, OWNER_NUMBER);
    LRestored.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream), LDefsRef);
    Assert.AreEqual(0, LDefs.Lights.Count);
    Assert.AreEqual(-1, LRestored.MuzzleFlashHandle);
  finally
    LRestored.Free;
    LDefsRef := nil;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponFlashLight);

end.
