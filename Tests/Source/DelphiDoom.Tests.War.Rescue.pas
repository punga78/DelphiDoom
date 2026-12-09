{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the rescue of the wounded            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.Rescue;

interface

uses
  DUnitX.TestFramework, DelphiDoom.War.Model.Rescue, DelphiDoom.War.Model.Rescue.Types, DelphiDoom.Tests.War.CommandRig;

type
  /// <summary>TWarRescue: the campaign rule of human mission 4 (issue 253), on a model with a few units</summary>
  [TestFixture]
  [Category('war')]
  TTestWarRescue = class(TObject)
  private
    FRig: TCommandRig;
    FRules: TWarRescueRules;
    FRescue: TWarRescue;
    FWounded: Integer;
    FLothar: Integer;
    FFootman: Integer;
    procedure MoveToTile(ASlot, AX, AY: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlContestoManca;
    [Test]
    procedure DovrebbeDareCinqueDiVitaAIFeriti;
    [Test]
    procedure DovrebbeMostrareLotharComeFeritoFinoAlLaCura;
    [Test]
    procedure DovrebbeLasciareStareLeUnitaDeiGiocatoriDiversi;
    [Test]
    procedure DovrebbeNonSeguireNessunoSenzaStart;
    [Test]
    procedure DovrebbeSalvareUnFeritoToccatoDaUnaUnitaDelGiocatore;
    [Test]
    procedure DovrebbeLasciareAlGiocatoreChiEDistante;
    [Test]
    procedure DovrebbeTrasformareInSoldatoUnFeritoCuratoOltreVenti;
    [Test]
    procedure DovrebbeLasciareFeritoUnoCuratoFinoAVenti;
    [Test]
    procedure DovrebbeRendereLotharQuandoELotharAdEssereCurato;
    [Test]
    procedure DovrebbeTrasformareUnaVolta;
    [Test]
    procedure DovrebbeTrasformareUnFeritoCuratoDaUnChiericoVero;
    [Test]
    procedure DovrebbeVincereConLotharCurareNeiPressiDellUscita;
    [Test]
    procedure DovrebbeNonVincereConLotharFerito;
    [Test]
    procedure DovrebbeNonVincereConLotharLontano;
    [Test]
    procedure DovrebbePerdereSeLotharMuore;
    [Test]
    procedure DovrebbePerdereSeLotharVieneTolto;
    [Test]
    procedure DovrebbePerdereSeIlGiocatoreNonHaPiuUnita;
    [Test]
    procedure DovrebbeVincereAncheSeIlGiocatoreHaSoloLothar;
    [Test]
    procedure DovrebbeNonDareRisultatoSeIlLivelloNonHaLothar;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types,
  DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Context;

{ TTestWarRescue }

procedure TTestWarRescue.Setup;
var
  LMissions: TWarPortMissions;
begin
  LMissions := TWarPortMissions.Create;
  try
    Assert.IsTrue(LMissions.TryGetRescueRules(WAR_CAMPAIGN_HUMANS_04, FRules));
  finally
    LMissions.Free;
  end;
  FRig := TCommandRig.Create;
  // the rescue player 4 has Lothar and a wounded; the human player a footman, far away
  FLothar := FRig.AddDude(WAR_UNIT_LOTHAR, 40, 10, 4);
  FWounded := FRig.AddDude(WAR_UNIT_WOUNDED, 42, 10, 4);
  FFootman := FRig.AddDude(WAR_UNIT_FOOTMAN, 10, 40, 0);
  FRescue := TWarRescue.Create(FRig.Context, FRules);
end;

procedure TTestWarRescue.TearDown;
begin
  FRescue.Free;
  FRig.Free;
end;

procedure TTestWarRescue.MoveToTile(ASlot, AX, AY: Integer);
begin
  FRig.Entity(ASlot)^.Position.X := AX * WAR_MODEL_MEGA_TILE;
  FRig.Entity(ASlot)^.Position.Y := AY * WAR_MODEL_MEGA_TILE;
end;

procedure TTestWarRescue.DovrebbeSollevareEccezioneSeIlContestoManca;
begin
  Assert.WillRaise(
    procedure
    begin
      TWarRescue.Create(nil, FRules).Free;
    end, EArgumentNilException);
end;

procedure TTestWarRescue.DovrebbeDareCinqueDiVitaAIFeriti;
begin
  FRescue.Start;
  Assert.AreEqual<Integer>(5, FRig.UnitOf(FWounded)^.Hp);
  // not the maximum: a wounded has 60 hit points in the tables of the port
  Assert.AreEqual<Integer>(60, FRig.UnitOf(FWounded)^.MaxHp);
end;

procedure TTestWarRescue.DovrebbeMostrareLotharComeFeritoFinoAlLaCura;
var
  LId: Word;
begin
  LId := FRig.IdOf(FLothar);
  FRescue.Start;
  Assert.AreEqual<Integer>(LId, FRescue.LotharId);
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, FRig.UnitOf(FLothar)^.UnitType);
  Assert.AreEqual<Integer>(5, FRig.UnitOf(FLothar)^.Hp);
  Assert.AreEqual<Integer>(LId, FRig.IdOf(FLothar), 'stessa entita''');
end;

procedure TTestWarRescue.DovrebbeLasciareStareLeUnitaDeiGiocatoriDiversi;
var
  LEnemy: Integer;
begin
  LEnemy := FRig.AddDude(WAR_UNIT_FOOTMAN, 30, 30, 1);
  FRescue.Start;
  Assert.AreEqual<Integer>(60, FRig.UnitOf(FFootman)^.Hp);
  Assert.AreEqual<Integer>(60, FRig.UnitOf(LEnemy)^.Hp);
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FRig.UnitOf(FFootman)^.UnitType);
end;

