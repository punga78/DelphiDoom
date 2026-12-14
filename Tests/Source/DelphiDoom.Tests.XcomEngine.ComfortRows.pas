{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the settings of the comforts (issues 210, 215)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.ComfortRows;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomComfortRows = class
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
    procedure ITastiDovrebberoAvereUnPredefinitoEPotersiCambiare;
    [Test]
    procedure UnaRigaCheNonCEDovrebbeSollevare;
    [Test]
    procedure LaPrecisioneSulMirinoDovrebbeEssereSpentaDiPredefinito;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ComfortOptions, DelphiDoom.XcomEngine.ComfortRows;

procedure TTestXcomComfortRows.Setup;
begin
  FOptions := TXcomOptions.Create;
  FRows := TXcomComfortRows.Create(FOptions);
end;

procedure TTestXcomComfortRows.TearDown;
begin
  FRows := nil;
  FreeAndNil(FOptions);
end;

procedure TTestXcomComfortRows.DovrebberoEssereSpenteSenzaNullaNelFile;
begin
  Assert.AreEqual(3, FRows.Count);
  Assert.IsFalse(FRows.IsOn(0));
  Assert.IsFalse(FRows.IsOn(1));
  Assert.IsFalse(TXcomComfortOptions.RotateSaves(FOptions));
  Assert.IsFalse(TXcomComfortOptions.UndoMove(FOptions));
  Assert.AreEqual(0, Integer(FOptions.UnknownOptions.Count), 'reading writes nothing');
end;

procedure TTestXcomComfortRows.DovrebbeAccendereUnaRigaSenzaToccareLAltra;
begin
  FRows.SetOn(1, True);
  Assert.IsTrue(TXcomComfortOptions.UndoMove(FOptions));
  Assert.IsFalse(TXcomComfortOptions.RotateSaves(FOptions));
  FRows.SetOn(0, True);
  FRows.SetOn(1, False);
  Assert.IsTrue(TXcomComfortOptions.RotateSaves(FOptions));
  Assert.IsFalse(TXcomComfortOptions.UndoMove(FOptions));
end;

procedure TTestXcomComfortRows.ITastiDovrebberoAvereUnPredefinitoEPotersiCambiare;
begin
  Assert.AreEqual(TXcomComfortOptions.DEFAULT_NEXT_UNMOVED_KEY, TXcomComfortOptions.NextUnmovedKey(FOptions));
  Assert.AreEqual(TXcomComfortOptions.DEFAULT_UNDO_MOVE_KEY, TXcomComfortOptions.UndoMoveKey(FOptions));
  FOptions.UnknownOptions.AddOrSetValue(TXcomComfortOptions.UNDO_MOVE_KEY_ID, '122');
  Assert.AreEqual(122, TXcomComfortOptions.UndoMoveKey(FOptions));
  FOptions.UnknownOptions.AddOrSetValue(TXcomComfortOptions.UNDO_MOVE_KEY_ID, 'u');
  Assert.AreEqual(TXcomComfortOptions.DEFAULT_UNDO_MOVE_KEY, TXcomComfortOptions.UndoMoveKey(FOptions));
end;

procedure TTestXcomComfortRows.UnaRigaCheNonCEDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      FRows.IsOn(3);
    end, EArgumentOutOfRangeException);
end;

procedure TTestXcomComfortRows.LaPrecisioneSulMirinoDovrebbeEssereSpentaDiPredefinito;
begin
  Assert.IsFalse(FRows.IsOn(2));
  Assert.IsFalse(TXcomComfortOptions.CrosshairAccuracy(FOptions));
  FRows.SetOn(2, True);
  Assert.IsTrue(TXcomComfortOptions.CrosshairAccuracy(FOptions));
  Assert.IsFalse(TXcomComfortOptions.UndoMove(FOptions));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomComfortRows);

end.
