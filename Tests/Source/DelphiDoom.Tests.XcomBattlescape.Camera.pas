{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the camera of the battlescape: the levels, the    }
{  scrolling that keeps the center inside the map, the conversions between     }
{  tiles, voxels and the screen, and the visibility test of a tile             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.Camera;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattlescape.Camera;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomCamera = class
  strict private
    FCamera: TXcomCamera;
    FChanges: Integer;
    FCenteredX: Integer;
    FCenteredY: Integer;
    FCentered: Integer;
    /// <summary>The camera of a 50 x 50 x 4 map on a 320 x 200 screen with an icon panel of 100 x 56</summary>
    procedure NewCamera(AIconWidth: Integer);
    procedure ScrollAndCheckCenter(AX, AY: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePartireDalLivelloZero;
    [Test]
    procedure SalireDovrebbeCambiareLivelloEOffsetEAvvisare;
    [Test]
    procedure SalireInCimaNonDovrebbeFareNulla;
    [Test]
    procedure ScendereDovrebbeCambiareLivelloEOffsetEAvvisare;
    [Test]
    procedure ScendereAlPianoTerraNonDovrebbeFareNulla;
    [Test]
    procedure IlLivelloDiVistaDovrebbeRestareNellaMappa;
    [Test]
    procedure ScorrereSenzaRidisegnoNonDovrebbeAvvisare;
    [Test]
    procedure ScorrereDovrebbeSpostareLaMappaEAvvisare;
    [Test]
    procedure ScorrereOltreIlBordoSinistroDovrebbeTenereIlCentroDentro;
    [Test]
    procedure ScorrereOltreIlBordoDestroDovrebbeTenereIlCentroDentro;
    [Test]
    procedure ScorrereOltreIlBordoInAltoDovrebbeTenereIlCentroDentro;
    [Test]
    procedure ScorrereOltreIlBordoInBassoDovrebbeTenereIlCentroDentro;
    [Test]
    procedure SaltareDovrebbeSpostareLaMappaSenzaAvvisare;
    [Test]
    procedure CentrarePosizioneDovrebbeMettereLaTegolaAlCentroDelloSchermo;
    [Test]
    procedure CentrarePosizioneDovrebbeRaccogliereLaStradaSuLoStessoLivello;
    [Test]
    procedure CentrarePosizioneSuUnAltroLivelloNonDovrebbeDareLaStrada;
    [Test]
    procedure CentrarePosizioneSenzaRidisegnoNonDovrebbeAvvisare;
    [Test]
    procedure CentrarePosizioneFuoriDallaMappaDovrebbeRestareAlBordo;
    [Test]
    procedure IlCentroDovrebbeAvereIlLivelloInVista;
    [Test]
    procedure LaConversioneDaTegolaALloSchermoEIndietroDovrebbeTornare;
    [Test]
    procedure ConvertireUnVoxelDovrebbeDareLoStessoPostoDellaTegolaPiuLOffset;
    [Test]
    procedure TogliereOMettereTuttiIPianiDovrebbeAlternare;
    [Test]
    procedure UnaTegolaAlCentroDovrebbeEssereSuLoSchermo;
    [Test]
    procedure UnaTegolaMoltoLontanaNonDovrebbeEssereSuLoSchermo;
    [Test]
    procedure UnaTegolaSuUnaUnitaInMovimentoDovrebbeAverePiuMargine;
    [Test]
    procedure UnaUnitaInMovimentoFuoriDalloSchermoNonDovrebbeEssereVisibile;
    [Test]
    procedure UnaUnitaInMovimentoSopraIPulsantiDovrebbeEssereVisibile;
    [Test]
    procedure UnaUnitaInMovimentoDietroIlPannelloDeiPulsantiNonDovrebbeEssereVisibile;
    [Test]
    procedure UnaUnitaInMovimentoAiLatiDelPannelloDovrebbeEssereVisibile;
    [Test]
    procedure UnaUnitaGrandeDovrebbeAbbassareIlPuntoDiControllo;
  end;

implementation

const
  SPRITE_WIDTH = 32;
  SPRITE_HEIGHT = 40;
  MAP_SIZE = 50;
  MAP_LEVELS = 4;
  SCREEN_WIDTH = 320;
  SCREEN_HEIGHT = 200;
  VISIBLE_HEIGHT = 144;
  ICON_HEIGHT = 56;

procedure TTestXcomCamera.Setup;
begin
  FChanges := 0;
  FCentered := 0;
  FCenteredX := 0;
  FCenteredY := 0;
  NewCamera(100);
end;

procedure TTestXcomCamera.TearDown;
begin
  FreeAndNil(FCamera);
end;

procedure TTestXcomCamera.NewCamera(AIconWidth: Integer);
begin
  FreeAndNil(FCamera);
  FCamera := TXcomCamera.Create(SPRITE_WIDTH, SPRITE_HEIGHT, MAP_SIZE, MAP_SIZE, MAP_LEVELS, SCREEN_WIDTH,
    SCREEN_HEIGHT, VISIBLE_HEIGHT, AIconWidth, ICON_HEIGHT);
  FCamera.OnChanged :=
    procedure
    begin
      Inc(FChanges);
    end;
  FCamera.OnCentered :=
    procedure(ADeltaX, ADeltaY: Integer)
    begin
      Inc(FCentered);
      FCenteredX := ADeltaX;
      FCenteredY := ADeltaY;
    end;
end;

procedure TTestXcomCamera.ScrollAndCheckCenter(AX, AY: Integer);
var
  LCenter: TXcomPosition;
begin
  FCamera.ScrollXY(AX, AY, True);
  LCenter := FCamera.CenterPosition;
  Assert.IsTrue((LCenter.X >= 0) and (LCenter.X <= MAP_SIZE - 1), 'x ' + IntToStr(LCenter.X));
  Assert.IsTrue((LCenter.Y >= 0) and (LCenter.Y <= MAP_SIZE - 1), 'y ' + IntToStr(LCenter.Y));
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.DovrebbePartireDalLivelloZero;
begin
  Assert.AreEqual(0, FCamera.ViewLevel);
  Assert.AreEqual(-250, FCamera.MapOffset.X);
  Assert.AreEqual(250, FCamera.MapOffset.Y);
  Assert.IsFalse(FCamera.ShowAllLayers);
  Assert.AreEqual(VISIBLE_HEIGHT, FCamera.VisibleMapHeight);
  Assert.AreEqual(SPRITE_WIDTH, FCamera.SpriteWidth);
  Assert.AreEqual(SPRITE_HEIGHT, FCamera.SpriteHeight);
end;

procedure TTestXcomCamera.SalireDovrebbeCambiareLivelloEOffsetEAvvisare;
begin
  FCamera.Up;
  Assert.AreEqual(1, FCamera.ViewLevel);
  // a level is three fifths of the sprite height
  Assert.AreEqual(250 + SPRITE_HEIGHT * 3 div 5, FCamera.MapOffset.Y);
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.SalireInCimaNonDovrebbeFareNulla;
var
  LIndex: Integer;
begin
  for LIndex := 1 to MAP_LEVELS + 2 do
    FCamera.Up;
  Assert.AreEqual(MAP_LEVELS - 1, FCamera.ViewLevel);
  Assert.AreEqual(MAP_LEVELS - 1, FChanges);
end;

procedure TTestXcomCamera.ScendereDovrebbeCambiareLivelloEOffsetEAvvisare;
begin
  FCamera.SetViewLevel(2);
  FChanges := 0;
  FCamera.Down;
  Assert.AreEqual(1, FCamera.ViewLevel);
  Assert.AreEqual(250 - SPRITE_HEIGHT * 3 div 5, FCamera.MapOffset.Y);
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.ScendereAlPianoTerraNonDovrebbeFareNulla;
begin
  FCamera.Down;
  Assert.AreEqual(0, FCamera.ViewLevel);
  Assert.AreEqual(0, FChanges);
end;

procedure TTestXcomCamera.IlLivelloDiVistaDovrebbeRestareNellaMappa;
begin
  FCamera.SetViewLevel(99);
  Assert.AreEqual(MAP_LEVELS - 1, FCamera.ViewLevel);
  FCamera.SetViewLevel(-3);
  Assert.AreEqual(0, FCamera.ViewLevel);
  Assert.AreEqual(2, FChanges);
end;

procedure TTestXcomCamera.ScorrereSenzaRidisegnoNonDovrebbeAvvisare;
begin
  FCamera.ScrollXY(1, 1, False);
  Assert.AreEqual(0, FChanges);
end;

procedure TTestXcomCamera.ScorrereDovrebbeSpostareLaMappaEAvvisare;
var
  LBefore: TXcomPosition;
begin
  // from the middle of the map, where the scroll needs no correction
  FCamera.CenterOnPosition(TXcomPosition.Make(25, 25, 0), False);
  LBefore := FCamera.MapOffset;
  FCamera.ScrollXY(8, -4, True);
  Assert.AreEqual(LBefore.X + 8, FCamera.MapOffset.X);
  Assert.AreEqual(LBefore.Y - 4, FCamera.MapOffset.Y);
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.ScorrereOltreIlBordoSinistroDovrebbeTenereIlCentroDentro;
begin
  ScrollAndCheckCenter(4000, 0);
end;

procedure TTestXcomCamera.ScorrereOltreIlBordoDestroDovrebbeTenereIlCentroDentro;
begin
  ScrollAndCheckCenter(-4000, 0);
end;

procedure TTestXcomCamera.ScorrereOltreIlBordoInAltoDovrebbeTenereIlCentroDentro;
begin
  ScrollAndCheckCenter(0, 4000);
end;

procedure TTestXcomCamera.ScorrereOltreIlBordoInBassoDovrebbeTenereIlCentroDentro;
begin
  ScrollAndCheckCenter(0, -4000);
end;

procedure TTestXcomCamera.SaltareDovrebbeSpostareLaMappaSenzaAvvisare;
var
  LBefore: TXcomPosition;
begin
  LBefore := FCamera.MapOffset;
  FCamera.JumpXY(16, -8);
  Assert.AreEqual(LBefore.X + 16, FCamera.MapOffset.X);
  Assert.AreEqual(LBefore.Y - 8, FCamera.MapOffset.Y);
  Assert.AreEqual(0, FChanges);
end;

procedure TTestXcomCamera.CentrarePosizioneDovrebbeMettereLaTegolaAlCentroDelloSchermo;
var
  LScreen: TXcomPosition;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 1));
  Assert.AreEqual(1, FCamera.ViewLevel);
  LScreen := FCamera.ConvertMapToScreen(TXcomPosition.Make(20, 30, 1));
  Assert.AreEqual(SCREEN_WIDTH div 2, LScreen.X + FCamera.MapOffset.X);
  Assert.AreEqual(VISIBLE_HEIGHT div 2, LScreen.Y + FCamera.MapOffset.Y);
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.CentrarePosizioneDovrebbeRaccogliereLaStradaSuLoStessoLivello;
var
  LBefore: TXcomPosition;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0));
  LBefore := FCamera.MapOffset;
  FCentered := 0;
  FCamera.CenterOnPosition(TXcomPosition.Make(25, 30, 0));
  Assert.AreEqual(1, FCentered);
  Assert.AreEqual(LBefore.X - FCamera.MapOffset.X, FCenteredX);
  Assert.AreEqual(LBefore.Y - FCamera.MapOffset.Y, FCenteredY);
