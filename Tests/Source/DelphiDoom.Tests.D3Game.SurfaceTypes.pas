{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the names of the surface     }
{  types                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SurfaceTypes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSurfaceTypes = class
  public
    [Test]
    [TestCase('Nessuno', '0,none')]
    [TestCase('Metallo', '1,metal')]
    [TestCase('Carne', '3,flesh')]
    [TestCase('Rimbalzo', '9,ricochet')]
    [TestCase('Ultimo', '15,surftype15')]
    procedure IlNomeDovrebbeEssereQuelloDellaTabellaDelGioco(const AType: Integer; const AName: string);
    [Test]
    procedure IlTipoDovrebbeIgnorareIFlagSopraIQuattroBit;
    [Test]
    procedure SenzaMaterialeDovrebbeDareIlTipoDiDefault;
    [Test]
    procedure NoImpactDovrebbeVenireDalFlagDelMateriale;
  end;

implementation

uses
  DelphiDoom.Collision.Types, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.SurfaceTypes;

procedure TTestD3GameSurfaceTypes.IlNomeDovrebbeEssereQuelloDellaTabellaDelGioco(const AType: Integer;
  const AName: string);
begin
  Assert.AreEqual(AName, string(TD3SurfaceTypes.Name(AType)));
end;

procedure TTestD3GameSurfaceTypes.IlTipoDovrebbeIgnorareIFlagSopraIQuattroBit;
var
  LMaterial: TCollisionMaterial;
begin
  LMaterial := TCollisionMaterial.Create('m', 0, False, False, SURF_NOIMPACT or SURFTYPE_GLASS);
  try
    Assert.AreEqual(SURFTYPE_GLASS, TD3SurfaceTypes.OfMaterial(LMaterial));
    Assert.AreEqual('glass', string(TD3SurfaceTypes.Name(TD3SurfaceTypes.OfMaterial(LMaterial))));
  finally
    LMaterial.Free;
  end;
end;

procedure TTestD3GameSurfaceTypes.SenzaMaterialeDovrebbeDareIlTipoDiDefault;
begin
  // idProjectile::DefaultDamageEffect and Explode take metal for a collision with no material
  Assert.AreEqual(SURFTYPE_METAL, TD3SurfaceTypes.OfMaterialOr(nil, SURFTYPE_METAL));
end;

procedure TTestD3GameSurfaceTypes.NoImpactDovrebbeVenireDalFlagDelMateriale;
var
  LPlain, LNoImpact: TCollisionMaterial;
begin
  LPlain := TCollisionMaterial.Create('plain', 0);
  LNoImpact := TCollisionMaterial.Create('sky', 0, False, False, SURF_NOIMPACT);
  try
    Assert.IsFalse(TD3SurfaceTypes.IsNoImpact(nil));
    Assert.IsFalse(TD3SurfaceTypes.IsNoImpact(LPlain));
    Assert.IsTrue(TD3SurfaceTypes.IsNoImpact(LNoImpact));
  finally
    LNoImpact.Free;
    LPlain.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSurfaceTypes);

end.
