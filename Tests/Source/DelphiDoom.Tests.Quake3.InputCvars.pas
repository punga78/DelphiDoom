{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the cvars of the user command  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.InputCvars;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Intf, DelphiDoom.Quake3.Input.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3InputCvars = class
  strict private
    FCVars: IQ3CVarSystem;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNascereConIValoriDelProgramma;
    [Test]
    procedure DovrebbeLeggereIValoriCambiatiAOgniLettura;
    [Test]
    procedure UnValoreGiaImpostatoDovrebbeRestare;
    [Test]
    procedure LeVariabiliDelFileDovrebberoEssereArchiviate;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.Types, DelphiDoom.Console.Q3.CVarSystem, DelphiDoom.Quake3.Input.Cvars;

procedure TTestQ3InputCvars.Setup;
begin
  FCVars := TQ3CVarSystem.Create;
end;

procedure TTestQ3InputCvars.TearDown;
begin
  FCVars := nil;
end;

procedure TTestQ3InputCvars.DovrebbeNascereConIValoriDelProgramma;
var
  LSource: IQ3MoveSettings;
  LValues: TQ3MoveSettings;
  LDefaults: TQ3MoveSettings;
begin
  LSource := TQ3InputCvars.Create(FCVars);
  LValues := LSource.Current;
  LDefaults := TQ3MoveSettings.Defaults;
  Assert.AreEqual<Integer>(LDefaults.Run, LValues.Run);
  Assert.AreEqual<Integer>(LDefaults.FreeLook, LValues.FreeLook);
  Assert.IsFalse(LValues.MouseFilter);
  Assert.AreEqual<Single>(LDefaults.Sensitivity, LValues.Sensitivity);
  Assert.AreEqual<Single>(LDefaults.MouseAccel, LValues.MouseAccel);
  Assert.AreEqual<Single>(LDefaults.MousePitch, LValues.MousePitch);
  Assert.AreEqual<Single>(LDefaults.MouseYaw, LValues.MouseYaw);
  Assert.AreEqual<Single>(LDefaults.MouseForward, LValues.MouseForward);
  Assert.AreEqual<Single>(LDefaults.MouseSide, LValues.MouseSide);
  Assert.AreEqual<Single>(LDefaults.YawSpeed, LValues.YawSpeed);
  Assert.AreEqual<Single>(LDefaults.PitchSpeed, LValues.PitchSpeed);
  Assert.AreEqual<Single>(LDefaults.AngleSpeedKey, LValues.AngleSpeedKey);
end;

procedure TTestQ3InputCvars.DovrebbeLeggereIValoriCambiatiAOgniLettura;
var
  LSource: IQ3MoveSettings;
begin
  LSource := TQ3InputCvars.Create(FCVars);
  FCVars.SetValueText('sensitivity', '7.5');
  FCVars.SetValueText('cl_run', '0');
  FCVars.SetValueText('m_filter', '1');
  Assert.AreEqual<Single>(7.5, LSource.Current.Sensitivity);
  Assert.AreEqual<Integer>(0, LSource.Current.Run);
  Assert.IsTrue(LSource.Current.MouseFilter);
end;

procedure TTestQ3InputCvars.UnValoreGiaImpostatoDovrebbeRestare;
var
  LSource: IQ3MoveSettings;
begin
  // a "seta" of a configuration file that ran first
  FCVars.Get('m_yaw', '0.05', Q3_CVAR_USER_CREATED);
  LSource := TQ3InputCvars.Create(FCVars);
  Assert.AreEqual<Single>(Single(0.05), LSource.Current.MouseYaw);
end;

procedure TTestQ3InputCvars.LeVariabiliDelFileDovrebberoEssereArchiviate;
var
  LSource: IQ3MoveSettings;
  LText: string;
begin
  LSource := TQ3InputCvars.Create(FCVars);
  LText := string(FCVars.WriteVariables);
  Assert.IsTrue(LText.Contains('seta sensitivity "5"'), LText);
  Assert.IsTrue(LText.Contains('seta cl_run "1"'), LText);
  Assert.IsTrue(LText.Contains('seta m_pitch "0.022"'), LText);
  Assert.IsFalse(LText.Contains('cl_anglespeedkey'), LText);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3InputCvars);

end.
