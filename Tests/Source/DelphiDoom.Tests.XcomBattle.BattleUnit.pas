{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the movement,       }
{  the turn, the healing and the experience of the units of a saved battle      }
{  (BattleUnit), on the soldiers and the aliens of a scenario                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.BattleUnit;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.UnitStats, DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomBattle.Types,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.Directions, DelphiDoom.XcomBattle.UnitPose, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomBattleUnit = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    FAlien: TXcomBattleUnit;
    function Ready: Boolean;
    function Diver: TXcomBattleUnit;
    function Armed(const ASnapTime: Integer; const ASlot: string; const AName: string): TXcomBattleItem;
    procedure ClearHands;
    procedure MakeOut(const AUnit: TXcomBattleUnit);
    procedure TurnTo(const AUnit: TXcomBattleUnit; AFrom, ATo: Integer; AExpectedSteps: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFareLeBolleDelRespiroEPoiSmettere;
    [Test]
    procedure DovrebbeNonFareLeBolleSeLUnitaEFuoriGioco;
    [Test]
    procedure DovrebbeTerminareUnPassoConLaPosizioneDellaDestinazione;
    [Test]
    procedure DovrebbeTerminareUnPassoSenzaLaCache;
    [Test]
    procedure DovrebbeSalireDiUnPianoInOttoFotogrammi;
    [Test]
    procedure DovrebbeGirarsiNelSensoPiuCorto;
    [Test]
    procedure DovrebbeFermarsiSeLaDirezioneEGiaQuella;
    [Test]
    procedure DovrebbeGirareLaTorretta;
    [Test]
    procedure DovrebbeIgnorareUnaDirezioneNonValida;
    [Test]
    procedure DovrebbeForzareLaDirezione;
    [Test]
    procedure DovrebbeDareLeFasiDelPasso;
    [Test]
    procedure DovrebbeDareLAltezzaInPiediEInGinocchio;
    [Test]
    procedure DovrebbeCurareEAlleviare;
    [Test]
    procedure DovrebbeRisponderePerNomeATradurre;
    [Test]
    procedure DovrebbeDareLIndiceDellaMiniMappa;
    [Test]
    procedure DovrebbeRifiutareUnaFormaFuoriDaiDati;
    [Test]
    procedure DovrebbeDareISuoniDiMorteDelSoldato;
    [Test]
    procedure DovrebbeMigliorareLeStatisticheDopoLaMissione;
    [Test]
    procedure DovrebbeNonMigliorareNullaSenzaEsperienza;
    [Test]
    procedure DovrebbeSceglierePerLArmaPiuVeloceODiQuellaInMano;
    [Test]
    procedure DovrebbeRicaricareLArmaInManoConLeMunizioniDelloZaino;
    [Test]
    procedure DovrebbeNonRicaricareSenzaMunizioniCompatibili;
    [Test]
    procedure DovrebbeSalvareERipristinareLaPosa;
    [Test]
    procedure DovrebbeRecuperareITempiELEnergiaAlTurno;
    [Test]
    procedure DovrebbeRicordareLaFucilataFatale;
    [Test]
    procedure DovrebbeRidurreLEsperienzaDiTiro;
    [Test]
    procedure DovrebbeSegnareESpegnereIlColpoSubito;
    [Test]
    procedure DovrebbeVedereSempreIlSoldatoEDegliAltriSoloSeVisibili;
    [Test]
    procedure DovrebbeAlternareIlDannoDelFuoco;
  end;

implementation

function TTestXcomBattleUnit.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomBattleUnit.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if Assigned(FScene) then
  begin
    FSoldier := FScene.FindWalker(FACTION_PLAYER);
    FAlien := FScene.FindWalker(FACTION_HOSTILE);
  end;
end;

procedure TTestXcomBattleUnit.TearDown;
begin
  FreeAndNil(FScene);
end;

function TTestXcomBattleUnit.Diver: TXcomBattleUnit;
var
  LUnit: TXcomBattleUnit;
begin
  Result := nil;
  for LUnit in FScene.Battle.Units do
    if (LUnit.BreathFrame >= 0) and (not LUnit.IsOut) then
      Exit(LUnit);
end;

function TTestXcomBattleUnit.Armed(const ASnapTime: Integer; const ASlot: string; const AName: string)
  : TXcomBattleItem;
var
  LClip: TXcomBattleItem;
begin
  Result := FScene.Give(FScene.MakeRules(Format('{type: %s, battleType: 1, clipSize: -1, tuSnap: %d, ' +
    'compatibleAmmo: [%s_CLIP]}', [AName, ASnapTime, AName])), FSoldier, ASlot);
  LClip := FScene.Give(FScene.MakeRules(Format('{type: %s_CLIP, battleType: 2, clipSize: 10}', [AName])), FSoldier,
    'STR_BELT');
  Result.SetAmmoItem(LClip);
end;

procedure TTestXcomBattleUnit.MakeOut(const AUnit: TXcomBattleUnit);
begin
  // the step of the death makes the unit out of the game
  AUnit.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  FScene.Battlescape.CheckForCasualties(nil, nil);
  FScene.RunStates;
end;

procedure TTestXcomBattleUnit.ClearHands;
begin
  FSoldier.Inventory.Clear;
end;

procedure TTestXcomBattleUnit.TurnTo(const AUnit: TXcomBattleUnit; AFrom, ATo: Integer; AExpectedSteps: Integer);
var
  LSteps: Integer;
begin
  AUnit.LookAt(AFrom, True);
  AUnit.LookAt(ATo);
  LSteps := 0;
  while (AUnit.Status = STATUS_TURNING) and (LSteps < 10) do
  begin
    AUnit.Turn;
    Inc(LSteps);
  end;
  Assert.AreEqual(ATo, AUnit.Direction, Format('from %d to %d', [AFrom, ATo]));
  Assert.AreEqual(AExpectedSteps, LSteps, Format('steps from %d to %d', [AFrom, ATo]));
end;

procedure TTestXcomBattleUnit.DovrebbeFareLeBolleDelRespiroEPoiSmettere;
var
  LUnit: TXcomBattleUnit;
  LCount: Integer;
begin
  if not Ready then
    Exit;
  LUnit := Diver;
  if not Assigned(LUnit) then
  begin
    TTestSkip.Ignore('No unit of the scenario draws bubbles');
    Exit;
  end;
  LUnit.Breathe(100);
  Assert.AreEqual(0, LUnit.BreathFrame, 'a high roll: no bubbles');
  LUnit.Breathe(0);
  Assert.AreEqual(1, LUnit.BreathFrame, 'a low roll: the first frame');
  for LCount := 2 to 16 do
    LUnit.Breathe(0);
  Assert.AreEqual(16, LUnit.BreathFrame);
  LUnit.Breathe(0);
  Assert.AreEqual(0, LUnit.BreathFrame, 'the bubbles end after 17 frames');
end;

procedure TTestXcomBattleUnit.DovrebbeNonFareLeBolleSeLUnitaEFuoriGioco;
var
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LUnit := Diver;
  if not Assigned(LUnit) then
  begin
    TTestSkip.Ignore('No unit of the scenario draws bubbles');
    Exit;
  end;
  MakeOut(LUnit);
  Assert.IsTrue(LUnit.IsOut);
  LUnit.Breathe(0);
  Assert.AreEqual(0, LUnit.BreathFrame);
end;

procedure TTestXcomBattleUnit.DovrebbeTerminareUnPassoConLaPosizioneDellaDestinazione;
var
  LDestination: TXcomPosition;
  LPoints: Integer;
  LSteps: Integer;
begin
  if not Ready then
    Exit;
  LDestination := FSoldier.Position + TXcomPosition.Make(0, 1, 0);
  LPoints := FSoldier.MotionPoints;
  FSoldier.StartWalking(4, LDestination, nil, True);
  Assert.AreEqual(STATUS_WALKING, FSoldier.Status);
  LSteps := 0;
  while (FSoldier.Status = STATUS_WALKING) and (LSteps < 20) do
  begin
    FSoldier.KeepWalking(nil, True);
    Inc(LSteps);
  end;
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
  Assert.IsTrue(FSoldier.Position = LDestination);
  Assert.AreEqual(8, LSteps, 'a straight step takes 8 frames');
  Assert.IsTrue(FSoldier.MotionPoints > LPoints);
end;

procedure TTestXcomBattleUnit.DovrebbeTerminareUnPassoSenzaLaCache;
var
  LDestination: TXcomPosition;
begin
  if not Ready then
    Exit;
  LDestination := FSoldier.Position + TXcomPosition.Make(1, 0, 0);
  FSoldier.StartWalking(2, LDestination, nil, False);
  FSoldier.KeepWalking(nil, False);
  FSoldier.KeepWalking(nil, False);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status, 'no animation: two frames');
  Assert.IsTrue(FSoldier.Position = LDestination);
end;

procedure TTestXcomBattleUnit.DovrebbeSalireDiUnPianoInOttoFotogrammi;
var
  LSteps: Integer;
begin
  if not Ready then
    Exit;
  FSoldier.StartWalking(DIR_UP, FSoldier.Position + TXcomPosition.Make(0, 0, 1), nil, True);
  Assert.AreEqual(STATUS_FLYING, FSoldier.Status);
  LSteps := 0;
  while (FSoldier.Status = STATUS_FLYING) and (LSteps < 20) do
  begin
    FSoldier.KeepWalking(nil, True);
    Inc(LSteps);
  end;
  Assert.AreEqual(8, LSteps);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
end;

procedure TTestXcomBattleUnit.DovrebbeGirarsiNelSensoPiuCorto;
begin
  if not Ready then
    Exit;
  FSoldier.SetTimeUnits(60);
  TurnTo(FSoldier, 0, 3, 3);
  TurnTo(FSoldier, 0, 6, 2);
  TurnTo(FSoldier, 5, 1, 4);
  TurnTo(FSoldier, 6, 4, 2);
  TurnTo(FSoldier, 1, 7, 2);
end;

procedure TTestXcomBattleUnit.DovrebbeFermarsiSeLaDirezioneEGiaQuella;
begin
  if not Ready then
    Exit;
  FSoldier.LookAt(2, True);
  FSoldier.LookAt(2);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status, 'already looking that way');
  FSoldier.Turn;
  Assert.AreEqual(2, FSoldier.Direction);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