procedure TTestWarRescue.DovrebbeNonSeguireNessunoSenzaStart;
begin
  FRig.UnitOf(FWounded)^.Hp := 40;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, FRig.UnitOf(FWounded)^.UnitType);
  Assert.AreEqual<Integer>(0, FRescue.LotharId);
end;

procedure TTestWarRescue.DovrebbeSalvareUnFeritoToccatoDaUnaUnitaDelGiocatore;
begin
  FRescue.Start;
  MoveToTile(FFootman, 43, 10);
  FRescue.Update;
  Assert.AreEqual<Integer>(0, FRig.UnitOf(FWounded)^.Player);
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, FRig.UnitOf(FWounded)^.UnitType, 'salvato, non ancora curato');
  Assert.AreEqual<Integer>(4, FRig.UnitOf(FLothar)^.Player, 'Lothar e'' lontano');
end;

procedure TTestWarRescue.DovrebbeLasciareAlGiocatoreChiEDistante;
begin
  FRescue.Start;
  MoveToTile(FFootman, 44, 10);
  FRescue.Update;
  Assert.AreEqual<Integer>(4, FRig.UnitOf(FWounded)^.Player, 'a due caselle non e'' toccato');
end;

procedure TTestWarRescue.DovrebbeTrasformareInSoldatoUnFeritoCuratoOltreVenti;
var
  LId: Word;
begin
  FRescue.Start;
  LId := FRig.IdOf(FWounded);
  FRig.UnitOf(FWounded)^.Hp := 21;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FRig.UnitOf(FWounded)^.UnitType);
  Assert.AreEqual<Integer>(21, FRig.UnitOf(FWounded)^.Hp);
  Assert.AreEqual<Integer>(60, FRig.UnitOf(FWounded)^.MaxHp);
  Assert.AreEqual<Integer>(LId, FRig.IdOf(FWounded));
  // a soldier of nobody would fight the player's units: a healed unit joins the player
  Assert.AreEqual<Integer>(0, FRig.UnitOf(FWounded)^.Player);
end;

procedure TTestWarRescue.DovrebbeLasciareFeritoUnoCuratoFinoAVenti;
begin
  FRescue.Start;
  FRig.UnitOf(FWounded)^.Hp := 20;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, FRig.UnitOf(FWounded)^.UnitType, 'a 20 e'' ancora ferito');
  Assert.AreEqual<Integer>(4, FRig.UnitOf(FWounded)^.Player);
end;

procedure TTestWarRescue.DovrebbeRendereLotharQuandoELotharAdEssereCurato;
begin
  FRescue.Start;
  FRig.UnitOf(FLothar)^.Hp := 21;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_LOTHAR, FRig.UnitOf(FLothar)^.UnitType, 'non un soldato');
  Assert.AreEqual<Integer>(50, FRig.UnitOf(FLothar)^.MaxHp);
  Assert.AreEqual<Integer>(0, FRig.UnitOf(FLothar)^.Player);
