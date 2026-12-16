{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the step of a       }
{  shot or a throw (ProjectileFlyBState): the checks before the start and the   }
{  flight of a missile, on a saved battle of the scenarios                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.ProjectileFlyState;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action, DelphiDoom.XcomBattle.State.Intf, DelphiDoom.XcomBattle.ProjectileFlyState,
  DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomProjectileFlyState = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    FAction: TXcomBattleAction;
    function Ready: Boolean;
    function Weapon(const ARules: string; const AClip: string): TXcomBattleItem;
    function Shoot(AActionType: Integer; const ATarget: TXcomPosition): IXcomBattleState;
    function FarAway: TXcomPosition;
    function Enemy: TXcomPosition;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlNomeEIlTestoDelProiettileAssente;
    [Test]
    procedure DovrebbeRinunciareSenzaArma;
    [Test]
    procedure DovrebbeRinunciareSeIlBersaglioEFuoriDallaMappa;
    [Test]
    procedure DovrebbeAvvisareSeNonCiSonoAbbastanzaUnitaDiTempo;
    [Test]
    procedure DovrebbeRinunciareSeLUnitaEFuoriGioco;
    [Test]
    procedure DovrebbeAvvisareSeNonCeLaMunizione;
    [Test]
    procedure DovrebbeAvvisareSeIColpiSonoFiniti;
    [Test]
    procedure DovrebbeAvvisareSeIlBersaglioEOltreLaGittata;
    [Test]
    procedure DovrebbeAvvisareSeLaGranataNonArrivaAlBersaglio;
    [Test]
    procedure DovrebbeRinunciareSeLAzioneNonESparoOLancio;
    [Test]
    procedure DovrebbeRendereIlTempoNelleReazioniSenzaMunizione;
    [Test]
    procedure DovrebbeLanciareUnMissileAlCentroDellaTegola;
    [Test]
    procedure DovrebbeSparareUnColpoAUnaTegolaVuota;
    [Test]
    procedure DovrebbeSparareUnColpoACampoALzo;
    [Test]
    procedure DovrebbeLanciareUnaGranataEFarlaCadere;
    [Test]
    procedure DovrebbeSparareUnaRafficaAutomatica;
    [Test]
    procedure DovrebbeSparareConIPallini;
  end;

implementation

function TTestXcomProjectileFlyState.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomProjectileFlyState.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if not Assigned(FScene) then
    Exit;
  FSoldier := FScene.FindWalker(FACTION_PLAYER);
  FScene.Battle.SelectedUnit := FSoldier;
  FSoldier.SetTimeUnits(80);
  FAction := TXcomBattleAction.Create;
  FAction.Actor := FSoldier;
  FAction.TimeUnits := 10;
end;

procedure TTestXcomProjectileFlyState.TearDown;
begin
  FAction.Free;
  FreeAndNil(FScene);
end;

function TTestXcomProjectileFlyState.Weapon(const ARules: string; const AClip: string): TXcomBattleItem;
begin
  Result := FScene.Give(FScene.MakeRules(ARules), FSoldier, 'STR_RIGHT_HAND');
  if AClip <> '' then
    Result.SetAmmoItem(FScene.Give(FScene.MakeRules(AClip), FSoldier, 'STR_BELT'));
end;

function TTestXcomProjectileFlyState.Shoot(AActionType: Integer; const ATarget: TXcomPosition): IXcomBattleState;
begin
  FAction.ActionType := AActionType;
  FAction.Target := ATarget;
  Result := TXcomProjectileFlyState.Create(FScene.Battlescape, FAction);
  FScene.Battlescape.StatePushBack(Result);
end;

function TTestXcomProjectileFlyState.Enemy: TXcomPosition;
var
  LAlien: TXcomBattleUnit;
  LOffsetX: Integer;
  LOffsetY: Integer;
  LTile: TXcomTile;
  LOld: TXcomTile;
  LScan: TXcomPosition;
  LOrigin: TXcomPosition;
begin
  // a shot at an empty tile hits nothing: the target is an alien in sight, put near the soldier
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  LAlien.Visible := True;
  LOrigin := FScene.Engine.GetOriginVoxel(FAction, nil);
  for LOffsetX := 2 to 4 do
    for LOffsetY := -3 to 3 do
    begin
      Result := FSoldier.Position + TXcomPosition.Make(LOffsetX, LOffsetY, 0);
      LTile := FScene.Battle.TileAt(Result);
      if (not Assigned(LTile)) or Assigned(LTile.CurrentUnit) or LTile.HasNoFloor(nil) then
        Continue;
      LOld := LAlien.Tile;
      if Assigned(LOld) and (LOld.CurrentUnit = LAlien) then
        LOld.SetUnit(nil);
      LAlien.SetPosition(Result);
      LTile.SetUnit(LAlien, nil);
      if FScene.Engine.CanTargetUnit(LOrigin, LTile, LScan, FSoldier, True) then
        Exit;
    end;
  Result := LAlien.Position;
end;
function TTestXcomProjectileFlyState.FarAway: TXcomPosition;
begin
  Result := TXcomPosition.Make(FSoldier.Position.X + 30, FSoldier.Position.Y, FSoldier.Position.Z);
  if Result.X >= FScene.Battle.MapSizeX then
    Result.X := FSoldier.Position.X - 30;
end;

procedure TTestXcomProjectileFlyState.DovrebbeDareIlNomeEIlTestoDelProiettileAssente;
var
  LState: IXcomBattleState;
  LFly: TXcomProjectileFlyState;
begin
  if not Ready then
    Exit;
  LState := TXcomProjectileFlyState.Create(FScene.Battlescape, FAction);
  LFly := LState as TXcomProjectileFlyState;
  Assert.AreEqual('ProjectileFlyBState', LFly.StateName);
  Assert.AreEqual('none', LFly.ProjectileText);
  LFly.SetOriginVoxel(TXcomPosition.Make(1, 2, 3));
  LFly.TargetFloor;
end;

procedure TTestXcomProjectileFlyState.DovrebbeRinunciareSenzaArma;
begin
  if not Ready then
    Exit;
  FAction.Weapon := nil;
  Shoot(BA_SNAPSHOT, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.IsFalse(FScene.Battlescape.IsBusy, 'without a weapon nothing flies');
end;

procedure TTestXcomProjectileFlyState.DovrebbeRinunciareSeIlBersaglioEFuoriDallaMappa;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}',
    '{type: T_CLIP, battleType: 2, clipSize: 10}');
  Shoot(BA_SNAPSHOT, TXcomPosition.Make(-5, -5, 0));
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomProjectileFlyState.DovrebbeAvvisareSeNonCiSonoAbbastanzaUnitaDiTempo;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}',
    '{type: T_CLIP, battleType: 2, clipSize: 10}');
  FSoldier.SetTimeUnits(2);
  LState := Shoot(BA_SNAPSHOT, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.AreEqual('STR_NOT_ENOUGH_TIME_UNITS', LState.Action.ResultText);
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomProjectileFlyState.DovrebbeRinunciareSeLUnitaEFuoriGioco;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}',
    '{type: T_CLIP, battleType: 2, clipSize: 10}');
  FSoldier.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  FScene.Battlescape.CheckForCasualties(nil, nil);
  FScene.RunStates;
  Shoot(BA_SNAPSHOT, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomProjectileFlyState.DovrebbeAvvisareSeNonCeLaMunizione;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}', '');
  LState := Shoot(BA_AIMEDSHOT, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.AreEqual('STR_NO_AMMUNITION_LOADED', LState.Action.ResultText);
end;

procedure TTestXcomProjectileFlyState.DovrebbeAvvisareSeIColpiSonoFiniti;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}',
    '{type: T_CLIP, battleType: 2, clipSize: 1}');
  FAction.Weapon.AmmoItem.SpendBullet;
  LState := Shoot(BA_AUTOSHOT, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.AreEqual('STR_NO_ROUNDS_LEFT', LState.Action.ResultText);
end;

procedure TTestXcomProjectileFlyState.DovrebbeAvvisareSeIlBersaglioEOltreLaGittata;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_PISTOL, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 5}',
    '{type: T_CLIP, battleType: 2, clipSize: 10}');
  LState := Shoot(BA_SNAPSHOT, FarAway);
  Assert.AreEqual('STR_OUT_OF_RANGE', LState.Action.ResultText);
