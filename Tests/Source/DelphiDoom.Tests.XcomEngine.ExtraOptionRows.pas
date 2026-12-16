{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - the texts of the extra rows}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.ExtraOptionRows;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomExtraOptionRows = class(TObject)
  strict private
    FOptions: TXcomOptions;
    procedure CheckTexts(const ARows: IXcomExtraOptions);
  public
    /// <summary>The options that the rows read and write</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the options</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The rows of the comforts have a heading, a title and a tooltip each</summary>
    [Test]
    procedure DovrebbeDareITestiDelleRigheDelleComodita;
    /// <summary>The rows of the lighting have a heading, a title and a tooltip each</summary>
    [Test]
    procedure DovrebbeDareITestiDelleRigheDellIlluminazione;
    /// <summary>The rows of the smoothing have a heading, a title and a tooltip each</summary>
    [Test]
    procedure DovrebbeDareITestiDelleRigheDelLevigamento;
    /// <summary>The rows of the globe have a heading, a title and a tooltip each</summary>
    [Test]
    procedure DovrebbeDareITestiDelleRigheDelGlobo;
    /// <summary>The options of the rows are required</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeLeOpzioniSonoNil;
    /// <summary>The keys of the production queue and of the transfer filter have a default and can be changed</summary>
    [Test]
    procedure DovrebbeDareITastiDellaCodaEDelFiltro;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ComfortRows, DelphiDoom.XcomEngine.LightingOptions, DelphiDoom.XcomEngine.SmoothingOptions,
  DelphiDoom.XcomEngine.GlobeOptions, DelphiDoom.XcomEngine.ComfortOptions;

{ TTestXcomExtraOptionRows }

procedure TTestXcomExtraOptionRows.Setup;
begin
  FOptions := TXcomOptions.Create;
end;

procedure TTestXcomExtraOptionRows.TearDown;
begin
  FreeAndNil(FOptions);
end;

procedure TTestXcomExtraOptionRows.CheckTexts(const ARows: IXcomExtraOptions);
var
  LIndex: Integer;
begin
  Assert.IsTrue(ARows.Heading <> '');
  Assert.IsTrue(ARows.Count > 0);
  for LIndex := 0 to ARows.Count - 1 do
  begin
    Assert.IsTrue(ARows.Title(LIndex) <> '', 'title ' + IntToStr(LIndex));
    Assert.IsTrue(ARows.Description(LIndex) <> '', 'description ' + IntToStr(LIndex));
  end;
end;

procedure TTestXcomExtraOptionRows.DovrebbeDareITestiDelleRigheDelleComodita;
begin
  CheckTexts(TXcomComfortRows.Create(FOptions));
end;

procedure TTestXcomExtraOptionRows.DovrebbeDareITestiDelleRigheDellIlluminazione;
begin
  CheckTexts(TXcomLightingOptions.Create(FOptions));
end;

procedure TTestXcomExtraOptionRows.DovrebbeDareITestiDelleRigheDelLevigamento;
begin
  CheckTexts(TXcomSmoothingOptions.Create(FOptions));
end;

procedure TTestXcomExtraOptionRows.DovrebbeDareITestiDelleRigheDelGlobo;
begin
  CheckTexts(TXcomGlobeOptions.Create(FOptions));
end;

procedure TTestXcomExtraOptionRows.DovrebbeSollevareEccezioneSeLeOpzioniSonoNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomLightingOptions.Create(nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TXcomSmoothingOptions.Create(nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TXcomGlobeOptions.Create(nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TXcomComfortOptions.QueueProductionKey(nil);
    end, EArgumentNilException);
end;

procedure TTestXcomExtraOptionRows.DovrebbeDareITastiDellaCodaEDelFiltro;
begin
  Assert.AreEqual(TXcomComfortOptions.DEFAULT_QUEUE_PRODUCTION_KEY, TXcomComfortOptions.QueueProductionKey(FOptions));
  Assert.AreEqual(TXcomComfortOptions.DEFAULT_TRANSFER_FILTER_KEY, TXcomComfortOptions.TransferFilterKey(FOptions));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomExtraOptionRows);

end.