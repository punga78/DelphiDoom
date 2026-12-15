{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the settings of the finish of the globe in true   }
{  color (issue 212): off by default, one row each                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.GlobeOptions;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf,
  DelphiDoom.XcomEngine.GlobeOptions;

type
  [TestFixture]
  [Category('XcomEngine')]
  TTestXcomGlobeOptions = class
  strict private
    FOptions: TXcomOptions;
    FRows: IXcomExtraOptions;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebberoEssereSpenteSenzaNullaNelFile;
    [Test]
    procedure DovrebbeAccendereSoloLaRigaScelta;
    [Test]
    procedure UnaRigaSpentaDopoAccesaDovrebbeTornareFalsa;
    [Test]
    procedure TuttiESoloQuestiDovrebberoFarRisultareAcceso;
    [Test]
    procedure UnaRigaCheNonCEDovrebbeSollevare;
    [Test]
    procedure SenzaOpzioniDovrebbeSollevare;
  end;

implementation

procedure TTestXcomGlobeOptions.Setup;
begin
  FOptions := TXcomOptions.Create;
  FRows := TXcomGlobeOptions.Create(FOptions);
end;

procedure TTestXcomGlobeOptions.TearDown;
begin
  FRows := nil;
  FOptions.Free;
end;

procedure TTestXcomGlobeOptions.DovrebberoEssereSpenteSenzaNullaNelFile;
var
  LIndex: Integer;
begin
  Assert.AreEqual(3, FRows.Count);
  for LIndex := 0 to FRows.Count - 1 do
    Assert.IsFalse(FRows.IsOn(LIndex));
  Assert.IsFalse(TXcomGlobeOptions.Atmosphere(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.Clouds(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.CityLights(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.Any(FOptions));
  Assert.AreEqual(0, FOptions.UnknownOptions.Count);
end;

procedure TTestXcomGlobeOptions.DovrebbeAccendereSoloLaRigaScelta;
begin
  FRows.SetOn(1, True);
  Assert.IsTrue(TXcomGlobeOptions.Clouds(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.Atmosphere(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.CityLights(FOptions));
  Assert.IsTrue(FRows.IsOn(1));
  Assert.IsTrue(TXcomGlobeOptions.Any(FOptions));
end;

procedure TTestXcomGlobeOptions.UnaRigaSpentaDopoAccesaDovrebbeTornareFalsa;
begin
  FRows.SetOn(0, True);
  FRows.SetOn(0, False);
  Assert.IsFalse(TXcomGlobeOptions.Atmosphere(FOptions));
  Assert.IsFalse(TXcomGlobeOptions.Any(FOptions));
end;

procedure TTestXcomGlobeOptions.TuttiESoloQuestiDovrebberoFarRisultareAcceso;
begin
  FOptions.UnknownOptions.AddOrSetValue('globeCityLights', 'true');
  Assert.IsTrue(TXcomGlobeOptions.CityLights(FOptions));
  Assert.IsTrue(FRows.IsOn(2));
  Assert.IsFalse(FRows.IsOn(0));
end;

procedure TTestXcomGlobeOptions.UnaRigaCheNonCEDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      FRows.Title(3);
    end, EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      FRows.SetOn(-1, True);
    end, EArgumentOutOfRangeException);
end;

procedure TTestXcomGlobeOptions.SenzaOpzioniDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomGlobeOptions.Create(nil);
    end, EArgumentNilException);
end;

end.
