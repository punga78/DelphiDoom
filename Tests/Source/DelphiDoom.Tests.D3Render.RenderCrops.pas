{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the render crops of the render world                   }
{                                                                              }
{  The viewports of RenderViewToViewport and the sizes of CropRenderSize, as   }
{  worked out by hand from RenderSystem.cpp.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.RenderCrops;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.RenderCrops;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderCrops = class
  strict private
    FCrops: TD3RenderCrops;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlViewportDellaFinestraSenzaRitagli;
    [Test]
    procedure DovrebbeArrotondareIlRitaglioAllaPotenzaDiDueInferiore;
    [Test]
    procedure DovrebbeDimezzareIlRitaglioPiuGrandeDellaFinestra;
    [Test]
    procedure DovrebbeFermarsiAlNonoRitaglio;
    [Test]
    procedure DovrebbeRifiutareUnRitaglioVuotoOUnUncropDiTroppo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect;

{ TTestD3RenderCrops }

procedure TTestD3RenderCrops.Setup;
begin
  FCrops := TD3RenderCrops.Create;
  FCrops.Reset(640, 480);
end;

procedure TTestD3RenderCrops.TearDown;
begin
  FreeAndNil(FCrops);
end;

procedure TTestD3RenderCrops.DovrebbeDareIlViewportDellaFinestraSenzaRitagli;
var
  LRect: TD3ScreenRect;
begin
  LRect := FCrops.FullViewport;
  Assert.AreEqual(0, Integer(LRect.X1));
  Assert.AreEqual(639, Integer(LRect.X2));
  Assert.AreEqual(0, Integer(LRect.Y1));
  Assert.AreEqual(479, Integer(LRect.Y2));
  // OpenGL style: the top of the virtual screen is the top of the window
  LRect := FCrops.RenderViewToViewport(0, 0, 320, 240);
  Assert.AreEqual(319, Integer(LRect.X2));
  Assert.AreEqual(240, Integer(LRect.Y1));
  Assert.AreEqual(479, Integer(LRect.Y2));
end;

procedure TTestD3RenderCrops.DovrebbeArrotondareIlRitaglioAllaPotenzaDiDueInferiore;
var
  LRect: TD3ScreenRect;
begin
  // 200 by 100 virtual pixels in 640 by 480: 200 by 100 pixels, down to 128 by 64
  FCrops.Push(200, 100);
  Assert.AreEqual(1, FCrops.Current);
  LRect := FCrops.FullViewport;
  Assert.AreEqual(127, Integer(LRect.X2));
  Assert.AreEqual(63, Integer(LRect.Y2));
  FCrops.Pop;
  Assert.AreEqual(0, FCrops.Current);
  Assert.AreEqual(639, Integer(FCrops.FullViewport.X2));
end;

procedure TTestD3RenderCrops.DovrebbeDimezzareIlRitaglioPiuGrandeDellaFinestra;
begin
  // a window of 300 by 200: an image of 640 by 480 is 300 by 200 pixels, 256 by 128 as powers of two
  FCrops.Reset(300, 200);
  FCrops.Push(640, 480);
  Assert.AreEqual(255, Integer(FCrops.FullViewport.X2));
  Assert.AreEqual(127, Integer(FCrops.FullViewport.Y2));
  // a window of 100 by 100 and an image of 128 by 128 virtual pixels: 20 by 27 pixels, 16 by 16
  FCrops.Reset(100, 100);
  FCrops.Push(128, 128);
  Assert.AreEqual(15, Integer(FCrops.FullViewport.X2));
  Assert.AreEqual(15, Integer(FCrops.FullViewport.Y2));
end;

procedure TTestD3RenderCrops.DovrebbeFermarsiAlNonoRitaglio;
var
  LIndex: Integer;
begin
  for LIndex := 1 to D3_MAX_RENDER_CROPS do
    FCrops.Push(D3_SCREEN_WIDTH, D3_SCREEN_HEIGHT);
  Assert.AreEqual(D3_MAX_RENDER_CROPS, FCrops.Current);
  Assert.WillRaise(
    procedure
    begin
      FCrops.Push(D3_SCREEN_WIDTH, D3_SCREEN_HEIGHT);
    end, ED3RenderException);
end;

procedure TTestD3RenderCrops.DovrebbeRifiutareUnRitaglioVuotoOUnUncropDiTroppo;
begin
  Assert.WillRaise(
    procedure
    begin
      FCrops.Push(0, 10);
    end, ED3RenderException);
  Assert.WillRaise(
    procedure
    begin
      FCrops.Pop;
    end, ED3RenderException);
end;

end.
