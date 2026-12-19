{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the drawing of a unit of the battlescape          }
{  (TXcomUnitSprite, TXcomUnitSpriteUfo, TXcomUnitSpriteBase) on units made     }
{  by hand: no game data needed. Every frame of the sets has one pixel (or is   }
{  solid) with a color that tells which frame it is, so the tests can say       }
{  which frame was drawn, where, and which was drawn last                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.UnitSprite;

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf,
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Random, DelphiDoom.XcomMod.Armor, DelphiDoom.XcomMod.RuleItem,
  DelphiDoom.XcomMod.RuleInventory, DelphiDoom.XcomMod.RuleUnit, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.RulesetSettings, DelphiDoom.XcomMod.UnitStats, DelphiDoom.XcomMod.Types,
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomBattle.Types,
  DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Context, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Services.Intf, DelphiDoom.XcomBattlescape.UnitSprite;

type
  /// <summary>The set a frame belongs to: the unit, the objects of the right hand, those of the left hand</summary>
  TSpriteKind = (skUnit, skRight, skLeft);

  [TestFixture]
  [Category('xcom-battlescape')]
  TTestXcomUnitSprite = class
  strict private
    FArmors: TObjectList<TXcomArmor>;
    FRules: TObjectList<TXcomRuleItem>;
    FUnitRules: TObjectList<TXcomRuleUnit>;
    FInventories: TObjectList<TXcomRuleInventory>;
    FUnits: TObjectList<TXcomBattleUnit>;
    FItems: TObjectList<TXcomBattleItem>;
    FOffsets: TXcomModOffsets;
    FTarget: TXcomSurface;
    FUnitSet: TXcomSurfaceSet;
    FRightSet: TXcomSurfaceSet;
    FLeftSet: TXcomSurfaceSet;
    FSprite: TXcomUnitSprite;
    FUnit: TXcomBattleUnit;
    FNextItemId: Integer;
    FHelmet: Boolean;
    FPart: Integer;
    FAnimation: Integer;
    FWalk: Integer;
    FFall: Integer;
    FSolid: Boolean;
    function Yaml(const AText: string): IYamlNode;
    function ColorOf(AKind: TSpriteKind; AIndex: Integer): Byte;
    procedure BuildSets;
    /// <summary>A unit of the drawing routine, state given as YAML ({status: 1, direction: 2, ...})</summary>
    procedure Build(ARoutine: Integer; const AState: string; AMovementType: Integer = 0; AStandHeight: Integer = 22;
      AForcedTorso: Integer = 0);
    function MakeRules(const AText: string): TXcomRuleItem;
    /// <summary>An object in a hand of the unit; gives the rules so that a test can read the hand sprite</summary>
    function Give(const ASlot: string; ATwoHanded: Boolean; AHandSprite: Integer; AFixed: Boolean = False)
      : TXcomRuleItem;
    procedure DrawNow;
    /// <summary>The frame AIndex is on the target, its pixel moved by (ADx, ADy) from its place in the frame</summary>
    procedure ExpectFrame(AKind: TSpriteKind; AIndex, ADx, ADy: Integer);
    /// <summary>With solid frames: the last frame drawn on the middle of the target</summary>
    procedure ExpectLast(AKind: TSpriteKind; AIndex: Integer);
    function Painted: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    // routine 0 and the ones that share it (soldiers, muton, aquanauts)
    [Test]
    procedure IlSoldatoFermoDovrebbeAvereBustoGambeEBraccia;
    [Test]
    procedure IlSoldatoInGinocchioDovrebbeAbbassareIlBustoELeBraccia;
    [Test]
    procedure IlSoldatoCheVolaDovrebbeAvereLeGambeDelVolo;
    [Test]
    procedure IlSoldatoCheCamminaDovrebbeMuovereIlBustoSuEGiu;
    [Test]
    procedure IlSoldatoCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
    [Test]
    procedure UnUnitaFuoriGiocoNonDovrebbeEssereDisegnata;
    [Test]
    procedure UnArmaAUnaManoDestraDovrebbeCambiareIlBraccio;
    [Test]
    procedure UnArmaADueManiDovrebbeUsareEntrambeLeBraccia;
    [Test]
    procedure UnArmaADueManiInMiraDovrebbeEssereSpostataEdAlzareIlBraccio;
    [Test]
    procedure UnOggettoNellaManoSinistraDovrebbeEssereSpostato;
    [Test]
    procedure UnArmaADueManiNellaManoSinistraDovrebbeLasciareIlBraccioDestroLungo;
    [Test]
    procedure UnArmaADueManiSinistraInMiraDovrebbeEssereSpostata;
    [Test]
    procedure DueArmiADueManiDovrebberoLasciareQuellaDellaManoAttiva;
    [Test]
    procedure UnArmaADueManiDestraDovrebbeSpegnereLaManoSinistraSeNonSiMira;
    [Test]
    procedure CamminandoConUnArmaADueManiLeBracciaDovrebberoSeguireIlBusto;
    [Test]
    procedure CamminandoConUnOggettoNellaManoSinistraDovrebbeSeguireIlBusto;
    [Test]
    procedure UnaUnitaPiuBassaDovrebbeDisegnareGliOggettiPiuInBasso;
    [Test]
    procedure UnOggettoDiArmaFissaNonDovrebbeEssereDisegnato;
    [Test]
    procedure IMutoniDovrebberoAvereOffsetDiversiPerLeArmi;
    [Test]
    procedure IlMutoneCheCamminaDovrebbeAbbassareIlBraccioSinistroDiSpalle;
    [Test]
    procedure IlMutoneCheCamminaDiFiancoDovrebbeCorreggereIlBraccioDestro;
    [Test]
    procedure IMutoniConArmiNelleManiDovrebberoUsareLeBraccia;
    [Test]
    procedure UnAcquanautaConElmoDovrebbeAvereIlBustoDellArmaturaMagnetica;
    [Test]
    procedure UnAcquanautaSenzaElmoDovrebbeAvereIlBustoDiTerra;
    [Test]
    procedure UnAcquanautaCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
    [Test]
    procedure UnAcquanautaInGinocchioDovrebbeAbbassareDiPiuIlBusto;
    [Test]
    procedure UnAcquanautaConOggettiInGinocchioDovrebbeAbbassareGliOggetti;
    [Test]
    procedure LeAltreRoutineSimiliDovrebberoAvereIPassiLoroProprii;
    [Test]
    [TestCase('Direzione 0', '0,6')]
    [TestCase('Direzione 1', '1,6')]
    [TestCase('Direzione 2', '2,6')]
    [TestCase('Direzione 3', '3,6')]
    [TestCase('Direzione 4', '4,4')]
    [TestCase('Direzione 5', '5,4')]
    [TestCase('Direzione 6', '6,4')]
    [TestCase('Direzione 7', '7,7')]
    procedure IlSoldatoDovrebbeDisegnarePerUltimaLaPartePiuVicinaAlLettore(ADirection, AExpected: Integer);
    // routine 4, 17 and 18 (civilians, one sprite per direction)
    [Test]
    procedure UnCivileFermoDovrebbeAvereUnSoloSprite;
    [Test]
    procedure UnCivileCheCamminaDovrebbeAvereLaSequenzaDelPasso;
    [Test]
    procedure IDueSetDeiCiviliDovrebberoAvereFotogrammiDiversi;
    [Test]
    procedure UnCivileCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
    [Test]
    procedure IlCivileDovrebbeTenereGliOggettiInMano;
    [Test]
    procedure IlCivileConUnOggettoADueManiInMiraDovrebbeSpostarlo;
    [Test]
    procedure IlCivileConDueArmiADueManiDovrebbeUsareQuellaDellaManoAttiva;
    [Test]
    procedure IlCivileConOggettoNellaManoSinistraDovrebbeSpostarlo;
    [Test]
    procedure IlCivileConOggettoADueManiSinistroInMiraDovrebbeSpostarlo;
    [Test]
    [TestCase('Direzione 0', '0')]
    [TestCase('Direzione 1', '1')]
    [TestCase('Direzione 2', '2')]
    [TestCase('Direzione 3', '3')]
    [TestCase('Direzione 4', '4')]
    [TestCase('Direzione 5', '5')]
    [TestCase('Direzione 6', '6')]
    [TestCase('Direzione 7', '7')]
    procedure IlCivileDovrebbeDisegnareLoSpriteInOgniDirezione(ADirection: Integer);
    [Test]
    procedure UnCivileFuoriGiocoNonDovrebbeEssereDisegnato;
    // routines 11, 12, 16, 19, 20, 21 (vehicles and aliens of TFTD)
    [Test]
    procedure UnVeicoloDovrebbeDisegnareLaParteELaTorretta;
    [Test]
    procedure UnVeicoloSenzaTorrettaONonDietroUnSoffittoNonDovrebbeAvereLaTorretta;
    [Test]
    procedure UnVeicoloCheVolaDovrebbeUsareLeAnimazioniDelVolo;
    [Test]
    procedure LaTorrettaDiUnVeicoloDovrebbeStareSopraOSottoSecondoLaParte;
    [Test]
    procedure UnVeicoloFuoriGiocoNonDovrebbeEssereDisegnato;
    [Test]
    procedure UnaUnitaDiPiuPartiDovrebbeAvereUnFotogrammaPerParteEAnimazione;
    [Test]
    procedure UnBiodroneCheCollassaDovrebbeAvereIFotogrammiDellaMorte;
    [Test]
    procedure UnaUnitaDellaRoutine19DovrebbeAvereStatoPassoEMorte;
    [Test]
    procedure UnaUnitaDellaRoutine20DovrebbeAvereLeParti;
    [Test]
    procedure UnaUnitaDellaRoutine21DovrebbeAvereLeParti;
    // routines of UFO (TXcomUnitSpriteUfo)
    [Test]
    procedure UnFloaterFermoDovrebbeAvereBustoEBraccia;
    [Test]
    procedure UnFloaterCheCamminaDovrebbeAvereUnPassoDaCinqueFotogrammi;
    [Test]
    procedure UnFloaterCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
    [Test]
    procedure UnFloaterConUnaArmaADueManiDovrebbeUsareLeBraccia;
    [Test]
    procedure UnFloaterConUnaArmaAUnaManoDovrebbeUsareIlBraccioDestroAUnaMano;
    [Test]
    procedure UnFloaterInMiraDovrebbeSpostareLArma;
    [Test]
    procedure UnFloaterConOggettiNellaManoSinistraDovrebbeSpostarli;
    [Test]
    procedure UnFloaterCheCamminaConOggettoSinistroDovrebbeSeguireIlPasso;
    [Test]
    [TestCase('Direzione 0', '0,0')]
    [TestCase('Direzione 1', '1,0')]
    [TestCase('Direzione 2', '2,0')]
    [TestCase('Direzione 3', '3,0')]
    [TestCase('Direzione 4', '4,0')]
    [TestCase('Direzione 5', '5,8')]
    [TestCase('Direzione 6', '6,8')]
    [TestCase('Direzione 7', '7,16')]
    procedure UnFloaterDovrebbeDisegnarePerUltimaLaParteGiusta(ADirection, AExpectedBase: Integer);
    [Test]
    procedure UnCarroDovrebbeDisegnareLaParteELaTorretta;
    [Test]
    procedure UnCarroCheVolaDovrebbeAvereLaPropulsioneELaTorrettaSpostata;
    [Test]
    procedure UnCarroSenzaTorrettaONellaParteSbagliataNonDovrebbeAvereLaTorretta;
    [Test]
    procedure UnCyberdiscDovrebbeAvereLaPropulsioneSottoIlCorpo;
    [Test]
    procedure UnAllucinoideDovrebbeAvereLAnimazioneSopraIlCorpo;
    [Test]
    procedure UnSectopodDovrebbeCambiareFotogrammaCamminando;
    [Test]
    procedure UnSerpenteDovrebbeAvereLeGambeDelPasso;
    [Test]
    procedure UnSerpenteConUnaArmaAUnaManoDovrebbeTenerlaAlLivelloDelCorpo;
    [Test]
    procedure UnSerpenteConUnaArmaADueManiDovrebbeUsareLeBraccia;
    [Test]
    procedure UnSerpenteInMiraDovrebbeSpostareLArma;
    [Test]
    procedure UnSerpenteConOggettiNellaManoSinistraDovrebbeSpostarli;
    [Test]
    procedure UnSerpenteCheCamminaConLaManoSinistraDovrebbeSeguireIlPasso;
    [Test]
    procedure UnSerpenteCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
    [Test]
    [TestCase('Direzione 0', '0')]
    [TestCase('Direzione 3', '3')]
    [TestCase('Direzione 5', '5')]
    procedure UnChryssalidDovrebbeDisegnareLeParti(ADirection: Integer);
    [Test]
    procedure UnChryssalidCheCamminaDovrebbeAvereIFotogrammiDelPasso;
    [Test]
    procedure UnSilacoidDovrebbePulsareEAvereIlFotogrammaDiMiraEDiMorte;
    [Test]
    procedure UnCelatidDovrebbeAnimareEAvereIlFotogrammaDiMorte;
    // the shared parts
    [Test]
    procedure IColoriDellUnitaDovrebberoSostituireIGruppiDiColori;
    [Test]
    procedure UnaRoutineNonPortataDovrebbeSollevareUnaEccezione;
    [Test]
    procedure LaFaseDelPassoDovrebbeEssereQuellaDataEntroLaDisegno;
  end;

implementation

const
  OX = 16;
  UNIT_FRAMES = 320;
  PIXEL_Y = 10;
  RIGHT_ITEM_SPRITE = 20;
  LEFT_ITEM_SPRITE = 5;

type
  /// <summary>The sizes of the shared sets that the rules of the tests ask for</summary>
  TSpriteSharedResources = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

function TSpriteSharedResources.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TSpriteSharedResources.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

{ TTestXcomUnitSprite }

function TTestXcomUnitSprite.Yaml(const AText: string): IYamlNode;
begin
  Result := TYamlFactory.CreateParser.Load(YamlStringToText(AText));
end;

function TTestXcomUnitSprite.ColorOf(AKind: TSpriteKind; AIndex: Integer): Byte;
begin
  case AKind of
    skUnit: Result := 1 + AIndex mod 100;
    skRight: Result := 101 + AIndex mod 50;
  else
    Result := 151 + AIndex mod 50;
  end;
end;

procedure TTestXcomUnitSprite.BuildSets;
var
  LFrame: TXcomSurface;

  procedure Fill(const ASet: TXcomSurfaceSet; AKind: TSpriteKind);
  var
    LItem: Integer;
  begin
    for LItem := 0 to UNIT_FRAMES - 1 do
    begin
      LFrame := ASet.AddFrame(LItem);
      if FSolid then
        LFrame.Clear(ColorOf(AKind, LItem))
      else
        // one pixel whose place and color tell the frame
        LFrame.SetPixel(LItem mod 32, PIXEL_Y + LItem div 32, ColorOf(AKind, LItem));
    end;
  end;

begin
  FreeAndNil(FUnitSet);
  FreeAndNil(FRightSet);
  FreeAndNil(FLeftSet);
  FUnitSet := TXcomSurfaceSet.Create(32, 40);
  FRightSet := TXcomSurfaceSet.Create(32, 40);
  FLeftSet := TXcomSurfaceSet.Create(32, 40);
  Fill(FUnitSet, skUnit);
  Fill(FRightSet, skRight);
  Fill(FLeftSet, skLeft);
end;

procedure TTestXcomUnitSprite.Setup;
begin
  FArmors := TObjectList<TXcomArmor>.Create(True);
  FRules := TObjectList<TXcomRuleItem>.Create(True);
  FUnitRules := TObjectList<TXcomRuleUnit>.Create(True);
  FInventories := TObjectList<TXcomRuleInventory>.Create(True);
  FUnits := TObjectList<TXcomBattleUnit>.Create(True);
  FItems := TObjectList<TXcomBattleItem>.Create(True);
  FOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TSpriteSharedResources.Create);
  FTarget := TXcomSurface.Create(64, 40);
  FNextItemId := 1;
  FHelmet := False;
  FPart := 0;
  FAnimation := 0;
  FWalk := 0;
  FFall := 0;
  FSolid := False;
  FSprite := nil;
  FUnit := nil;
