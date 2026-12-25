{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - r_mode and r_fullscreen        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.VideoMode;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Tests.Q3Host.Support;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3VideoMode = class
  strict private
    FCVars: IQ3CVarSystem;
    FPrinted: TQ3RecordingConsole;
    FPrint: IQ3HostConsole;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('il primo', '0,320,240')]
    [TestCase('quello di partenza', '3,640,480')]
    [TestCase('1024', '6,1024,768')]
    [TestCase('largo', '11,856,480')]
    procedure DovrebbeSeguireLaTabellaDiTrInit(AMode, AWidth, AHeight: Integer);
    [Test]
    procedure IlModoMenoUnoDovrebbePrendereLeMisureDellUtente;
    [Test]
    [TestCase('oltre la tabella', '12')]
    [TestCase('negativo', '-2')]
    procedure UnModoCheNonEsisteDovrebbeTornareAlTre(AMode: Integer);
    [Test]
    procedure IDefaultDovrebberoEssereLaFinestraDi640;
    [Test]
    procedure UnModoCambiatoDovrebbeValereSoloAllaLettura;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.CVarSystem, DelphiDoom.Console.Q3.Types, DelphiDoom.Quake3.Video.Mode;

procedure TTestQ3VideoMode.Setup;
begin
  FCVars := TQ3CVarSystem.Create;
  FCVars.Init;
  FPrinted := TQ3RecordingConsole.Create(nil);
  FPrint := FPrinted;
end;

procedure TTestQ3VideoMode.TearDown;
begin
  FPrint := nil;
  FCVars := nil;
end;

procedure TTestQ3VideoMode.DovrebbeSeguireLaTabellaDiTrInit(AMode, AWidth, AHeight: Integer);
var
  LWidth, LHeight: Integer;
begin
  Assert.IsTrue(TQ3VideoMode.TryModeSize(AMode, 0, 0, LWidth, LHeight));
  Assert.AreEqual(AWidth, LWidth);
  Assert.AreEqual(AHeight, LHeight);
end;

procedure TTestQ3VideoMode.IlModoMenoUnoDovrebbePrendereLeMisureDellUtente;
var
  LWidth, LHeight: Integer;
begin
  Assert.IsTrue(TQ3VideoMode.TryModeSize(-1, 1366, 768, LWidth, LHeight));
  Assert.AreEqual(1366, LWidth);
  Assert.AreEqual(768, LHeight);
  Assert.IsFalse(TQ3VideoMode.TryModeSize(-1, 0, 768, LWidth, LHeight));
end;

procedure TTestQ3VideoMode.UnModoCheNonEsisteDovrebbeTornareAlTre(AMode: Integer);
var
  LSettings: TQ3VideoModeSettings;
begin
  TQ3VideoMode.Register(FCVars);
  FCVars.Set2('r_mode', AnsiString(IntToStr(AMode)), True);
  LSettings := TQ3VideoMode.Read(FCVars, FPrint);
  Assert.AreEqual(640, LSettings.Width);
  Assert.AreEqual(480, LSettings.Height);
  Assert.Contains(FPrinted.Texts.Text, Format('WARNING: could not set the given mode (%d)', [AMode]));
end;

procedure TTestQ3VideoMode.IDefaultDovrebberoEssereLaFinestraDi640;
var
  LSettings: TQ3VideoModeSettings;
begin
  LSettings := TQ3VideoMode.Read(FCVars, FPrint);
  Assert.AreEqual(640, LSettings.Width);
  Assert.AreEqual(480, LSettings.Height);
  Assert.IsFalse(LSettings.Fullscreen);
  Assert.IsFalse(LSettings.IgnoreHardwareGamma);
  Assert.IsTrue((FCVars.Find('r_mode').Flags and Q3_CVAR_LATCH) <> 0);
  Assert.IsTrue((FCVars.Find('r_fullscreen').Flags and Q3_CVAR_ARCHIVE) <> 0);
  Assert.Contains(FPrinted.Texts.Text, '...setting mode 3: 640 480 W');
end;

procedure TTestQ3VideoMode.UnModoCambiatoDovrebbeValereSoloAllaLettura;
begin
  TQ3VideoMode.Register(FCVars);
  FCVars.Set2('r_mode', '4', False);
  FCVars.Set2('r_fullscreen', '1', False);
  Assert.AreEqual(3, FCVars.VariableIntegerValue('r_mode'), 'fino al riavvio resta 3');
  Assert.AreEqual(800, TQ3VideoMode.Read(FCVars, nil).Width);
  Assert.IsTrue(TQ3VideoMode.Read(FCVars, nil).Fullscreen);
end;

end.
