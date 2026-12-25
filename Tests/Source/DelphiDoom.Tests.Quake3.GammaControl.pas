{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the gamma ramp of the screen,  }
{  on a ramp that is a fake (the desktop is not touched)                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.GammaControl;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Quake3.Video.GammaControl, DelphiDoom.Tests.Q3Host.Support, DelphiDoom.Tests.Quake3.ModeScreenFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3GammaControl = class
  strict private
    FScreen: TQ3FakeModeScreen;
    FScreenKeeper: IQ3Screen;
    FPrinted: TQ3RecordingConsole;
    FPrint: IQ3HostConsole;
    function NewControl: TQ3GammaControl;
    class function Doubled: TQ3ColorTable; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaRampaNonDovrebbeEssereSupportato;
    [Test]
    procedure DovrebbeMettereIlByteNelleDueMetaDellaParola;
    [Test]
    procedure LaRampaDovrebbeEssereSempreCrescente;
    [Test]
    procedure UnaRampaRottaNonDovrebbeEssereToccata;
    [Test]
    procedure UnaRampaLasciataDaUnCrashDovrebbeTornareLineare;
    [Test]
    procedure LaDistruzioneDovrebbeRimettereLaRampaDiPrima;
    [Test]
    procedure SenzaApplicareNonDovrebbeScrivereNulla;
    [Test]
    procedure UnaRampaRifiutataDovrebbeEssereDetta;
  end;

implementation

uses
  System.SysUtils;

procedure TTestQ3GammaControl.Setup;
begin
  FScreen := TQ3FakeModeScreen.Create(nil);
  FScreenKeeper := FScreen;
  FPrinted := TQ3RecordingConsole.Create(nil);
  FPrint := FPrinted;
end;

procedure TTestQ3GammaControl.TearDown;
begin
  FPrint := nil;
  FScreenKeeper := nil;
end;

function TTestQ3GammaControl.NewControl: TQ3GammaControl;
begin
  Result := TQ3GammaControl.Create(FScreen, FPrint);
end;

class function TTestQ3GammaControl.Doubled: TQ3ColorTable;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 255 do
    if LIndex < 128 then
      Result[LIndex] := 2 * LIndex
    else
      Result[LIndex] := 255;
end;

procedure TTestQ3GammaControl.SenzaRampaNonDovrebbeEssereSupportato;
var
  LControl: TQ3GammaControl;
begin
  LControl := TQ3GammaControl.Create(nil, nil);
  try
    Assert.IsFalse(LControl.Supported);
    LControl.Apply(Doubled);
  finally
    LControl.Free;
  end;
  FScreen.HasRamp := False;
  LControl := NewControl;
  try
    Assert.IsFalse(LControl.Supported);
    LControl.Apply(Doubled);
  finally
    LControl.Free;
  end;
  Assert.AreEqual(0, FScreen.RampWrites);
end;

procedure TTestQ3GammaControl.DovrebbeMettereIlByteNelleDueMetaDellaParola;
var
  LControl: TQ3GammaControl;
  LColor: Integer;
begin
  LControl := NewControl;
  try
    LControl.Apply(Doubled);
    for LColor := 0 to 2 do
    begin
      Assert.AreEqual<Integer>($1414, FScreen.RampWord(LColor, 10));
      Assert.AreEqual<Integer>($FFFF, FScreen.RampWord(LColor, 200));
    end;
  finally
    LControl.Free;
  end;
end;

procedure TTestQ3GammaControl.LaRampaDovrebbeEssereSempreCrescente;
var
  LControl: TQ3GammaControl;
  LTable: TQ3ColorTable;
begin
  LTable := Doubled;
  LTable[20] := 0;
  LControl := NewControl;
  try
    LControl.Apply(LTable);
    Assert.AreEqual<Integer>(FScreen.RampWord(1, 19), FScreen.RampWord(1, 20));
  finally
    LControl.Free;
  end;
end;

procedure TTestQ3GammaControl.UnaRampaRottaNonDovrebbeEssereToccata;
var
  LControl: TQ3GammaControl;
begin
  FScreen.PutRampWord(2, 255, 0);
  LControl := NewControl;
  try
    Assert.IsFalse(LControl.Supported);
    LControl.Apply(Doubled);
  finally
    LControl.Free;
  end;
  Assert.AreEqual(0, FScreen.RampWrites);
  Assert.Contains(FPrinted.Texts.Text, 'broken gamma support');
end;

procedure TTestQ3GammaControl.UnaRampaLasciataDaUnCrashDovrebbeTornareLineare;
var
  LControl: TQ3GammaControl;
begin
  FScreen.PutRampWord(0, 181, $FFFF);
  LControl := NewControl;
  try
    LControl.Apply(Doubled);
    LControl.Restore;
    Assert.AreEqual<Integer>(181 shl 8, FScreen.RampWord(0, 181));
    Assert.AreEqual<Integer>(10 shl 8, FScreen.RampWord(2, 10));
  finally
    LControl.Free;
  end;
  Assert.Contains(FPrinted.Texts.Text, 'suspicious gamma tables');
end;

procedure TTestQ3GammaControl.LaDistruzioneDovrebbeRimettereLaRampaDiPrima;
var
  LControl: TQ3GammaControl;
begin
  LControl := NewControl;
  try
    LControl.Apply(Doubled);
    // applied twice, the ramp kept is still the first one
    LControl.Apply(Doubled);
  finally
    LControl.Free;
  end;
  Assert.AreEqual(3, FScreen.RampWrites);
  Assert.AreEqual<Integer>($0A0A, FScreen.RampWord(0, 10));
end;

procedure TTestQ3GammaControl.SenzaApplicareNonDovrebbeScrivereNulla;
var
  LControl: TQ3GammaControl;
begin
  LControl := NewControl;
  try
    Assert.IsTrue(LControl.Supported);
    LControl.Restore;
  finally
    LControl.Free;
  end;
  Assert.AreEqual(0, FScreen.RampWrites);
end;

procedure TTestQ3GammaControl.UnaRampaRifiutataDovrebbeEssereDetta;
var
  LControl: TQ3GammaControl;
begin
  FScreen.Refuses := True;
  LControl := NewControl;
  try
    LControl.Apply(Doubled);
  finally
    LControl.Free;
  end;
  Assert.AreEqual(1, FScreen.RampWrites, 'nulla da rimettere');
  Assert.Contains(FPrinted.Texts.Text, 'SetDeviceGammaRamp failed.');
end;

end.
