{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the joystick of win_input.c    }
{  (IN_StartupJoystick and IN_JoyMove) on a joystick API that is a fake        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.JoystickInput;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Quake3.Joystick.Intf, DelphiDoom.Quake3.Joystick.Input, DelphiDoom.Tests.Q3Host.Support,
  DelphiDoom.Tests.Quake3.JoystickFake, DelphiDoom.Tests.Quake3.KeyEventsFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3JoystickInput = class
  strict private
    FCVars: IQ3CVarSystem;
    FPrinted: TQ3RecordingConsole;
    FPrint: IQ3HostConsole;
    FSink: TQ3RecordingKeySink;
    FSinkKeeper: IGameHostEventSink;
    FSystem: TQ3FakeJoystickSystem;
    FSystemKeeper: IQ3JoystickSystem;
    FJoystick: TQ3JoystickInput;
    FJoystickKeeper: IQ3Joystick;
    procedure UseSystem(AButtons, AAxes: Cardinal; AHasPov: Boolean);
    procedure Start;
    function Printed: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaDipendenzeDovrebbeSollevare;
    [Test]
    procedure LeVariabiliDovrebberoNascereConIValoriDelC;
    [Test]
    procedure SpentoDovrebbeDireCheNonEAttivoSenzaChiedereAlSistema;
    [Test]
    procedure SenzaDriverDovrebbeDirloENonLeggere;
    [Test]
    procedure DovrebbeScegliereIlPrimoJoystickValido;
    [Test]
    procedure SenzaJoystickValidiDovrebbeDareLErroreDellUltimo;
    [Test]
    procedure CaratteristicheRifiutateDovrebberoEssereDette;
    [Test]
    procedure DovrebbeStampareLeCaratteristicheComeIlC;
    [Test]
    procedure UnPulsanteDovrebbeEssereUnTastoJoySoloQuandoCambia;
    [Test]
    procedure IPulsantiOltreQuelliDelleCaratteristicheNonDovrebberoContare;
    [Test]
    procedure IPrimiQuattroAssiDovrebberoDareLeFrecceEJoy16AJoy23;
    [Test]
    procedure LaSogliaDovrebbeEssereSuperataNonToccata;
    [Test]
    procedure GliAssiOltreQuelliDelleCaratteristicheNonDovrebberoContare;
    [Test]
    procedure IlCappelloDovrebbeDareJoy24AJoy27SoloNelleQuattroDirezioni;
    [Test]
    procedure SenzaCappelloNelleCaratteristicheIlCappelloNonDovrebbeContare;
    [Test]
    procedure UnErroreDiLetturaDovrebbeLasciareLoStato;
    [Test]
    procedure LaTrackballDovrebbeMuovereIlMouseVersoLoZero;
    [Test]
    procedure ConMenoDiSeiAssiNonDovrebbeEsserciTrackball;
    [Test]
    procedure IlDebugDovrebbeStampareLaLettura;
    [Test]
    procedure IlValoreDellAsseDovrebbeStareTraMenoUnoEUno;
    [Test]
    procedure InitDovrebbeApplicareInJoystickLatched;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.Types, DelphiDoom.Console.Q3.CVarSystem;

procedure TTestQ3JoystickInput.Setup;
begin
  FCVars := TQ3CVarSystem.Create;
  FPrinted := TQ3RecordingConsole.Create(nil);
  FPrint := FPrinted;
  FSink := TQ3RecordingKeySink.Create;
  FSinkKeeper := FSink;
  UseSystem(12, 6, True);
end;

procedure TTestQ3JoystickInput.TearDown;
begin
  FJoystickKeeper := nil;
  FSystemKeeper := nil;
  FSinkKeeper := nil;
  FPrint := nil;
  FCVars := nil;
end;

procedure TTestQ3JoystickInput.UseSystem(AButtons, AAxes: Cardinal; AHasPov: Boolean);
begin
  FSystem := TQ3FakeJoystickSystem.Create(AButtons, AAxes, AHasPov);
  FSystemKeeper := FSystem;
  FJoystick := TQ3JoystickInput.Create(FSystemKeeper, FSinkKeeper, FCVars, FPrint);
  FJoystickKeeper := FJoystick;
end;

procedure TTestQ3JoystickInput.Start;
begin
  FCVars.Get('in_joystick', '1', 0);
  FJoystick.Init;
  FPrinted.Texts.Clear;
end;

function TTestQ3JoystickInput.Printed: string;
begin
  Result := string.Join('', FPrinted.Texts.ToStringArray);
end;

procedure TTestQ3JoystickInput.SenzaDipendenzeDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3JoystickInput.Create(nil, FSinkKeeper, FCVars, FPrint).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3JoystickInput.Create(FSystemKeeper, nil, FCVars, FPrint).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3JoystickInput.Create(FSystemKeeper, FSinkKeeper, nil, FPrint).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3JoystickInput.Create(FSystemKeeper, FSinkKeeper, FCVars, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3JoystickInput.LeVariabiliDovrebberoNascereConIValoriDelC;
begin
  TQ3JoystickInput.Register(FCVars);
  Assert.AreEqual('0', string(FCVars.VariableString('in_joystick')));
  Assert.AreEqual('0.02', string(FCVars.VariableString('in_joyBallScale')));
  Assert.AreEqual('0', string(FCVars.VariableString('in_debugjoystick')));
  Assert.AreEqual('0.15', string(FCVars.VariableString('joy_threshold')));
  Assert.AreEqual(Q3_CVAR_ARCHIVE or Q3_CVAR_LATCH, FCVars.Find('in_joystick').Flags);
  Assert.AreEqual(Q3_CVAR_ARCHIVE, FCVars.Find('in_joyBallScale').Flags);
  Assert.AreEqual(Q3_CVAR_TEMP, FCVars.Find('in_debugjoystick').Flags);
  Assert.AreEqual(Q3_CVAR_ARCHIVE, FCVars.Find('joy_threshold').Flags);
end;

procedure TTestQ3JoystickInput.SpentoDovrebbeDireCheNonEAttivoSenzaChiedereAlSistema;
begin
  FJoystick.Init;
  Assert.AreEqual('Joystick is not active.'#10, Printed);
  Assert.AreEqual(0, FSystem.CountCalls);
  FJoystick.Frame;
  Assert.AreEqual(0, FSystem.PositionCalls);
  Assert.IsFalse(FJoystick.IsAvailable);
end;

procedure TTestQ3JoystickInput.SenzaDriverDovrebbeDirloENonLeggere;
begin
  FSystem.Devices := 0;
  FCVars.Get('in_joystick', '1', 0);
  FJoystick.Init;
  Assert.AreEqual('joystick not found -- driver not present'#10, Printed);
  FJoystick.Frame;
  Assert.AreEqual(0, FSystem.PositionCalls);
end;

procedure TTestQ3JoystickInput.DovrebbeScegliereIlPrimoJoystickValido;
begin
  FSystem.FirstValid := 2;
  Start;
  Assert.AreEqual<Cardinal>(Q3_JOY_RETURNCENTERED, FSystem.LastFlags);
  Assert.AreEqual(3, FSystem.PositionCalls);
  Assert.AreEqual<Cardinal>(2, FSystem.CapsId);
  FJoystick.Frame;
  Assert.AreEqual<Cardinal>(2, FSystem.LastId);
  Assert.AreEqual<Cardinal>(Q3_JOY_RETURNALL, FSystem.LastFlags);
end;

procedure TTestQ3JoystickInput.SenzaJoystickValidiDovrebbeDareLErroreDellUltimo;
begin
  FSystem.Devices := 3;
  FSystem.FirstValid := 3;
  FCVars.Get('in_joystick', '1', 0);
  FJoystick.Init;
  // %x of the C: lower case
  Assert.AreEqual('joystick not found -- no valid joysticks (a7)'#10, Printed);
  Assert.AreEqual(0, FSystem.CapsCalls);
  Assert.IsFalse(FJoystick.IsAvailable);
end;

procedure TTestQ3JoystickInput.CaratteristicheRifiutateDovrebberoEssereDette;
begin
  FSystem.CapsError := 5;
  FCVars.Get('in_joystick', '1', 0);
  FJoystick.Init;
  Assert.AreEqual('joystick not found -- invalid joystick capabilities (5)'#10, Printed);
  Assert.IsFalse(FJoystick.IsAvailable);
end;

procedure TTestQ3JoystickInput.DovrebbeStampareLeCaratteristicheComeIlC;
begin
  FCVars.Get('in_joystick', '1', 0);
  FJoystick.Init;
  Assert.AreEqual('Joystick found.'#10'Pname: Finto'#10'OemVxD: vxd'#10'RegKey: DINPUT.DLL'#10 +
    'Numbuttons: 12 / 32'#10'Axis: 6 / 6'#10'Caps: 0x11'#10'HASPOV'#10, Printed);
  Assert.IsTrue(FJoystick.IsAvailable);
  UseSystem(4, 2, False);
  FPrinted.Texts.Clear;
  FJoystick.Init;
  Assert.IsTrue(Printed.EndsWith('Caps: 0x0'#10'no POV'#10), Printed);
end;

procedure TTestQ3JoystickInput.UnPulsanteDovrebbeEssereUnTastoJoySoloQuandoCambia;
begin
  Start;
  FSystem.Position.Buttons := 1 or (1 shl 11);
  FJoystick.Frame;
  Assert.AreEqual('+185'#10'+196'#10, FSink.TakeKeys);
  FJoystick.Frame;
  Assert.AreEqual('', FSink.TakeKeys);
  FSystem.Position.Buttons := 1 shl 11;
  FJoystick.Frame;
  Assert.AreEqual('-185'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.IPulsantiOltreQuelliDelleCaratteristicheNonDovrebberoContare;
begin
  Start;
  FSystem.Position.Buttons := 1 shl 12;
  FJoystick.Frame;
  Assert.AreEqual('', FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.IPrimiQuattroAssiDovrebberoDareLeFrecceEJoy16AJoy23;
begin
  Start;
  // X left, Y down, Z negative, R positive
  FSystem.Position.Axes[0] := 0;
  FSystem.Position.Axes[1] := 65535;
  FSystem.Position.Axes[2] := 1000;
  FSystem.Position.Axes[3] := 60000;
  FJoystick.Frame;
  Assert.AreEqual('+134'#10'+133'#10'+200'#10'+203'#10, FSink.TakeKeys);
  // X right: the left arrow goes up after the right one goes down, in the order of the bits
  FSystem.Position.Axes[0] := 65535;
  FJoystick.Frame;
  Assert.AreEqual('-134'#10'+135'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.LaSogliaDovrebbeEssereSuperataNonToccata;
begin
  Start;
  FCVars.SetValueText('joy_threshold', '0.5');
  // exactly 0.5
  FSystem.Position.Axes[0] := 32768 + 16384;
  FJoystick.Frame;
  Assert.AreEqual('', FSink.TakeKeys);
  FSystem.Position.Axes[0] := 32768 + 16385;
  FJoystick.Frame;
  Assert.AreEqual('+135'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.GliAssiOltreQuelliDelleCaratteristicheNonDovrebberoContare;
begin
  UseSystem(4, 1, False);
  Start;
  FSystem.Position.Axes[0] := 0;
  FSystem.Position.Axes[1] := 0;
  FJoystick.Frame;
  Assert.AreEqual('+134'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.IlCappelloDovrebbeDareJoy24AJoy27SoloNelleQuattroDirezioni;
begin
  Start;
  FSystem.Position.Pov := Q3_JOY_POVFORWARD;
  FJoystick.Frame;
  Assert.AreEqual('+208'#10, FSink.TakeKeys);
  FSystem.Position.Pov := Q3_JOY_POVRIGHT;
  FJoystick.Frame;
  Assert.AreEqual('-208'#10'+210'#10, FSink.TakeKeys);
  // a diagonal is no direction
  FSystem.Position.Pov := 4500;
  FJoystick.Frame;
  Assert.AreEqual('-210'#10, FSink.TakeKeys);
  FSystem.Position.Pov := Q3_JOY_POVBACKWARD;
  FJoystick.Frame;
  Assert.AreEqual('+209'#10, FSink.TakeKeys);
  FSystem.Position.Pov := Q3_JOY_POVLEFT;
  FJoystick.Frame;
  Assert.AreEqual('-209'#10'+211'#10, FSink.TakeKeys);
  FSystem.Position.Pov := Q3_JOY_POVCENTERED;
  FJoystick.Frame;
  Assert.AreEqual('-211'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.SenzaCappelloNelleCaratteristicheIlCappelloNonDovrebbeContare;
begin
  UseSystem(4, 2, False);
  Start;
  FSystem.Position.Pov := Q3_JOY_POVFORWARD;
  FJoystick.Frame;
  Assert.AreEqual('', FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.UnErroreDiLetturaDovrebbeLasciareLoStato;
begin
  Start;
  FSystem.Position.Buttons := 1;
  FJoystick.Frame;
  Assert.AreEqual('+185'#10, FSink.TakeKeys);
  // the reading fails: nothing is posted and the joystick stays on
  FSystem.Position.Buttons := 0;
  FSystem.ReadError := 6;
  FJoystick.Frame;
  Assert.AreEqual('', FSink.TakeKeys);
  Assert.IsTrue(FJoystick.IsAvailable);
  FSystem.ReadError := 0;
  FJoystick.Frame;
  Assert.AreEqual('-185'#10, FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.LaTrackballDovrebbeMuovereIlMouseVersoLoZero;
var
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  Start;
  // 1000 * 0.02 = 20; -149 * 0.02 = -2.98, an int towards zero
  FSystem.Position.Axes[4] := 32768 + 1000;
  FSystem.Position.Axes[5] := 32768 - 149;
  FJoystick.Frame;
  FJoystick.Frame;
  FJoystick.TakeMotion(LDeltaX, LDeltaY);
  Assert.AreEqual(40, LDeltaX);
  Assert.AreEqual(-4, LDeltaY);
  FJoystick.TakeMotion(LDeltaX, LDeltaY);
  Assert.AreEqual(0, LDeltaX);
  Assert.AreEqual(0, LDeltaY);
  // the trackball is not a key
  Assert.AreEqual('', FSink.TakeKeys);
end;

procedure TTestQ3JoystickInput.ConMenoDiSeiAssiNonDovrebbeEsserciTrackball;
var
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  UseSystem(4, 5, True);
  Start;
  FSystem.Position.Axes[4] := 65535;
  FSystem.Position.Axes[5] := 65535;
  FJoystick.Frame;
  FJoystick.TakeMotion(LDeltaX, LDeltaY);
  Assert.AreEqual(0, LDeltaX);
  Assert.AreEqual(0, LDeltaY);
end;

procedure TTestQ3JoystickInput.IlDebugDovrebbeStampareLaLettura;
begin
  Start;
  FCVars.SetValueText('in_debugjoystick', '1');
  FSystem.Position.Buttons := $AF;
  FSystem.Position.Axes[0] := 0;
  FSystem.Position.Axes[1] := 49152;
  FSystem.Position.Axes[4] := 32868;
  FSystem.Position.Axes[5] := 0;
  FJoystick.Frame;
  Assert.AreEqual('      af 65535 -1.00  0.50  0.00  0.00    100 -32768'#10, Printed);
end;

procedure TTestQ3JoystickInput.IlValoreDellAsseDovrebbeStareTraMenoUnoEUno;
begin
  Assert.AreEqual<Single>(-1, TQ3JoystickInput.AxisValue(0));
  Assert.AreEqual<Single>(0, TQ3JoystickInput.AxisValue(32768));
  Assert.AreEqual<Single>(32767 / 32768, TQ3JoystickInput.AxisValue(65535));
  Assert.AreEqual<Single>(1, TQ3JoystickInput.AxisValue(100000));
  Assert.AreEqual<Single>(-1, TQ3JoystickInput.AxisValue(-5));
  Assert.AreEqual(-32768, TQ3JoystickInput.AxisOffset(0));
end;

procedure TTestQ3JoystickInput.InitDovrebbeApplicareInJoystickLatched;
begin
  FJoystick.Init;
  Assert.IsFalse(FJoystick.IsAvailable);
  // "set in_joystick 1" from the console: latched, "in_restart" applies it
  FCVars.Set2('in_joystick', '1', False);
  Assert.AreEqual(0, FCVars.VariableIntegerValue('in_joystick'));
  FJoystick.Init;
  Assert.IsTrue(FJoystick.IsAvailable);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3JoystickInput);

end.
