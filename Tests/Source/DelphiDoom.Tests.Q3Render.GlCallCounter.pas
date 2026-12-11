{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - the recorder that only counts }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.GlCallCounter;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Intf;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3GlCallCounter = class
  strict private
    FCounter: IQ3GlCallCounter;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeContareLeChiamateDeiFrameChiusiSenzaTenereTesto;
    [Test]
    procedure UnFrameScartatoNonDovrebbeContare;
    [Test]
    procedure DueAperturePrimaDellaChiusuraDovrebberoEssereUnErrore;
  end;

implementation

uses
  DelphiDoom.OpenGl.Recorder.Types, DelphiDoom.Q3Render.Factory;

procedure TTestQ3GlCallCounter.Setup;
begin
  FCounter := TQ3RenderFactory.CreateGlCallCounter;
end;

procedure TTestQ3GlCallCounter.DovrebbeContareLeChiamateDeiFrameChiusiSenzaTenereTesto;
begin
  FCounter.Call('glFinish()');
  FCounter.BeginFrame;
  FCounter.Call('glFinish()');
  FCounter.Call('glFinish()');
  FCounter.EndFrame('1');
  FCounter.BeginFrame;
  FCounter.Call('glFinish()');
  FCounter.EndFrame('2');
  Assert.AreEqual<Int64>(3, FCounter.CallCount, 'la chiamata fuori dai frame non conta');
  Assert.AreEqual<Integer>(2, FCounter.FrameCount);
  Assert.AreEqual<Int64>(0, FCounter.Stream.Size);
end;

procedure TTestQ3GlCallCounter.UnFrameScartatoNonDovrebbeContare;
begin
  FCounter.BeginFrame;
  FCounter.Call('glFinish()');
  FCounter.DiscardFrame;
  Assert.IsFalse(FCounter.InFrame);
  Assert.AreEqual<Int64>(0, FCounter.CallCount);
  Assert.AreEqual<Integer>(0, FCounter.FrameCount);
end;

procedure TTestQ3GlCallCounter.DueAperturePrimaDellaChiusuraDovrebberoEssereUnErrore;
begin
  FCounter.BeginFrame;
  Assert.WillRaise(
    procedure
    begin
      FCounter.BeginFrame;
    end, EGlRecorderException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3GlCallCounter);

end.
