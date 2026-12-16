{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the setting of the HD pack of sprites (issue      }
{  217): off by default, one row                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.HdSpriteOptions;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf,
  DelphiDoom.XcomEngine.HdSpriteOptions;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdSpriteOptions = class
  strict private
    FOptions: TXcomOptions;
    FRows: IXcomExtraOptions;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeEssereSpentaSenzaNullaNelFile;
    [Test]
    procedure DovrebbeAccendersiESpegnersiNelleOpzioni;
    [Test]
    procedure UnaRigaCheNonCEDovrebbeSollevare;
  end;

implementation

procedure TTestXcomHdSpriteOptions.Setup;
begin
  FOptions := TXcomOptions.Create;
  FRows := TXcomHdSpriteOptions.Create(FOptions);
end;

procedure TTestXcomHdSpriteOptions.TearDown;
begin
  FRows := nil;
  FOptions.Free;
end;

procedure TTestXcomHdSpriteOptions.DovrebbeEssereSpentaSenzaNullaNelFile;
begin
  Assert.AreEqual(1, FRows.Count);
  Assert.IsFalse(FRows.IsOn(0));
  Assert.IsFalse(TXcomHdSpriteOptions.HdSprites(FOptions));
  Assert.AreEqual('DELPHIDOOM', FRows.Heading);
end;

procedure TTestXcomHdSpriteOptions.DovrebbeAccendersiESpegnersiNelleOpzioni;
begin
  FRows.SetOn(0, True);
  Assert.IsTrue(TXcomHdSpriteOptions.HdSprites(FOptions));
  Assert.AreEqual('true', FOptions.UnknownOptions[TXcomHdSpriteOptions.HD_SPRITES_ID]);
  FRows.SetOn(0, False);
  Assert.IsFalse(FRows.IsOn(0));
end;

procedure TTestXcomHdSpriteOptions.UnaRigaCheNonCEDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      FRows.Title(1);
    end, EArgumentOutOfRangeException);
end;

end.
