{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the mass of the physics of   }
{  the player                                                                  }
{                                                                              }
{  idPhysics_Actor::idPhysics_Actor gives mass 100 and invMass 1 / 100; the    }
{  port had the inverse mass 1 until SetMass, so an impulse on a player        }
{  physics made without SetMass was 100 times the one of the C++.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysicsPlayerMass;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.Physics.Player, DelphiDoom.Tests.D3Game.FakePlaneWorld;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhysicsPlayerMass = class
  strict private
    FOut: TStringList;
    FWorld: TFakePlaneWorld;
    FWorldReference: IInterface;
    FPhysics: TD3PhysicsPlayer;
    FPhysicsReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>idPhysics_Actor::idPhysics_Actor: mass 100, inverse mass 0.01, an impulse of 100 gives 1</summary>
    [Test]
    procedure SenzaSetMassDovrebbeAvereLaMassaDiCento;
    /// <summary>idPhysics_Actor::SetMass: the inverse of the mass given</summary>
    [Test]
    procedure SetMassDovrebbeCambiareLInversaDellaMassa;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PlayerPhysics.Types, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.Tests.D3Game.FakePlayerPhysicsOwner;

const
  IMPULSE: Single = 100.0;
  EPSILON = 1e-6;

procedure TTestD3GamePhysicsPlayerMass.Setup;
begin
  FOut := TStringList.Create;
  FWorld := TFakePlaneWorld.Create;
  FWorldReference := FWorld;
  FPhysics := TD3PhysicsPlayer.Create(Default(TD3PhysicsHost), FWorld, TFakePlayerPhysicsOwner.Create(FOut),
    TD3PlayerPhysicsSettings.Defaults);
  FPhysicsReference := FPhysics;
end;

procedure TTestD3GamePhysicsPlayerMass.TearDown;
begin
  FPhysicsReference := nil;
  FWorldReference := nil;
  FOut.Free;
end;

procedure TTestD3GamePhysicsPlayerMass.SenzaSetMassDovrebbeAvereLaMassaDiCento;
begin
  Assert.AreEqual(Double(100), Double(FPhysics.GetMass), EPSILON, 'mass');
  Assert.AreEqual(Double(0.01), Double(FPhysics.GetImpactInfo(0, TIdVec3.Create(0, 0, 0)).InvMass), EPSILON,
    'inverse mass');
  FPhysics.ApplyImpulse(0, TIdVec3.Create(0, 0, 0), TIdVec3.Create(IMPULSE, 0, 0));
  Assert.AreEqual(Double(1), Double(FPhysics.GetLinearVelocity.X), EPSILON, 'velocity');
end;

procedure TTestD3GamePhysicsPlayerMass.SetMassDovrebbeCambiareLInversaDellaMassa;
begin
  FPhysics.SetMass(50);
  Assert.AreEqual(Double(50), Double(FPhysics.GetMass), EPSILON, 'mass');
  FPhysics.ApplyImpulse(0, TIdVec3.Create(0, 0, 0), TIdVec3.Create(IMPULSE, 0, 0));
  Assert.AreEqual(Double(2), Double(FPhysics.GetLinearVelocity.X), EPSILON, 'velocity');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePhysicsPlayerMass);

end.
