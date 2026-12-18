{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the collision materials      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MaterialCatalog;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Decl.Intf, DelphiDoom.Collision.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMaterialCatalog = class
  strict private
    FManager: IDeclManager;
    FCatalog: ICollisionMaterialCatalog;
    procedure Build(const AMaterials: AnsiString);
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IContenutiDovrebberoVenireDalMateriale;
    [Test]
    procedure UnMaterialeADueFacceDovrebbeEssereADueFacce;
    [Test]
    procedure UnNomeSenzaDichiarazioneDovrebbeDareUnMaterialeSolido;
    [Test]
    procedure LoStessoNomeConMaiuscoleDiverseDovrebbeDareLoStessoMateriale;
    [Test]
    procedure SenzaTraceModelDovrebbeDareErrore;
    [Test]
    procedure SoloIlMaterialeCollisionDovrebbeEssereUnaSuperficieDiCollisione;
    [Test]
    procedure IFlagDiSuperficieDovrebberoVenireDalMateriale;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory, DelphiDoom.Collision.Types,
  DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.MaterialCatalog, DelphiDoom.D3Game.Types;

{ TTestD3GameMaterialCatalog }

procedure TTestD3GameMaterialCatalog.Build(const AMaterials: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('materials/test.mtr', AMaterials);
  FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
  FManager.GetRegistry.RegisterDeclFolder('materials', '.mtr', DECL_MATERIAL);
  FCatalog := TD3MaterialCatalog.Create(FManager);
end;

procedure TTestD3GameMaterialCatalog.TearDown;
begin
  FCatalog := nil;
  FManager := nil;
end;

procedure TTestD3GameMaterialCatalog.IContenutiDovrebberoVenireDalMateriale;
var
  LMaterial: TCollisionMaterial;
begin
  Build('textures/clip { playerclip }'#10);
  LMaterial := FCatalog.FindMaterial('textures/clip');
  Assert.AreEqual('textures/clip', LMaterial.Name);
  Assert.IsTrue((LMaterial.Contents and CONTENTS_PLAYERCLIP) <> 0);
  Assert.IsFalse(LMaterial.TwoSided);
end;

procedure TTestD3GameMaterialCatalog.UnMaterialeADueFacceDovrebbeEssereADueFacce;
begin
  Build('textures/grate { twoSided }'#10);
  Assert.IsTrue(FCatalog.FindMaterial('textures/grate').TwoSided);
end;

procedure TTestD3GameMaterialCatalog.UnNomeSenzaDichiarazioneDovrebbeDareUnMaterialeSolido;
begin
  Build('');
  Assert.IsTrue((FCatalog.FindMaterial('textures/missing').Contents and CONTENTS_SOLID) <> 0);
end;

procedure TTestD3GameMaterialCatalog.LoStessoNomeConMaiuscoleDiverseDovrebbeDareLoStessoMateriale;
var
  LFirst: TCollisionMaterial;
begin
  Build('textures/clip { playerclip }'#10);
  LFirst := FCatalog.FindMaterial('textures/clip');
  Assert.IsTrue(LFirst = FCatalog.FindMaterial('Textures\CLIP'));
end;

procedure TTestD3GameMaterialCatalog.SoloIlMaterialeCollisionDovrebbeEssereUnaSuperficieDiCollisione;
begin
  Build('textures/hull { collision }'#10'textures/plain { playerclip }'#10);
  Assert.IsTrue(FCatalog.FindMaterial('textures/hull').CollisionSurface);
  Assert.IsFalse(FCatalog.FindMaterial('textures/plain').CollisionSurface);
end;

procedure TTestD3GameMaterialCatalog.IFlagDiSuperficieDovrebberoVenireDalMateriale;
var
  LMaterial: TCollisionMaterial;
begin
  // the surface type and SURF_NOIMPACT reach the game through the collision material (idProjectile::Collide)
  Build('textures/metal { metal noimpact }'#10'textures/plain { playerclip }'#10);
  LMaterial := FCatalog.FindMaterial('textures/metal');
  Assert.AreEqual(SURFTYPE_METAL, LMaterial.SurfaceFlags and SURF_TYPE_MASK);
  Assert.IsTrue((LMaterial.SurfaceFlags and SURF_NOIMPACT) <> 0);
  Assert.AreEqual(0, FCatalog.FindMaterial('textures/plain').SurfaceFlags and SURF_TYPE_MASK);
end;

procedure TTestD3GameMaterialCatalog.SenzaTraceModelDovrebbeDareErrore;
begin
  Build('');
  Assert.WillRaise(
    procedure
    begin
      FCatalog.FindMaterial('_tracemodel');
    end, ED3GameException);
end;

end.
