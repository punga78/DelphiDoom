{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the state of the model put back      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.ModelSnapshot;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.War.Sound.Intf, DelphiDoom.War.Model.Types,
  DelphiDoom.War.Model.Snapshot, DelphiDoom.War.Path.FlowFields, DelphiDoom.War.Map.Fog,
  DelphiDoom.Tests.War.ModelRig;

type
  /// <summary>
  ///   A battle of the model (melee, arrows, a march, a selection) is stopped in the middle, its state is taken and put
  ///   into another world with another generator: the two must go on in the same way, tic after tic. The same with the
  ///   flow fields and the avoidance, on a map with walls, and with the fog of war
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarModelSnapshot = class(TObject)
  strict private
    FPlayed: TModelRig;
    FPlayedRandom: IWarRandom;
    FRestored: TModelRig;
    FRestoredRandom: IWarRandom;
    FPlayedSnapshot: TWarModelSnapshot;
    FRestoredSnapshot: TWarModelSnapshot;
    FFighters: TArray<Integer>;
    // the two that never fight: they are alive whenever the moment is taken
    FWalker: Integer;
    FFarm: Integer;
    FPlayedFog: TWarFogOfWar;
    FRestoredFog: TWarFogOfWar;
    // in the fog: who looks, and the two of the others that he loses or finds on his way
    FScout: Integer;
    FEnemy: Integer;
    FEnemyFarm: Integer;
    procedure PlayABattleInTheFog;
    procedure SendTheScout;
    procedure DisturbTheRestoredFog;
    procedure AssertSameFog(ATic: Integer);
    function NewSnapshot(const ARig: TModelRig; const ARandom: IWarRandom): TWarModelSnapshot;
    function SomeAnimation: TWarAnimation;
    procedure Attack(AAttacker, ATarget: Integer);
    procedure PlayABattle;
    function Alive(ASlot: Integer): PWarEntity;
    procedure Play(const ARig: TModelRig; ACount: Integer);
    function Dump(const ARig: TModelRig; ATic: Integer): string;
    procedure AssertSameDump(ATic: Integer);
    procedure AssertSameBytes(const AExpected, AActual: TBytes; const AMessage: string);
    function Fields(const ARig: TModelRig): TWarFlowFields;
    procedure Wall(AX, AY, AWidth, AHeight: Integer);
    procedure PlayAMarchOnAMap;
    procedure AssertSameFlowFields;
    procedure AssertSameUnitGrid;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRipristinareLoStatoGiocato;
    [Test]
    procedure DovrebbeAndareAvantiComeIlGiocoDaCuiIlMomentoFuPreso;
    [Test]
    procedure DovrebbeSostituireUnMondoCheHaGiaGiocato;
    [Test]
    procedure DovrebbeRipristinareLaSelezioneEISuoiGruppi;
    [Test]
    procedure DovrebbeNonCondividereNullaConIlMondoDiPartenza;
    [Test]
    procedure DovrebbeRifiutareDatiCheNonSonoUnoStato;
    [Test]
    procedure DovrebbeRifiutareUnMondoConQuelloCheNonSalva;
    [Test]
    procedure DovrebbeRipristinareStradeMuriERovine;
    [Test]
    procedure DovrebbeRipristinareICampiDiFlussoComeEranoENonComeSiRifarebbero;
    [Test]
    procedure DovrebbeAndareAvantiSuUnaMappaComeIlGiocoDaCuiIlMomentoFuPreso;
    [Test]
    procedure DovrebbeTogliereICampiDiFlussoCheIlMomentoPresoNonHa;
    [Test]
    procedure DovrebbeRipristinareLaGrigliaDelleUnitaDelTicPrecedente;
    [Test]
    procedure DovrebbeRifiutareUnoStatoConAltreParti;
    [Test]
    procedure DovrebbeRipristinareLaNebbiaComeEra;
    [Test]
    procedure DovrebbeAndareAvantiNellaNebbiaComeIlGiocoDaCuiIlMomentoFuPreso;
    [Test]
    procedure DovrebbeRifiutareUnoStatoDiUnMondoConONonConLaNebbia;
    [Test]
    procedure DovrebbeRifiutareUnAggiornamentoDellaNebbiaSenzaNebbiaNelContesto;
    [Test]
    procedure DovrebbeRifiutareUnaNebbiaDanneggiataSenzaCambiarla;
    [Test]
    procedure DovrebbeRifiutareDipendenzeNil;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Sound.SeededRandom, DelphiDoom.War.Map.PathGrid,
  DelphiDoom.War.Map.Grid, DelphiDoom.War.Model.FlowSteering, DelphiDoom.War.Path.FlowField,
  DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.Math,
  DelphiDoom.War.Model.Factory, DelphiDoom.Tests.War.ModelDump, DelphiDoom.Tests.War.PushingSteering;

const
  TICS_BEFORE = 150;
  TICS_AFTER = 600;
  // long enough for the scout to walk the eight tiles of his way
  TICS_IN_THE_FOG = 1800;

{ TTestWarModelSnapshot }

procedure TTestWarModelSnapshot.Setup;
begin
  FPlayedRandom := TWarSeededRandom.Create(7);
  FPlayed := TModelRig.Create(FPlayedRandom);
  FRestoredRandom := TWarSeededRandom.Create(99);
  FRestored := TModelRig.Create(FRestoredRandom);
  FPlayedSnapshot := NewSnapshot(FPlayed, FPlayedRandom);
  FRestoredSnapshot := NewSnapshot(FRestored, FRestoredRandom);
  FFighters := nil;
end;

procedure TTestWarModelSnapshot.TearDown;
begin
  FreeAndNil(FPlayedSnapshot);
  FreeAndNil(FRestoredSnapshot);
  FreeAndNil(FPlayed);
  FreeAndNil(FRestored);
  // after the worlds, whose updaters write them
  FreeAndNil(FPlayedFog);
  FreeAndNil(FRestoredFog);
  FPlayedRandom := nil;
  FRestoredRandom := nil;
end;

function TTestWarModelSnapshot.NewSnapshot(const ARig: TModelRig; const ARandom: IWarRandom): TWarModelSnapshot;
begin
  Result := TWarModelSnapshot.Create(ARig.World, ARig.Grid, ARandom as IWarRandomState);
end;

// an effect that can be updated: with no frames its duration would be zero
function TTestWarModelSnapshot.SomeAnimation: TWarAnimation;
begin
  Result := Default(TWarAnimation);
  Result.Kind := WAR_ANIMATION_SPELL;
  Result.FramesCount := 6;
  Result.FrameDelay := 0.4;
end;

procedure TTestWarModelSnapshot.Attack(AAttacker, ATarget: Integer);
var
  LState: PWarStateAttack;
begin
  LState := FPlayed.World.Machine.CreateAttack(AAttacker, FPlayed.Entity(ATarget)^.Id,
    TWarUnitGeometry.CenterPosition(FPlayed.Entity(ATarget)));
  FPlayed.World.Machine.ResetState(AAttacker, PWarStateBase(LState), WAR_CAUSE_PLAYER_ORDER);
end;

// three fights side by side (two of footmen and grunts, one of an archer), a march and a building
procedure TTestWarModelSnapshot.PlayABattle;
var
  LIndex: Integer;
begin
  SetLength(FFighters, 6);
  FFighters[0] := FPlayed.AddDude(WAR_UNIT_FOOTMAN, 10, 10, 0);
  FFighters[1] := FPlayed.AddDude(WAR_UNIT_GRUNT, 11, 10, 1);
  FFighters[2] := FPlayed.AddDude(WAR_UNIT_FOOTMAN, 10, 12, 0);
  FFighters[3] := FPlayed.AddDude(WAR_UNIT_GRUNT, 11, 12, 1);
  FFighters[4] := FPlayed.AddDude(WAR_UNIT_ARCHER, 10, 16, 0);
  FFighters[5] := FPlayed.AddDude(WAR_UNIT_GRUNT, 14, 16, 1);
  for LIndex := 0 to 2 do
  begin
    Attack(FFighters[LIndex * 2], FFighters[LIndex * 2 + 1]);
    Attack(FFighters[LIndex * 2 + 1], FFighters[LIndex * 2]);
  end;
  FWalker := FPlayed.AddDude(WAR_UNIT_PEASANT, 20, 20, 0);
  FPlayed.Move(FWalker, [TWarModelMath.Vec(20 * 16, 20 * 16), TWarModelMath.Vec(40 * 16, 24 * 16)]);
  FFarm := FPlayed.AddBuilding(WAR_UNIT_FARM_HUMANS, 30, 30, 0);
  FPlayed.World.Context.Selection.Add(FPlayed.Entity(FWalker)^.Id);
  FPlayed.World.Context.Selection.Add(FPlayed.Entity(FFarm)^.Id);
  FPlayed.World.Context.Selection.StoreGroup(3);
  FPlayed.World.Context.Selection.Remove(FPlayed.Entity(FWalker)^.Id);
  Play(FPlayed, TICS_BEFORE);
end;

function TTestWarModelSnapshot.Alive(ASlot: Integer): PWarEntity;
begin
  Result := FPlayed.Entity(ASlot);
  Assert.AreNotEqual(0, Integer(Result^.Id), 'vivo al momento preso');
end;

procedure TTestWarModelSnapshot.Play(const ARig: TModelRig; ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    ARig.World.Tick(TIC_LENGTH);
end;

function TTestWarModelSnapshot.Dump(const ARig: TModelRig; ATic: Integer): string;
begin
  // the counters of the observer are not state of the model: the same observer for both worlds keeps them out
  Result := TModelDump.Dump(ARig.World, ARig.Grid, FPlayed.Observer, ATic, 0, True, Fields(ARig));
end;

procedure TTestWarModelSnapshot.AssertSameDump(ATic: Integer);
var
  LExpected: TStringList;
  LActual: TStringList;
  LIndex: Integer;
  LExpectedText: string;
  LActualText: string;
begin
  LExpectedText := Dump(FPlayed, ATic);
  LActualText := Dump(FRestored, ATic);
  if LExpectedText = LActualText then
    Exit;
  LExpected := TStringList.Create;
  LActual := TStringList.Create;
  try
    LExpected.Text := LExpectedText;
    LActual.Text := LActualText;
    for LIndex := 0 to LExpected.Count - 1 do
      if (LIndex >= LActual.Count) or (LExpected[LIndex] <> LActual[LIndex]) then
      begin
        if LIndex < LActual.Count then
          LActualText := LActual[LIndex]
        else
          LActualText := '';
        Assert.Fail(Format('tic %d, riga %d: atteso "%s", avuto "%s"', [ATic, LIndex, LExpected[LIndex],
          LActualText]));
      end;
    Assert.Fail(Format('tic %d: il gioco ripristinato ha righe in piu''', [ATic]));
  finally
    LActual.Free;
    LExpected.Free;
  end;
end;

procedure TTestWarModelSnapshot.AssertSameBytes(const AExpected, AActual: TBytes; const AMessage: string);
var
  LIndex: Integer;
begin
  Assert.AreEqual(Integer(Length(AExpected)), Integer(Length(AActual)), AMessage + ': lunghezza');
  for LIndex := 0 to High(AExpected) do
    if AExpected[LIndex] <> AActual[LIndex] then
      Assert.Fail(Format('%s: primo byte diverso alla posizione %d', [AMessage, LIndex]));
end;

// nil for a world without flow steering
function TTestWarModelSnapshot.Fields(const ARig: TModelRig): TWarFlowFields;
begin
  Result := nil;
  if Assigned(ARig.World.Context.Steering) then
    Result := TWarFlowSteering(ARig.World.Context.Steering as TObject).Fields;
end;

procedure TTestWarModelSnapshot.Wall(AX, AY, AWidth, AHeight: Integer);
begin
  FPlayed.Grid.SetTilesValue(AX, AY, AWidth, AHeight, WAR_PATH_STATIC);
end;

// two groups that cross each other and go around a wall; a second wall rises on the way just before the moment,
// so that the fields made until then still lead through it
procedure TTestWarModelSnapshot.PlayAMarchOnAMap;
var
  LIndex: Integer;
  LSlot: Integer;
begin
  TWarModelFactory.AttachFlowSteering(FPlayed.World, FPlayed.Grid);
  TWarModelFactory.AttachFlowSteering(FRestored.World, FRestored.Grid);
  Fields(FPlayed).TrackSignature := True;
  Wall(26, 14, 1, 12);
  for LIndex := 0 to 2 do
  begin
    LSlot := FPlayed.AddDude(WAR_UNIT_PEASANT, 18, 18 + LIndex, 0);
    FPlayed.Move(LSlot, [TWarModelMath.Vec(18 * 16, (18 + LIndex) * 16), TWarModelMath.Vec(40 * 16, 20 * 16)]);
    LSlot := FPlayed.AddDude(WAR_UNIT_PEASANT, 22, 18 + LIndex, 0);
    FPlayed.Move(LSlot, [TWarModelMath.Vec(22 * 16, (18 + LIndex) * 16), TWarModelMath.Vec(10 * 16, 19 * 16)]);
  end;
  Play(FPlayed, 40);
  Wall(32, 8, 1, 24);
end;

procedure TTestWarModelSnapshot.AssertSameFlowFields;
var
  LTileX: Integer;
  LTileY: Integer;
  LIndex: Integer;
  LExpected: TWarFlowField;
  LActual: TWarFlowField;
begin
  Assert.AreEqual(Fields(FPlayed).Count, Fields(FRestored).Count, 'quanti campi');
  Assert.AreEqual(Fields(FPlayed).ComputeCount, Fields(FRestored).ComputeCount, 'quanti calcoli');
  Assert.IsTrue(Fields(FPlayed).Signature = Fields(FRestored).Signature, 'la firma');
  for LTileY := 0 to WAR_MAP_TILES_HEIGHT - 1 do
    for LTileX := 0 to WAR_MAP_TILES_WIDTH - 1 do
    begin
      LExpected := Fields(FPlayed).Get(LTileX, LTileY);
      LActual := Fields(FRestored).Get(LTileX, LTileY);
      Assert.AreEqual(Assigned(LExpected), Assigned(LActual), Format('campo di %d,%d', [LTileX, LTileY]));
      if not Assigned(LExpected) then
        Continue;
      for LIndex := 0 to WAR_MAP_TILES_WIDTH * WAR_MAP_TILES_HEIGHT - 1 do
        if (LExpected.Cost[LIndex] <> LActual.Cost[LIndex]) or
          (LExpected.Direction[LIndex] <> LActual.Direction[LIndex]) then
          Assert.Fail(Format('campo di %d,%d: diverso alla casella %d', [LTileX, LTileY, LIndex]));
    end;
end;

procedure TTestWarModelSnapshot.AssertSameUnitGrid;
var
  LCell: Integer;
  LIndex: Integer;
  LExpected: TArray<Integer>;
  LActual: TArray<Integer>;
begin
  for LCell := 0 to WAR_MAP_GRID_CELLS - 1 do
  begin
    LExpected := FPlayed.World.Context.UnitGrid.UnitsInCell(LCell);
    LActual := FRestored.World.Context.UnitGrid.UnitsInCell(LCell);
    Assert.AreEqual(Integer(Length(LExpected)), Integer(Length(LActual)), Format('cella %d', [LCell]));
    for LIndex := 0 to High(LExpected) do
      Assert.AreEqual(LExpected[LIndex], LActual[LIndex], Format('cella %d', [LCell]));
  end;
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareICampiDiFlussoComeEranoENonComeSiRifarebbero;
var
  LData: TBytes;
  LGoal: TWarFlowField;
  LRebuilt: TWarFlowFields;
  LFresh: TWarFlowField;
  LIndex: Integer;
  LDifferent: Boolean;
begin
  PlayAMarchOnAMap;
  LData := FPlayedSnapshot.Capture;
  FRestoredSnapshot.Restore(LData);
  AssertSameFlowFields;
  // the premise: the field of the goal does not know the second wall, one made now does
  LGoal := Fields(FRestored).Get(40, 20);
  Assert.IsNotNull(LGoal);
  LRebuilt := TWarFlowFields.Create(FRestored.Grid);
  try
    LFresh := LRebuilt.Compute(40, 20);
    LDifferent := False;
    for LIndex := 0 to WAR_MAP_TILES_WIDTH * WAR_MAP_TILES_HEIGHT - 1 do
      LDifferent := LDifferent or (LGoal.Cost[LIndex] <> LFresh.Cost[LIndex]);
    Assert.IsTrue(LDifferent, 'un campo rifatto adesso sarebbe diverso');
  finally
    LRebuilt.Free;
  end;
  AssertSameBytes(LData, FRestoredSnapshot.Capture, 'lo stato ripreso dal mondo ripristinato');
end;

procedure TTestWarModelSnapshot.DovrebbeAndareAvantiSuUnaMappaComeIlGiocoDaCuiIlMomentoFuPreso;
var
  LTic: Integer;
  LBefore: string;
begin
  PlayAMarchOnAMap;
  LBefore := Dump(FPlayed, 0);
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  AssertSameDump(0);
  for LTic := 1 to TICS_AFTER do
  begin
    Play(FPlayed, 1);
    Play(FRestored, 1);
    AssertSameDump(LTic);
  end;
  Assert.AreNotEqual(LBefore, Dump(FPlayed, 0), 'il gioco e'' andato avanti');
end;

procedure TTestWarModelSnapshot.DovrebbeTogliereICampiDiFlussoCheIlMomentoPresoNonHa;
begin
  PlayAMarchOnAMap;
  Fields(FRestored).Compute(5, 5);
  Fields(FRestored).Compute(60, 60);
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  Assert.IsNull(Fields(FRestored).Get(5, 5));
  Assert.IsNull(Fields(FRestored).Get(60, 60));
  AssertSameFlowFields;
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareLaGrigliaDelleUnitaDelTicPrecedente;
var
  LEntity: PWarEntity;
begin
  PlayABattle;
  // moved to another cell after the grid of the tic was built: the grid still has it where it was
  LEntity := Alive(FWalker);
  LEntity^.Position.X := LEntity^.Position.X + 16 * 16;
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  AssertSameUnitGrid;
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareUnoStatoConAltreParti;
var
  LData: TBytes;
begin
  PlayABattle;
  LData := FPlayedSnapshot.Capture;
  TWarModelFactory.AttachFlowSteering(FRestored.World, FRestored.Grid);
  Assert.WillRaise(
    procedure
    begin
      FRestoredSnapshot.Restore(LData);
    end, EWarException);
  LData := FRestoredSnapshot.Capture;
  Assert.WillRaise(
    procedure
    begin
      FPlayedSnapshot.Restore(LData);
    end, EWarException);
end;

// the battle with a fog on both worlds, a scout with an enemy at his back (selected) and, far ahead, a farm of the
// others that nobody has seen
procedure TTestWarModelSnapshot.PlayABattleInTheFog;
begin
  FPlayedFog := TWarFogOfWar.Create;
  FRestoredFog := TWarFogOfWar.Create;
  TWarModelFactory.AttachFog(FPlayed.World, FPlayedFog);
  TWarModelFactory.AttachFog(FRestored.World, FRestoredFog);
  PlayABattle;
  FScout := FPlayed.AddDude(WAR_UNIT_PEASANT, 40, 10, 0);
  FEnemy := FPlayed.AddDude(WAR_UNIT_PEON, 38, 10, 1);
  FEnemyFarm := FPlayed.AddBuilding(WAR_UNIT_FARM_ORCS, 50, 10, 1);
  FPlayed.World.Context.Selection.Add(FPlayed.Entity(FEnemy)^.Id);
  Play(FPlayed, 1);
end;

// the same order to both worlds
procedure TTestWarModelSnapshot.SendTheScout;
var
  LRig: TModelRig;
begin
  for LRig in [FPlayed, FRestored] do
    // one tile from the farm: a peasant sees little, from two tiles away the farm stays in the fog
    LRig.Move(FScout, [TWarModelMath.Vec(40 * 16, 10 * 16), TWarModelMath.Vec(49 * 16, 10 * 16)]);
end;

procedure TTestWarModelSnapshot.DisturbTheRestoredFog;
begin
  FRestoredFog.SetState(0, 30, 30, 30, wtsVisible);
  FRestoredFog.Enabled := False;
  Assert.AreNotEqual(FPlayedFog.CountState(wtsVisible), FRestoredFog.CountState(wtsVisible), 'le nebbie differiscono');
end;

procedure TTestWarModelSnapshot.AssertSameFog(ATic: Integer);
var
  LX: Integer;
  LY: Integer;
  LExpected: TWarMapTile;
  LActual: TWarMapTile;
begin
  Assert.AreEqual(FPlayedFog.Enabled, FRestoredFog.Enabled, Format('tic %d: nebbia attiva', [ATic]));
  for LY := 0 to WAR_MAP_TILES_HEIGHT - 1 do
    for LX := 0 to WAR_MAP_TILES_WIDTH - 1 do
    begin
      LExpected := FPlayedFog.GetTile(LX, LY);
      LActual := FRestoredFog.GetTile(LX, LY);
      if (LExpected.State <> LActual.State) or (LExpected.PieceType <> LActual.PieceType) or
        (LExpected.Boundary <> LActual.Boundary) then
        Assert.Fail(Format('tic %d: nebbia diversa alla casella %d,%d', [ATic, LX, LY]));
    end;
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareLaNebbiaComeEra;
var
  LData: TBytes;
begin
  PlayABattleInTheFog;
  // seen once and by nobody now: the units of the moment cannot make it again
  FPlayedFog.SetState(0, 40, 5, 5, wtsFog);
  DisturbTheRestoredFog;
  LData := FPlayedSnapshot.Capture;
  FRestoredSnapshot.Restore(LData);
  AssertSameFog(0);
  Assert.IsTrue(FRestoredFog.IsTileFog(2, 42), 'cio'' che era stato visto');
  AssertSameBytes(LData, FRestoredSnapshot.Capture, 'lo stato ripreso dal mondo ripristinato');
end;

procedure TTestWarModelSnapshot.DovrebbeAndareAvantiNellaNebbiaComeIlGiocoDaCuiIlMomentoFuPreso;
var
  LTic: Integer;
  LEnemyId: Word;
begin
  PlayABattleInTheFog;
  LEnemyId := FPlayed.Entity(FEnemy)^.Id;
  // the premise: at the moment the enemy is in sight and selected, his farm has never been seen
  Assert.IsTrue(FPlayed.World.Context.Selection.Contains(LEnemyId), 'il nemico e'' selezionato');
  Assert.IsFalse(FPlayed.Entity(FEnemyFarm)^.UnitData.HasBeenSeen, 'la fattoria nemica non e'' stata vista');
  DisturbTheRestoredFog;
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  AssertSameDump(0);
  AssertSameFog(0);
  SendTheScout;
  for LTic := 1 to TICS_IN_THE_FOG do
  begin
    Play(FPlayed, 1);
    Play(FRestored, 1);
    AssertSameDump(LTic);
    AssertSameFog(LTic);
  end;
  Assert.IsFalse(FRestored.World.Context.Selection.Contains(LEnemyId), 'il nemico e'' uscito dalla vista');
  Assert.IsTrue(FRestored.Entity(FEnemyFarm)^.UnitData.HasBeenSeen, 'la fattoria nemica e'' stata vista');
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareUnoStatoDiUnMondoConONonConLaNebbia;
var
  LData: TBytes;
begin
  PlayABattle;
  LData := FPlayedSnapshot.Capture;
  FRestoredFog := TWarFogOfWar.Create;
  TWarModelFactory.AttachFog(FRestored.World, FRestoredFog);
  Assert.WillRaise(
    procedure
    begin
      FRestoredSnapshot.Restore(LData);
    end, EWarException);
  LData := FRestoredSnapshot.Capture;
  Assert.WillRaise(
    procedure
    begin
      FPlayedSnapshot.Restore(LData);
    end, EWarException);
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareUnAggiornamentoDellaNebbiaSenzaNebbiaNelContesto;
begin
  FPlayedFog := TWarFogOfWar.Create;
  TWarModelFactory.AttachFog(FPlayed.World, FPlayedFog);
  FPlayed.World.Context.Fog := nil;
  Assert.WillRaise(
    procedure
    begin
      FPlayedSnapshot.Capture;
    end, EWarException);
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareUnaNebbiaDanneggiataSenzaCambiarla;
var
  LData: TBytes;
begin
  PlayABattleInTheFog;
  LData := FPlayedSnapshot.Capture;
  // three bytes for tile, then the empty roads, walls (pieces and line) and ruins, four counts of 4 bytes: the state
  // of the last tile is none of the three
  LData[High(LData) - 2 - 16] := 3;
  FRestoredFog.SetState(0, 30, 30, 30, wtsVisible);
  Assert.WillRaise(
    procedure
    begin
      FRestoredSnapshot.Restore(LData);
    end, EWarException);
  Assert.IsTrue(FRestoredFog.IsTileVisible(10, 40));
  Assert.IsTrue(FRestoredFog.IsTileUnknown(10, 10));
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareLoStatoGiocato;
var
  LEntity: PWarEntity;
  LData: TBytes;
begin
  PlayABattle;
  // an entity with animations, whatever the battle has made until now
  LEntity := Alive(FFarm);
  SetLength(LEntity^.Animations, 2);
  LEntity^.Animations[0] := SomeAnimation;
  LEntity^.Animations[0].AnimTime := 0.25;
  LEntity^.AnimationCount := 1;
  LData := FPlayedSnapshot.Capture;
  FRestoredSnapshot.Restore(LData);
  Assert.IsTrue((FPlayedRandom as IWarRandomState).GetState = (FRestoredRandom as IWarRandomState).GetState,
    'il generatore');
  AssertSameDump(0);
  Assert.AreEqual(1, FRestored.Entity(FFarm)^.AnimationCount);
  Assert.AreEqual(Integer(WAR_ANIMATION_SPELL), Integer(FRestored.Entity(FFarm)^.Animations[0].Kind));
  AssertSameBytes(LData, FRestoredSnapshot.Capture, 'lo stato ripreso dal mondo ripristinato');
end;

procedure TTestWarModelSnapshot.DovrebbeAndareAvantiComeIlGiocoDaCuiIlMomentoFuPreso;
var
  LTic: Integer;
  LBefore: string;
  LHurt: Boolean;
  LSlot: Integer;
begin
  PlayABattle;
  LHurt := False;
  for LSlot in FFighters do
    if (FPlayed.Entity(LSlot)^.Id <> 0) and
      (FPlayed.Entity(LSlot)^.UnitData.Hp < FPlayed.Entity(LSlot)^.UnitData.MaxHp) then
      LHurt := True;
  Assert.IsTrue(LHurt, 'il momento e'' preso a battaglia cominciata');
  LBefore := Dump(FPlayed, 0);
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  for LTic := 1 to TICS_AFTER do
  begin
    Play(FPlayed, 1);
    Play(FRestored, 1);
    AssertSameDump(LTic);
  end;
  Assert.AreNotEqual(LBefore, Dump(FPlayed, 0), 'il gioco e'' andato avanti');
end;

procedure TTestWarModelSnapshot.DovrebbeSostituireUnMondoCheHaGiaGiocato;
var
  LIndex: Integer;
begin
  PlayABattle;
  for LIndex := 0 to 11 do
    FRestored.AddDude(WAR_UNIT_PEON, 5 + LIndex * 2, 50, 1);
  FRestored.World.Context.Selection.Add(1);
  Play(FRestored, 40);
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  AssertSameDump(0);
  Play(FPlayed, 120);
  Play(FRestored, 120);
  AssertSameDump(120);
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareLaSelezioneEISuoiGruppi;
var
  LIndex: Integer;
begin
  PlayABattle;
  FRestoredSnapshot.Restore(FPlayedSnapshot.Capture);
  Assert.AreEqual(FPlayed.World.Context.Selection.Count, FRestored.World.Context.Selection.Count);
  for LIndex := 0 to FPlayed.World.Context.Selection.Count - 1 do
    Assert.AreEqual(Integer(FPlayed.World.Context.Selection[LIndex]),
      Integer(FRestored.World.Context.Selection[LIndex]));
  Assert.AreEqual(FPlayed.World.Context.Selection.GroupCount(3), FRestored.World.Context.Selection.GroupCount(3));
  Assert.AreEqual(2, FRestored.World.Context.Selection.GroupCount(3));
  for LIndex := 0 to FPlayed.World.Context.Selection.GroupCount(3) - 1 do
    Assert.AreEqual(Integer(FPlayed.World.Context.Selection.GroupItem(3, LIndex)),
      Integer(FRestored.World.Context.Selection.GroupItem(3, LIndex)));
end;

procedure TTestWarModelSnapshot.DovrebbeNonCondividereNullaConIlMondoDiPartenza;
var
  LEntity: PWarEntity;
  LData: TBytes;
begin
  PlayABattle;
  LEntity := Alive(FFarm);
  SetLength(LEntity^.Animations, 1);
  LEntity^.Animations[0] := SomeAnimation;
  LEntity^.AnimationCount := 1;
  LData := FPlayedSnapshot.Capture;
  FRestoredSnapshot.Restore(LData);
  FRestored.Entity(FFarm)^.Animations[0].AnimTime := 0.75;
  FRestored.World.Context.Players[0]^.Gold := 1;
  Play(FRestored, 60);
  AssertSameBytes(LData, FPlayedSnapshot.Capture, 'il mondo di partenza');
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareDatiCheNonSonoUnoStato;
var
  LData: TBytes;
begin
  PlayABattle;
  LData := FPlayedSnapshot.Capture;
  Assert.WillRaise(
    procedure
    begin
      FRestoredSnapshot.Restore(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8));
    end, EWarException);
  Assert.WillRaise(
    procedure
    begin
      FRestoredSnapshot.Restore(Copy(LData, 0, Length(LData) div 2));
    end, EWarException);
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareUnMondoConQuelloCheNonSalva;
begin
  // a steering whose state the snapshot cannot take: its fields would be lost
  FPlayed.World.Context.Steering := TPushingSteering.Create(FPlayed.World.Machine, TWarModelMath.Vec(0, 0));
  Assert.WillRaise(
    procedure
    begin
      FPlayedSnapshot.Capture;
    end, EWarException);
end;

procedure TTestWarModelSnapshot.DovrebbeRipristinareStradeMuriERovine;
var
  LData: TBytes;
  LWall: Integer;
begin
  FPlayed.World.Context.Roads.AddPiece(5, 5, 0);
  FPlayed.World.Context.Roads.AddPiece(6, 5, 1);
  FPlayed.World.Context.Roads.DetermineTypes;
  LWall := FPlayed.World.Context.Walls.Add(7, 7, 0);
  FPlayed.World.Context.Walls[LWall]^.Hp := 33;
  FPlayed.World.Context.Walls[LWall]^.MaxHp := 60;
  FPlayed.World.Context.Walls.Add(8, 7, 0);
  FPlayed.World.Context.Walls.DetermineTypes;
  FPlayed.World.Context.Ruins.AddSquare(9, 9, 3);
  FPlayed.World.Context.Ruins.DetermineTypes;
  LData := FPlayedSnapshot.Capture;
  FRestoredSnapshot.Restore(LData);
  Assert.AreEqual(2, FRestored.World.Context.Roads.Count);
  Assert.AreEqual(1, Integer(FRestored.World.Context.Roads.Pieces[1].Player));
  Assert.AreEqual(2, FRestored.World.Context.Walls.Count);
  Assert.AreEqual(33, FRestored.World.Context.Walls[0]^.Hp);
  Assert.AreEqual(60, FRestored.World.Context.Walls[0]^.MaxHp);
  Assert.IsTrue(FRestored.World.Context.Walls.HasPieceAt(8, 7));
  Assert.AreEqual(FPlayed.World.Context.Ruins.Count, FRestored.World.Context.Ruins.Count);
  Assert.IsTrue(FRestored.World.Context.Ruins.Count > 0, 'le rovine di un quadrato di 3');
  AssertSameBytes(LData, FRestoredSnapshot.Capture, 'strade, muri e rovine');
end;

procedure TTestWarModelSnapshot.DovrebbeRifiutareDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TWarModelSnapshot.Create(nil, FPlayed.Grid, FPlayedRandom as IWarRandomState).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TWarModelSnapshot.Create(FPlayed.World, nil, FPlayedRandom as IWarRandomState).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TWarModelSnapshot.Create(FPlayed.World, FPlayed.Grid, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWarModelSnapshot);

end.
