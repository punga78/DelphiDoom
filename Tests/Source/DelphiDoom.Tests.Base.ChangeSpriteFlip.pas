{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization of A_ChangeSpriteFlip (issue #283)             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.ChangeSpriteFlip;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>
  ///   Documents the flag test of A_ChangeSpriteFlip (IdTech1\Base\p_common.pas) as it is today. The engine unit
  ///   cannot be linked in a test project, so the test body is copied as it was (as the other characterization
  ///   tests of the repository do): it proves what the Pascal expression means, not that the engine calls it.
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseChangeSpriteFlip = class
  strict private
    const
      MF3_EX_FLIPSPRITE = 128; // p_mobj_h.pas, Doom; Heretic, Hexen and Strife use 256, the argument is the same
    /// <summary>The toggle of A_ChangeSpriteFlip, copied as it is in p_common.pas</summary>
    class function CurrentToggle(const AFlags: Integer): Integer; static;
    /// <summary>The toggle with the test the author meant ("and" instead of "or"): proposal, not engine code</summary>
    class function ProposedToggle(const AFlags: Integer): Integer; static;
  public
    [Test]
    procedure DovrebbeSpegnereIlFlagSeEraAcceso;
    [Test]
    procedure DovrebbeNonAccenderMaiIlFlagSeEraSpento;
    [Test]
    procedure DovrebbeGiudicareSempreVeroIlTestSenzaIlFlag;
    [Test]
    procedure LaProposta_DovrebbeAlternareIlFlag;
    [Test]
    procedure LaProposta_DovrebbeConservareGliAltriBit;
  end;

implementation

class function TTestBaseChangeSpriteFlip.CurrentToggle(const AFlags: Integer): Integer;
begin
  Result := AFlags;
  if Result or MF3_EX_FLIPSPRITE <> 0 then
    Result := Result and not MF3_EX_FLIPSPRITE
  else
    Result := Result or MF3_EX_FLIPSPRITE;
end;

class function TTestBaseChangeSpriteFlip.ProposedToggle(const AFlags: Integer): Integer;
begin
  Result := AFlags;
  if Result and MF3_EX_FLIPSPRITE <> 0 then
    Result := Result and not MF3_EX_FLIPSPRITE
  else
    Result := Result or MF3_EX_FLIPSPRITE;
end;

procedure TTestBaseChangeSpriteFlip.DovrebbeSpegnereIlFlagSeEraAcceso;
begin
  Assert.AreEqual(0, CurrentToggle(MF3_EX_FLIPSPRITE));
end;

procedure TTestBaseChangeSpriteFlip.DovrebbeNonAccenderMaiIlFlagSeEraSpento;
begin
  // The action is "change" but the flag stays off: it acts as A_RandomNoFlipSprite
  Assert.AreEqual(0, CurrentToggle(0));
  Assert.AreEqual(1, CurrentToggle(1));
end;

procedure TTestBaseChangeSpriteFlip.DovrebbeGiudicareSempreVeroIlTestSenzaIlFlag;
var
  LFlags: Integer;
begin
  // "or" binds tighter than "<>": the test is (flags or mask) <> 0, true for every value of flags
  LFlags := 0;
  Assert.IsTrue(LFlags or MF3_EX_FLIPSPRITE <> 0);
  LFlags := not MF3_EX_FLIPSPRITE;
  Assert.IsTrue(LFlags or MF3_EX_FLIPSPRITE <> 0);
end;

procedure TTestBaseChangeSpriteFlip.LaProposta_DovrebbeAlternareIlFlag;
begin
  Assert.AreEqual(MF3_EX_FLIPSPRITE, ProposedToggle(0));
  Assert.AreEqual(0, ProposedToggle(MF3_EX_FLIPSPRITE));
end;

procedure TTestBaseChangeSpriteFlip.LaProposta_DovrebbeConservareGliAltriBit;
begin
  Assert.AreEqual(5 or MF3_EX_FLIPSPRITE, ProposedToggle(5));
  Assert.AreEqual(5, ProposedToggle(5 or MF3_EX_FLIPSPRITE));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestBaseChangeSpriteFlip);

end.
