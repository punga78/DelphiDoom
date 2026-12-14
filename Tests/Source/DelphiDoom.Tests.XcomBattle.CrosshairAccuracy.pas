{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the accuracy on the crosshair (issue 209)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.CrosshairAccuracy;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomBattle.CrosshairAccuracy;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomCrosshairAccuracy = class
  strict private
    FRanges: TXcomShotRanges;
  public
    [Setup]
    procedure Setup;
    [Test]
    [TestCase('mirato in portata', 'AIMED,100,True,60,IN')]
    [TestCase('mirato oltre la portata', 'AIMED,900,True,40,ADJUSTED')]
    [TestCase('istantaneo con la sua portata', 'SNAP,400,True,50,ADJUSTED')]
    [TestCase('istantaneo senza UFO extender usa la mirata', 'SNAP,400,False,60,IN')]
    [TestCase('raffica con la sua portata', 'AUTO,100,True,54,ADJUSTED')]
    [TestCase('raffica senza UFO extender usa la mirata', 'AUTO,100,False,60,IN')]
    [TestCase('la distanza si arrotonda in su', 'AIMED,401,True,58,ADJUSTED')]
    [TestCase('nessuna probabilita', 'AIMED,10000,True,0,NONE')]
    procedure DovrebbeDareIlValoreEIlColore(const AShot: string; ADistanceSquared: Integer; AExtender: Boolean;
      AValue: Integer; const ATone: string);
    [Test]
    procedure DovrebbeTogliereLaPrecisioneSottoLaDistanzaMinima;
    [Test]
    [TestCase('oltre il massimo', '5,36,True')]
    [TestCase('portata 1 in diagonale', '1,3,False')]
    [TestCase('portata 1 troppo lontano', '1,4,True')]
    [TestCase('portata 2 in diagonale', '2,6,False')]
    [TestCase('portata 2 troppo lontano', '2,8,True')]
    procedure DovrebbeDareZeroOltreLaGittataMassima(AMaxRange, ADistanceSquared: Integer; AOutOfRange: Boolean);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.XcomBattle.Types;

const
  BASE_ACCURACY = 60;

procedure TTestXcomCrosshairAccuracy.Setup;
begin
  FRanges := Default(TXcomShotRanges);
  FRanges.AimRange := 20;
  FRanges.SnapRange := 15;
  FRanges.AutoRange := 7;
  FRanges.MaxRange := 200;
  FRanges.Dropoff := 2;
end;

procedure TTestXcomCrosshairAccuracy.DovrebbeDareIlValoreEIlColore(const AShot: string; ADistanceSquared: Integer;
  AExtender: Boolean; AValue: Integer; const ATone: string);
var
  LAction: Integer;
  LTone: TXcomAccuracyTone;
  LReading: TXcomAccuracyReading;
begin
  if AShot = 'AIMED' then
    LAction := BA_AIMEDSHOT
  else if AShot = 'SNAP' then
    LAction := BA_SNAPSHOT
  else
    LAction := BA_AUTOSHOT;
  if ATone = 'IN' then
    LTone := atInRange
  else if ATone = 'ADJUSTED' then
    LTone := atAdjusted
  else
    LTone := atNone;
  LReading := TXcomCrosshairAccuracy.Evaluate(BASE_ACCURACY, ADistanceSquared, LAction, FRanges, AExtender);
  Assert.AreEqual(AValue, LReading.Value);
  Assert.AreEqual(Ord(LTone), Ord(LReading.Tone));
end;

procedure TTestXcomCrosshairAccuracy.DovrebbeTogliereLaPrecisioneSottoLaDistanzaMinima;
var
  LReading: TXcomAccuracyReading;
begin
  FRanges.MinRange := 5;
  LReading := TXcomCrosshairAccuracy.Evaluate(BASE_ACCURACY, 4, BA_AIMEDSHOT, FRanges, True);
  Assert.AreEqual(54, LReading.Value);
  Assert.AreEqual(Ord(atAdjusted), Ord(LReading.Tone));
end;

procedure TTestXcomCrosshairAccuracy.DovrebbeDareZeroOltreLaGittataMassima(AMaxRange, ADistanceSquared: Integer;
  AOutOfRange: Boolean);
var
  LReading: TXcomAccuracyReading;
begin
  FRanges.MaxRange := AMaxRange;
  LReading := TXcomCrosshairAccuracy.Evaluate(BASE_ACCURACY, ADistanceSquared, BA_AIMEDSHOT, FRanges, True);
  if AOutOfRange then
  begin
    Assert.AreEqual(0, LReading.Value);
    Assert.AreEqual(Ord(atNone), Ord(LReading.Tone));
  end
  else
    Assert.AreEqual(BASE_ACCURACY, LReading.Value);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomCrosshairAccuracy);

end.
