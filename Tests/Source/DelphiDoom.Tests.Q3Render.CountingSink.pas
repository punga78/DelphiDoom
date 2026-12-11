{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - the sink that counts          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.CountingSink;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3GlCountingSink = class
  public
    [Test]
    procedure DovrebbePassareLaChiamataEContarlaNelFrame;
    [Test]
    procedure SenzaDestinazioneOContatoreDovrebbeSollevare;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Q3Render.Backend.Gl.DispatchSink,
  DelphiDoom.Q3Render.Backend.Gl.CountingSink, DelphiDoom.Tests.Q3Render.GlApiFake;

procedure TTestQ3GlCountingSink.DovrebbePassareLaChiamataEContarlaNelFrame;
var
  LApi: TQ3FakeGlApi;
  LApiKeeper: IQ3GlApi;
  LCounter: IQ3GlCallCounter;
  LSink: IQ3GlSink;
begin
  LApi := TQ3FakeGlApi.Create;
  LApiKeeper := LApi;
  LCounter := TQ3RenderFactory.CreateGlCallCounter;
  LSink := TQ3GlCountingSink.Create(TQ3GlDispatchSink.Create(LApiKeeper), LCounter);
  LCounter.BeginFrame;
  LSink.Call('glFinish', []);
  LCounter.EndFrame('1');
  Assert.AreEqual<Integer>(1, LApi.Count('Finish'));
  Assert.AreEqual<Int64>(1, LCounter.CallCount);
end;

procedure TTestQ3GlCountingSink.SenzaDestinazioneOContatoreDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    var
      LSink: IQ3GlSink;
    begin
      LSink := TQ3GlCountingSink.Create(nil, TQ3RenderFactory.CreateGlCallCounter);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    var
      LSink: IQ3GlSink;
    begin
      LSink := TQ3GlCountingSink.Create(TQ3GlDispatchSink.Create(TQ3FakeGlApi.Create), nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3GlCountingSink);

end.
