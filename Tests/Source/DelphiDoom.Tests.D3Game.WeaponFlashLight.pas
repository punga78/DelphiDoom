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
  DelphiDoom.Tests.D3Game.FakeLightDefs, DelphiDoom.Tests.D3Game.FakeFlashTrace, DelphiDoom.D3Game.SaveGame.Intf;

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
    /// <summary>
    ///   idWeapon::AlertMonsters: the first trace of a flashlight goes from the light of the view to its target, with
    ///   CONTENTS_OPAQUE | MASK_SHOT_RENDERMODEL | CONTENTS_FLASHLIGHT_TRIGGER, passing the owner
    /// </summary>
    [Test]
    procedure LaTorciaDovrebbeTracciareFinoAlBersaglioDellaLuce;
    /// <summary>The second trace is jittered along right and up by idMath::Sin16 of the time (31.34 and 12.17)</summary>
    [Test]
    procedure LaSecondaTracciaDellaTorciaDovrebbeOscillare;
    /// <summary>
    ///   Event_Flashlight( 0 ) (EndFlash): the light goes at the next present; Event_SetLightParm writes the parm of
    ///   both lights
    /// </summary>
    [Test]
    procedure SpegnereLaTorciaDovrebbeTogliereLaLuceESetLightParmScrivereEntrambe;
    /// <summary>
    ///   idWeapon::Save and Restore of the lights: a flashlight that is on comes back in the render world with its
    ///   place, its parms and muzzleFlashEnd (the light of a shot stays until flashTime)
    /// </summary>
    [Test]
    procedure DovrebbeRimettereLaLuceAccesaDalSalvataggio;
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

// a projected light as weapon_flashlight: target 512 ahead, right and up 128
procedure FlashlightDef(const ADef: TIdDict);
begin
  ADef.SetValue('flashPointLight', '0');
  ADef.SetValue('flashTarget', '512 0 0');
  ADef.SetValue('flashRight', '0 -128 0');
  ADef.SetValue('flashUp', '0 0 128');
end;

procedure TTestD3GameWeaponFlashLight.LaTorciaDovrebbeTracciareFinoAlBersaglioDellaLuce;
var
  LTrace: TD3ShotTrace;
begin
  FlashlightDef(FDef);
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
  FFlash.MuzzleFlashLight(FDefsRef, True, True, FIRE_TIME, 0, Placement);
  LTrace := FFlash.AlertTrace(0, FIRE_TIME, FDef);
  Assert.AreEqual(Single(1), LTrace.Fraction);
  Assert.AreEqual(Single(VIEW_ORIGIN_X), FTrace.LastStart.X, 'from the light of the view');
  // end = origin + axis * target, the axis of the joint is the identity
  Assert.AreEqual(Single(VIEW_ORIGIN_X + 512), FTrace.LastEnd.X);
  Assert.AreEqual(Single(0), FTrace.LastEnd.Y);
  Assert.AreEqual(Single(50), FTrace.LastEnd.Z);
  Assert.AreEqual(CONTENTS_OPAQUE or CONTENTS_SOLID or CONTENTS_RENDERMODEL or CONTENTS_FLASHLIGHT_TRIGGER,
    FTrace.LastMask);
  Assert.AreSame(TObject(FDef), FTrace.LastPass, 'the owner is skipped');
end;

procedure TTestD3GameWeaponFlashLight.LaSecondaTracciaDellaTorciaDovrebbeOscillare;
const
  JITTER_TIME = 50;
var
  LSeconds: Double;
begin
  FlashlightDef(FDef);
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
  FFlash.MuzzleFlashLight(FDefsRef, True, True, FIRE_TIME, 0, Placement);
  FFlash.AlertTrace(1, 0, FDef);
  // at time 0 the sines are 0: the same end as the first trace
  Assert.AreEqual(Single(VIEW_ORIGIN_X + 512), FTrace.LastEnd.X);
  Assert.AreEqual(Single(0), FTrace.LastEnd.Y);
  Assert.AreEqual(Single(50), FTrace.LastEnd.Z);
  FFlash.AlertTrace(1, JITTER_TIME, FDef);
  // right * sin( 0.05 * 31.34 ), up * sin( 0.05 * 12.17 ) (idMath::Sin16 within its 1e-4 of the sine)
  LSeconds := JITTER_TIME / 1000;
  Assert.AreEqual(-128 * Sin(LSeconds * 31.34), Double(FTrace.LastEnd.Y), 0.05);
  Assert.AreEqual(50 + 128 * Sin(LSeconds * 12.17), Double(FTrace.LastEnd.Z), 0.05);
  Assert.AreEqual(Single(VIEW_ORIGIN_X + 512), FTrace.LastEnd.X);
