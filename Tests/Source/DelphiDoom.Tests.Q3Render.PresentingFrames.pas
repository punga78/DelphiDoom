{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - frames that end on the screen }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.PresentingFrames;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Context.Intf,
  DelphiDoom.Tests.Q3Render.FramesFake, DelphiDoom.Tests.Q3Render.GlContextFake;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3PresentingFrames = class
  strict private
    FInner: TQ3FakeRenderFrames;
    FContext: TQ3FakeGlContext;
    FInnerKeeper: IQ3RenderFrames;
    FContextKeeper: IQ3GlContext;
    FFrames: IQ3RenderFrames;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaFineDelFrameDovrebbeScambiareIBufferUnaVolta;
    [Test]
    procedure UnFrameAbbandonatoNonDovrebbeEssereMostrato;
    [Test]
    procedure UnaFineFallitaNonDovrebbeScambiareIBuffer;
    [Test]
    procedure ITotaliDovrebberoEssereQuelliDelRenderer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Context.PresentingFrames;

procedure TTestQ3PresentingFrames.Setup;
begin
  FInner := TQ3FakeRenderFrames.Create;
  FInnerKeeper := FInner;
  FContext := TQ3FakeGlContext.Create(nil);
  FContextKeeper := FContext;
  FFrames := TQ3PresentingFrames.Create(FInnerKeeper, FContextKeeper);
end;

procedure TTestQ3PresentingFrames.TearDown;
begin
  FFrames := nil;
  FInnerKeeper := nil;
  FContextKeeper := nil;
end;

procedure TTestQ3PresentingFrames.LaFineDelFrameDovrebbeScambiareIBufferUnaVolta;
begin
  FFrames.BeginFrame;
  Assert.AreEqual<Integer>(0, FContext.Presents);
  FFrames.EndFrame('1');
  Assert.AreEqual<Integer>(1, FContext.Presents);
  Assert.AreEqual('begin|end 1', string.Join('|', FInner.Lines.ToStringArray));
end;

procedure TTestQ3PresentingFrames.UnFrameAbbandonatoNonDovrebbeEssereMostrato;
begin
  FFrames.BeginFrame;
  FFrames.AbortFrame;
  Assert.AreEqual<Integer>(0, FContext.Presents);
  Assert.AreEqual('begin|abort', string.Join('|', FInner.Lines.ToStringArray));
end;

procedure TTestQ3PresentingFrames.UnaFineFallitaNonDovrebbeScambiareIBuffer;
begin
  FInner.FailOnEnd := True;
  FFrames.BeginFrame;
  Assert.WillRaise(
    procedure
    begin
      FFrames.EndFrame('1');
    end, EQ3RenderException);
  Assert.AreEqual<Integer>(0, FContext.Presents);
end;

procedure TTestQ3PresentingFrames.ITotaliDovrebberoEssereQuelliDelRenderer;
begin
  Assert.AreEqual<Integer>(3, FFrames.Totals.Frames);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PresentingFrames);

end.
