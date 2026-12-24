{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the melee of a weapon        }
{  (TD3WeaponMelee) on a fake game; the expected values are read from          }
{  idWeapon::Event_Melee of Weapon.cpp                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponMelee;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Weapon.Melee.Intf, DelphiDoom.D3Game.Weapon.Melee,
  DelphiDoom.Tests.D3Game.FakeWeaponMeleeHost;

type
  /// <summary>TD3WeaponMelee: the trace, the hits, the sounds of the surfaces, the decals, the save</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWeaponMelee = class
  strict private
    FHost: TD3FakeWeaponMeleeHost;
    FHostRef: ID3WeaponMeleeHost;
    FWeaponDef: TIdDict;
    FMeleeDef: TIdDict;
    FMelee: TD3WeaponMelee;
    FMaterial: TCollisionMaterial;
    FTarget: TObject;
    procedure HitTarget(const ASurfaceType: Integer);
    function Swing: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTracciareLaDistanzaDelMeleeLungoLaVista;
    [Test]
    procedure UnColpoAVuotoDovrebbeSuonareSndMissEDareZero;
    [Test]
    procedure SenzaArmiUnAttoreNonDovrebbeEssereColpito;
    [Test]
    procedure UnColpoDovrebbeSpingereEFerireDandoUno;
    [Test]
    procedure ChiSanguinaDovrebbeAvereSndHitEdEffetto;
    [Test]
    procedure UnaSuperficieDovrebbeDareIlSuoSuonoELaDecalcomania;
    [Test]
    procedure UnSecondoColpoEntroDuecentoMsNonDovrebbeSuonareNeLasciareDecalcomanie;
    [Test]
    procedure UnaSuperficieSenzaTipoDovrebbeEssereMetallo;
    [Test]
    procedure SenzaMeleeDefDovrebbeEssereUnErrore;
    [Test]
    procedure IlSalvataggioDovrebbeRimettereIlColpo;
    [Test]
    procedure UnSalvataggioDiUnAltroMeleeDovrebbeEssereRifiutato;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  // SURFTYPE_WOOD and SURFTYPE_NONE of Material.h
  SURFTYPE_WOOD = 4;
  SURFTYPE_NONE = 0;
  HIT_TIME = 5000;

procedure TTestD3GameWeaponMelee.Setup;
begin
  FHost := TD3FakeWeaponMeleeHost.Create;
  FHostRef := FHost;
  FHost.Time := HIT_TIME;
  FWeaponDef := TIdDict.Create;
  FWeaponDef.SetValue('classname', 'weapon_fists');
  FWeaponDef.SetValue('def_melee', 'damage_fists');
  FWeaponDef.SetValue('melee_distance', '48');
  FWeaponDef.SetValue('impact_damage_effect', '1');
  FWeaponDef.SetValue('mtr_strike', 'textures/decals/punch');
  FMeleeDef := TIdDict.Create;
  FMeleeDef.SetValue('classname', 'damage_fists');
  FMeleeDef.SetValue('push', '5000');
  FMeleeDef.SetValue('kickDir', '1 0 0');
  FMeleeDef.SetValue('snd_miss', 'fist_whoosh');
  FMeleeDef.SetValue('snd_hit', 'fist_flesh');
  FMeleeDef.SetValue('snd_wood', 'fist_wood');
  FMeleeDef.SetValue('snd_metal', 'fist_metal');
  FMelee := TD3WeaponMelee.Create(FHostRef);
  FMelee.ReadWeaponDef(FWeaponDef, FMeleeDef);
  FTarget := TObject.Create;
end;

procedure TTestD3GameWeaponMelee.TearDown;
begin
  FMelee.Free;
  FMeleeDef.Free;
  FWeaponDef.Free;
  // the fixture is the same object for every test
  FreeAndNil(FMaterial);
  FreeAndNil(FTarget);
  FHostRef := nil;
end;

procedure TTestD3GameWeaponMelee.HitTarget(const ASurfaceType: Integer);
begin
  FreeAndNil(FMaterial);
  FMaterial := TCollisionMaterial.Create('textures/test', CONTENTS_SOLID, False, False, ASurfaceType);
  FHost.Hit.Trace.Fraction := 0.5;
  FHost.Hit.Trace.C.Point := TGeoVec3.Make(24, 0, 0);
  FHost.Hit.Trace.C.Normal := TGeoVec3.Make(-1, 0, 0);
  FHost.Hit.Trace.C.Id := -3;
  FHost.Hit.Trace.C.Material := FMaterial;
  FHost.Hit.Trace.EndAxis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  FHost.Hit.Entity := FTarget;
end;

function TTestD3GameWeaponMelee.Swing: Integer;
var
  LMuzzle: TIdMat3;
begin
  // the muzzle looks along y: the kick ( 1 0 0 ) of the def turns to y
  LMuzzle := TIdMat3.Identity;
  LMuzzle.Rows[0] := TIdVec3.Create(0, 1, 0);
  LMuzzle.Rows[1] := TIdVec3.Create(-1, 0, 0);
  Result := FMelee.Melee(TIdVec3.Create(0, 0, 68), TIdMat3.Identity, LMuzzle, FWeaponDef);
end;

procedure TTestD3GameWeaponMelee.DovrebbeTracciareLaDistanzaDelMeleeLungoLaVista;
begin
  Swing;
  Assert.AreEqual(Single(48), FMelee.MeleeDistance);
  Assert.AreEqual(Single(48), FHost.TraceEnd.X);
  Assert.AreEqual(Single(68), FHost.TraceEnd.Z);
end;

procedure TTestD3GameWeaponMelee.UnColpoAVuotoDovrebbeSuonareSndMissEDareZero;
begin
  Assert.AreEqual(0, Swing);
  Assert.AreEqual('trace,sound fist_whoosh,return 0,feedback', FHost.Log.CommaText.Replace('"', ''));
end;

procedure TTestD3GameWeaponMelee.SenzaArmiUnAttoreNonDovrebbeEssereColpito;
begin
  HitTarget(SURFTYPE_WOOD);
  FHost.WorldNoWeapons := True;
  FHost.HitIsActor := True;
  FHost.HitTakesDamage := True;
  Assert.AreEqual(0, Swing);
  // no impulse, no sound, no feedback
  Assert.AreEqual('trace,return 0', FHost.Log.CommaText.Replace('"', ''));
end;

procedure TTestD3GameWeaponMelee.UnColpoDovrebbeSpingereEFerireDandoUno;
begin
  HitTarget(SURFTYPE_WOOD);
  FWeaponDef.SetValue('impact_damage_effect', '0');
  FHost.HitTakesDamage := True;
  Assert.AreEqual(1, Swing);
  Assert.AreEqual('trace,impulse,damage damage_fists,sound fist_whoosh,return 1,feedback',
    FHost.Log.CommaText.Replace('"', ''));
  // impulse = -push * normal
  Assert.AreEqual(Single(5000), FHost.LastImpulse.X);
  // globalKickDir = muzzleAxis * kickDir: the first column of the axis
  Assert.AreEqual(Single(0), FHost.LastDamageDir.X);
  Assert.AreEqual(Single(1), FHost.LastDamageDir.Y);
  Assert.AreEqual(-3, FHost.LastDamageLocation, 'the id of the contact, as it is');
  Assert.AreEqual(1, FMelee.Swings);
  Assert.AreEqual(1, FMelee.Hits);
  Assert.AreEqual(1, FMelee.Damages);
  Assert.AreEqual(0, FMelee.Strikes, 'no impact_damage_effect: no strike');
end;

procedure TTestD3GameWeaponMelee.ChiSanguinaDovrebbeAvereSndHitEdEffetto;
begin
  HitTarget(SURFTYPE_WOOD);
  FHost.HitTakesDamage := True;
  FHost.HitBleeds := True;
  Assert.AreEqual(1, Swing);
  Assert.AreEqual('trace,impulse,damage damage_fists,effect damage_fists,sound fist_flesh,return 1,feedback',
    FHost.Log.CommaText.Replace('"', ''));
  Assert.AreEqual(0, FMelee.StrikeSmokeStartTime, 'no strike on flesh');
end;

procedure TTestD3GameWeaponMelee.UnaSuperficieDovrebbeDareIlSuoSuonoELaDecalcomania;
begin
  HitTarget(SURFTYPE_WOOD);
  Assert.AreEqual(0, Swing, 'a wall takes no damage');
  Assert.AreEqual('trace,impulse,decal textures/decals/punch,sound fist_wood,return 0,feedback',
    FHost.Log.CommaText.Replace('"', ''));
  Assert.AreEqual(HIT_TIME + 200, FMelee.NextStrikeFx);
  Assert.AreEqual(HIT_TIME, FMelee.StrikeSmokeStartTime);
  Assert.AreEqual(1, FMelee.Strikes);
  Assert.AreEqual(0, FMelee.Damages);
  Assert.AreEqual(Single(24), FMelee.StrikePos.X);
  // strikeAxis = -tr.endAxis
  Assert.AreEqual(Single(-1), FMelee.StrikeAxis.Rows[0].X);
end;

procedure TTestD3GameWeaponMelee.UnSecondoColpoEntroDuecentoMsNonDovrebbeSuonareNeLasciareDecalcomanie;
begin
  HitTarget(SURFTYPE_WOOD);
  Swing;
  FHost.Log.Clear;
  FHost.Time := HIT_TIME + 200;
  Swing;
  Assert.AreEqual('trace,impulse,return 0,feedback', FHost.Log.CommaText.Replace('"', ''));
  Assert.AreEqual(HIT_TIME + 200, FMelee.StrikeSmokeStartTime, 'the smoke starts again');
end;

procedure TTestD3GameWeaponMelee.UnaSuperficieSenzaTipoDovrebbeEssereMetallo;
begin
  HitTarget(SURFTYPE_NONE);
  Swing;
  Assert.AreEqual('trace,impulse,decal textures/decals/punch,sound fist_metal,return 0,feedback',
    FHost.Log.CommaText.Replace('"', ''));
end;

procedure TTestD3GameWeaponMelee.SenzaMeleeDefDovrebbeEssereUnErrore;
begin
  FMelee.ReadWeaponDef(FWeaponDef, nil);
  Assert.WillRaise(
    procedure
    begin
      Swing;
    end, EFakeMeleeError);
end;

procedure TTestD3GameWeaponMelee.IlSalvataggioDovrebbeRimettereIlColpo;
var
  LStream: TMemoryStream;
  LCopy: TD3WeaponMelee;
  LRestore: ID3RestoreGame;
begin
  HitTarget(SURFTYPE_WOOD);
  Swing;
  LStream := TMemoryStream.Create;
  LCopy := TD3WeaponMelee.Create(FHostRef);
  try
    FMelee.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LCopy.ReadWeaponDef(FWeaponDef, FMeleeDef);
    LCopy.RestoreFrom(LRestore);
    Assert.AreEqual(FMelee.NextStrikeFx, LCopy.NextStrikeFx);
    Assert.AreEqual(FMelee.StrikeSmokeStartTime, LCopy.StrikeSmokeStartTime);
    Assert.AreEqual(FMelee.StrikePos.X, LCopy.StrikePos.X);
    Assert.AreEqual(FMelee.StrikeAxis.Rows[0].X, LCopy.StrikeAxis.Rows[0].X);
    Assert.AreEqual(1, LCopy.Swings, 'the counts of the port');
    Assert.AreEqual(1, LCopy.Strikes);
    // within the 200 ms of the save the copy too gives no decal
    FHost.Log.Clear;
    FHost.Time := HIT_TIME + 100;
    LCopy.Melee(TIdVec3.Create(0, 0, 68), TIdMat3.Identity, TIdMat3.Identity, FWeaponDef);
    Assert.AreEqual(-1, FHost.Log.IndexOf('decal textures/decals/punch'));
  finally
    LRestore := nil;
    LCopy.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameWeaponMelee.UnSalvataggioDiUnAltroMeleeDovrebbeEssereRifiutato;
var
  LStream: TMemoryStream;
  LCopy: TD3WeaponMelee;
  LOther: TIdDict;
begin
  LStream := TMemoryStream.Create;
  LCopy := TD3WeaponMelee.Create(FHostRef);
  LOther := TIdDict.Create;
  try
    FMelee.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LOther.SetValue('def_melee', 'damage_flashlight');
    LCopy.ReadWeaponDef(LOther, FMeleeDef);
    Assert.WillRaiseAny(
      procedure
      begin
        LCopy.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream));
      end);
  finally
    LOther.Free;
    LCopy.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponMelee);

end.
