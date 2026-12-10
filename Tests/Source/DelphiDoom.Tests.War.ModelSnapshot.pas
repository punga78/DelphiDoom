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
  DelphiDoom.War.Model.Snapshot,
  DelphiDoom.Tests.War.ModelRig;

type
  /// <summary>
  ///   A battle of the model (melee, arrows, a march, a selection) is stopped in the middle, its state is taken and put
  ///   into another world with another generator: the two must go on in the same way, tic after tic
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
    function NewSnapshot(const ARig: TModelRig; const ARandom: IWarRandom): TWarModelSnapshot;
    function SomeAnimation: TWarAnimation;
    procedure Attack(AAttacker, ATarget: Integer);
    procedure PlayABattle;
    function Alive(ASlot: Integer): PWarEntity;
    procedure Play(const ARig: TModelRig; ACount: Integer);
    function Dump(const ARig: TModelRig; ATic: Integer): string;
    procedure AssertSameDump(ATic: Integer);
    procedure AssertSameBytes(const AExpected, AActual: TBytes; const AMessage: string);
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
    procedure DovrebbeRifiutareDipendenzeNil;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Sound.SeededRandom,
  DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.Math,
  DelphiDoom.War.Model.Factory, DelphiDoom.Tests.War.ModelDump;

const
  TICS_BEFORE = 150;
  TICS_AFTER = 600;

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
  Result := TModelDump.Dump(ARig.World, ARig.Grid, FPlayed.Observer, ATic, 0, True);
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
  TWarModelFactory.AttachFlowSteering(FPlayed.World, FPlayed.Grid);
  Assert.WillRaise(
    procedure
    begin
      FPlayedSnapshot.Capture;
    end, EWarException);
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
