{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the joystick of the whole      }
{  program with "-glwindow", on a screen, a context and a joystick that are    }
{  fakes                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.JoystickWindow;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Quake3.Joystick.Intf, DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Quake3.JoystickFake,
  DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Q3Render.GlContextFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3JoystickWindow = class
  strict private
    FFolder: string;
    FOutput: TStringBuilder;
    FServer: TQ3DedicatedServer;
    FScreenKeeper: IQ3Screen;
    FJoystick: TQ3FakeJoystickSystem;
    FJoystickKeeper: IQ3JoystickSystem;
    procedure CreateServer(const AArguments: array of string; const AJoystick: IQ3JoystickSystem);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaJoystickLeVariabiliDovrebberoEsserciLoStesso;
    [Test]
    procedure SpentoNonDovrebbeLeggereIlJoystick;
    [Test]
    procedure UnPulsanteDovrebbeEseguireIlSuoBindNellaConsoleDelClient;
    [Test]
    procedure InRestartDovrebbeAccendereIlJoystick;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock,
  DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory;

procedure TTestQ3JoystickWindow.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3joy_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa'));
  FOutput := TStringBuilder.Create;
  FServer := nil;
  FScreenKeeper := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(TQ3FakeGlApi.Create));
  FJoystick := TQ3FakeJoystickSystem.Create(4, 2, False);
  FJoystickKeeper := FJoystick;
end;

procedure TTestQ3JoystickWindow.TearDown;
begin
  FreeAndNil(FServer);
  FScreenKeeper := nil;
  FJoystickKeeper := nil;
  FOutput.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

procedure TTestQ3JoystickWindow.CreateServer(const AArguments: array of string;
  const AJoystick: IQ3JoystickSystem);
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  // q3config.cfg is read and written in a folder of the test, never in the default one of the machine
  LArguments := TArray<string>.Create('-fs_homepath', TPath.Combine(FFolder, 'home'), '-fs_basepath', FFolder,
    '-cgame', '-glwindow', '-frames', '1');
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  LClock := TManualClock.Create;
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      Result := FScreenKeeper;
    end, nil, nil, nil, nil, nil, AJoystick);
end;

procedure TTestQ3JoystickWindow.SenzaJoystickLeVariabiliDovrebberoEsserciLoStesso;
begin
  CreateServer([], nil);
  Assert.IsNotNull(FServer.Parts.ClientConsole.CVars.Find('joy_threshold'));
  Assert.IsNotNull(FServer.Parts.ClientConsole.CVars.Find('in_joystick'));
  Assert.IsFalse(Assigned(FServer.Parts.Joystick));
  Assert.IsFalse(FOutput.ToString.Contains('Joystick'), FOutput.ToString);
end;

procedure TTestQ3JoystickWindow.SpentoNonDovrebbeLeggereIlJoystick;
begin
  CreateServer([], FJoystickKeeper);
  Assert.IsTrue(FOutput.ToString.Contains('Joystick is not active.'), FOutput.ToString);
  FServer.Parts.Loop.Run;
  Assert.AreEqual(0, FJoystick.CountCalls);
  Assert.AreEqual(0, FJoystick.PositionCalls);
end;

procedure TTestQ3JoystickWindow.UnPulsanteDovrebbeEseguireIlSuoBindNellaConsoleDelClient;
begin
  CreateServer(['+set', 'in_joystick', '1'], FJoystickKeeper);
  Assert.IsTrue(FOutput.ToString.Contains('Joystick found.'), FOutput.ToString);
  FServer.Parts.ClientConsole.Commands.ExecuteString('bind JOY2 pippo');
  FJoystick.Position.Buttons := 2;
  FServer.Parts.Loop.Run;
  Assert.IsTrue(FOutput.ToString.Contains('Unknown command "pippo"'), FOutput.ToString);
end;

procedure TTestQ3JoystickWindow.InRestartDovrebbeAccendereIlJoystick;
begin
  CreateServer([], FJoystickKeeper);
  // "set" from the console: latched
  FServer.Parts.ClientConsole.CVars.Set2('in_joystick', '1', False);
  FServer.Parts.ClientConsole.Commands.ExecuteString('in_restart');
  Assert.IsTrue(FOutput.ToString.Contains('Joystick found.'), FOutput.ToString);
  FServer.Parts.ClientConsole.Commands.ExecuteString('bind JOY1 pluto');
  FJoystick.Position.Buttons := 1;
  FServer.Parts.Loop.Run;
  Assert.IsTrue(FOutput.ToString.Contains('Unknown command "pluto"'), FOutput.ToString);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3JoystickWindow);

end.
