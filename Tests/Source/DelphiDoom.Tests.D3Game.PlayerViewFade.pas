{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the fade of the view of the  }
{  player (TD3PlayerViewFade); the expected values are read from               }
{  PlayerView.cpp                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerViewFade;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.PlayerView.Fade;

type
  /// <summary>TD3PlayerViewFade: Fade, Flash, ScreenFade and the save</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerViewFade = class
  strict private
    FFade: TD3PlayerViewFade;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaFadeLoSchermoNonDovrebbeEssereCoperto;
    [Test]
    procedure UnFadeVersoIlNeroDovrebbePartireDalNeroTrasparente;
    [Test]
    procedure UnFadeAMetaDovrebbeMescolareIColori;
    [Test]
    procedure UnFadeFinitoVersoUnColoreSenzaAlfaDovrebbeTerminare;
    [Test]
    procedure UnFadeFinitoVersoUnColoreConAlfaDovrebbeRestare;
    [Test]
    procedure UnFadeSubitoDovrebbeDareIlColoreAllIstante;
    [Test]
    procedure UnFadeSubitoAlTempoZeroDovrebbeMettereFadeTimeAUno;
    [Test]
    procedure UnSecondoFadeDovrebbePartireDalColoreDelPrimo;
    [Test]
    procedure IlFlashDovrebbeEssereSempreBianco;
    [Test]
    procedure IlSalvataggioDovrebbeRimettereLoStato;
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3GamePlayerViewFade.Setup;
begin
  FFade := TD3PlayerViewFade.Create;
end;

procedure TTestD3GamePlayerViewFade.TearDown;
begin
  FFade.Free;
end;

procedure TTestD3GamePlayerViewFade.SenzaFadeLoSchermoNonDovrebbeEssereCoperto;
begin
  Assert.IsFalse(FFade.ScreenFade(1000));
  Assert.AreEqual(0, FFade.FadeTime);
  Assert.AreEqual(0, FFade.CoveredViews);
end;

procedure TTestD3GamePlayerViewFade.UnFadeVersoIlNeroDovrebbePartireDalNeroTrasparente;
begin
  // colorBlack for 12000 ms (idPlayer::Killed): from ( 0 0 0 1 - alpha )
  FFade.Fade(TIdVec4.Create(0, 0, 0, 1), 12000, 1000);
  Assert.AreEqual(Single(0), FFade.FadeFromColor.W, 'from black with no alpha');
  Assert.AreEqual(13000, FFade.FadeTime);
  Assert.AreEqual(Single(1.0 / 12000), FFade.FadeRate);
  // at the start the colour is the one of the start (t is 1 within the rounding of the float rate)
  FFade.ScreenFade(1000);
  Assert.AreEqual(0.0, Double(FFade.FadeColor.W), 1e-6);
end;

procedure TTestD3GamePlayerViewFade.UnFadeAMetaDovrebbeMescolareIColori;
var
  LRate, LFraction: Single;
begin
  FFade.Fade(TIdVec4.Create(1, 0.5, 0, 1), 1000, 2000);
  Assert.IsTrue(FFade.ScreenFade(2250));
  // t = msec * fadeRate, colour = from * t + to * ( 1 - t ), in floats
  LRate := 1.0 / 1000;
  LFraction := 750 * LRate;
  Assert.AreEqual(Double(1.0 - LFraction), Double(FFade.FadeColor.X), 1e-6);
  Assert.AreEqual(Double(0.5 * (1.0 - LFraction)), Double(FFade.FadeColor.Y), 1e-6);
  Assert.AreEqual(Double(1.0 - LFraction), Double(FFade.FadeColor.W), 1e-6);
  Assert.AreEqual(0.25, Double(FFade.FadeColor.W), 1e-5, 'a quarter of the way');
  Assert.AreEqual(1, FFade.CoveredViews);
end;

procedure TTestD3GamePlayerViewFade.UnFadeFinitoVersoUnColoreSenzaAlfaDovrebbeTerminare;
begin
  FFade.Fade(TIdVec4.Create(1, 1, 1, 0), 500, 100);
  Assert.IsTrue(FFade.ScreenFade(300), 'from white at the middle');
  Assert.IsFalse(FFade.ScreenFade(600));
  Assert.AreEqual(0, FFade.FadeTime, 'the fade ends with no alpha');
end;

procedure TTestD3GamePlayerViewFade.UnFadeFinitoVersoUnColoreConAlfaDovrebbeRestare;
begin
  FFade.Fade(TIdVec4.Create(0, 0, 0, 1), 100, 100);
  Assert.IsTrue(FFade.ScreenFade(5000));
  Assert.AreEqual(200, FFade.FadeTime, 'a black screen stays');
  Assert.AreEqual(Single(1), FFade.FadeColor.W);
end;

procedure TTestD3GamePlayerViewFade.UnFadeSubitoDovrebbeDareIlColoreAllIstante;
begin
  FFade.Fade(TIdVec4.Create(0, 0, 0, 1), 0, 700);
  Assert.AreEqual(Single(1), FFade.FadeColor.W, 'the colour at once');
  Assert.AreEqual(Single(0), FFade.FadeRate);
  Assert.AreEqual(700, FFade.FadeTime);
end;

procedure TTestD3GamePlayerViewFade.UnFadeSubitoAlTempoZeroDovrebbeMettereFadeTimeAUno;
begin
  FFade.Fade(TIdVec4.Create(0, 0, 0, 1), -5, 0);
  Assert.AreEqual(1, FFade.FadeTime);
  Assert.IsTrue(FFade.ScreenFade(0));
end;

procedure TTestD3GamePlayerViewFade.UnSecondoFadeDovrebbePartireDalColoreDelPrimo;
var
  LColor: TIdVec4;
begin
  FFade.Fade(TIdVec4.Create(0, 0, 0, 1), 1000, 0);
  FFade.ScreenFade(500);
  LColor := FFade.FadeColor;
  FFade.Fade(TIdVec4.Create(0, 0, 0, 0), 3000, 500);
  Assert.IsTrue(FFade.FadeFromColor = LColor, 'from the colour of the fade in progress');
  Assert.AreEqual(2, FFade.Fades);
end;

procedure TTestD3GamePlayerViewFade.IlFlashDovrebbeEssereSempreBianco;
begin
  // the colour of Flash is not used: white to nothing
  FFade.Flash(TIdVec4.Create(1, 0, 0, 1), 120, 1000);
  Assert.IsTrue(FFade.FadeFromColor = TIdVec4.Create(1, 1, 1, 1));
  Assert.IsTrue(FFade.FadeToColor = TIdVec4.Create(0, 0, 0, 0));
  Assert.AreEqual(1120, FFade.FadeTime);
  Assert.AreEqual(1, FFade.Flashes);
  Assert.AreEqual(0, FFade.Fades);
  Assert.IsTrue(FFade.ScreenFade(1060), 'half white');
  Assert.IsFalse(FFade.ScreenFade(1120));
  Assert.AreEqual(0, FFade.FadeTime);
end;

procedure TTestD3GamePlayerViewFade.IlSalvataggioDovrebbeRimettereLoStato;
var
  LStream: TMemoryStream;
  LCopy: TD3PlayerViewFade;
  LRestore: ID3RestoreGame;
begin
  FFade.Fade(TIdVec4.Create(0.25, 0.5, 0.75, 1), 1000, 100);
  FFade.ScreenFade(400);
  LStream := TMemoryStream.Create;
  LCopy := TD3PlayerViewFade.Create;
  try
    FFade.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LCopy.RestoreFrom(LRestore);
    Assert.IsTrue(LCopy.FadeColor = FFade.FadeColor);
    Assert.IsTrue(LCopy.FadeToColor = FFade.FadeToColor);
    Assert.IsTrue(LCopy.FadeFromColor = FFade.FadeFromColor);
    Assert.AreEqual(FFade.FadeRate, LCopy.FadeRate);
    Assert.AreEqual(FFade.FadeTime, LCopy.FadeTime);
    Assert.AreEqual(1, LCopy.Fades);
    Assert.AreEqual(1, LCopy.CoveredViews);
    // the two go on in the same way
    Assert.AreEqual(FFade.ScreenFade(800), LCopy.ScreenFade(800));
    Assert.IsTrue(LCopy.FadeColor = FFade.FadeColor);
  finally
    LRestore := nil;
    LCopy.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerViewFade);

end.