end;

procedure TTestXcomBattleUnit.DovrebbeGirareLaTorretta;
var
  LSteps: Integer;
  LBefore: Integer;
begin
  if not Ready then
    Exit;
  FSoldier.TurretType := 1;
  FSoldier.LookAt(FSoldier.Position + TXcomPosition.Make(5, 0, 0), True);
  LSteps := 0;
  while (FSoldier.Status = STATUS_TURNING) and (LSteps < 10) do
  begin
    FSoldier.Turn(True);
    Inc(LSteps);
  end;
  Assert.AreEqual(2, FSoldier.TurretDirection, 'the turret points east');
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
  // a turn of the body takes the turret along
  LBefore := FSoldier.TurretDirection;
  FSoldier.LookAt(2, True);
  FSoldier.LookAt(5);
  FSoldier.Turn;
  Assert.AreEqual(3, FSoldier.Direction);
  Assert.AreEqual(LBefore + 1, FSoldier.TurretDirection);
end;

procedure TTestXcomBattleUnit.DovrebbeIgnorareUnaDirezioneNonValida;
begin
  if not Ready then
    Exit;
  FSoldier.LookAt(3, True);
  FSoldier.LookAt(9);
  FSoldier.LookAt(-1);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
  Assert.AreEqual(3, FSoldier.Direction);
