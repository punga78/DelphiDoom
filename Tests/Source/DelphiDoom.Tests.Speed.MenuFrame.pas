{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TSpeedMenuFrame                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.MenuFrame;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedMenuFrame = class(TObject)
  strict private
    FScreen: TBytes;
    function Pixel(const AX, AY: Integer): Byte;
    function Screen: PByte;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeDisegnareICantiDellaCorniceConIColoriDelFork;
    [Test]
    procedure DovrebbeRiempireLInternoDellaCornice;
    [Test]
    procedure DovrebbeLasciareStareIPixelFuoriDallaCornice;
    [Test]
    procedure DovrebbeNonScrivereFuoriDalloSchermo;
    [Test]
    procedure DovrebbeDisegnareLaCorniceDiUnSalvataggioComeIlFork;
    [Test]
    procedure DovrebbeRiempireIlCursoreFinoAlPunto;
    [Test]
    procedure DovrebbeUsareUnPuntoAPassoConMenoDiDuePunti;
  end;

implementation

uses
  DelphiDoom.Speed.MenuFrame;

const
  SCREEN_WIDTH = 320;
  SCREEN_HEIGHT = 200;
  BACKGROUND = 7;

{ TTestSpeedMenuFrame }

procedure TTestSpeedMenuFrame.Setup;
begin
  SetLength(FScreen, SCREEN_WIDTH * SCREEN_HEIGHT);
  FillChar(FScreen[0], Length(FScreen), BACKGROUND);
end;

function TTestSpeedMenuFrame.Pixel(const AX, AY: Integer): Byte;
begin
  Result := FScreen[AY * SCREEN_WIDTH + AX];
end;

function TTestSpeedMenuFrame.Screen: PByte;
begin
  Result := @FScreen[0];
end;

procedure TTestSpeedMenuFrame.DovrebbeDisegnareICantiDellaCorniceConIColoriDelFork;
begin
  TSpeedMenuFrame.DrawFrame(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 10, 20, 30, 40, 1, 2, 3);
  // M_Frame3d: top in the first color, bottom and left in the second, right in the first (drawn last)
  Assert.AreEqual(2, Integer(Pixel(10, 20)), 'top left: the left side is drawn after the top');
  Assert.AreEqual(1, Integer(Pixel(20, 20)));
  Assert.AreEqual(1, Integer(Pixel(30, 20)));
  Assert.AreEqual(2, Integer(Pixel(20, 40)));
  Assert.AreEqual(2, Integer(Pixel(10, 30)));
  Assert.AreEqual(1, Integer(Pixel(30, 30)));
  Assert.AreEqual(1, Integer(Pixel(30, 40)), 'bottom right: the right side is drawn last');
end;

procedure TTestSpeedMenuFrame.DovrebbeRiempireLInternoDellaCornice;
var
  LX, LY: Integer;
begin
  TSpeedMenuFrame.DrawFrame(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 10, 20, 30, 40, 1, 2, 3);
  for LY := 21 to 39 do
    for LX := 11 to 29 do
      Assert.AreEqual(3, Integer(Pixel(LX, LY)));
end;

procedure TTestSpeedMenuFrame.DovrebbeLasciareStareIPixelFuoriDallaCornice;
begin
  TSpeedMenuFrame.DrawFrame(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 10, 20, 30, 40, 1, 2, 3);
  Assert.AreEqual(BACKGROUND, Integer(Pixel(9, 20)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(31, 40)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(20, 19)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(20, 41)));
end;

procedure TTestSpeedMenuFrame.DovrebbeNonScrivereFuoriDalloSchermo;
var
  LGuarded: TBytes;
  LIndex: Integer;
begin
  // the screen in the middle of a bigger block: nothing around it may change
  SetLength(LGuarded, SCREEN_WIDTH * (SCREEN_HEIGHT + 4));
  FillChar(LGuarded[0], Length(LGuarded), BACKGROUND);
  TSpeedMenuFrame.DrawFrame(@LGuarded[SCREEN_WIDTH * 2], SCREEN_WIDTH, SCREEN_HEIGHT, -50, -50, 400, 300, 1, 2, 3);
  TSpeedMenuFrame.DrawThermo(@LGuarded[SCREEN_WIDTH * 2], SCREEN_WIDTH, SCREEN_HEIGHT, 300, 195, 16, 8, 16);
  for LIndex := 0 to SCREEN_WIDTH * 2 - 1 do
  begin
    Assert.AreEqual(BACKGROUND, Integer(LGuarded[LIndex]), 'before the screen');
    Assert.AreEqual(BACKGROUND, Integer(LGuarded[SCREEN_WIDTH * (SCREEN_HEIGHT + 2) + LIndex]), 'after the screen');
  end;
  Assert.AreEqual(3, Integer(LGuarded[SCREEN_WIDTH * 2]), 'the inside covers the whole screen');
end;

procedure TTestSpeedMenuFrame.DovrebbeDisegnareLaCorniceDiUnSalvataggioComeIlFork;
begin
  // M_Frame3d(x, y - 3, 320 - x, y + 11, 121, 123, 118)
  TSpeedMenuFrame.DrawSaveLoadBorder(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 80, 54);
  Assert.AreEqual(SPEED_MENU_FRAME_LIGHT, Integer(Pixel(160, 51)));
  Assert.AreEqual(SPEED_MENU_FRAME_DARK, Integer(Pixel(160, 65)));
  Assert.AreEqual(SPEED_MENU_FRAME_DARK, Integer(Pixel(80, 58)));
  Assert.AreEqual(SPEED_MENU_FRAME_LIGHT, Integer(Pixel(240, 58)));
  Assert.AreEqual(SPEED_MENU_FRAME_FILL, Integer(Pixel(160, 58)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(241, 58)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(160, 50)));
  Assert.AreEqual(BACKGROUND, Integer(Pixel(160, 66)));
end;

procedure TTestSpeedMenuFrame.DovrebbeRiempireIlCursoreFinoAlPunto;
var
  LColumn: Integer;
begin
  // 10 steps, dot 4 of 10: full to Round(4 / 9 * 80 + 1) = 37 (excluded)
  TSpeedMenuFrame.DrawThermo(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 40, 100, 10, 4, 10);
  Assert.AreEqual(SPEED_MENU_FRAME_LIGHT, Integer(Pixel(60, 100)));
  Assert.AreEqual(SPEED_MENU_FRAME_DARK, Integer(Pixel(60, 110)));
  Assert.AreEqual(SPEED_MENU_FRAME_LIGHT, Integer(Pixel(40 + 82, 105)), 'right side at x + width * 8 + 2');
  Assert.AreEqual(SPEED_MENU_FRAME_FILL, Integer(Pixel(41, 105)), 'column 1 is not a step');
  for LColumn := 2 to 36 do
    Assert.AreEqual(SPEED_MENU_THERMO_FULL, Integer(Pixel(40 + LColumn, 105)));
  for LColumn := 37 to 80 do
    Assert.AreEqual(SPEED_MENU_THERMO_EMPTY, Integer(Pixel(40 + LColumn, 105)));
  Assert.AreEqual(SPEED_MENU_FRAME_FILL, Integer(Pixel(40 + 36, 101)), 'row 1 is not a step');
  Assert.AreEqual(SPEED_MENU_THERMO_FULL, Integer(Pixel(40 + 36, 102)));
  Assert.AreEqual(SPEED_MENU_THERMO_FULL, Integer(Pixel(40 + 36, 108)));
  Assert.AreEqual(SPEED_MENU_FRAME_FILL, Integer(Pixel(40 + 36, 109)));
end;

procedure TTestSpeedMenuFrame.DovrebbeUsareUnPuntoAPassoConMenoDiDuePunti;
var
  LLastFull: Integer;
begin
  // the engine passes -1 when the dots are the steps: 8 steps, dot 7 of 8 is the end of the slider
  TSpeedMenuFrame.DrawThermo(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 40, 100, 8, 7, -1);
  LLastFull := Round(7 / 7 * 64 + 1) - 1;
  Assert.AreEqual(64, LLastFull);
  Assert.AreEqual(SPEED_MENU_THERMO_FULL, Integer(Pixel(40 + LLastFull, 105)));
  TSpeedMenuFrame.DrawThermo(Screen, SCREEN_WIDTH, SCREEN_HEIGHT, 40, 100, 8, 0, 1);
  Assert.AreEqual(SPEED_MENU_THERMO_EMPTY, Integer(Pixel(40 + 2, 105)));
end;

end.
