{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a unit that changes type in place    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.UnitTransform;

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.War.ModelRig;

type
  /// <summary>TWarUnitTransform: a unit becomes another type and keeps its entity (issue 253)</summary>
  [TestFixture]
  [Category('war')]
  TTestWarUnitTransform = class(TObject)
  private
    FRig: TModelRig;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCambiareTipoETenereLEntita;
    [Test]
    procedure DovrebbeDareLeStatisticheDelNuovoTipo;
    [Test]
    procedure DovrebbeSpostareLUnitaNellaListaDelNuovoTipo;
    [Test]
    procedure DovrebbeTagliareLaVitaAlMassimoDelNuovoTipo;
    [Test]
    procedure DovrebbeRifareLeAzioniEDarePiuFotogrammi;
    [Test]
    procedure DovrebbeSollevareEccezioneSeNonEUnaUnitaMobile;
    [Test]
    procedure DovrebbeSollevareEccezioneECambiareNullaSeIlTipoNonHaStatistiche;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Types,
  DelphiDoom.War.Model.Stats.Types, DelphiDoom.War.Model.UnitTransform;

{ TTestWarUnitTransform }

procedure TTestWarUnitTransform.Setup;
begin
  FRig := TModelRig.Create;
end;

procedure TTestWarUnitTransform.TearDown;
begin
  FRig.Free;
end;

procedure TTestWarUnitTransform.DovrebbeCambiareTipoETenereLEntita;
var
  LSlot: Integer;
  LId: Word;
  LPosition: TWarVec2;
begin
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 10, 12, 4);
  LId := FRig.Entity(LSlot)^.Id;
  LPosition := FRig.Entity(LSlot)^.Position;
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_FOOTMAN);
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FRig.Entity(LSlot)^.UnitData.UnitType);
  Assert.AreEqual<Integer>(LId, FRig.Entity(LSlot)^.Id);
  Assert.AreEqual<Integer>(LSlot, FRig.World.Context.Pool.FindSlot(LId));
  Assert.AreEqual<Single>(LPosition.X, FRig.Entity(LSlot)^.Position.X);
  Assert.AreEqual<Single>(LPosition.Y, FRig.Entity(LSlot)^.Position.Y);
  Assert.AreEqual<Integer>(4, FRig.Entity(LSlot)^.UnitData.Player);
end;

procedure TTestWarUnitTransform.DovrebbeDareLeStatisticheDelNuovoTipo;
var
  LSlot: Integer;
  LStats: TWarUnitStatsFull;
begin
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 10, 12, 4);
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_FOOTMAN);
  LStats := FRig.World.Context.Database.GetUnitStats(WAR_UNIT_FOOTMAN);
  Assert.AreEqual<Integer>(LStats.Hp, FRig.Entity(LSlot)^.UnitData.MaxHp);
  Assert.AreEqual<Integer>(LStats.Armor, FRig.Entity(LSlot)^.UnitData.Armor);
  Assert.AreEqual<Integer>(LStats.MinDamage, FRig.Entity(LSlot)^.UnitData.MinDamage);
  Assert.AreEqual<Integer>(LStats.RndDamage, FRig.Entity(LSlot)^.UnitData.RndDamage);
  Assert.AreEqual<Integer>(LStats.Range, FRig.Entity(LSlot)^.UnitData.Range);
  Assert.IsTrue(FRig.Entity(LSlot)^.UnitData.MinDamage > 0, 'un soldato combatte');
end;

procedure TTestWarUnitTransform.DovrebbeSpostareLUnitaNellaListaDelNuovoTipo;
var
  LSlot: Integer;
begin
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 10, 12, 4);
  Assert.AreEqual<Integer>(1, FRig.World.Context.Pool.UnitsOfType[WAR_UNIT_WOUNDED].Count);
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_FOOTMAN);
  Assert.AreEqual<Integer>(0, FRig.World.Context.Pool.UnitsOfType[WAR_UNIT_WOUNDED].Count);
  Assert.AreEqual<Integer>(1, FRig.World.Context.Pool.UnitsOfType[WAR_UNIT_FOOTMAN].Count);
  Assert.AreEqual<Integer>(LSlot, FRig.World.Context.Pool.UnitsOfType[WAR_UNIT_FOOTMAN][0]);
end;

procedure TTestWarUnitTransform.DovrebbeTagliareLaVitaAlMassimoDelNuovoTipo;
var
  LSlot: Integer;
begin
  // a wounded has 60 hit points at most and Lothar 50
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 10, 12, 4);
  FRig.Entity(LSlot)^.UnitData.Hp := 60;
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_LOTHAR);
  Assert.AreEqual<Integer>(50, FRig.Entity(LSlot)^.UnitData.MaxHp);
  Assert.AreEqual<Integer>(50, FRig.Entity(LSlot)^.UnitData.Hp);
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 12, 12, 4);
  FRig.Entity(LSlot)^.UnitData.Hp := 21;
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_FOOTMAN);
  Assert.AreEqual<Integer>(21, FRig.Entity(LSlot)^.UnitData.Hp, 'sotto il massimo la vita resta');
end;

procedure TTestWarUnitTransform.DovrebbeRifareLeAzioniEDarePiuFotogrammi;
var
  LSlot: Integer;
  LAction: Integer;
begin
  LSlot := FRig.AddDude(WAR_UNIT_WOUNDED, 10, 12, 4);
  FRig.Entity(LSlot)^.UnitData.Actions[WAR_ACTION_IDLE].StepIndex := 7;
  TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_FOOTMAN);
  for LAction := 0 to WAR_ACTION_TYPE_COUNT - 1 do
    Assert.AreEqual<Integer>(-1, FRig.Entity(LSlot)^.UnitData.Actions[LAction].StepIndex);
  Assert.IsTrue(FRig.Entity(LSlot)^.HasSprite);
end;

procedure TTestWarUnitTransform.DovrebbeSollevareEccezioneSeNonEUnaUnitaMobile;
var
  LFarm: Integer;
begin
  LFarm := FRig.AddBuilding(WAR_UNIT_FARM_HUMANS, 20, 10);
  Assert.WillRaise(
    procedure
    begin
      TWarUnitTransform.Apply(FRig.World.Context, LFarm, WAR_UNIT_FOOTMAN);
    end, EWarException);
  Assert.WillRaise(
    procedure
    begin
      TWarUnitTransform.Apply(FRig.World.Context, 900, WAR_UNIT_FOOTMAN);
    end, EWarException);
end;

procedure TTestWarUnitTransform.DovrebbeSollevareEccezioneECambiareNullaSeIlTipoNonHaStatistiche;
var
  LSlot: Integer;
begin
  LSlot := FRig.AddDude(WAR_UNIT_FOOTMAN, 10, 12, 0);
  Assert.WillRaise(
    procedure
    begin
      TWarUnitTransform.Apply(FRig.World.Context, LSlot, WAR_UNIT_DRAGON_CYCLOPS_GIANT);
    end, EWarException);
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FRig.Entity(LSlot)^.UnitData.UnitType);
  Assert.AreEqual<Integer>(1, FRig.World.Context.Pool.UnitsOfType[WAR_UNIT_FOOTMAN].Count);
end;

end.