end;

procedure TTestXcomUnitSprite.TearDown;
begin
  FreeAndNil(FSprite);
  FreeAndNil(FTarget);
  FreeAndNil(FUnitSet);
  FreeAndNil(FRightSet);
  FreeAndNil(FLeftSet);
  FreeAndNil(FUnits);
  FreeAndNil(FItems);
  FreeAndNil(FInventories);
  FreeAndNil(FRules);
  FreeAndNil(FUnitRules);
  FreeAndNil(FArmors);
  FreeAndNil(FOffsets);
end;

procedure TTestXcomUnitSprite.Build(ARoutine: Integer; const AState: string; AMovementType, AStandHeight,
  AForcedTorso: Integer);
var
  LArmor: TXcomArmor;
  LRules: TXcomRuleUnit;
  LAdjustment: TXcomStatAdjustment;
  LContext: IXcomBattleContext;
  LIndex: Integer;
begin
  LArmor := TXcomArmor.Create('STR_TEST_ARMOR');
  LArmor.Load(Yaml(Format('{type: A, frontArmor: 20, sideArmor: 15, rearArmor: 10, underArmor: 5, size: 1, ' +
    'weight: 10, deathFrames: 8, drawingRoutine: %d, movementType: %d, forcedTorso: %d, loftempsSet: [1], ' +
    'damageModifier: [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, ' +
    '1.0, 1.0], stats: {tu: 0}}', [ARoutine, AMovementType, AForcedTorso])));
  FArmors.Add(LArmor);
  LRules := TXcomRuleUnit.Create('STR_TEST_UNIT');
  LRules.Load(Yaml(Format('{type: U, race: STR_RACE, rank: STR_LIVE_SOLDIER, standHeight: %d, kneelHeight: 14, ' +
    'floatHeight: 0, value: 5, energyRecovery: 12, stats: {tu: 50, stamina: 60, health: 40, bravery: 30, ' +
    'reactions: 55, firing: 60, throwing: 50, strength: 30, psiStrength: 0, psiSkill: 0, melee: 40}}',
    [AStandHeight])), FOffsets);
  FUnitRules.Add(LRules);
  FillChar(LAdjustment, SizeOf(LAdjustment), 0);
  LAdjustment.AimAndArmorMultiplier := 1.0;
  LContext := TXcomBattleContext.Create(TXcomRandom.Create(1));
  FUnit := TXcomBattleUnit.Create(LContext, LRules, FACTION_PLAYER, 1, LArmor, LAdjustment, 0);
  FUnits.Add(FUnit);
  FUnit.Load(Yaml(AState));
  // the death animation advances from the first frame, as the game does
  for LIndex := 1 to FFall do
    FUnit.KeepFalling;