end;

procedure TTestXcomCamera.CentrarePosizioneSuUnAltroLivelloNonDovrebbeDareLaStrada;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 2));
  Assert.AreEqual(0, FCentered);
  Assert.AreEqual(1, FChanges);
end;

procedure TTestXcomCamera.CentrarePosizioneSenzaRidisegnoNonDovrebbeAvvisare;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0), False);
  Assert.AreEqual(0, FChanges);
  Assert.AreEqual(0, FCentered);
end;

procedure TTestXcomCamera.CentrarePosizioneFuoriDallaMappaDovrebbeRestareAlBordo;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(500, -500, 0));
  Assert.AreEqual(MAP_SIZE, FCamera.CenterPosition.X);
  Assert.AreEqual(-1, FCamera.CenterPosition.Y);
end;

procedure TTestXcomCamera.IlCentroDovrebbeAvereIlLivelloInVista;
begin
  FCamera.SetViewLevel(3);
  Assert.AreEqual(3, FCamera.CenterPosition.Z);
end;

procedure TTestXcomCamera.LaConversioneDaTegolaALloSchermoEIndietroDovrebbeTornare;
var
  LScreen: TXcomPosition;
  LX: Integer;
  LY: Integer;
begin
  FCamera.MapOffset := TXcomPosition.Make(0, 0, 0);
  LScreen := FCamera.ConvertMapToScreen(TXcomPosition.Make(10, 6, 0));
  Assert.AreEqual((10 - 6) * (SPRITE_WIDTH div 2), LScreen.X);
  Assert.AreEqual((10 + 6) * (SPRITE_WIDTH div 4), LScreen.Y);
  // the middle of the diamond of the tile
  FCamera.ConvertScreenToMap(LScreen.X + SPRITE_WIDTH div 2, LScreen.Y + SPRITE_HEIGHT - SPRITE_WIDTH div 4, LX, LY);
  Assert.AreEqual(10, LX);
  Assert.AreEqual(6, LY);
