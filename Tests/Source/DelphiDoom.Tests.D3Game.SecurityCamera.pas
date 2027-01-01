{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idSecurityCamera             }
{                                                                              }
{  Expected values worked out by hand from SecurityCamera.cpp: no C++ parity.  }
{  alphalabs2 has six (cam1 .. cam6, shown by a gui); before the port the      }
{  class was missing and they did not spawn.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SecurityCamera;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.SecurityCamera, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   A <c>func_securitycamera</c> that targets a light, 64 above the floor at 100 units from the player, who is on
  ///   its x axis
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSecurityCamera = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Camera: TD3SecurityCamera;
    function CameraYaw: Single;
    function LampIsOn: Boolean;
    procedure RunTime(const AMilliseconds: Integer);
    procedure Hurt;
    procedure HidePlayer(const AHidden: Boolean);
  public
    /// <summary>The rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The player seen for <c>sightTime</c> seconds: the alert activates the targets, once per alert</summary>
    [Test]
    procedure DovrebbeDareLAllarmeSeVedeIlGiocatore;
    /// <summary>Lost before <c>sightTime</c>: no alert, it goes on after <c>sightResume</c> seconds</summary>
    [Test]
    procedure DovrebbePerdereInteresseSeIlGiocatoreSparisce;
    /// <summary>
    ///   The player in sight all the time: after the alert the sweep that lasts nothing ends at once, then the next
    ///   alert, again and again (the division of 0 by 0 of the original)
    /// </summary>
    [Test]
    procedure DovrebbeDareAltriAllarmiConIlGiocatoreSempreInVista;
    /// <summary>Too far, out of the field of view, with the cheat notarget: nothing seen</summary>
    [Test]
    [TestCase('Lontano', '"scanDist" "50"')]
    [TestCase('FuoriDalCampo', '"angle" "180"')]
    [TestCase('CampoStretto', '"scanFov" "20"')]
    procedure NonDovrebbeVedereIlGiocatore(const AKey: string);
    /// <summary>It turns of sweepAngle in sweepSpeed seconds, waits sweepWait and turns back</summary>
    [Test]
    [TestCase('Positivo', '40,-40')]
    [TestCase('Negativo', '-40,40')]
    procedure DovrebbeGirareETornareIndietro(const ASweepAngle, AExpectedYaw: Integer);
    /// <summary>The view of a gui: viewOffset from its point, along the flipped model axis, with scanFov</summary>
    [Test]
    procedure DovrebbeDareLaVistaDellAsseDelModello;
    /// <summary>Destroyed: it falls to the floor as a rigid body and does not look any more</summary>
    [Test]
    procedure DovrebbeCadereQuandoEDistrutta;
    /// <summary>spotLight: a light bound to the camera</summary>
    [Test]
    procedure ConSpotLightDovrebbeAvereUnaLuceLegata;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light,
  DelphiDoom.Tests.D3Game.SaveWorldClasses;

const
  SMapName = 'camera';
  SModelFile = 'models/box.cm';
  // entityDef of the rig: 10 of damage
  SDamage = 'damage_generic';
  TOLERANCE = 0.01;
  // a frame, and the events that come one frame after
  MARGIN = 2 * D3_USERCMD_MSEC;

procedure TTestD3GameSecurityCamera.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameSecurityCamera.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameSecurityCamera.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile(SModelFile, TTestD3GameSaveWorldClasses.BoxModelFile);

  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_securitycamera"'#10'"name" "cam"'#10'"origin" "0 0 64"'#10 +
    '"model" "models/box.lwo"'#10'"target" "lamp"'#10 + AKeys + '}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 32 32"'#10'"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;


function TTestD3GameSecurityCamera.Camera: TD3SecurityCamera;
begin
  Assert.IsNotNull(FRig.Game.FindEntity('cam'), 'the camera spawned');
  Result := FRig.Game.FindEntity('cam') as TD3SecurityCamera;
end;

function TTestD3GameSecurityCamera.CameraYaw: Single;
begin
  Result := TIdRotationConversions.MatToAngles(Camera.GetPhysics.GetAxis).Yaw;
end;

function TTestD3GameSecurityCamera.LampIsOn: Boolean;
begin
  // each activation switches the light of one level
  Result := (FRig.Game.FindEntity('lamp') as TD3Light).CurrentLevel <> 0;
end;

procedure TTestD3GameSecurityCamera.RunTime(const AMilliseconds: Integer);
var
  LEnd: Integer;
begin
  LEnd := FRig.Game.Time + AMilliseconds;
  while FRig.Game.Time < LEnd do
    FRig.Frames(1);
end;

procedure TTestD3GameSecurityCamera.Hurt;
begin
  Camera.Damage(FRig.Game.GetLocalPlayer, FRig.Game.GetLocalPlayer, TIdVec3.Create(1, 0, 0), SDamage, 1, 0);
end;

procedure TTestD3GameSecurityCamera.HidePlayer(const AHidden: Boolean);
begin
  FRig.Game.GetLocalPlayer.NoTarget := AHidden;
end;

procedure TTestD3GameSecurityCamera.DovrebbeDareLAllarmeSeVedeIlGiocatore;
begin
  Load('"sweepAngle" "0"'#10'"sightTime" "0.5"'#10'"wait" "1"'#10);
  Assert.AreEqual(Ord(scmAlert), Ord(Camera.AlertMode), 'the player is seen at once');
  Assert.AreEqual(Single(Ord(scmAlert)), Camera.GetShaderParm(D3_SHADERPARM_MODE), 'the mode of the shader');
  Assert.IsFalse(Camera.Sweeping, 'it stops');
  RunTime(400);
  Assert.IsTrue(LampIsOn, 'not before sightTime');
  RunTime(100 + MARGIN);
  Assert.AreEqual(Ord(scmActivated), Ord(Camera.AlertMode), 'the alert');
  Assert.IsFalse(LampIsOn, 'the targets activated');
  Assert.AreEqual('', FRig.Scripts.Warnings, 'warnings');
end;

procedure TTestD3GameSecurityCamera.DovrebbePerdereInteresseSeIlGiocatoreSparisce;
begin
  Load('"sightTime" "0.5"'#10'"sightResume" "0.3"'#10'"sweepSpeed" "2"'#10);
  Assert.AreEqual(Ord(scmAlert), Ord(Camera.AlertMode), 'the player is seen at once');
  HidePlayer(True);
  FRig.Frames(1);
  Assert.AreEqual(Ord(scmLosingInterest), Ord(Camera.AlertMode), 'losing interest');
  RunTime(300 + MARGIN);
  Assert.AreEqual(Ord(scmScanning), Ord(Camera.AlertMode), 'scanning again');
  // the rest of the sweep lasts nothing (kept from the original): the pause, then the way back
  Assert.IsFalse(Camera.Sweeping, 'the pause at once');
  RunTime(500 + MARGIN);
  Assert.IsTrue(Camera.Sweeping, 'the way back');
  Assert.IsTrue(LampIsOn, 'no alert');
end;

procedure TTestD3GameSecurityCamera.DovrebbeDareAltriAllarmiConIlGiocatoreSempreInVista;
var
  LAlert: Integer;
begin
  Load('"sweepAngle" "0"'#10'"sightTime" "0.2"'#10'"wait" "0.3"'#10);
  for LAlert := 1 to 4 do
  begin
    RunTime(200 + MARGIN);
    Assert.AreEqual(Ord(scmActivated), Ord(Camera.AlertMode), 'the alert ' + IntToStr(LAlert));
    Assert.AreEqual(not Odd(LAlert), LampIsOn, 'the targets, alert ' + IntToStr(LAlert));
    while Camera.AlertMode = scmActivated do
      FRig.Frames(1);
  end;
end;

procedure TTestD3GameSecurityCamera.NonDovrebbeVedereIlGiocatore(const AKey: string);
begin
  Load('"sweepAngle" "0"'#10 + AnsiString(AKey) + #10);
  RunTime(200);
  Assert.AreEqual(Ord(scmScanning), Ord(Camera.AlertMode), AKey);
end;

procedure TTestD3GameSecurityCamera.DovrebbeGirareETornareIndietro(const ASweepAngle, AExpectedYaw: Integer);
var
  LStart: Single;
begin
  Load(AnsiString(Format('"sweepAngle" "%d"'#10'"sweepSpeed" "1"'#10'"scanDist" "1"'#10, [ASweepAngle])));
  LStart := CameraYaw;
  RunTime(500);
  Assert.AreEqual(Single(AExpectedYaw / 2), CameraYaw, 3, 'half way');
  Assert.IsTrue(Camera.Sweeping, 'it turns');
  RunTime(500 + MARGIN);
  Assert.IsFalse(Camera.Sweeping, 'the pause');
  Assert.AreEqual(Single(AExpectedYaw), CameraYaw, 2, 'the end of the sweep');
  RunTime(500 + 1000 + 2 * MARGIN);
  Assert.AreEqual(LStart, CameraYaw, 4, 'back');
end;

procedure TTestD3GameSecurityCamera.DovrebbeDareLaVistaDellAsseDelModello;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LFov: Single;
begin
  Load('"sweepAngle" "0"'#10'"scanDist" "1"'#10'"flipAxis" "1"'#10'"modelAxis" "1"'#10'"scanFov" "50"'#10 +
    '"viewOffset" "1 2 -12"'#10);
  Camera.GetCameraView(LOrigin, LAxis, LFov);
  Assert.AreEqual(Single(50), LFov, 'scanFov');
  Assert.IsTrue(LOrigin.Compare(TIdVec3.Create(1, 2, 52), TOLERANCE), 'the origin plus viewOffset');
  // the y axis of the camera, flipped, is forward
  Assert.IsTrue(LAxis.Rows[0].Compare(TIdVec3.Create(0, -1, 0), TOLERANCE), 'forward');
  Assert.IsTrue(LAxis.Rows[2].Compare(TIdVec3.Create(0, 0, 1), TOLERANCE), 'up');
  Assert.AreEqual('cam', string(Camera.SpawnArgs.GetString('cameraTarget')), 'it shows itself');
end;

procedure TTestD3GameSecurityCamera.DovrebbeCadereQuandoEDistrutta;
begin
  Load('"health" "15"'#10'"sightTime" "0.2"'#10);
  // away from the door of the rig
  Camera.SetOrigin(TIdVec3.Create(0, 200, 64));
  Hurt;
  Assert.IsNull(Camera.Body, 'hurt, not destroyed');
  Hurt;
  Assert.IsNotNull(Camera.Body, 'the rigid body');
  RunTime(2000);
  // a box of side 16 on the floor at 0
  Assert.AreEqual(Single(8), Camera.GetPhysics.GetOrigin.Z, 1, 'on the floor');
  Assert.IsTrue(Camera.Body.IsAtRest, 'at rest');
  Assert.IsFalse(LampIsOn, 'the alert already posted comes all the same (as in the original)');
end;

procedure TTestD3GameSecurityCamera.ConSpotLightDovrebbeAvereUnaLuceLegata;
var
  LNumber: Integer;
  LEntity, LLight: TD3Entity;
begin
  Load('"spotLight" "1"'#10'"sweepAngle" "0"'#10'"scanDist" "100"'#10'"lightOffset" "0 0 8"'#10);
  FRig.Frames(1);
  LLight := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FRig.Game.Entities[LNumber];
    if (LEntity is TD3Light) and (LEntity.GetName <> 'lamp') then
      LLight := LEntity;
  end;
  Assert.IsNotNull(LLight, 'the light');
  Assert.IsTrue(LLight.IsBoundTo(Camera), 'bound to the camera');
  Assert.IsTrue(LLight.GetPhysics.GetOrigin.Compare(TIdVec3.Create(0, 0, 72), TOLERANCE), 'lightOffset');
  Assert.IsTrue(LLight.SpawnArgs.GetVector('light_target').Compare(TIdVec3.Create(100, 0, 64), TOLERANCE),
    'the target, a point of the world');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSecurityCamera);

end.