end;

function TTestXcomUnitSprite.MakeRules(const AText: string): TXcomRuleItem;
var
  LNode: IYamlNode;
begin
  LNode := Yaml(AText);
  Result := TXcomRuleItem.Create(YamlTextToString(LNode.Find(YamlStringToText('type')).AsString));
  Result.Load(LNode, FOffsets, 1);
  FRules.Add(Result);
end;

function TTestXcomUnitSprite.Give(const ASlot: string; ATwoHanded: Boolean; AHandSprite: Integer; AFixed: Boolean)
  : TXcomRuleItem;
var
  LItem: TXcomBattleItem;
  LSlot: TXcomRuleInventory;
  LNode: IYamlNode;
begin
  Result := MakeRules(Format('{type: ITEM_%d, battleType: 1, clipSize: -1, twoHanded: %s, ' +
    'fixedWeapon: %s, handSprite: %d}',
    [FNextItemId, LowerCase(BoolToStr(ATwoHanded, True)), LowerCase(BoolToStr(AFixed, True)), AHandSprite]));
  LNode := Yaml(Format('{id: %s, type: 1}', [ASlot]));
  LSlot := TXcomRuleInventory.Create(ASlot);
  LSlot.Load(LNode, 1);
  FInventories.Add(LSlot);
  LItem := TXcomBattleItem.Create(Result, FNextItemId);
  FItems.Add(LItem);
  LItem.MoveToOwner(FUnit);
  LItem.Slot := LSlot;
end;

procedure TTestXcomUnitSprite.DrawNow;
begin
  BuildSets;
  FTarget.Clear(0);
  FreeAndNil(FSprite);
  FSprite := TXcomUnitSprite.Create(FHelmet);
  FSprite.SetBattleUnit(FUnit, FPart);
  FSprite.SetSurfaces(FUnitSet, FRightSet, FLeftSet);
  FSprite.SetAnimationFrame(FAnimation);
  FSprite.SetWalkingPhase(FWalk);
  FSprite.Draw(FTarget);
