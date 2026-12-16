{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the step that      }
{  makes the units fall when the floor is gone (UnitFallBState), on a saved     }
{  battle of the scenarios with the units put over a hole                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.UnitFallState;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomMod.MapData,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.UnitFallState,
  DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomUnitFallState = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    function FindHole(out APosition: TXcomPosition): Boolean;
    function FindFaller: TXcomBattleUnit;
    procedure Put(const AUnit: TXcomBattleUnit; const APosition: TXcomPosition);
    function PrepareFall(out AUnit: TXcomBattleUnit; out APosition: TXcomPosition): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlNomeELAzioneNullaDelPasso;
    [Test]
    procedure DovrebbeFarCadereUnUnitaSenzaPavimentoFinoAlPianoSotto;
    [Test]
    procedure DovrebbeScartareUnUnitaMortaDallaCaduta;
    [Test]
    procedure DovrebbeSpostareLUnitaSottoCheSarebbeSchiacciata;
    [Test]
    procedure DovrebbeLasciareInPaceUnUnitaChePoggiaSuUnPavimento;
  end;

implementation

function TTestXcomUnitFallState.FindHole(out APosition: TXcomPosition): Boolean;
var
  LX: Integer;
  LY: Integer;
  LAbove: TXcomTile;
  LGround: TXcomTile;
begin
  Result := False;
  for LX := 0 to FScene.Battle.MapSizeX - 1 do
    for LY := 0 to FScene.Battle.MapSizeY - 1 do
    begin
      LAbove := FScene.Battle.TileAt(TXcomPosition.Make(LX, LY, 1));
      LGround := FScene.Battle.TileAt(TXcomPosition.Make(LX, LY, 0));
      if Assigned(LAbove) and Assigned(LGround) and (not Assigned(LAbove.CurrentUnit)) and
        (not Assigned(LGround.CurrentUnit)) and LAbove.HasNoFloor(LGround) and (not LGround.HasNoFloor(nil)) and
        (LGround.GetTuCost(XCOM_PART_OBJECT, MT_WALK) < 255) then
      begin
        APosition := TXcomPosition.Make(LX, LY, 1);
        Exit(True);
      end;
    end;
end;

function TTestXcomUnitFallState.FindFaller: TXcomBattleUnit;
var
  LUnit: TXcomBattleUnit;
begin
  Result := nil;
  for LUnit in FScene.Battle.Units do
    if (LUnit.Faction = FACTION_PLAYER) and (LUnit.Armor.Size = 1) and (not LUnit.IsOut) and
      (LUnit.MovementType = MT_WALK) then
      Exit(LUnit);
end;

procedure TTestXcomUnitFallState.Put(const AUnit: TXcomBattleUnit; const APosition: TXcomPosition);
var
  LOld: TXcomTile;
begin
  LOld := AUnit.Tile;
  if Assigned(LOld) and (LOld.CurrentUnit = AUnit) then
    LOld.SetUnit(nil);
  AUnit.SetPosition(APosition);
  FScene.Battle.TileAt(APosition).SetUnit(AUnit, FScene.Battle.TileAt(APosition + TXcomPosition.Make(0, 0, -1)));
end;

function TTestXcomUnitFallState.PrepareFall(out AUnit: TXcomBattleUnit; out APosition: TXcomPosition): Boolean;
begin
  Result := False;
  AUnit := FindFaller;
  if (not Assigned(AUnit)) or (not FindHole(APosition)) then
    Exit;
  Put(AUnit, APosition);
  Result := True;
end;

procedure TTestXcomUnitFallState.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
end;

procedure TTestXcomUnitFallState.TearDown;
begin
  FScene.Free;
end;

procedure TTestXcomUnitFallState.DovrebbeDareIlNomeELAzioneNullaDelPasso;
var
  LState: TXcomUnitFallState;
begin
  if not Assigned(FScene) then
  begin
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
    Exit;
  end;
  LState := TXcomUnitFallState.Create(FScene.Battlescape);
  try
    Assert.AreEqual('UnitFallBState', LState.StateName);
    Assert.IsNull(LState.Action);
    LState.Cancel;
    LState.Deinit;
    LState.Init;
  finally
    LState.Free;
  end;
end;

procedure TTestXcomUnitFallState.DovrebbeFarCadereUnUnitaSenzaPavimentoFinoAlPianoSotto;
var
  LUnit: TXcomBattleUnit;
  LPosition: TXcomPosition;
begin
  if not Assigned(FScene) then
  begin
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
    Exit;
  end;
  Assert.IsTrue(PrepareFall(LUnit, LPosition), 'the scenario has no hole to fall into');
  Assert.IsTrue(FScene.Battle.AddFallingUnit(LUnit));
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  Assert.IsTrue(FScene.RunStates, 'the step never ended');
  Assert.AreEqual(0, LUnit.Position.Z, 'the unit fell to the ground');
  Assert.AreEqual(LPosition.X, LUnit.Position.X);
  Assert.AreEqual(LPosition.Y, LUnit.Position.Y);
  Assert.AreEqual(0, FScene.Battle.FallingUnits.Count);
  Assert.AreSame(LUnit, FScene.Battle.TileAt(LUnit.Position).CurrentUnit);
  Assert.IsNull(FScene.Battle.TileAt(LPosition).CurrentUnit, 'the tile in the air was left');
  Assert.AreEqual(STATUS_STANDING, LUnit.Status);
end;

procedure TTestXcomUnitFallState.DovrebbeScartareUnUnitaMortaDallaCaduta;
var
  LUnit: TXcomBattleUnit;
  LPosition: TXcomPosition;
begin
  if not Assigned(FScene) then
  begin
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
    Exit;
  end;
  Assert.IsTrue(PrepareFall(LUnit, LPosition), 'the scenario has no hole to fall into');
  LUnit.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  Assert.AreEqual(0, LUnit.Health, 'the unit is dead');
  Assert.IsTrue(FScene.Battle.AddFallingUnit(LUnit));
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(0, FScene.Battle.FallingUnits.Count);
  Assert.AreEqual(1, LUnit.Position.Z, 'a dead unit does not fall');
end;

procedure TTestXcomUnitFallState.DovrebbeSpostareLUnitaSottoCheSarebbeSchiacciata;
var
  LUnit: TXcomBattleUnit;
  LBelow: TXcomBattleUnit;
  LPosition: TXcomPosition;
  LGroundPosition: TXcomPosition;
  LUnitCount: Integer;
begin
  if not Assigned(FScene) then
  begin
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
    Exit;
  end;
  Assert.IsTrue(PrepareFall(LUnit, LPosition), 'the scenario has no hole to fall into');
  LBelow := nil;
  for LUnitCount := 0 to FScene.Battle.Units.Count - 1 do
    if (FScene.Battle.Units[LUnitCount] <> LUnit) and (not FScene.Battle.Units[LUnitCount].IsOut) and
      (FScene.Battle.Units[LUnitCount].Armor.Size = 1) then
    begin
      LBelow := FScene.Battle.Units[LUnitCount];
      Break;
    end;
  Assert.IsNotNull(LBelow, 'the scenario has a second unit');
  LGroundPosition := LPosition + TXcomPosition.Make(0, 0, -1);
  Put(LBelow, LGroundPosition);
  Assert.IsTrue(FScene.Battle.AddFallingUnit(LUnit));
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  Assert.IsTrue(FScene.RunStates, 'the step never ended');
  Assert.AreEqual(0, FScene.Battle.FallingUnits.Count);
  // the one below either walked away or was knocked out: both leave the ground to the one that fell
  Assert.IsTrue((LBelow.Position <> LGroundPosition) or LBelow.IsOut, 'the unit below was not moved out of the way');
  Assert.AreEqual(0, LUnit.Position.Z);
end;

procedure TTestXcomUnitFallState.DovrebbeLasciareInPaceUnUnitaChePoggiaSuUnPavimento;
var
  LUnit: TXcomBattleUnit;
  LPosition: TXcomPosition;
begin
  if not Assigned(FScene) then
  begin
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
    Exit;
  end;
  LUnit := FindFaller;
  Assert.IsNotNull(LUnit);
  LPosition := LUnit.Position;
  Assert.IsTrue(FScene.Battle.AddFallingUnit(LUnit));
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(0, FScene.Battle.FallingUnits.Count, 'the unit stopped falling');
  Assert.IsTrue(LPosition = LUnit.Position, 'it did not move');
end;

end.