end;

procedure TTestXcomCamera.ConvertireUnVoxelDovrebbeDareLoStessoPostoDellaTegolaPiuLOffset;
var
  LTile: TXcomPosition;
  LVoxel: TXcomPosition;
begin
  FCamera.MapOffset := TXcomPosition.Make(7, 9, 0);
  LTile := FCamera.ConvertMapToScreen(TXcomPosition.Make(4, 3, 1));
  // the voxel at the origin of the tile: no shift inside it
  LVoxel := FCamera.ConvertVoxelToScreen(TXcomPosition.Make(4 * 16, 3 * 16, 1 * 24));
  Assert.AreEqual(LTile.X + 7 + SPRITE_WIDTH div 2, LVoxel.X);
  Assert.AreEqual(LTile.Y + 9 + SPRITE_HEIGHT div 2, LVoxel.Y);
  // a voxel 8 along x and 4 along y inside the tile and 6 above its floor
  LVoxel := FCamera.ConvertVoxelToScreen(TXcomPosition.Make(4 * 16 + 8, 3 * 16 + 4, 1 * 24 + 6));
  Assert.AreEqual(LTile.X + 7 + SPRITE_WIDTH div 2 + 4, LVoxel.X);
  Assert.AreEqual(LTile.Y + 9 + SPRITE_HEIGHT div 2 + 4 + 2 - 6, LVoxel.Y);