end;

procedure TTestXcomBattleUnit.DovrebbeForzareLaDirezione;
begin
  if not Ready then
    Exit;
  FSoldier.LookAt(5, True);
  Assert.AreEqual(5, FSoldier.Direction);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
end;

procedure TTestXcomBattleUnit.DovrebbeDareLeFasiDelPasso;
begin
  if not Ready then
    Exit;
  FSoldier.StartWalking(1, FSoldier.Position + TXcomPosition.Make(1, -1, 0), nil, True);
  Assert.AreEqual(0, FSoldier.WalkingPhase);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  Assert.AreEqual(2, FSoldier.WalkingPhase);
  Assert.AreEqual(0, FSoldier.DiagonalWalkingPhase);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  FSoldier.KeepWalking(nil, True);
  Assert.AreEqual(2, FSoldier.WalkingPhase);
  Assert.AreEqual(8, FSoldier.DiagonalWalkingPhase);
end;

procedure TTestXcomBattleUnit.DovrebbeDareLAltezzaInPiediEInGinocchio;
begin
  if not Ready then
    Exit;
  FSoldier.Kneel(False);
  Assert.AreEqual(FSoldier.StandHeight, FSoldier.GetHeight);
  FSoldier.Kneel(True);
  Assert.AreEqual(FSoldier.KneelHeight, FSoldier.GetHeight);
