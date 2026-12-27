{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineWindowlessResolution (-nowindow, issue #47)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WindowlessResolution;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The resolution of a run without a window: the change of the exclusive full screen is said to work (the
  ///   video keeps the mode of the configuration) and the desktop is never touched
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWindowlessResolution = class
  public
    [Test]
    [TestCase('Piccola', '320,200')]
    [TestCase('Grande', '1920,1080')]
    [TestCase('Zero', '0,0')]
    procedure DovrebbeDireCheIlCambioRiesce(const AWidth, AHeight: Integer);
    [Test]
    procedure DovrebbeRipristinareSenzaUnCambioPrecedente;
  end;

implementation

uses
  DelphiDoom.Engine.Video.FramePresenter.Intf,
  DelphiDoom.Engine.Video.WindowlessResolution;

{ TTestBaseWindowlessResolution }

procedure TTestBaseWindowlessResolution.DovrebbeDireCheIlCambioRiesce(const AWidth, AHeight: Integer);
var
  LResolution: IEngineDisplayResolution;
begin
  LResolution := TEngineWindowlessResolution.Create;
  Assert.IsTrue(LResolution.Change(AWidth, AHeight));
end;

procedure TTestBaseWindowlessResolution.DovrebbeRipristinareSenzaUnCambioPrecedente;
var
  LResolution: IEngineDisplayResolution;
begin
  LResolution := TEngineWindowlessResolution.Create;
  LResolution.Restore;
  Assert.IsTrue(LResolution.Change(640, 480));
  LResolution.Restore;
  Assert.Pass;
end;

end.