end;

procedure TTestXcomCamera.TogliereOMettereTuttiIPianiDovrebbeAlternare;
begin
  Assert.AreEqual(2, FCamera.ToggleShowAllLayers);
  Assert.IsTrue(FCamera.ShowAllLayers);
  Assert.AreEqual(1, FCamera.ToggleShowAllLayers);
  Assert.IsFalse(FCamera.ShowAllLayers);
end;

procedure TTestXcomCamera.UnaTegolaAlCentroDovrebbeEssereSuLoSchermo;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0));
  Assert.IsTrue(FCamera.IsOnScreen(TXcomPosition.Make(20, 30, 0), False, 0, False));
end;

procedure TTestXcomCamera.UnaTegolaMoltoLontanaNonDovrebbeEssereSuLoSchermo;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0));
  Assert.IsFalse(FCamera.IsOnScreen(TXcomPosition.Make(0, 49, 0), False, 0, False));
end;

procedure TTestXcomCamera.UnaTegolaSuUnaUnitaInMovimentoDovrebbeAverePiuMargine;
var
  LPosition: TXcomPosition;
  LScreenX: Integer;
begin
  // the tile just past the right edge of the screen: the unit that walks is still drawn with the boundary
  FCamera.MapOffset := TXcomPosition.Make(0, 0, 0);
  LPosition := TXcomPosition.Make(19, 0, 0);
  LScreenX := FCamera.ConvertMapToScreen(LPosition).X + SPRITE_WIDTH div 2;
  Assert.IsTrue(LScreenX >= SCREEN_WIDTH, 'the test tile is on the screen');
  Assert.IsFalse(FCamera.IsOnScreen(LPosition, False, 0, False));
  Assert.IsTrue(FCamera.IsOnScreen(LPosition, True, 0, False));
end;

procedure TTestXcomCamera.UnaUnitaInMovimentoFuoriDalloSchermoNonDovrebbeEssereVisibile;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0));
  Assert.IsFalse(FCamera.IsOnScreen(TXcomPosition.Make(0, 49, 0), True, 0, True));
end;

procedure TTestXcomCamera.UnaUnitaInMovimentoSopraIPulsantiDovrebbeEssereVisibile;
begin
  FCamera.CenterOnPosition(TXcomPosition.Make(20, 30, 0));
  Assert.IsTrue(FCamera.IsOnScreen(TXcomPosition.Make(20, 30, 0), True, 0, False));
end;

procedure TTestXcomCamera.UnaUnitaInMovimentoDietroIlPannelloDeiPulsantiNonDovrebbeEssereVisibile;
begin
  // an icon panel as wide as the screen has no sides: under it nothing is seen
  NewCamera(SCREEN_WIDTH);
  FCamera.MapOffset := TXcomPosition.Make(0, 0, 0);
  // the tile 14,4: x of the screen 160 + 16, y 176 under the line of the icon panel (144)
  Assert.IsFalse(FCamera.IsOnScreen(TXcomPosition.Make(14, 4, 0), True, 0, False));
end;

procedure TTestXcomCamera.UnaUnitaInMovimentoAiLatiDelPannelloDovrebbeEssereVisibile;
begin
  FCamera.MapOffset := TXcomPosition.Make(0, 0, 0);
  // x 16 and y 176: under the line of the icon panel (100 wide) but at its left side
  Assert.IsTrue(FCamera.IsOnScreen(TXcomPosition.Make(9, 9, 0), True, 0, False));
  // x 176: behind the panel, between its sides
  Assert.IsFalse(FCamera.IsOnScreen(TXcomPosition.Make(14, 4, 0), True, 0, False));
end;

procedure TTestXcomCamera.UnaUnitaGrandeDovrebbeAbbassareIlPuntoDiControllo;
begin
  FCamera.MapOffset := TXcomPosition.Make(0, 0, 0);
  // tile 10,10: the check point of a tile is at y 192 (under the last 10 rows of the screen), the one of a unit is 8 higher
  Assert.IsFalse(FCamera.IsOnScreen(TXcomPosition.Make(10, 10, 0), False, 0, False));
  Assert.IsTrue(FCamera.IsOnScreen(TXcomPosition.Make(10, 10, 0), False, 1, False));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomCamera);

end.
