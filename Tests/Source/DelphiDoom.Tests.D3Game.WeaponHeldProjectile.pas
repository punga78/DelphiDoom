{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the projectile of            }
{  createProjectile in the fire of idWeapon                                    }
{                                                                              }
{  The fakes of the scenarios of the fire (TD3WeaponScenarioRunner): the       }
{  command hold keeps a projectile as Event_CreateProjectile does, and the     }
{  launch takes it (TAKE) before it spawns the others (SPAWN). The expected    }
{  lines are read from Event_LaunchProjectiles (Weapon.cpp); no harness of the }
{  C++ for createProjectile.                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponHeldProjectile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWeaponHeldProjectile = class
  strict private
    class function Run(const AHold: Boolean; const AProjectiles: Integer): TStringList; static;
    class function CountOf(const ALines: TStringList; const APrefix: string): Integer; static;
    class function IndexOf(const ALines: TStringList; const APrefix: string): Integer; static;
  public
    /// <summary>
    ///   A grenade in the hand is the first projectile of the launch: it is taken, created and launched, and no
    ///   projectile is spawned for it
    /// </summary>
    [Test]
    procedure IlProiettileInManoDovrebbeEssereLanciatoSenzaNascereDiNuovo;
    /// <summary>Of three projectiles only the first is the one in the hand: the other two are spawned</summary>
    [Test]
    procedure SoloIlPrimoProiettileDovrebbeEssereQuelloInMano;
    /// <summary>Without createProjectile every projectile is spawned, as before</summary>
    [Test]
    procedure SenzaProiettileInManoOgniProiettileDovrebbeNascere;
    /// <summary>The projectile in the hand is launched once: the next launch spawns a new one</summary>
    [Test]
    procedure IlProiettileInManoNonDovrebbeEssereLanciatoDueVolte;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.Tests.D3Game.WeaponScenario;

const
  // a grenade: no clip, one grenade a throw, 5 in the inventory (ammo type 5)
  SCENARIO: array[0..9] of string = (
    'seed 7',
    'time 1000',
    'view 100 200 68 0 1 0 -1 0 0 0 0 1',
    'owner 84 184 0 116 216 74',
    'def projectile_grenade spawnclass idProjectile velocity 400_0_0',
    'projectile projectile_grenade',
    'projbounds -2 -2 -2 2 2 2',
    'ammo 5 1 0 0 0',
    'inv 5 5',
    'brass 0');

class function TTestD3GameWeaponHeldProjectile.Run(const AHold: Boolean; const AProjectiles: Integer): TStringList;
var
  LScenario: TStringList;
  LRunner: TD3WeaponScenarioRunner;
  LReference: ID3ShotWorld;
  LLine: string;
begin
  LScenario := TStringList.Create;
  LRunner := TD3WeaponScenarioRunner.Create;
  LReference := LRunner;
  try
    for LLine in SCENARIO do
      LScenario.Add(LLine);
    if AHold then
      LScenario.Add('hold');
    LScenario.Add(Format('launch %d 0 0 1 1', [AProjectiles]));
    LRunner.Run(LScenario);
    Result := TStringList.Create;
    Result.Assign(LRunner.Output);
  finally
    LReference := nil;
    LScenario.Free;
  end;
end;

class function TTestD3GameWeaponHeldProjectile.CountOf(const ALines: TStringList; const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in ALines do
    if LLine.StartsWith(APrefix) then
      Inc(Result);
end;

class function TTestD3GameWeaponHeldProjectile.IndexOf(const ALines: TStringList; const APrefix: string): Integer;
begin
  for Result := 0 to ALines.Count - 1 do
    if ALines[Result].StartsWith(APrefix) then
      Exit;
  Result := -1;
end;

procedure TTestD3GameWeaponHeldProjectile.IlProiettileInManoDovrebbeEssereLanciatoSenzaNascereDiNuovo;
var
  LLines: TStringList;
begin
  LLines := Run(True, 1);
  try
    Assert.AreEqual(1, CountOf(LLines, 'TAKE'), LLines.Text);
    Assert.AreEqual(0, CountOf(LLines, 'SPAWN'), LLines.Text);
    Assert.AreEqual(1, CountOf(LLines, 'LAUNCH'), LLines.Text);
    Assert.IsTrue(IndexOf(LLines, 'HOLD') < IndexOf(LLines, 'TAKE'), LLines.Text);
    Assert.IsTrue(IndexOf(LLines, 'TAKE') < IndexOf(LLines, 'LAUNCH'), LLines.Text);
  finally
    LLines.Free;
  end;
end;

procedure TTestD3GameWeaponHeldProjectile.SoloIlPrimoProiettileDovrebbeEssereQuelloInMano;
var
  LLines: TStringList;
begin
  LLines := Run(True, 3);
  try
    Assert.AreEqual(1, CountOf(LLines, 'TAKE'), LLines.Text);
    Assert.AreEqual(2, CountOf(LLines, 'SPAWN'), LLines.Text);
    Assert.AreEqual(3, CountOf(LLines, 'LAUNCH'), LLines.Text);
    Assert.IsTrue(IndexOf(LLines, 'TAKE') < IndexOf(LLines, 'SPAWN'), LLines.Text);
  finally
    LLines.Free;
  end;
end;

procedure TTestD3GameWeaponHeldProjectile.SenzaProiettileInManoOgniProiettileDovrebbeNascere;
var
  LLines: TStringList;
begin
  LLines := Run(False, 3);
  try
    Assert.AreEqual(0, CountOf(LLines, 'TAKE'), LLines.Text);
    Assert.AreEqual(3, CountOf(LLines, 'SPAWN'), LLines.Text);
    Assert.AreEqual(3, CountOf(LLines, 'LAUNCH'), LLines.Text);
  finally
    LLines.Free;
  end;
end;

procedure TTestD3GameWeaponHeldProjectile.IlProiettileInManoNonDovrebbeEssereLanciatoDueVolte;
var
  LScenario: TStringList;
  LRunner: TD3WeaponScenarioRunner;
  LReference: ID3ShotWorld;
  LLine: string;
begin
  LScenario := TStringList.Create;
  LRunner := TD3WeaponScenarioRunner.Create;
  LReference := LRunner;
  try
    for LLine in SCENARIO do
      LScenario.Add(LLine);
    LScenario.Add('hold');
    LScenario.Add('launch 1 0 0 1 1');
    LScenario.Add('launch 1 0 0 1 1');
    LRunner.Run(LScenario);
    Assert.AreEqual(1, CountOf(LRunner.Output, 'TAKE'), LRunner.Output.Text);
    Assert.AreEqual(1, CountOf(LRunner.Output, 'SPAWN'), LRunner.Output.Text);
    Assert.AreEqual(2, CountOf(LRunner.Output, 'LAUNCH'), LRunner.Output.Text);
  finally
    LReference := nil;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponHeldProjectile);

end.
