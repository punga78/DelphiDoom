{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineWindowlessFramePresenter (-nowindow, issue #47) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WindowlessPresenter;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The presenter of a run without a window: the frame stays as the renderer left it, because the parity
  ///   tools read it after the presentation is asked
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWindowlessPresenter = class
  public
    [Test]
    procedure DovrebbeLasciareIlFotogrammaComEra;
    [Test]
    procedure DovrebbeAccettareUnFotogrammaNil;
  end;

implementation

uses
  System.Types,
  DelphiDoom.Engine.Video.FramePresenter.Intf,
  DelphiDoom.Engine.Video.WindowlessPresenter;

{ TTestBaseWindowlessPresenter }

procedure TTestBaseWindowlessPresenter.DovrebbeLasciareIlFotogrammaComEra;
const
  FRAME_WIDTH = 4;
  FRAME_HEIGHT = 2;
var
  LPresenter: IEngineFramePresenter;
  LFrame: array[0..FRAME_WIDTH * FRAME_HEIGHT - 1] of Cardinal;
  LIndex: Integer;
begin
  for LIndex := 0 to High(LFrame) do
    LFrame[LIndex] := Cardinal($00102030 + LIndex);
  LPresenter := TEngineWindowlessFramePresenter.Create;
  LPresenter.Present(@LFrame[0], FRAME_WIDTH, FRAME_HEIGHT, Rect(0, 0, 640, 480), 2);
  for LIndex := 0 to High(LFrame) do
    Assert.AreEqual(Cardinal($00102030 + LIndex), LFrame[LIndex]);
end;

procedure TTestBaseWindowlessPresenter.DovrebbeAccettareUnFotogrammaNil;
var
  LPresenter: IEngineFramePresenter;
begin
  // the window is never there: nothing is read, not even the pointer
  LPresenter := TEngineWindowlessFramePresenter.Create;
  LPresenter.Present(nil, 0, 0, Rect(0, 0, 0, 0), 1);
  Assert.Pass;
end;

end.