end;

procedure TTestD3GameWeaponFlashLight.SpegnereLaTorciaDovrebbeTogliereLaLuceESetLightParmScrivereEntrambe;
begin
  FlashlightDef(FDef);
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
  FFlash.SetLightParm(3, 0.5);
  Assert.AreEqual(Single(0.5), FFlash.GetLightParm(3));
  FFlash.MuzzleFlashLight(FDefsRef, True, True, FIRE_TIME, 0, Placement);
  Assert.AreEqual(Single(0.5), FDefs.Lights[0].ShaderParms[3], 'the view light');
  Assert.AreEqual(Single(0.5), FDefs.Lights[1].ShaderParms[3], 'the world light');
  // lightOn: the light stays after flashTime
  FFlash.Present(FDefsRef, False, True, FIRE_TIME + 1000, Placement);
  Assert.AreEqual(2, FDefs.LiveCount, 'the flashlight stays on');
  // flashlight( 0 ): lightOn false and muzzleFlashEnd 0
  FFlash.EndFlash;
  FFlash.Present(FDefsRef, False, False, FIRE_TIME + 1016, Placement);
  Assert.AreEqual(0, FDefs.LiveCount, 'off');
  Assert.AreEqual(-1, FFlash.MuzzleFlashHandle);
end;

procedure TTestD3GameWeaponFlashLight.DovrebbeRimettereLaLuceAccesaDalSalvataggio;
var
  LStream: TMemoryStream;
  LRestore: ID3RestoreGame;
  LDefs: TD3FakeLightDefs;
  LDefsRef: ID3RenderDefs;
  LCopy: TD3WeaponFlashLight;
  LIndex: Integer;
begin
  FlashlightDef(FDef);
  FFlash.ReadWeaponDef(FDef, OWNER_NUMBER);
  FFlash.SetLightParm(3, 0.5);
  FFlash.MuzzleFlashLight(FDefsRef, True, False, FIRE_TIME, 0.25, Placement);
  LStream := TMemoryStream.Create;
  LCopy := TD3WeaponFlashLight.Create(FTraceRef);
  try
    FFlash.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LDefs := TD3FakeLightDefs.Create;
    LDefsRef := LDefs;
    // the def gives the lights again (RestoreWeaponDef), then the save their state
    LCopy.ReadWeaponDef(FDef, OWNER_NUMBER);
    LCopy.RestoreFrom(LRestore, LDefsRef);
    Assert.AreEqual(2, LDefs.LiveCount, 'the two lights in the render world again');
    Assert.AreNotEqual(-1, LCopy.MuzzleFlashHandle);
    for LIndex := 0 to 1 do
    begin
      Assert.AreEqual(Double(FDefs.Lights[LIndex].Origin.X), Double(LDefs.Lights[LIndex].Origin.X), 0, 'origin');
      Assert.AreEqual(Single(0.5), LDefs.Lights[LIndex].ShaderParms[3], 'the parm set before the save');
      Assert.AreEqual(Single(-1), LDefs.Lights[LIndex].ShaderParms[4], 'SHADERPARM_TIMEOFFSET of the shot');
      Assert.AreEqual(Single(0.25), LDefs.Lights[LIndex].ShaderParms[5], 'SHADERPARM_DIVERSITY of the shot');
    end;
    // muzzleFlashEnd came back: the light of the shot stays 100 ms later, goes after flashTime
    LCopy.Present(LDefsRef, False, False, FIRE_TIME + 100, Placement);
    Assert.AreEqual(2, LDefs.LiveCount, 'still on before flashTime');
    LCopy.Present(LDefsRef, False, False, FIRE_TIME + 250, Placement);
    Assert.AreEqual(0, LDefs.LiveCount, 'off at muzzleFlashEnd');
  finally
    LRestore := nil;
    LCopy.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponFlashLight);

end.
