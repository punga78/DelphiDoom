{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL context - how much of the 2D overlay a      }
{  frame uploads                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OverlayUpload;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('opengl')]
  TTestOpenGlOverlayUpload = class(TObject)
  strict private
    // the condition of FinishOverlay of DelphiDoom.Engine.GlFrameEnder before the display of a game (Doom)
    class function OldUploadsRowsOnly(const AInLevel, AAutomapClosed, AMenuActive: Boolean): Boolean; static;
  public
    [Test]
    procedure DovrebbeDecidereComePrimaSenzaUnDisplayDelGioco;
    [Test]
    procedure DovrebbeCaricareSoloLeRigheDiDoomInGaraSenzaMenuNeMappa;
    [Test]
    procedure DovrebbeCaricareTuttoLOverlayConUnDisplayDelGioco;
  end;

implementation

uses
  DelphiDoom.GlContext.OverlayUpload;

{ TTestOpenGlOverlayUpload }

class function TTestOpenGlOverlayUpload.OldUploadsRowsOnly(const AInLevel, AAutomapClosed,
  AMenuActive: Boolean): Boolean;
begin
  Result := AInLevel and AAutomapClosed and not AMenuActive;
end;

procedure TTestOpenGlOverlayUpload.DovrebbeDecidereComePrimaSenzaUnDisplayDelGioco;
var
  LInLevel, LAutomapClosed, LMenuActive: Boolean;
begin
  for LInLevel := False to True do
    for LAutomapClosed := False to True do
      for LMenuActive := False to True do
        Assert.AreEqual(not OldUploadsRowsOnly(LInLevel, LAutomapClosed, LMenuActive),
          TGlOverlayUpload.UploadsWhole(LInLevel, LAutomapClosed, LMenuActive, False));
end;

procedure TTestOpenGlOverlayUpload.DovrebbeCaricareSoloLeRigheDiDoomInGaraSenzaMenuNeMappa;
begin
  Assert.IsFalse(TGlOverlayUpload.UploadsWhole(True, True, False, False));
  Assert.IsTrue(TGlOverlayUpload.UploadsWhole(True, True, True, False));
  Assert.IsTrue(TGlOverlayUpload.UploadsWhole(True, False, False, False));
  Assert.IsTrue(TGlOverlayUpload.UploadsWhole(False, True, False, False));
end;

procedure TTestOpenGlOverlayUpload.DovrebbeCaricareTuttoLOverlayConUnDisplayDelGioco;
var
  LInLevel, LAutomapClosed, LMenuActive: Boolean;
begin
  // the needle of the rev gauge of Speed Haste turns above the status bar of Doom: those rows were not uploaded
  for LInLevel := False to True do
    for LAutomapClosed := False to True do
      for LMenuActive := False to True do
        Assert.IsTrue(TGlOverlayUpload.UploadsWhole(LInLevel, LAutomapClosed, LMenuActive, True));
end;

end.
