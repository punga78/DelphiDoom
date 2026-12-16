{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the step of an      }
{  explosion or of a bullet hit (ExplosionBState): what causes it and what it   }
{  does, on a saved battle of the scenarios                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.ExplosionState;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomMod.MapData, DelphiDoom.XcomBattle.Types,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.ExplosionState, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomExplosionState = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    function Ready: Boolean;
    function Center(const APosition: TXcomPosition): TXcomPosition;
    function Item(const ARules: string): TXcomBattleItem;
    function OpenTile: TXcomTile;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlNomeEIDatiDelPasso;
    [Test]
    procedure DovrebbeSollevareUnErroreSenzaIlGiocoCompleto;
    [Test]
    procedure DovrebbeFinireSubitoUnaEsplosioneSenzaPotenza;
    [Test]
    procedure DovrebbeFarEsplodereUnaGranataEToglierla;
    [Test]
    procedure DovrebbeColpireUnaUnitaConUnProiettile;
    [Test]
    procedure DovrebbeSommareLaForzaSeLArmaLaUsa;
    [Test]
    procedure DovrebbeSoloAnimareUnColpoCosmetico;
    [Test]
    procedure DovrebbeFarEsplodereUnaTegolaEsplosiva;
    [Test]
    procedure DovrebbeFarEsplodereUnaTegolaIncendiaria;
    [Test]
    procedure DovrebbeFarEsplodereUnaTegolaStordente;
    [Test]
    procedure DovrebbeFarEsplodereUnaTegolaDiFumo;
    [Test]
    procedure DovrebbeFarEsplodereSenzaCausaUnaEsplosioneDi120;
    [Test]
    procedure DovrebbeSegnareLaVittimaDaTrasformareInZombie;
    [Test]
    procedure DovrebbeAbbassareLArmaDiChiHaSparato;
    [Test]
    procedure DovrebbeAbbassareLArmaSoloSeLoChiede;
  end;

implementation

function TTestXcomExplosionState.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomExplosionState.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if Assigned(FScene) then
    FSoldier := FScene.FindWalker(FACTION_PLAYER);
end;

procedure TTestXcomExplosionState.TearDown;
begin
  FreeAndNil(FScene);
end;

function TTestXcomExplosionState.Center(const APosition: TXcomPosition): TXcomPosition;
begin
  Result := TXcomPosition.Make(APosition.X * 16 + 8, APosition.Y * 16 + 8, APosition.Z * 24 + 10);
end;

function TTestXcomExplosionState.Item(const ARules: string): TXcomBattleItem;
begin
  Result := FScene.Battle.NewItem(FScene.MakeRules(ARules));
  FScene.Battle.Items.Add(Result);
end;

function TTestXcomExplosionState.OpenTile: TXcomTile;
var
  LX: Integer;
  LY: Integer;
begin
  Result := nil;
  for LX := 8 to FScene.Battle.MapSizeX - 8 do
    for LY := 8 to FScene.Battle.MapSizeY - 8 do
    begin
      Result := FScene.Battle.TileAt(TXcomPosition.Make(LX, LY, 0));
      if Assigned(Result.MapData[XCOM_PART_FLOOR]) and (not Assigned(Result.CurrentUnit)) then
        Exit;
    end;
end;

procedure TTestXcomExplosionState.DovrebbeDareIlNomeEIDatiDelPasso;
var
  LGrenade: TXcomBattleItem;
  LState: TXcomExplosionState;
  LRef: IInterface;
begin
  if not Ready then
    Exit;
  LGrenade := Item('{type: T_GRENADE, battleType: 4, power: 50, blastRadius: 3}');
  LState := TXcomExplosionState.Create(FScene.Battlescape, Center(FSoldier.Position), LGrenade, FSoldier, nil, False,
    True);
  LRef := LState;
  Assert.AreEqual('ExplosionBState', LState.StateName);
  Assert.IsNull(LState.Action);
  Assert.AreSame(LGrenade, LState.Item);
  Assert.AreSame(FSoldier, LState.CausingUnit);
  Assert.IsNull(LState.Tile);
  Assert.IsFalse(LState.LowerWeapon);
  Assert.IsTrue(LState.Cosmetic);
  Assert.IsTrue(LState.Center = Center(FSoldier.Position));
  LState.Cancel;
  LState.Deinit;
end;

procedure TTestXcomExplosionState.DovrebbeSollevareUnErroreSenzaIlGiocoCompleto;
var
  LState: TXcomExplosionState;
  LRef: IInterface;
begin
  if not Ready then
    Exit;
  LState := TXcomExplosionState.Create(nil, TXcomPosition.Make(0, 0, 0), nil, nil, nil);
  LRef := LState;
  Assert.WillRaise(
    procedure
    begin
      LState.Init;
    end, EXcomBattleException);
end;

procedure TTestXcomExplosionState.DovrebbeFinireSubitoUnaEsplosioneSenzaPotenza;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(FSoldier.Position),
    Item('{type: T_DUD, battleType: 4, power: 0, blastRadius: 3}'), FSoldier, nil));
  Assert.IsFalse(FScene.Battlescape.IsBusy, 'a blast of no power ends at once');
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereUnaGranataEToglierla;
var
  LGrenade: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LGrenade := Item('{type: T_GRENADE, battleType: 4, power: 60, blastRadius: 3, hitAnimation: 5}');
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(OpenTile.Position), LGrenade,
    FSoldier, nil));
  Assert.IsTrue(FScene.Battlescape.IsBusy);
  Assert.IsTrue(FScene.RunStates, 'the explosion ended');
  Assert.IsFalse(FScene.Battle.Items.Contains(LGrenade), 'a grenade is gone after it explodes');
  Assert.IsTrue(FScene.View.ExplosionSprites >= 0);