end;

procedure TTestXcomUnitSprite.ExpectFrame(AKind: TSpriteKind; AIndex, ADx, ADy: Integer);
begin
  Assert.AreEqual(Integer(ColorOf(AKind, AIndex)),
    Integer(FTarget.GetPixel(AIndex mod 32 + ADx, PIXEL_Y + AIndex div 32 + ADy)),
    Format('frame %d of the set %d should be drawn at (%d, %d)', [AIndex, Ord(AKind), ADx, ADy]));
end;

procedure TTestXcomUnitSprite.ExpectLast(AKind: TSpriteKind; AIndex: Integer);
begin
  Assert.AreEqual(Integer(ColorOf(AKind, AIndex)), Integer(FTarget.GetPixel(32, 25)),
    Format('the last frame drawn should be %d of the set %d', [AIndex, Ord(AKind)]));
end;

function TTestXcomUnitSprite.Painted: Integer;
var
  LX: Integer;
  LY: Integer;
begin
  Result := 0;
  for LY := 0 to FTarget.Height - 1 do
    for LX := 0 to FTarget.Width - 1 do
      if FTarget.GetPixel(LX, LY) <> 0 then
        Inc(Result);
end;

{ routine 0 }

procedure TTestXcomUnitSprite.IlSoldatoFermoDovrebbeAvereBustoGambeEBraccia;
begin
  Build(0, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 34, OX, 0);
  ExpectFrame(skUnit, 18, OX, 0);
  ExpectFrame(skUnit, 2, OX, 0);
  ExpectFrame(skUnit, 10, OX, 0);
  Assert.AreEqual(4, Painted);
end;

procedure TTestXcomUnitSprite.IlSoldatoInGinocchioDovrebbeAbbassareIlBustoELeBraccia;
begin
  Build(0, '{direction: 2, kneeled: true}');
  DrawNow;
  ExpectFrame(skUnit, 34, OX, 4);
  ExpectFrame(skUnit, 26, OX, 0);
  ExpectFrame(skUnit, 2, OX, 4);
  ExpectFrame(skUnit, 10, OX, 4);
end;

procedure TTestXcomUnitSprite.IlSoldatoCheVolaDovrebbeAvereLeGambeDelVolo;
begin
  Build(0, '{direction: 2, floating: true}', MT_FLY);
  DrawNow;
  ExpectFrame(skUnit, 277, OX, 0);
  ExpectFrame(skUnit, 34, OX, 0);
end;

procedure TTestXcomUnitSprite.IlSoldatoCheCamminaDovrebbeMuovereIlBustoSuEGiu;
begin
  Build(0, '{direction: 1, status: 1}');
  FWalk := 2;
  DrawNow;
  // the torso goes up and down with the phase of the step; legs and arms are the frames of the phase
  ExpectFrame(skUnit, 33, OX, -1);
  ExpectFrame(skUnit, 82, OX, 0);
  ExpectFrame(skUnit, 66, OX, 0);
  ExpectFrame(skUnit, 74, OX, 0);
end;

procedure TTestXcomUnitSprite.IlSoldatoCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
begin
  FFall := 2;
  Build(0, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 264 + 2, OX, 0);
  Assert.AreEqual(1, Painted);
end;

procedure TTestXcomUnitSprite.UnUnitaFuoriGiocoNonDovrebbeEssereDisegnata;
begin
  // dead (6) and unconscious (7) are drawn by the tile as items
  Build(0, '{direction: 2, status: 7}');
  DrawNow;
  Assert.AreEqual(0, Painted);
  Build(0, '{direction: 2, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnArmaAUnaManoDestraDovrebbeCambiareIlBraccio;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2}');
  LRules := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 0);
  // the arm that holds a one handed object: the frame of the arm with the object
  ExpectFrame(skUnit, 232 + 2, OX, 0);
  ExpectFrame(skUnit, 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnArmaADueManiDovrebbeUsareEntrambeLeBraccia;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 240 + 2, OX, 0);
  ExpectFrame(skUnit, 248 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnArmaADueManiInMiraDovrebbeEssereSpostataEdAlzareIlBraccio;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2, status: 4}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  // the sprite of the object of the direction two steps on, at the offset of the direction
  ExpectFrame(skRight, LRules.HandSprite + 4, OX + 7, 0);
  ExpectFrame(skUnit, 240 + 2, OX, 0);
  ExpectFrame(skUnit, 256 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnOggettoNellaManoSinistraDovrebbeEssereSpostato;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2}');
  LRules := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LRules.HandSprite + 2, OX + 5, -2);
  ExpectFrame(skUnit, 240 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnArmaADueManiNellaManoSinistraDovrebbeLasciareIlBraccioDestroLungo;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2}');
  LRules := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LRules.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 240 + 2, OX, 0);
  ExpectFrame(skUnit, 248 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnArmaADueManiSinistraInMiraDovrebbeEssereSpostata;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2, status: 4}');
  LRules := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LRules.HandSprite + 4, OX + 6, -1);
  ExpectFrame(skUnit, 256 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.DueArmiADueManiDovrebberoLasciareQuellaDellaManoAttiva;
var
  LRight: TXcomRuleItem;
  LLeft: TXcomRuleItem;
begin
  Build(0, '{direction: 2, activeHand: STR_LEFT_HAND}');
  LRight := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  // the active hand is the left one: its object is drawn, from the set of the right hand, and the other not at all
  ExpectFrame(skRight, LLeft.HandSprite + 2, OX, 0);
  Assert.AreNotEqual(LRight.HandSprite, LLeft.HandSprite);
  Assert.AreEqual(0, Integer(FTarget.GetPixel(LRight.HandSprite + 2 + OX, PIXEL_Y)));
end;

procedure TTestXcomUnitSprite.UnArmaADueManiDestraDovrebbeSpegnereLaManoSinistraSeNonSiMira;
var
  LRight: TXcomRuleItem;
  LLeft: TXcomRuleItem;
begin
  Build(0, '{direction: 2}');
  LRight := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 2, OX, 0);
  // not aiming: the one handed object of the other hand is not drawn
  Assert.AreEqual(0, Integer(FTarget.GetPixel(LLeft.HandSprite + 2 + OX + 5, PIXEL_Y - 2)));
end;

procedure TTestXcomUnitSprite.CamminandoConUnArmaADueManiLeBracciaDovrebberoSeguireIlBusto;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2, status: 1}');
  FWalk := 2;
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skUnit, 34, OX, -1);
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, -1);
  ExpectFrame(skUnit, 242, OX, -1);
  ExpectFrame(skUnit, 250, OX, -1);
end;

procedure TTestXcomUnitSprite.CamminandoConUnOggettoNellaManoSinistraDovrebbeSeguireIlBusto;
var
  LRules: TXcomRuleItem;
