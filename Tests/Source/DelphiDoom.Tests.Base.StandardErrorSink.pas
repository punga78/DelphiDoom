{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineStandardErrorSink (-nowindow, issue #47)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.StandardErrorSink;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Logging.LogSink.Intf;

type
  /// <summary>
  ///   The sink of the standard error of a run without a window: it copies the channel of the error file and
  ///   nothing else; the writer is a fake that keeps the texts
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseStandardErrorSink = class
  strict private
    FWritten: TArray<string>;
    FSink: ILogSink;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCopiareIlTestoDelFileDegliErrori;
    [Test]
    procedure DovrebbeIgnorareUscitaEFinestraDiDialogo;
    [Test]
    procedure DovrebbeConservareOrdineETestoComEra;
    [Test]
    procedure DovrebbeRifiutareUnoScrittoreNil;
  end;

implementation

uses
  DelphiDoom.Engine.Log.StandardErrorSink,
  DelphiDoom.Logging.Types;

{ TTestBaseStandardErrorSink }

procedure TTestBaseStandardErrorSink.Setup;
begin
  FWritten := nil;
  FSink := TEngineStandardErrorSink.Create(
    procedure(AText: string)
    begin
      FWritten := FWritten + [AText];
    end);
end;

procedure TTestBaseStandardErrorSink.TearDown;
begin
  FSink := nil;
  FWritten := nil;
end;

procedure TTestBaseStandardErrorSink.DovrebbeCopiareIlTestoDelFileDegliErrori;
begin
  FSink.Write(TLogChannel.ErrorFile, 'I_Error: P_SetupLevel(): broken map'#13#10);
  Assert.AreEqual(1, Integer(Length(FWritten)));
  Assert.AreEqual('I_Error: P_SetupLevel(): broken map'#13#10, FWritten[0]);
end;

procedure TTestBaseStandardErrorSink.DovrebbeIgnorareUscitaEFinestraDiDialogo;
begin
  // the dialog has the same text as the error file: copying both would write the error twice
  FSink.Write(TLogChannel.Output, 'M_Init: Init miscellaneous info.');
  FSink.Write(TLogChannel.Dialog, 'P_SetupLevel(): broken map');
  Assert.AreEqual(0, Integer(Length(FWritten)));
end;

procedure TTestBaseStandardErrorSink.DovrebbeConservareOrdineETestoComEra;
begin
  FSink.Write(TLogChannel.ErrorFile, 'Warning: first');
  FSink.Write(TLogChannel.Output, 'ignored');
  FSink.Write(TLogChannel.ErrorFile, '');
  FSink.Write(TLogChannel.ErrorFile, 'Warning: s'#$00E8'cond');
  Assert.AreEqual(3, Integer(Length(FWritten)));
  Assert.AreEqual('Warning: first', FWritten[0]);
  Assert.AreEqual('', FWritten[1]);
  Assert.AreEqual('Warning: s'#$00E8'cond', FWritten[2]);
end;

procedure TTestBaseStandardErrorSink.DovrebbeRifiutareUnoScrittoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineStandardErrorSink.Create(nil).Free;
    end, EArgumentNilException);
end;

end.
