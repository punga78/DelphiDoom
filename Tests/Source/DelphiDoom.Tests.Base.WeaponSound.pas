{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization of A_WeaponSound (issue #283)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WeaponSound;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>
  ///   Documents which state argument A_WeaponSound (IdTech1\Base\p_common.pas) reads for the full volume flag.
  ///   The engine unit cannot be linked in a test project: the arguments are a plain array and the decision is
  ///   copied as it was, so the test proves the logic, not the call from the engine.
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWeaponSound = class
  strict private
    /// <summary>The last part of A_WeaponSound as it is: AArgs[0] already holds the sound id (sndid > 0)</summary>
    class function CurrentFullVolume(const AArgs: array of Integer): Boolean; static;
    /// <summary>The same with the argument of MBF21 (args[1]): proposal, not engine code</summary>
    class function ProposedFullVolume(const AArgs: array of Integer): Boolean; static;
  public
    [Test]
    procedure DovrebbeEssereSempreVolumePienoQualunqueSiaIlSecondoArgomento;
    [Test]
    procedure DovrebbeIgnorareIlSecondoArgomento;
    [Test]
    procedure LaProposta_DovrebbeLeggereIlSecondoArgomento;
  end;

implementation

class function TTestBaseWeaponSound.CurrentFullVolume(const AArgs: array of Integer): Boolean;
begin
  // psp.state.params.IntVal[0] <> 0 : the id of the sound, positive in this branch
  Result := AArgs[0] <> 0;
end;

class function TTestBaseWeaponSound.ProposedFullVolume(const AArgs: array of Integer): Boolean;
begin
  Result := AArgs[1] <> 0;
end;

procedure TTestBaseWeaponSound.DovrebbeEssereSempreVolumePienoQualunqueSiaIlSecondoArgomento;
var
  LSoundId: Integer;
begin
  // The branch runs only when sndid > 0, and AArgs[0] was set to sndid
  for LSoundId := 1 to 200 do
  begin
    Assert.IsTrue(CurrentFullVolume([LSoundId, 0]));
    Assert.IsTrue(CurrentFullVolume([LSoundId, 1]));
  end;
end;

procedure TTestBaseWeaponSound.DovrebbeIgnorareIlSecondoArgomento;
begin
  Assert.AreEqual(CurrentFullVolume([7, 0]), CurrentFullVolume([7, 1]));
end;

procedure TTestBaseWeaponSound.LaProposta_DovrebbeLeggereIlSecondoArgomento;
begin
  Assert.IsFalse(ProposedFullVolume([7, 0]));
  Assert.IsTrue(ProposedFullVolume([7, 1]));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestBaseWeaponSound);

end.