end;

procedure TTestXcomBattleUnit.DovrebbeCurareEAlleviare;
var
  LHealth: Integer;
  LMorale: Integer;
begin
  if not Ready then
    Exit;
  // no wound on that part: nothing changes
  LHealth := FSoldier.Health;
  FSoldier.Heal(0, 1, 5);
  Assert.AreEqual(LHealth, FSoldier.Health);
  FSoldier.Heal(9, 1, 5);
  Assert.AreEqual(LHealth, FSoldier.Health);
  // lost health restored as morale by the painkillers
  FSoldier.Damage(TXcomPosition.Make(0, 0, 0), 10, TXcomRuleItem.DT_IN, True);
  LHealth := FSoldier.Stats.Health - FSoldier.Health;
  Assert.IsTrue(LHealth > 0, 'some health was lost');
  FSoldier.MoraleChange(-50);
  LMorale := FSoldier.Morale;
  FSoldier.PainKillers;
  Assert.IsTrue(FSoldier.Morale >= LMorale);
  FSoldier.PainKillers;
  // the stimulant caps the energy at the stamina
  FSoldier.Stimulant(1000, 0);
  Assert.AreEqual(FSoldier.Stats.Stamina, FSoldier.Energy);
end;

procedure TTestXcomBattleUnit.DovrebbeRisponderePerNomeATradurre;
var
  LTranslate: TFunc<string, string>;
begin
  if not Ready then
    Exit;
  LTranslate := function(AText: string): string
    begin
      Result := '<' + AText + '>';
    end;
  Assert.AreEqual(FSoldier.DisplayName(nil), FSoldier.DisplayName(LTranslate), 'a soldier keeps its name');
  Assert.IsTrue(FAlien.DisplayName(LTranslate).StartsWith('<'), 'an alien is translated');
  Assert.IsTrue(FAlien.DisplayName(LTranslate, True).EndsWith(' ' + IntToStr(FAlien.Id)), 'the id for the debug');
end;

procedure TTestXcomBattleUnit.DovrebbeDareLIndiceDellaMiniMappa;
begin
  if not Ready then
    Exit;
  Assert.AreEqual(0, FSoldier.GetMiniMapSpriteIndex);
  Assert.AreEqual(3, FAlien.GetMiniMapSpriteIndex);
  MakeOut(FAlien);
  Assert.AreEqual(9, FAlien.GetMiniMapSpriteIndex, 'out of the game');
end;

procedure TTestXcomBattleUnit.DovrebbeRifiutareUnaFormaFuoriDaiDati;
begin
  if not Ready then
    Exit;
  Assert.WillRaise(
    procedure
    begin
      FSoldier.GetLoftemps(-1);
    end, EXcomBattleException);
  Assert.WillRaise(
    procedure
    begin
      FSoldier.GetLoftemps(1000);
    end, EXcomBattleException);
  Assert.IsTrue(FSoldier.GetLoftemps(0) >= 0);
end;

procedure TTestXcomBattleUnit.DovrebbeDareISuoniDiMorteDelSoldato;
begin
  if not Ready then
    Exit;
  if FSoldier.Gender = GENDER_MALE then
    Assert.AreEqual(Length(FSoldier.GeoscapeSoldier.Rules.DeathSoundMale), Length(FSoldier.DeathSounds))
  else
    Assert.AreEqual(Length(FSoldier.GeoscapeSoldier.Rules.DeathSoundFemale), Length(FSoldier.DeathSounds));