end;

procedure TTestXcomProjectileFlyState.DovrebbeAvvisareSeLaGranataNonArrivaAlBersaglio;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_GRENADE, battleType: 4, weight: 3}', '');
  LState := Shoot(BA_THROW, FarAway);
  Assert.AreEqual('STR_OUT_OF_RANGE', LState.Action.ResultText);
end;

procedure TTestXcomProjectileFlyState.DovrebbeRinunciareSeLAzioneNonESparoOLancio;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 30}',
    '{type: T_CLIP, battleType: 2, clipSize: 10}');
  Shoot(BA_WALK, FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomProjectileFlyState.DovrebbeRendereIlTempoNelleReazioniSenzaMunizione;
var
  LAlien: TXcomBattleUnit;
  LBefore: Integer;
begin
  if not Ready then
    Exit;
  // it is the turn of the player: an alien that shoots is reacting
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  Assert.IsNotNull(LAlien);
  LAlien.SetTimeUnits(30);
  LBefore := LAlien.TimeUnits;
  FAction.Actor := LAlien;
  FAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_ALIENGUN, battleType: 1, clipSize: -1, ' +
    'compatibleAmmo: [T_CLIP], maxRange: 30, tuSnap: 20}'), LAlien, 'STR_RIGHT_HAND');
  Shoot(BA_SNAPSHOT, FSoldier.Position);
  Assert.IsFalse(FScene.Battlescape.IsBusy);
  Assert.IsTrue(LAlien.TimeUnits > LBefore, 'the reaction gave the time units back');
