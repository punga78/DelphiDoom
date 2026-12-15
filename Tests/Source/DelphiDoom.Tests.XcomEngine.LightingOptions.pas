{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the settings of the light of the battle in true   }
{  color (issue 211): off by default, one row each                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.LightingOptions;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf,
  DelphiDoom.XcomEngine.LightingOptions;

type
  [TestFixture]
  [Category('XcomEngine')]
  TTestXcomLightingOptions = class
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
    procedure UnaRigaCheNonCEDovrebbeSollevare;
  end;

implementation

procedure TTestXcomLightingOptions.Setup;
begin
  FOptions := TXcomOptions.Create;
  FRows := TXcomLightingOptions.Create(FOptions);
end;

procedure TTestXcomLightingOptions.TearDown;
begin
  FRows := nil;
  FOptions.Free;
end;

procedure TTestXcomLightingOptions.DovrebberoEssereSpenteSenzaNullaNelFile;
var
  LIndex: Integer;
begin
  Assert.AreEqual(4, FRows.Count);
  for LIndex := 0 to FRows.Count - 1 do
    Assert.IsFalse(FRows.IsOn(LIndex));
  Assert.IsFalse(TXcomLightingOptions.SmoothLight(FOptions));
  Assert.IsFalse(TXcomLightingOptions.Glows(FOptions));
  Assert.IsFalse(TXcomLightingOptions.SoftShadows(FOptions));
  Assert.IsFalse(TXcomLightingOptions.VaporColors(FOptions));
end;

procedure TTestXcomLightingOptions.DovrebbeAccendereSoloLaRigaScelta;
begin
  FRows.SetOn(1, True);
  Assert.IsTrue(TXcomLightingOptions.Glows(FOptions));
  Assert.IsFalse(TXcomLightingOptions.SmoothLight(FOptions));
  Assert.IsFalse(TXcomLightingOptions.SoftShadows(FOptions));
  Assert.IsFalse(TXcomLightingOptions.VaporColors(FOptions));
  FRows.SetOn(1, False);
  Assert.IsFalse(TXcomLightingOptions.Glows(FOptions));
end;

procedure TTestXcomLightingOptions.UnaRigaCheNonCEDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      FRows.IsOn(4);
    end, EArgumentOutOfRangeException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLightingOptions);

end.