end;

procedure TTestXcomBattleUnit.DovrebbeMigliorareLeStatisticheDopoLaMissione;
var
  LDiff: TXcomUnitStats;
  LBefore: TXcomUnitStats;
  LImproved: Boolean;
  LIndex: Integer;
begin
  if not Ready then
    Exit;
  Assert.IsNotNull(FSoldier.GeoscapeSoldier);
  for LIndex := 1 to 12 do
  begin
    FSoldier.AddFiringExp;
    FSoldier.AddReactionExp;
    FSoldier.AddThrowingExp;
    FSoldier.AddPsiSkillExp;
    FSoldier.AddPsiStrengthExp;
    FSoldier.AddMeleeExp;
  end;
  FillChar(LDiff, SizeOf(LDiff), 0);
  LBefore := FSoldier.GeoscapeSoldier.CurrentStats;
  LImproved := FSoldier.PostMissionProcedures(FSoldier.GeoscapeSoldier, LDiff);
  Assert.IsTrue(LImproved);
  Assert.IsTrue(FSoldier.GeoscapeSoldier.CurrentStats.Firing >= LBefore.Firing);
  Assert.AreEqual(FSoldier.GeoscapeSoldier.CurrentStats.Firing - LBefore.Firing, LDiff.Firing);
  Assert.AreEqual(12, FSoldier.ExpMelee);
end;

procedure TTestXcomBattleUnit.DovrebbeNonMigliorareNullaSenzaEsperienza;
var
  LDiff: TXcomUnitStats;
begin
  if not Ready then
    Exit;
  FillChar(LDiff, SizeOf(LDiff), 0);
  Assert.IsFalse(FSoldier.PostMissionProcedures(FSoldier.GeoscapeSoldier, LDiff));
  Assert.IsFalse(FSoldier.PostMissionProcedures(nil, LDiff), 'an alien has no soldier to improve');
end;

procedure TTestXcomBattleUnit.DovrebbeSceglierePerLArmaPiuVeloceODiQuellaInMano;
var
  LRight: TXcomBattleItem;
  LLeft: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  ClearHands;
  Assert.IsNull(FSoldier.GetMainHandWeapon, 'no weapon');
  LRight := Armed(40, 'STR_RIGHT_HAND', 'T_SLOW');
  Assert.AreSame(LRight, FSoldier.GetMainHandWeapon, 'only the right one');
  LLeft := Armed(20, 'STR_LEFT_HAND', 'T_FAST');
  Assert.AreSame(LLeft, FSoldier.GetMainHandWeapon(True), 'the quickest one');
  Assert.AreSame(FSoldier.GetItem(FSoldier.GetActiveHand), FSoldier.GetMainHandWeapon(False), 'the one in hand');
  ClearHands;
  LLeft := Armed(20, 'STR_LEFT_HAND', 'T_ONLYLEFT');
  Assert.AreSame(LLeft, FSoldier.GetMainHandWeapon, 'only the left one');
end;

procedure TTestXcomBattleUnit.DovrebbeRicaricareLArmaInManoConLeMunizioniDelloZaino;
var
  LWeapon: TXcomBattleItem;
  LClip: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  ClearHands;
  LWeapon := Armed(30, 'STR_RIGHT_HAND', 'T_RIFLE');
  LClip := LWeapon.AmmoItem;
  LWeapon.SetAmmoItem(nil);
  FSoldier.SetTimeUnits(60);
  Assert.IsTrue(FSoldier.CheckAmmo);
  Assert.AreSame(LClip, LWeapon.AmmoItem);
  Assert.AreEqual(45, FSoldier.TimeUnits, 'fifteen time units to reload');
end;