end;

procedure TTestXcomProjectileFlyState.DovrebbeLanciareUnMissileAlCentroDellaTegola;
var
  LClip: TXcomBattleItem;
  LBefore: Integer;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_LAUNCHER, battleType: 1, clipSize: -1, waypoints: 1, ' +
    'compatibleAmmo: [T_MISSILE], maxRange: 60}', '{type: T_MISSILE, battleType: 2, clipSize: 1}');
  LClip := FAction.Weapon.AmmoItem;
  LBefore := LClip.AmmoQuantity;
  Shoot(BA_LAUNCH, FSoldier.Position + TXcomPosition.Make(5, 2, 0));
  Assert.IsTrue(FScene.Battlescape.IsBusy, 'the missile is flying');
  Assert.IsTrue(FScene.RunStates, 'the flight ended');
  Assert.IsTrue(LClip.AmmoQuantity < LBefore, 'one missile less');
end;

procedure TTestXcomProjectileFlyState.DovrebbeSparareUnColpoAUnaTegolaVuota;
var
  LClip: TXcomBattleItem;
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 200, ' +
    'accuracySnap: 100}', '{type: T_CLIP, battleType: 2, clipSize: 10}');
  LClip := FAction.Weapon.AmmoItem;
  LState := Shoot(BA_SNAPSHOT, Enemy);
  Assert.IsTrue(FScene.RunStates, 'the shot ended');
  Assert.AreEqual(9, LClip.AmmoQuantity, 'one round spent: ' + LState.Action.ResultText);
end;

procedure TTestXcomProjectileFlyState.DovrebbeSparareUnColpoACampoALzo;
var
  LClip: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_MORTAR, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 200, ' +
    'arcingShot: true, accuracySnap: 100}', '{type: T_CLIP, battleType: 2, clipSize: 10}');
  LClip := FAction.Weapon.AmmoItem;
  Shoot(BA_SNAPSHOT, Enemy);
  Assert.IsTrue(FScene.RunStates, 'the shot ended');
  Assert.AreEqual(9, LClip.AmmoQuantity);
end;

procedure TTestXcomProjectileFlyState.DovrebbeLanciareUnaGranataEFarlaCadere;
var
  LGrenade: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LGrenade := Weapon('{type: T_GRENADE, battleType: 4, weight: 3}', '');
  FAction.Weapon := LGrenade;
  FAction.TimeUnits := 20;
  Shoot(BA_THROW, FSoldier.Position + TXcomPosition.Make(3, 1, 0));
  Assert.IsTrue(FScene.Battlescape.IsBusy, 'the grenade is in the air');
  Assert.IsTrue(FScene.RunStates, 'the flight ended');
  Assert.IsNull(LGrenade.Owner, 'the grenade left the hand');
end;

procedure TTestXcomProjectileFlyState.DovrebbeSparareUnaRafficaAutomatica;
var
  LClip: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_AUTO, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], maxRange: 200, ' +
    'autoShots: 3, accuracyAuto: 100}', '{type: T_CLIP, battleType: 2, clipSize: 10}');
  LClip := FAction.Weapon.AmmoItem;
  Shoot(BA_AUTOSHOT, Enemy);
  Assert.IsTrue(FScene.RunStates, 'the burst ended');
  Assert.IsTrue(LClip.AmmoQuantity < 10, 'the burst spent rounds');
  Assert.IsTrue(LClip.AmmoQuantity >= 7, 'at most three rounds');
end;

procedure TTestXcomProjectileFlyState.DovrebbeSparareConIPallini;
var
  LClip: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  FAction.Weapon := Weapon('{type: T_SHOTGUN, battleType: 1, clipSize: -1, compatibleAmmo: [T_SHELL], maxRange: 200, ' +
    'accuracySnap: 100}', '{type: T_SHELL, battleType: 2, clipSize: 6, shotgunPellets: 4}');
  LClip := FAction.Weapon.AmmoItem;
  Shoot(BA_SNAPSHOT, Enemy);
  Assert.IsTrue(FScene.RunStates, 'the shot ended');
  Assert.AreEqual(5, LClip.AmmoQuantity, 'one shell spent for all the pellets');
end;

end.