begin
  Build(0, '{direction: 2, status: 1}');
  FWalk := 2;
  LRules := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LRules.HandSprite + 2, OX + 5, -2 - 1);
  ExpectFrame(skUnit, 242, OX, -1);
end;

procedure TTestXcomUnitSprite.UnaUnitaPiuBassaDovrebbeDisegnareGliOggettiPiuInBasso;
var
  LRight: TXcomRuleItem;
  LLeft: TXcomRuleItem;
begin
  Build(0, '{direction: 2}', 0, 18);
  LRight := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  // the objects are made for a soldier of 22: four more for one of 18
  ExpectFrame(skRight, LRight.HandSprite + 2, OX, 4);
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 5, -2 + 4);
end;

procedure TTestXcomUnitSprite.UnOggettoDiArmaFissaNonDovrebbeEssereDisegnato;
begin
  Build(0, '{direction: 2}');
  Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE, True);
  DrawNow;
  Assert.AreEqual(4, Painted);
  // and the arm is the one without an object
  ExpectFrame(skUnit, 10, OX, 0);
end;

procedure TTestXcomUnitSprite.IMutoniDovrebberoAvereOffsetDiversiPerLeArmi;
var
  LRight: TXcomRuleItem;
begin
  Build(10, '{direction: 2}');
  LRight := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 2, OX + 1, -1);
  ExpectFrame(skUnit, 248 + 2, OX, 0);
  // an object of two hands
  Build(10, '{direction: 2}');
  LRight := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 2, OX + 2, -1);
end;

procedure TTestXcomUnitSprite.IlMutoneCheCamminaDovrebbeAbbassareIlBraccioSinistroDiSpalle;
begin
  Build(10, '{direction: 3, status: 1}');
  FWalk := 1;
  DrawNow;
  // the torso follows the step of the muton, the left arm is one pixel up from the others
  ExpectFrame(skUnit, 35, OX, 1);
  ExpectFrame(skUnit, 40 + 72 + 1, OX, -1);
end;

procedure TTestXcomUnitSprite.IlMutoneCheCamminaDiFiancoDovrebbeCorreggereIlBraccioDestro;
begin
  Build(10, '{direction: 2, status: 1}');
  FWalk := 0;
  DrawNow;
  // without an object in hand the arm that the C++ has at the wrong place goes at 10
  ExpectFrame(skUnit, 48 + 48, 10, 0);
end;

procedure TTestXcomUnitSprite.IMutoniConArmiNelleManiDovrebberoUsareLeBraccia;
var
  LLeft: TXcomRuleItem;
begin
  Build(10, '{direction: 2}');
  Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skUnit, 248 + 2, OX, 0);
  ExpectFrame(skUnit, 240 + 2, OX, 0);
  Build(10, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 7, -1);
  Build(10, '{direction: 2, status: 4}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 4, OX + 8, -1);
end;

procedure TTestXcomUnitSprite.UnAcquanautaConElmoDovrebbeAvereIlBustoDellArmaturaMagnetica;
begin
  FHelmet := True;
  Build(13, '{direction: 2}', 0, 22, 2);
  DrawNow;
  // forced female torso: the one of the magnetic ion armour
  ExpectFrame(skUnit, 286 + 2, OX, 0);
  Build(13, '{direction: 2}', 0, 22, 0);
  DrawNow;
  ExpectFrame(skUnit, 32 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnAcquanautaSenzaElmoDovrebbeAvereIlBustoDiTerra;
begin
  Build(13, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 270 + 2, OX, 0);
  // legs of an aquanaut that flies
  Build(13, '{direction: 2, floating: true}', MT_FLY);
  DrawNow;
  ExpectFrame(skUnit, 294 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnAcquanautaCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
begin
  FFall := 1;
  FHelmet := True;
  Build(13, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 259 + 1, OX, 0);
  FHelmet := False;
  Build(13, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 256 + 1, OX, 0);
end;

procedure TTestXcomUnitSprite.UnAcquanautaInGinocchioDovrebbeAbbassareDiPiuIlBusto;
begin
  Build(13, '{direction: 2, kneeled: true}');
  DrawNow;
  ExpectFrame(skUnit, 270 + 2, OX, 5);
  ExpectFrame(skUnit, 24 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnAcquanautaConOggettiInGinocchioDovrebbeAbbassareGliOggetti;
var
  LRight: TXcomRuleItem;
  LLeft: TXcomRuleItem;
begin
  Build(13, '{direction: 2, kneeled: true}');
  LRight := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 2, OX, 5);
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 5, -2 + 5);
  // the soldier of routine 0 in the same pose goes down by four
  Build(0, '{direction: 2, kneeled: true}');
  LRight := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 2, OX, 4);
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 5, -2 + 4);
end;

procedure TTestXcomUnitSprite.LeAltreRoutineSimiliDovrebberoAvereIPassiLoroProprii;
begin
  // routine 14 and 15 walk with their own step; the torso moves by the table of the routine
  Build(14, '{direction: 2, status: 1}');
  FWalk := 2;
  DrawNow;
  ExpectFrame(skUnit, 32 + 2, OX, 0);
  Build(14, '{direction: 2, status: 1}');
  FWalk := 1;
  DrawNow;
  ExpectFrame(skUnit, 32 + 2, OX, 1);
  Build(15, '{direction: 2, status: 1}');
  FWalk := 4;
  DrawNow;
  ExpectFrame(skUnit, 32 + 2, OX, 2);
end;

procedure TTestXcomUnitSprite.IlSoldatoDovrebbeDisegnarePerUltimaLaPartePiuVicinaAlLettore(ADirection,
  AExpected: Integer);
begin
  FSolid := True;
  Build(0, Format('{direction: %d}', [ADirection]));
  DrawNow;
  // 6 is the right arm of the stand frames, 4 the left arm, 7 the torso: the frames are LARM 0 + dir, RARM 8 + dir
  case AExpected of
    6: ExpectLast(skUnit, 8 + ADirection);
    4: ExpectLast(skUnit, ADirection);
  else
    ExpectLast(skUnit, 32 + ADirection);
  end;
end;

{ routine 4, 17 and 18 }

procedure TTestXcomUnitSprite.UnCivileFermoDovrebbeAvereUnSoloSprite;
begin
  Build(4, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 2, OX, 0);
  Assert.AreEqual(1, Painted);
  Build(17, '{direction: 2}');
  DrawNow;
  // the first civilian of TFTD has the directions in another order
  ExpectFrame(skUnit, 64 + 1, OX, 0);
end;

procedure TTestXcomUnitSprite.UnCivileCheCamminaDovrebbeAvereLaSequenzaDelPasso;
begin
  Build(4, '{direction: 2, status: 1}');
  FWalk := 3;
  DrawNow;
  ExpectFrame(skUnit, 8 + 16 + 3, OX, 0);
  Build(17, '{direction: 2, status: 1}');
  FWalk := 3;
  DrawNow;
  ExpectFrame(skUnit, 16 + 3, OX, 0);
end;

