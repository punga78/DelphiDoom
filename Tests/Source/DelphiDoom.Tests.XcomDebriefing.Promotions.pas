{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom debriefing library - the higher          }
{  promotions of the soldiers (handlePromotions) on soldiers made here         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomDebriefing.Promotions;

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.Soldier, DelphiDoom.XcomDebriefing.Promotions;

type
  [TestFixture]
  [Category('xcom-debriefing')]
  TTestXcomSoldierPromotions = class(TObject)
  strict private
    FGame: TXcomSavedGame;
    FBase: TXcomBase;
    FNobody: TList<TXcomSoldier>;
    function NewSoldier(ARank, AMissions: Integer): TXcomSoldier;
    procedure Enlist(ACount, ARank: Integer);
    function CountOfRank(ARank: Integer): Integer;
  public
    /// <summary>A game with one base and no soldiers</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The score grows with the missions and the kills</summary>
    [Test]
    procedure DovrebbeFarCrescereIlPunteggioConLeMissioni;
    /// <summary>Without enough soldiers nobody is promoted</summary>
    [Test]
    procedure NonDovrebbePromuovereNessunoConPochiSoldati;
    /// <summary>Five soldiers make a sergeant out of the best squaddie</summary>
    [Test]
    procedure DovrebbePromuovereUnSergenteOgniCinqueSoldati;
    /// <summary>Eleven soldiers make a captain out of the sergeant</summary>
    [Test]
    procedure DovrebbePromuovereUnCapitanoOgniUndiciSoldati;
    /// <summary>Thirty soldiers and a colonel: the colonel becomes the commander</summary>
    [Test]
    procedure DovrebbePromuovereUnComandanteConTrentaSoldati;
    /// <summary>The soldier that is on the way to the base counts and can be promoted</summary>
    [Test]
    procedure DovrebbeContareIlSoldatoInTrasferimento;
    /// <summary>With the field promotions only the soldiers of the mission are promoted</summary>
    [Test]
    procedure DovrebbePromuovereSoloIPartecipantiConLePromozioniSulCampo;
  end;

implementation

uses
  DelphiDoom.XcomSave.Transfer;

{ TTestXcomSoldierPromotions }

procedure TTestXcomSoldierPromotions.Setup;
begin
  FGame := TXcomSavedGame.Create;
  FBase := TXcomBase.Create;
  FGame.Bases.Add(FBase);
  FNobody := TList<TXcomSoldier>.Create;
end;

procedure TTestXcomSoldierPromotions.TearDown;
begin
  FNobody.Free;
  FGame.Free;
end;

function TTestXcomSoldierPromotions.NewSoldier(ARank, AMissions: Integer): TXcomSoldier;
var
  LIndex: Integer;
begin
  Result := TXcomSoldier.Create(nil, nil, 0, nil);
  for LIndex := 1 to ARank do
    Result.PromoteRank;
  for LIndex := 1 to AMissions do
    Result.AddMissionCount;
end;

procedure TTestXcomSoldierPromotions.Enlist(ACount, ARank: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FBase.Soldiers.Add(NewSoldier(ARank, LIndex));
end;

function TTestXcomSoldierPromotions.CountOfRank(ARank: Integer): Integer;
var
  LSoldier: TXcomSoldier;
begin
  Result := 0;
  for LSoldier in FBase.Soldiers do
    if LSoldier.Rank = ARank then
      Inc(Result);
end;

procedure TTestXcomSoldierPromotions.DovrebbeFarCrescereIlPunteggioConLeMissioni;
var
  LRookie, LVeteran: TXcomSoldier;
begin
  LRookie := NewSoldier(1, 0);
  LVeteran := NewSoldier(1, 3);
  try
    Assert.AreEqual(TXcomSoldierPromotions.SoldierScore(LRookie) + 30, TXcomSoldierPromotions.SoldierScore(LVeteran));
  finally
    LRookie.Free;
    LVeteran.Free;
  end;
end;

procedure TTestXcomSoldierPromotions.NonDovrebbePromuovereNessunoConPochiSoldati;
var
  LPromotions: TXcomSoldierPromotions;
begin
  Enlist(4, TXcomSoldier.RANK_SQUADDIE);
  LPromotions := TXcomSoldierPromotions.Create(FGame, False);
  try
    Assert.IsFalse(LPromotions.Handle(FNobody));
  finally
    LPromotions.Free;
  end;
  Assert.AreEqual(0, CountOfRank(TXcomSoldier.RANK_SERGEANT));
end;

procedure TTestXcomSoldierPromotions.DovrebbePromuovereUnSergenteOgniCinqueSoldati;
var
  LPromotions: TXcomSoldierPromotions;
begin
  Enlist(5, TXcomSoldier.RANK_SQUADDIE);
  LPromotions := TXcomSoldierPromotions.Create(FGame, False);
  try
    Assert.IsTrue(LPromotions.Handle(FNobody));
  finally
    LPromotions.Free;
  end;
  Assert.AreEqual(1, CountOfRank(TXcomSoldier.RANK_SERGEANT));
  Assert.AreEqual(5, FBase.Soldiers.Last.Missions, 'the best one, by score, is the sergeant');
  Assert.AreEqual(TXcomSoldier.RANK_SERGEANT, FBase.Soldiers.Last.Rank);
end;

procedure TTestXcomSoldierPromotions.DovrebbePromuovereUnCapitanoOgniUndiciSoldati;
var
  LPromotions: TXcomSoldierPromotions;
begin
  Enlist(2, TXcomSoldier.RANK_SERGEANT);
  Enlist(9, TXcomSoldier.RANK_SQUADDIE);
  LPromotions := TXcomSoldierPromotions.Create(FGame, False);
  try
    Assert.IsTrue(LPromotions.Handle(FNobody));
  finally
    LPromotions.Free;
  end;
  Assert.AreEqual(1, CountOfRank(TXcomSoldier.RANK_CAPTAIN));
end;

procedure TTestXcomSoldierPromotions.DovrebbePromuovereUnComandanteConTrentaSoldati;
var
  LPromotions: TXcomSoldierPromotions;
begin
  Enlist(1, TXcomSoldier.RANK_COLONEL);
  Enlist(3, TXcomSoldier.RANK_CAPTAIN);
  Enlist(6, TXcomSoldier.RANK_SERGEANT);
  Enlist(20, TXcomSoldier.RANK_SQUADDIE);
  LPromotions := TXcomSoldierPromotions.Create(FGame, False);
  try
    Assert.IsTrue(LPromotions.Handle(FNobody));
  finally
    LPromotions.Free;
  end;
  Assert.AreEqual(1, CountOfRank(TXcomSoldier.RANK_COMMANDER));
  Assert.AreEqual(1, CountOfRank(TXcomSoldier.RANK_COLONEL), 'a captain takes the place of the colonel');
end;

procedure TTestXcomSoldierPromotions.DovrebbeContareIlSoldatoInTrasferimento;
var
  LPromotions: TXcomSoldierPromotions;
  LTransfer: TXcomTransfer;
  LTraveller: TXcomSoldier;
begin
  Enlist(4, TXcomSoldier.RANK_SQUADDIE);
  LTraveller := NewSoldier(TXcomSoldier.RANK_SQUADDIE, 9);
  LTransfer := TXcomTransfer.Create(5);
  LTransfer.Soldier := LTraveller;
  FBase.Transfers.Add(LTransfer);
  LPromotions := TXcomSoldierPromotions.Create(FGame, False);
  try
    Assert.IsTrue(LPromotions.Handle(FNobody));
  finally
    LPromotions.Free;
  end;
  Assert.AreEqual(TXcomSoldier.RANK_SERGEANT, LTraveller.Rank, 'the one on the way has the best score');
end;

procedure TTestXcomSoldierPromotions.DovrebbePromuovereSoloIPartecipantiConLePromozioniSulCampo;
var
  LPromotions: TXcomSoldierPromotions;
  LParticipants: TList<TXcomSoldier>;
begin
  Enlist(5, TXcomSoldier.RANK_SQUADDIE);
  LParticipants := TList<TXcomSoldier>.Create;
  LPromotions := TXcomSoldierPromotions.Create(FGame, True);
  try
    LParticipants.Add(FBase.Soldiers[0]);
    Assert.IsTrue(LPromotions.Handle(LParticipants));
    Assert.AreEqual(TXcomSoldier.RANK_SERGEANT, FBase.Soldiers[0].Rank, 'the only one that was in the mission');
    Assert.AreEqual(TXcomSoldier.RANK_SQUADDIE, FBase.Soldiers[4].Rank);
  finally
    LPromotions.Free;
    LParticipants.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSoldierPromotions);

end.