end;

procedure TTestXcomExplosionState.DovrebbeColpireUnaUnitaConUnProiettile;
var
  LBullet: TXcomBattleItem;
  LAlien: TXcomBattleUnit;
  LHealth: Integer;
begin
  if not Ready then
    Exit;
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  LHealth := LAlien.Health;
  LBullet := Item('{type: T_BULLET, battleType: 2, power: 20, blastRadius: 0, hitAnimation: 5, hitSound: 3}');
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LAlien.Position), LBullet,
    FSoldier, nil));
  Assert.IsTrue(FScene.RunStates);
  Assert.IsTrue(LAlien.Health <= LHealth, 'the hit never heals');
end;

procedure TTestXcomExplosionState.DovrebbeSommareLaForzaSeLArmaLaUsa;
var
  LState: TXcomExplosionState;
begin
  if not Ready then
    Exit;
  LState := TXcomExplosionState.Create(FScene.Battlescape, Center(FSoldier.Position),
    Item('{type: T_BOW, battleType: 3, clipSize: -1, power: 10, strengthApplied: true}'), FSoldier, nil);
  FScene.Battlescape.StatePushBack(LState);
  Assert.IsTrue(Pos('p=' + IntToStr(10 + FSoldier.Stats.Strength), LState.Description) = 1, LState.Description);
  FScene.RunStates;
end;

procedure TTestXcomExplosionState.DovrebbeSoloAnimareUnColpoCosmetico;
var
  LAlien: TXcomBattleUnit;
  LHealth: Integer;
begin
  if not Ready then
    Exit;
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  LHealth := LAlien.Health;
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LAlien.Position),
    Item('{type: T_FIST, battleType: 3, clipSize: -1, power: 50, meleeAnimation: 7, hitAnimation: 5}'), FSoldier, nil, False, True));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(LHealth, LAlien.Health, 'a cosmetic hit hurts nobody');
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereUnaTegolaEsplosiva;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := OpenTile;
  LTile.SetExplosive(80, 0, True);
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LTile.Position), nil, nil,
    LTile));
  Assert.IsTrue(FScene.RunStates);
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereUnaTegolaIncendiaria;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := OpenTile;
  LTile.SetExplosive(60, 5, True);
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LTile.Position), nil, nil,
    LTile));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(0, LTile.Explosive, 'a tile that is not a blast explodes only once');
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereUnaTegolaStordente;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := OpenTile;
  LTile.SetExplosive(60, 6, True);
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LTile.Position), nil, nil,
    LTile));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(0, LTile.Explosive);
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereUnaTegolaDiFumo;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := OpenTile;
  LTile.SetExplosive(60, 9, True);
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LTile.Position), nil, nil,
    LTile));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(0, LTile.Explosive);
end;

procedure TTestXcomExplosionState.DovrebbeFarEsplodereSenzaCausaUnaEsplosioneDi120;
var
  LState: TXcomExplosionState;
begin
  if not Ready then
    Exit;
  LState := TXcomExplosionState.Create(FScene.Battlescape, Center(OpenTile.Position), nil, nil, nil);
  FScene.Battlescape.StatePushBack(LState);
  Assert.IsTrue(Pos('p=120 aoe=1', LState.Description) = 1, LState.Description);
  Assert.IsTrue(FScene.RunStates);
end;

procedure TTestXcomExplosionState.DovrebbeSegnareLaVittimaDaTrasformareInZombie;
var
  LBite: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LBite := Item('{type: T_BITE, battleType: 2, power: 5, blastRadius: 0, zombieUnit: STR_ZOMBIE_T}');
  FSoldier.Visible := True;
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(FSoldier.Position), LBite,
    FScene.FindWalker(FACTION_HOSTILE), nil));
  Assert.IsTrue(FScene.RunStates);
  if FSoldier.Respawn then
    Assert.AreEqual('STR_ZOMBIE_T', FSoldier.SpawnUnit, 'the soldier will turn at death')
  else
    Assert.AreEqual('', FSoldier.SpawnUnit);
end;

procedure TTestXcomExplosionState.DovrebbeAbbassareLArmaDiChiHaSparato;
var
  LAlien: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  FSoldier.Aim(True);
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LAlien.Position),
    Item('{type: T_BULLET, battleType: 2, power: 20, blastRadius: 0}'), FSoldier, nil, True));
  Assert.IsTrue(FScene.RunStates);
  Assert.IsTrue(FSoldier.CacheInvalid, 'the soldier is drawn again with the weapon down');
end;

procedure TTestXcomExplosionState.DovrebbeAbbassareLArmaSoloSeLoChiede;
var
  LAlien: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  FSoldier.CacheInvalid := False;
  FScene.Battlescape.StatePushBack(TXcomExplosionState.Create(FScene.Battlescape, Center(LAlien.Position),
    Item('{type: T_BULLET, battleType: 2, power: 20, blastRadius: 0}'), FSoldier, nil, False));
  Assert.IsTrue(FScene.RunStates);
  Assert.IsFalse(FSoldier.CacheInvalid);
end;

end.