procedure TTestXcomUnitSprite.IDueSetDeiCiviliDovrebberoAvereFotogrammiDiversi;
begin
  Build(18, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 140 + 2, OX, 0);
  Build(18, '{direction: 2, status: 1}');
  FWalk := 3;
  DrawNow;
  ExpectFrame(skUnit, 76 + 16 + 3, OX, 0);
end;

procedure TTestXcomUnitSprite.UnCivileCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
begin
  FFall := 2;
  Build(4, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 72 + 2, OX, 0);
  Build(18, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 148 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.IlCivileDovrebbeTenereGliOggettiInMano;
var
  LRight: TXcomRuleItem;
begin
  Build(4, '{direction: 2}');
  LRight := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skUnit, 2, OX, 0);
  ExpectFrame(skRight, LRight.HandSprite + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.IlCivileConUnOggettoADueManiInMiraDovrebbeSpostarlo;
var
  LRight: TXcomRuleItem;
begin
  Build(4, '{direction: 2, status: 4}');
  LRight := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRight.HandSprite + 4, OX + 7, 0);
end;

procedure TTestXcomUnitSprite.IlCivileConDueArmiADueManiDovrebbeUsareQuellaDellaManoAttiva;
var
  LLeft: TXcomRuleItem;
begin
  Build(4, '{direction: 2, activeHand: STR_LEFT_HAND}');
  Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  // the object of the left hand is held by the "right" slot with the slot of the left hand: shifted as one
  // that is not in the right hand
  ExpectFrame(skRight, LLeft.HandSprite + 2, OX + 5, -2);
end;

procedure TTestXcomUnitSprite.IlCivileConOggettoNellaManoSinistraDovrebbeSpostarlo;
var
  LLeft: TXcomRuleItem;