procedure TTestXcomBattleUnit.DovrebbeNonRicaricareSenzaMunizioniCompatibili;
var
  LWeapon: TXcomBattleItem;
  LClip: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  ClearHands;
  LWeapon := Armed(30, 'STR_RIGHT_HAND', 'T_RIFLE');
  LClip := LWeapon.AmmoItem;
  LWeapon.SetAmmoItem(nil);
  FSoldier.SetTimeUnits(10);
  Assert.IsFalse(FSoldier.CheckAmmo, 'no time to reload');
  FSoldier.SetTimeUnits(60);
  FSoldier.Inventory.Remove(LClip);
  Assert.IsFalse(FSoldier.CheckAmmo, 'no clip at all');
  Assert.IsNull(LWeapon.AmmoItem);
end;

procedure TTestXcomBattleUnit.DovrebbeSalvareERipristinareLaPosa;
var
  LPose: TXcomUnitPose;
  LOther: TXcomUnitPose;
begin
  if not Ready then
    Exit;
  FSoldier.LookAt(3, True);
  LPose := FSoldier.Pose;
  Assert.IsTrue(LPose.SameAs(FSoldier.Pose));
  FSoldier.LookAt(6, True);
  FSoldier.Kneel(True);
  FSoldier.SetTimeUnits(1);
  LOther := FSoldier.Pose;
  Assert.IsFalse(LPose.SameAs(LOther), 'the unit moved on');
  FSoldier.RestorePose(LPose);
  Assert.IsTrue(LPose.SameAs(FSoldier.Pose), 'the pose is back');
  Assert.AreEqual(3, FSoldier.Direction);
  Assert.AreEqual(STATUS_STANDING, FSoldier.Status);
end;

procedure TTestXcomBattleUnit.DovrebbeRecuperareITempiELEnergiaAlTurno;
begin
  if not Ready then
    Exit;
  FSoldier.SetTimeUnits(0);
  FSoldier.RecoverTimeUnits;
  Assert.AreEqual(FSoldier.FreshTimeUnits, FSoldier.TimeUnits);
  FAlien.SetTimeUnits(0);
  FAlien.RecoverTimeUnits;
  Assert.IsTrue(FAlien.TimeUnits > 0);
  Assert.IsTrue(FAlien.Energy <= FAlien.Stats.Stamina);
end;

procedure TTestXcomBattleUnit.DovrebbeRicordareLaFucilataFatale;
begin
  if not Ready then
    Exit;
  FAlien.SetFatalShotInfo(2, 4);
  Assert.AreEqual(2, FAlien.FatalShotSide);
  Assert.AreEqual(4, FAlien.FatalShotBodyPart);
end;

procedure TTestXcomBattleUnit.DovrebbeRidurreLEsperienzaDiTiro;
begin
  if not Ready then
    Exit;
  FSoldier.AddFiringExp;
  FSoldier.AddFiringExp;
  FSoldier.AddFiringExp;
  Assert.AreEqual(3, FSoldier.FiringXp);
  FSoldier.NerfFiringXp(1);
  Assert.AreEqual(1, FSoldier.FiringXp);
end;

procedure TTestXcomBattleUnit.DovrebbeSegnareESpegnereIlColpoSubito;
begin
  if not Ready then
    Exit;
  FAlien.Damage(TXcomPosition.Make(0, 0, 0), 5, TXcomRuleItem.DT_IN, True);
  Assert.IsTrue(FAlien.HitState);
  FAlien.ResetHitState;
  Assert.IsFalse(FAlien.HitState);
end;

procedure TTestXcomBattleUnit.DovrebbeVedereSempreIlSoldatoEDegliAltriSoloSeVisibili;
begin
  if not Ready then
    Exit;
  FSoldier.Visible := False;
  Assert.IsTrue(FSoldier.GetVisible, 'the soldiers of the player are always seen');
  FAlien.Visible := False;
  Assert.IsFalse(FAlien.GetVisible);
  FAlien.Visible := True;
  Assert.IsTrue(FAlien.GetVisible);
end;

procedure TTestXcomBattleUnit.DovrebbeAlternareIlDannoDelFuoco;
begin
  if not Ready then
    Exit;
  Assert.IsFalse(FSoldier.TookFireDamage);
  FSoldier.ToggleFireDamage;
  Assert.IsTrue(FSoldier.TookFireDamage);
  FSoldier.ToggleFireDamage;
  Assert.IsFalse(FSoldier.TookFireDamage);
end;

end.
