{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the screenshot of a save          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.MapScreenshot;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.MapScreenshot;

type
  /// <summary>
  ///   TD3MapScreenshot: the size of CropRenderSize( 320, 240, false ), expected from RenderViewToViewport; the
  ///   capture is proved by the save of Doom3 -record (TTestDoom3RecordApplication)
  /// </summary>
  [TestFixture]
  [Category('doom3')]
  TTestDoom3MapScreenshot = class
  public
    /// <summary>Half of the window on both sides (the virtual screen is 640 x 480), no power of two</summary>
    [Test]
    [TestCase('640x480', '640,480,320,240')]
    [TestCase('800x600', '800,600,400,300')]
    [TestCase('1024x768', '1024,768,512,384')]
    [TestCase('300x200', '300,200,150,100')]
    [TestCase('1x1', '1,1,1,1')]
    procedure IlRitaglioDovrebbeEssereMetaFinestra(const AVidWidth, AVidHeight, AWidth, AHeight: Integer);
    /// <summary>A window with no pixel is CropRenderSize: bad sizes</summary>
    [Test]
    procedure UnaFinestraVuotaDovrebbeEssereUnErrore;
    /// <summary>A nil backend of the maps or frame is an EArgumentNilException</summary>
    [Test]
    procedure SenzaBackendDovrebbeEssereUnErrore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Backend.Types;

procedure TTestDoom3MapScreenshot.IlRitaglioDovrebbeEssereMetaFinestra(const AVidWidth, AVidHeight, AWidth,
  AHeight: Integer);
var
  LWidth, LHeight: Integer;
begin
  TD3MapScreenshot.CropSize(AVidWidth, AVidHeight, LWidth, LHeight);
  Assert.AreEqual(AWidth, LWidth, 'width');
  Assert.AreEqual(AHeight, LHeight, 'height');
end;

procedure TTestDoom3MapScreenshot.UnaFinestraVuotaDovrebbeEssereUnErrore;
begin
  Assert.WillRaise(
    procedure
    var
      LWidth, LHeight: Integer;
    begin
      TD3MapScreenshot.CropSize(0, 0, LWidth, LHeight);
    end, ED3BackendException);
end;

procedure TTestDoom3MapScreenshot.SenzaBackendDovrebbeEssereUnErrore;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3MapScreenshot.Create(nil, 640, 480,
        function: Integer
        begin
          Result := 0;
        end, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3MapScreenshot);

end.