end;

procedure TTestWarRescue.DovrebbeTrasformareUnaVolta;
begin
  FRescue.Start;
  FRig.UnitOf(FWounded)^.Hp := 30;
  FRescue.Update;
  // the footman hurt below the limit does not go back to anything
  FRig.UnitOf(FWounded)^.Hp := 5;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FRig.UnitOf(FWounded)^.UnitType);
  Assert.AreEqual<Integer>(5, FRig.UnitOf(FWounded)^.Hp);
end;

procedure TTestWarRescue.DovrebbeTrasformareUnFeritoCuratoDaUnChiericoVero;
var
  LCleric: Integer;
  LHealed: Boolean;
  LIndex: Integer;
begin
  // the real spell: a cleric with 100 of mana gives 16 hit points (6 of mana each), and 5 + 16 is above 20
  FRescue.Start;
  LCleric := FRig.AddDude(WAR_UNIT_CLERIC, 42, 11, 0);
  FRig.Select([LCleric]);
  Assert.IsTrue(FRig.Commands.Spells.Healing(FWounded, FRig.Center(FWounded)));
  LHealed := False;
  for LIndex := 1 to 600 do
  begin
    FRig.Tick;
    FRescue.Update;
    if FRig.UnitOf(FWounded)^.UnitType = WAR_UNIT_FOOTMAN then
    begin
      LHealed := True;
      Break;
    end;
  end;
  Assert.IsTrue(LHealed, 'il chierico cura il ferito che diventa soldato');
  Assert.IsTrue(FRig.UnitOf(FWounded)^.Hp > 20);
end;

procedure TTestWarRescue.DovrebbeVincereConLotharCurareNeiPressiDellUscita;
begin
  FRescue.Start;
  FRig.UnitOf(FLothar)^.Hp := 30;
  FRescue.Update;
  MoveToTile(FLothar, 54, 3);
  Assert.IsTrue(FRescue.Check = wlrWin);
end;

procedure TTestWarRescue.DovrebbeNonVincereConLotharFerito;
begin
  FRescue.Start;
  MoveToTile(FLothar, 54, 3);
  Assert.IsTrue(FRescue.Check = wlrNone, 'ancora ferito e di nessuno');
end;

procedure TTestWarRescue.DovrebbeNonVincereConLotharLontano;
begin
  FRescue.Start;
  FRig.UnitOf(FLothar)^.Hp := 30;
  FRescue.Update;
  MoveToTile(FLothar, 54, 4);
  Assert.IsTrue(FRescue.Check = wlrNone, 'a due caselle dall''uscita');
end;

procedure TTestWarRescue.DovrebbePerdereSeLotharMuore;
begin
  FRescue.Start;
  FRig.UnitOf(FLothar)^.Hp := 0;
  Assert.IsTrue(FRescue.Check = wlrLose);
end;

procedure TTestWarRescue.DovrebbePerdereSeLotharVieneTolto;
begin
  FRescue.Start;
  FRig.Context.Entities.RemoveEntity(FLothar);
  Assert.IsTrue(FRescue.Check = wlrLose);
end;

procedure TTestWarRescue.DovrebbePerdereSeIlGiocatoreNonHaPiuUnita;
begin
  FRescue.Start;
  FRig.Context.Entities.RemoveEntity(FFootman);
  Assert.IsTrue(FRescue.Check = wlrLose);
end;

procedure TTestWarRescue.DovrebbeVincereAncheSeIlGiocatoreHaSoloLothar;
begin
  // the win is asked before the defeat, as in the objectives of the C
  FRescue.Start;
  FRig.UnitOf(FLothar)^.Hp := 30;
  FRescue.Update;
  FRig.Context.Entities.RemoveEntity(FFootman);
  MoveToTile(FLothar, 53, 2);
  Assert.IsTrue(FRescue.Check = wlrWin);
end;

procedure TTestWarRescue.DovrebbeNonDareRisultatoSeIlLivelloNonHaLothar;
begin
  FRig.Context.Entities.RemoveEntity(FLothar);
  FRescue.Start;
  Assert.AreEqual<Integer>(0, FRescue.LotharId);
  Assert.IsTrue(FRescue.Check = wlrNone);
end;

end.
