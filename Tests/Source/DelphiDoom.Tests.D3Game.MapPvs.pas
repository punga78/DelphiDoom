{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the PVS that the AIs of Doom 3 ask and of the     }
{  areas they hide in                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapPvs;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PVS.Intf, DelphiDoom.D3Game.MapPvs.Intf, DelphiDoom.Tests.D3Game.FakePvs;

type
  /// <summary>TD3MapPvs, its target and idAASFindCover over a PVS whose sets hold the positive x</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMapPvs = class
  strict private
    FFake: TD3FakePvs;
    FMapPvs: ID3MapPvs;
    procedure Compose(const AHasAreas: Boolean);
  public
    [TearDown]
    procedure TearDown;
    /// <summary>The PVS is that of the dormancy, which makes and drops it</summary>
    [Test]
    procedure NonDovrebbeFareNeButtareLaPvsDellaMappa;
    /// <summary>The areas are asked and the set is given back</summary>
    [Test]
    procedure DovrebbeRestituireLInsiemeDopoLaDomandaSulleAree;
    /// <summary>Without areas everything is in the PVS of everything</summary>
    [Test]
    procedure SenzaAreeTuttoDovrebbeVedersi;
    /// <summary>An area is a cover if the box around its centre is not in the PVS; the set goes with the search</summary>
    [Test]
    procedure LaCoperturaDovrebbeEssereFuoriDallaPvs;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.MapPvs,
  DelphiDoom.D3Game.AI.AttackPosition.Intf, DelphiDoom.D3Game.AI.CoverPosition,
  DelphiDoom.Tests.D3Game.FakeNavigator;

procedure TTestD3GameMapPvs.Compose(const AHasAreas: Boolean);
begin
  FFake := TD3FakePvs.Create(AHasAreas);
  FFake.Init;
  FMapPvs := TD3MapPvs.Create(FFake);
end;

procedure TTestD3GameMapPvs.TearDown;
begin
  FMapPvs := nil;
  FFake := nil;
end;

procedure TTestD3GameMapPvs.NonDovrebbeFareNeButtareLaPvsDellaMappa;
begin
  Compose(True);
  FMapPvs.AreasShareView([0], 1, [1], 1);
  FMapPvs.CreateTarget;
  Assert.AreEqual(1, FFake.InitCount, 'only by who loads the map');
  Assert.AreEqual(0, FFake.ShutdownCount);
  // the map is unloaded: everything is in the PVS of everything
  FFake.Shutdown;
  Assert.IsTrue(FMapPvs.AreasShareView([0], 1, [3], 1));
  Assert.AreEqual(1, FFake.InitCount);
end;

procedure TTestD3GameMapPvs.DovrebbeRestituireLInsiemeDopoLaDomandaSulleAree;
begin
  Compose(True);
  Assert.IsTrue(FMapPvs.AreasShareView([0], 1, [3, 1], 2));
  Assert.IsFalse(FMapPvs.AreasShareView([0], 1, [3, 1], 1), 'only the first area counts');
  Assert.AreEqual(0, FFake.HeldCount);
end;

procedure TTestD3GameMapPvs.SenzaAreeTuttoDovrebbeVedersi;
var
  LTarget: ID3AttackPositionPvs;
begin
  Compose(False);
  Assert.IsTrue(FMapPvs.AreasShareView([0], 1, [3], 1));
  LTarget := FMapPvs.CreateTarget;
  LTarget.Setup(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 1, 1));
  Assert.IsTrue(LTarget.Contains(TIdVec3.Create(-20, 0, 0), TIdVec3.Create(-10, 1, 1)));
  Assert.AreEqual(0, FFake.HeldCount);
end;

procedure TTestD3GameMapPvs.LaCoperturaDovrebbeEssereFuoriDallaPvs;
var
  LNavigator: TD3FakeNavigator;
  LNavigatorRef: IAasNavigator;
  LFinder: IAasAreaCallback;
begin
  Compose(True);
  LNavigator := TD3FakeNavigator.Create;
  LNavigatorRef := LNavigator;
  LNavigator.Centers := [TIdVec3.Create(100, 0, 0), TIdVec3.Create(-15, 0, 0), TIdVec3.Create(-17, 0, 0)];
  LFinder := TD3AICoverPosition.Create(TIdVec3.Create(100, 0, 0), FMapPvs.CreateTarget);
  Assert.AreEqual(1, FFake.HeldCount);
  Assert.IsFalse(LFinder.TestArea(LNavigatorRef, 1), 'in sight');
  Assert.IsFalse(LFinder.TestArea(LNavigatorRef, 2), 'a side of the box of 16 units is in sight');
  Assert.IsTrue(LFinder.TestArea(LNavigatorRef, 3));
  LFinder := nil;
  Assert.AreEqual(0, FFake.HeldCount, 'the set is given back');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMapPvs);

end.
