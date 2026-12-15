{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the settings of the smoother drawing of the       }
{  battle (issues 207 and 208): off by default, one row each                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.SmoothingOptions;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf,
  DelphiDoom.XcomEngine.SmoothingOptions;

type
  [TestFixture]
  [Category('XcomEngine')]
  TTestXcomSmoothingOptions = class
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
    procedure DovrebbeAccendereUnaRigaSenzaToccareLAltra;
    [Test]
    procedure UnaRigaCheNonCEDovrebbeSollevare;
  end;

implementation

procedure TTestXcomSmoothingOptions.Setup;
begin
  FOptions := TXcomOptions.Create;
  FRows := TXcomSmoothingOptions.Create(FOptions);
end;

procedure TTestXcomSmoothingOptions.TearDown;
begin
  FRows := nil;
  FOptions.Free;
end;

procedure TTestXcomSmoothingOptions.DovrebberoEssereSpenteSenzaNullaNelFile;
begin
  Assert.AreEqual(3, FRows.Count);
  Assert.IsFalse(FRows.IsOn(0));
  Assert.IsFalse(FRows.IsOn(1));
  Assert.IsFalse(FRows.IsOn(2));
  Assert.IsFalse(TXcomSmoothingOptions.SmoothCamera(FOptions));
  Assert.IsFalse(TXcomSmoothingOptions.SmoothSprites(FOptions));
  Assert.IsFalse(TXcomSmoothingOptions.SmoothMovement(FOptions));
end;

procedure TTestXcomSmoothingOptions.DovrebbeAccendereUnaRigaSenzaToccareLAltra;
begin
  FRows.SetOn(1, True);
  Assert.IsTrue(TXcomSmoothingOptions.SmoothMovement(FOptions));
  Assert.IsFalse(TXcomSmoothingOptions.SmoothSprites(FOptions));
  FRows.SetOn(1, False);
  Assert.IsFalse(TXcomSmoothingOptions.SmoothMovement(FOptions));
  FRows.SetOn(2, True);
  Assert.IsTrue(TXcomSmoothingOptions.SmoothCamera(FOptions));
  Assert.IsFalse(TXcomSmoothingOptions.SmoothMovement(FOptions));
end;

procedure TTestXcomSmoothingOptions.UnaRigaCheNonCEDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      FRows.IsOn(3);
    end, EArgumentOutOfRangeException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSmoothingOptions);

end.