begin
  Build(4, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 5, -2);
  Build(4, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.IlCivileConOggettoADueManiSinistroInMiraDovrebbeSpostarlo;
var
  LLeft: TXcomRuleItem;
begin
  Build(4, '{direction: 2, status: 4}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 4, OX + 6, -1);
end;

procedure TTestXcomUnitSprite.IlCivileDovrebbeDisegnareLoSpriteInOgniDirezione(ADirection: Integer);
begin
  Build(4, Format('{direction: %d}', [ADirection]));
  Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skUnit, ADirection, OX, 0);
  Assert.IsTrue(Painted >= 3);
end;

procedure TTestXcomUnitSprite.UnCivileFuoriGiocoNonDovrebbeEssereDisegnato;
begin
  Build(4, '{direction: 2, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

{ routines 11, 12, 16, 19, 20, 21 }

procedure TTestXcomUnitSprite.UnVeicoloDovrebbeDisegnareLaParteELaTorretta;
begin
  FPart := 0;
  FWalk := 5;
  Build(11, '{direction: 3, turretType: 1, directionTurret: 2}');
  DrawNow;
  // the walking phase picks one of four frames; the body is lowered by four
  ExpectFrame(skUnit, 0 * 4 + 16 * 3 + (5 mod 4), OX, 4);
  // the turret over the first part: 256 + type * 8 + direction of the turret, at the offset of the direction
  ExpectFrame(skUnit, 256 + 8 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnVeicoloSenzaTorrettaONonDietroUnSoffittoNonDovrebbeAvereLaTorretta;
begin
  FPart := 0;
  Build(11, '{direction: 3, turretType: -1}');
  DrawNow;
  Assert.AreEqual(1, Painted);
  Build(11, '{direction: 3, turretType: 1, directionTurret: 2}');
  FUnit.FloorAbove := True;
  DrawNow;
  Assert.AreEqual(1, Painted);
  // parts 1 and 2 never have the turret
  FPart := 1;
  FUnit.FloorAbove := False;
  DrawNow;
  Assert.AreEqual(1, Painted);
end;

procedure TTestXcomUnitSprite.UnVeicoloCheVolaDovrebbeUsareLeAnimazioniDelVolo;
begin
  FPart := 2;
  FAnimation := 7;
  FWalk := 1;
  Build(11, '{direction: 1, turretType: -1}', MT_FLY);
  DrawNow;
  ExpectFrame(skUnit, 128 + 2 * 4 + 16 * 1 + (7 mod 4), OX, 4);
end;

procedure TTestXcomUnitSprite.LaTorrettaDiUnVeicoloDovrebbeStareSopraOSottoSecondoLaParte;
begin
  FPart := 3;
  Build(11, '{direction: 2, turretType: 0, directionTurret: 5}');
  DrawNow;
  // the part 3 draws the turret under the others: the offsets of the direction 2 are (-5, -16)
  ExpectFrame(skUnit, 256 + 5, OX - 5, -16);
end;

procedure TTestXcomUnitSprite.UnVeicoloFuoriGiocoNonDovrebbeEssereDisegnato;
begin
  Build(11, '{direction: 3, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnaUnitaDiPiuPartiDovrebbeAvereUnFotogrammaPerParteEAnimazione;
begin
  FPart := 2;
  FAnimation := 3;
  Build(12, '{direction: 1}');
  DrawNow;
  ExpectFrame(skUnit, 2 * 8 + 3, OX, 0);
  Build(16, '{direction: 1}');
  DrawNow;
  ExpectFrame(skUnit, 2 * 8 + 3, OX, 0);
end;

procedure TTestXcomUnitSprite.UnBiodroneCheCollassaDovrebbeAvereIFotogrammiDellaMorte;
begin
  FPart := 0;
  FFall := 3;
  Build(16, '{direction: 1, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 8 + 3, OX, 0);
  // the routine 12 has no death frames of its own
  Build(12, '{direction: 1, status: 5}');
  FAnimation := 1;
  DrawNow;
  ExpectFrame(skUnit, 1, OX, 0);
end;

procedure TTestXcomUnitSprite.UnaUnitaDellaRoutine19DovrebbeAvereStatoPassoEMorte;
begin
  Build(19, '{direction: 5}');
  DrawNow;
  ExpectFrame(skUnit, 5, OX, 0);
  Build(19, '{direction: 5, status: 1}');
  DrawNow;
  ExpectFrame(skUnit, 8 + 5, OX, 0);
  FFall := 2;
  Build(19, '{direction: 5, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 16 + 2, OX, 0);
  Build(19, '{direction: 5, status: 7}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnaUnitaDellaRoutine20DovrebbeAvereLeParti;
begin
  FPart := 2;
  FWalk := 5;
  Build(20, '{direction: 3}');
  DrawNow;
  ExpectFrame(skUnit, 5 * (2 + 4 * 3), OX, 0);
  Build(20, '{direction: 3, status: 1}');
  DrawNow;
  // a quarter of the walking phase (two phases a frame)
  ExpectFrame(skUnit, (5 div 2 mod 4) + 5 * (2 + 4 * 3), OX, 0);
  Build(20, '{direction: 3, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnaUnitaDellaRoutine21DovrebbeAvereLeParti;
begin
  FPart := 1;
  FAnimation := 6;
  Build(21, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 1 * 4 + 2 * 16 + (6 mod 4), OX, 0);
  Build(21, '{direction: 2, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

{ UFO: floater (routine 1) }

procedure TTestXcomUnitSprite.UnFloaterFermoDovrebbeAvereBustoEBraccia;
begin
  Build(1, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 16 + 2, OX, 0);
  ExpectFrame(skUnit, 8 + 2, OX, 0);
  ExpectFrame(skUnit, 0 + 2, OX, 0);
  Assert.AreEqual(3, Painted);
end;

procedure TTestXcomUnitSprite.UnFloaterCheCamminaDovrebbeAvereUnPassoDaCinqueFotogrammi;
begin
  Build(1, '{direction: 2, status: 1}');
  FWalk := 3;
  DrawNow;
  // 24 + 5 * 2 + 3 / 1.6 = 35.875: the C++ makes the sum an int
  ExpectFrame(skUnit, 35, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
begin
  FFall := 2;
  Build(1, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 64 + 2, OX, 0);
  Assert.AreEqual(1, Painted);
end;

procedure TTestXcomUnitSprite.UnFloaterConUnaArmaADueManiDovrebbeUsareLeBraccia;
var
  LRules: TXcomRuleItem;
begin
  Build(1, '{direction: 2}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 67 + 2, OX, 0);
  ExpectFrame(skUnit, 75 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterConUnaArmaAUnaManoDovrebbeUsareIlBraccioDestroAUnaMano;
begin
  Build(1, '{direction: 2}');
  Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skUnit, 91 + 2, OX, 0);
  ExpectFrame(skUnit, 8 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterInMiraDovrebbeSpostareLArma;
var
  LRules: TXcomRuleItem;
begin
  Build(1, '{direction: 2, status: 4}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 4, OX + 7, 0);
  ExpectFrame(skUnit, 83 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterConOggettiNellaManoSinistraDovrebbeSpostarli;
var
  LLeft: TXcomRuleItem;
begin
  Build(1, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 7, -1);
  ExpectFrame(skUnit, 67 + 2, OX, 0);
  Build(1, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 75 + 2, OX, 0);
  Build(1, '{direction: 2, status: 4}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 4, OX + 6, -4 + 3);
  ExpectFrame(skUnit, 83 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterCheCamminaConOggettoSinistroDovrebbeSeguireIlPasso;
var
  LLeft: TXcomRuleItem;
begin
  Build(1, '{direction: 2, status: 1}');
  FWalk := 3;
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  // the floater has no up and down of the step: all the offsets of the walk are zero
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 75 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnFloaterDovrebbeDisegnarePerUltimaLaParteGiusta(ADirection, AExpectedBase: Integer);
begin
  FSolid := True;
  Build(1, Format('{direction: %d}', [ADirection]));
  DrawNow;
  // 0 to 4: the right arm; 5 and 6: the left arm; 7: the torso
  case AExpectedBase of
    0: ExpectLast(skUnit, 0 + ADirection);
    8: ExpectLast(skUnit, 8 + ADirection);
  else
    ExpectLast(skUnit, 16 + ADirection);
  end;
end;

{ UFO: tanks, discs, sectopods, snakemen, chryssalids, silacoids, celatids }

procedure TTestXcomUnitSprite.UnCarroDovrebbeDisegnareLaParteELaTorretta;
begin
  FPart := 3;
  Build(2, '{direction: 2, turretType: 1, directionTurret: 4}');
  DrawNow;
  ExpectFrame(skUnit, 3 * 8 + 2, OX, 0);
  ExpectFrame(skUnit, 64 + 8 + 4, OX, -4);
end;

procedure TTestXcomUnitSprite.UnCarroCheVolaDovrebbeAvereLaPropulsioneELaTorrettaSpostata;
begin
  FPart := 3;
  FAnimation := 5;
  Build(2, '{direction: 2, turretType: 0, directionTurret: 1}', MT_FLY);
  DrawNow;
  // the hover tank has its own frames, the propulsion under each part but the first, the turret moved by the direction
  ExpectFrame(skUnit, 104 + (3 - 1) * 8 + 5, OX, 0);
  ExpectFrame(skUnit, 32 + 3 * 8 + 2, OX, 0);
  ExpectFrame(skUnit, 64 + 1, OX - 5, -4 - 4);
end;

procedure TTestXcomUnitSprite.UnCarroSenzaTorrettaONellaParteSbagliataNonDovrebbeAvereLaTorretta;
begin
  FPart := 3;
  Build(2, '{direction: 2, turretType: -1}');
  DrawNow;
  Assert.AreEqual(1, Painted);
  FPart := 1;
  Build(2, '{direction: 2, turretType: 1, directionTurret: 4}');
  DrawNow;
  Assert.AreEqual(1, Painted);
  Build(2, '{direction: 2, status: 7}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnCyberdiscDovrebbeAvereLaPropulsioneSottoIlCorpo;
begin
  FPart := 2;
  FAnimation := 3;
  Build(3, '{direction: 4}');
  DrawNow;
  ExpectFrame(skUnit, 32 + (2 - 1) * 8 + 3, OX, 0);
  ExpectFrame(skUnit, 2 * 8 + 4, OX, 0);
  FPart := 0;
  DrawNow;
  Assert.AreEqual(1, Painted);
  Build(3, '{direction: 4, status: 6}');
  DrawNow;
  Assert.AreEqual(0, Painted);
end;

procedure TTestXcomUnitSprite.UnAllucinoideDovrebbeAvereLAnimazioneSopraIlCorpo;
begin
  FPart := 1;
  FAnimation := 2;
  Build(22, '{direction: 3}');
  FSolid := True;
  DrawNow;
  // the animation is drawn after the body, so it is the last on the middle
  ExpectLast(skUnit, 32 + (1 - 1) * 8 + 2);
  FSolid := False;
  DrawNow;
  ExpectFrame(skUnit, 1 * 8 + 3, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSectopodDovrebbeCambiareFotogrammaCamminando;
begin
  FPart := 1;
  FWalk := 6;
  Build(5, '{direction: 2, status: 1}');
  DrawNow;
  ExpectFrame(skUnit, 32 + 2 * 16 + 1 * 4 + (6 div 2) mod 4, OX, 0);
  Build(5, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 1 * 8 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSerpenteDovrebbeAvereLeGambeDelPasso;
begin
  Build(6, '{direction: 1, status: 1}');
  FWalk := 2;
  DrawNow;
  // legs of the direction (40) plus the phase; the torso goes up by the table of the step
  ExpectFrame(skUnit, 40 + 2, OX, 0);
  ExpectFrame(skUnit, 24 + 1, OX, 2);
  // standing: the legs of the stand and no up and down
  Build(6, '{direction: 5}');
  DrawNow;
  ExpectFrame(skUnit, 16 + 5, OX, 0);
  ExpectFrame(skUnit, 24 + 5, OX, 0);
  // walking away from the viewer and of the side
  Build(6, '{direction: 5, status: 1}');
  FWalk := 3;
  DrawNow;
  ExpectFrame(skUnit, 72 + 3, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSerpenteConUnaArmaAUnaManoDovrebbeTenerlaAlLivelloDelCorpo;
var
  LRules: TXcomRuleItem;
begin
  Build(6, '{direction: 2}');
  LRules := Give('STR_RIGHT_HAND', False, RIGHT_ITEM_SPRITE);
  DrawNow;
  // one handed: the object is lowered by the table of the stand frames (1 for the direction 2)
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 1);
  ExpectFrame(skUnit, 99 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSerpenteConUnaArmaADueManiDovrebbeUsareLeBraccia;
var
  LRules: TXcomRuleItem;
begin
  Build(6, '{direction: 2}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 107 + 2, OX, 0);
  ExpectFrame(skUnit, 115 + 2, OX, 0);
  Build(6, '{direction: 2, status: 1}');
  FWalk := 2;
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  // walking with two hands: object and arms follow the step (2 at the phase 2)
  ExpectFrame(skRight, LRules.HandSprite + 2, OX, 2);
  ExpectFrame(skUnit, 107 + 2, OX, 2);
  ExpectFrame(skUnit, 115 + 2, OX, 2);
end;

procedure TTestXcomUnitSprite.UnSerpenteInMiraDovrebbeSpostareLArma;
var
  LRules: TXcomRuleItem;
begin
  Build(6, '{direction: 2, status: 4}');
  LRules := Give('STR_RIGHT_HAND', True, RIGHT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skRight, LRules.HandSprite + 4, OX + 5, 0);
  ExpectFrame(skUnit, 123 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSerpenteConOggettiNellaManoSinistraDovrebbeSpostarli;
var
  LLeft: TXcomRuleItem;
begin
  Build(6, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', False, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX + 7, -2);
  ExpectFrame(skUnit, 107 + 2, OX, 0);
  Build(6, '{direction: 2}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 115 + 2, OX, 0);
  Build(6, '{direction: 2, status: 4}');
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  ExpectFrame(skLeft, LLeft.HandSprite + 4, OX + 6, -1);
  ExpectFrame(skUnit, 123 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSerpenteCheCamminaConLaManoSinistraDovrebbeSeguireIlPasso;
var
  LLeft: TXcomRuleItem;
begin
  Build(6, '{direction: 2, status: 1}');
  FWalk := 2;
  LLeft := Give('STR_LEFT_HAND', True, LEFT_ITEM_SPRITE);
  DrawNow;
  // the object of the left hand: the table of the offsets plus the step; the arms are lowered by the step
  ExpectFrame(skLeft, LLeft.HandSprite + 2, OX, 0);
  ExpectFrame(skUnit, 107 + 2, OX, 2);
  ExpectFrame(skUnit, 115 + 2, OX, 2);
end;

procedure TTestXcomUnitSprite.UnSerpenteCheCollassaDovrebbeAvereIlFotogrammaDellaMorte;
begin
  FFall := 3;
  Build(6, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 96 + 3, OX, 0);
  Assert.AreEqual(1, Painted);
end;

procedure TTestXcomUnitSprite.UnChryssalidDovrebbeDisegnareLeParti(ADirection: Integer);
begin
  Build(7, Format('{direction: %d}', [ADirection]));
  DrawNow;
  ExpectFrame(skUnit, 24 + ADirection, OX, 0);
  ExpectFrame(skUnit, 16 + ADirection, OX, 0);
  ExpectFrame(skUnit, 0 + ADirection, OX, 0);
  ExpectFrame(skUnit, 8 + ADirection, OX, 0);
  Assert.AreEqual(4, Painted);
end;

procedure TTestXcomUnitSprite.UnChryssalidCheCamminaDovrebbeAvereIFotogrammiDelPasso;
begin
  Build(7, '{direction: 2, status: 1}');
  FWalk := 3;
  DrawNow;
  ExpectFrame(skUnit, 24 + 2, OX, -0);
  ExpectFrame(skUnit, 48 + 24 * 2 + 3, OX, 0);
  ExpectFrame(skUnit, 32 + 24 * 2 + 3, OX, 0);
  ExpectFrame(skUnit, 40 + 24 * 2 + 3, OX, 0);
  FFall := 4;
  Build(7, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 224 + 4, OX, 0);
end;

procedure TTestXcomUnitSprite.UnSilacoidDovrebbePulsareEAvereIlFotogrammaDiMiraEDiMorte;
begin
  FAnimation := 3;
  Build(8, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 3, OX, 0);
  FAnimation := 5;
  DrawNow;
  // the pulse goes up and down: 0 1 2 3 4 3 2 1
  ExpectFrame(skUnit, 3, OX, 0);
  Build(8, '{direction: 2, status: 4}');
  DrawNow;
  ExpectFrame(skUnit, 5, OX, 0);
  FFall := 2;
  Build(8, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 6 + 2, OX, 0);
end;

procedure TTestXcomUnitSprite.UnCelatidDovrebbeAnimareEAvereIlFotogrammaDiMorte;
begin
  FAnimation := 4;
  Build(9, '{direction: 2}');
  DrawNow;
  ExpectFrame(skUnit, 4, OX, 0);
  FFall := 2;
  Build(9, '{direction: 2, status: 5}');
  DrawNow;
  ExpectFrame(skUnit, 25 + 2, OX, 0);
end;

{ the parts that the routines share }

procedure TTestXcomUnitSprite.IColoriDellUnitaDovrebberoSostituireIGruppiDiColori;
begin
  // the frame 8 + 2 of the stand is color 11; its group 0 becomes the group that starts at 128
  Build(19, '{direction: 2, recolor: [[0, 128]]}');
  DrawNow;
  Assert.AreEqual(128 + Integer(ColorOf(skUnit, 2)), Integer(FTarget.GetPixel(2 + OX, PIXEL_Y)));
  // a color of another group stays as it is
  Build(19, '{direction: 2, recolor: [[16, 128]]}');
  DrawNow;
  Assert.AreEqual(Integer(ColorOf(skUnit, 2)), Integer(FTarget.GetPixel(2 + OX, PIXEL_Y)));
end;

procedure TTestXcomUnitSprite.UnaRoutineNonPortataDovrebbeSollevareUnaEccezione;
begin
  Build(99, '{direction: 2}');
  Assert.WillRaise(
    procedure
    begin
      DrawNow;
    end, EXcomBattlescapeDrawException);
end;

procedure TTestXcomUnitSprite.LaFaseDelPassoDovrebbeEssereQuellaDataEntroLaDisegno;
begin
  Build(19, '{direction: 2, status: 1}');
  DrawNow;
  Assert.AreEqual(0, FUnit.WalkingPhase);
  // routine 20 reads the phase of the picture, not the one of the unit
  FPart := 0;
  Build(20, '{direction: 0, status: 1}');
  FWalk := 6;
  DrawNow;
  ExpectFrame(skUnit, (6 div 2 mod 4), OX, 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomUnitSprite);

end.
