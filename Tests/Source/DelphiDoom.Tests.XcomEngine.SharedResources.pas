{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - shared sizes of the sets}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.SharedResources;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomEngine.SharedResources;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomVanillaSharedResources = class(TObject)
  strict private
    function Shared: IXcomSharedResources;
  public
    /// <summary>The sound sets of the battle share 68 sounds, the geoscape 16</summary>
    [Test]
    [TestCase('Battle', 'BATTLE.CAT,68')]
    [TestCase('Battle2', 'BATTLE2.CAT,68')]
    [TestCase('Geo', 'GEO.CAT,16')]
    procedure DovrebbeDareIlNumeroDeiSuoniCondivisi(const ASet: string; AExpected: Integer);
    /// <summary>A sound set that is not listed has no limit</summary>
    [Test]
    procedure DovrebbeNonLimitareUnSetDiSuoniSconosciuto;
    /// <summary>The frames of the sets of the original game</summary>
    [Test]
    [TestCase('Basebits', 'BASEBITS.PCK,54')]
    [TestCase('Bigobs', 'BIGOBS.PCK,66')]
    [TestCase('Floorob', 'FLOOROB.PCK,82')]
    [TestCase('Markers', 'GlobeMarkers,9')]
    [TestCase('Handob', 'HANDOB.PCK,440')]
    [TestCase('Hit', 'HIT.PCK,4')]
    [TestCase('Inticon', 'INTICON.PCK,16')]
    [TestCase('Projectiles', 'Projectiles,385')]
    [TestCase('Underwater', 'UnderwaterProjectiles,385')]
    [TestCase('Smoke', 'SMOKE.PCK,68')]
    [TestCase('X1', 'X1.PCK,68')]
    procedure DovrebbeDareIlNumeroDeiFotogrammiCondivisi(const ASet: string; AExpected: Integer);
    /// <summary>A set of frames that is not listed has no limit</summary>
    [Test]
    procedure DovrebbeNonLimitareUnSetDiFotogrammiSconosciuto;
  end;

implementation

{ TTestXcomVanillaSharedResources }

function TTestXcomVanillaSharedResources.Shared: IXcomSharedResources;
begin
  Result := TXcomVanillaSharedResources.Create;
end;

procedure TTestXcomVanillaSharedResources.DovrebbeDareIlNumeroDeiSuoniCondivisi(const ASet: string;
  AExpected: Integer);
begin
  Assert.AreEqual(AExpected, Shared.MaxSharedSounds(ASet));
end;

procedure TTestXcomVanillaSharedResources.DovrebbeNonLimitareUnSetDiSuoniSconosciuto;
begin
  Assert.AreEqual(MaxInt, Shared.MaxSharedSounds('OTHER.CAT'));
end;

procedure TTestXcomVanillaSharedResources.DovrebbeDareIlNumeroDeiFotogrammiCondivisi(const ASet: string;
  AExpected: Integer);
begin
  Assert.AreEqual(AExpected, Shared.MaxSharedFrames(ASet));
end;

procedure TTestXcomVanillaSharedResources.DovrebbeNonLimitareUnSetDiFotogrammiSconosciuto;
begin
  Assert.AreEqual(MaxInt, Shared.MaxSharedFrames('OTHER.PCK'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomVanillaSharedResources);

end.