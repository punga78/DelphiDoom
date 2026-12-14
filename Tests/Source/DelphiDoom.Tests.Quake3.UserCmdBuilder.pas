{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the user command from keys     }
{  and mouse                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.UserCmdBuilder;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Net.Q3.Types, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Menu.Intf, DelphiDoom.Quake3.Input.CenterViewCommand, DelphiDoom.Tests.Quake3.InputRig;

type
  /// <summary>A mouse that moved what it was told, once</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeMouseLook = class(TInterfacedObject, IQ3MouseLook)
  public
    /// <summary>The motion of the next reading</summary>
    X: Integer;
    Y: Integer;
    /// <inheritdoc/>
    procedure Read(out ADeltaX, ADeltaY: Integer);
  end;

  /// <summary>A chat line that is up when it is told</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeChatState = class(TInterfacedObject, IQ3ChatState)
  public
    /// <summary>The answer of IsActive</summary>
    Active: Boolean;
    /// <inheritdoc/>
    function IsActive: Boolean;
  end;

  /// <summary>A console that is down when it is told</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeConsoleState = class(TInterfacedObject, IQ3ConsoleState)
  public
    /// <summary>The answer of IsOpen</summary>
    Open: Boolean;
    /// <inheritdoc/>
    function IsOpen: Boolean;
  end;

  /// <summary>The cvars of the movement as a test wants them</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeMoveSettings = class(TInterfacedObject, IQ3MoveSettings)
  public
    /// <summary>The answer of Current</summary>
    Values: TQ3MoveSettings;
    /// <summary>Starts from the values the cvars are born with</summary>
    constructor Create;
    /// <inheritdoc/>
    function Current: TQ3MoveSettings;
  end;

  /// <summary>A menu that is up</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeMenuState = class(TInterfacedObject, IQ3MenuState)
  public
    /// <inheritdoc/>
    function IsActive: Boolean;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 la fixture e il suo finto
  TTestQ3UserCmdBuilder = class
  strict private
    FRig: TQ3InputRig;
    FMouse: TQ3FakeMouseLook;
    FConsole: TQ3FakeConsoleState;
    FChat: TQ3FakeChatState;
    FSettings: TQ3FakeMoveSettings;
    FSettingsKeeper: IQ3MoveSettings;
    FCenter: TQ3CenterViewCommand;
    FCenterKeeper: IQ3ViewCentering;
    FSource: IQ3UserCmdSource;
    FContext: TQ3CommandContext;
    procedure Down(AKey: Integer);
    procedure Up(AKey: Integer);
    function Command: TQ3UserCmd;
    // one unit of tolerance: the degrees are summed in single precision
    procedure CheckAngle(AExpected, AActual: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnBindCambiatoDovrebbeCambiareIlComando;
    [Test]
    procedure ConUnMenuDovrebbeDareIlPulsanteDellaChat;
    [Test]
    procedure SenzaTastiDovrebbeAvereSoloTempoEArma;
    [Test]
    procedure ITastiDiMovimentoDovrebberoCorrereA127;
    [Test]
    procedure ShiftDovrebbeCamminare;
    [Test]
    procedure TastiOppostiSiDovrebberoAnnullare;
    [Test]
    procedure SaltoEAbbassamentoDovrebberoMuovereInVerticale;
    [Test]
    procedure LoSparoDovrebbePremereIlPulsante;
    [Test]
    procedure UnToccoDiSparoDovrebbeEssereMandatoUnaVolta;
    [Test]
    procedure UnTastoLasciatoNelFrameDovrebbeValereMeta;
    [Test]
    procedure IlMouseDovrebbeGirareLaVista;
    [Test]
    procedure SenzaSensibilitaIlMouseNonDovrebbeMuovere;
    [Test]
    procedure ConAltIlMouseDovrebbeMuovereIlGiocatore;
    [Test]
    procedure LaVistaNonDovrebbeInclinarsiPiuDi90GradiPerComando;
    [Test]
    procedure LeFrecceDovrebberoGirareA140GradiAlSecondo;
    [Test]
    procedure UnNuovoGamestateDovrebbeAzzerareLaVista;
    [Test]
    procedure ConLaConsoleApertaDovrebbeDareSoloIlPulsanteDellaChat;
    [Test]
    procedure ConLaConsoleApertaIlMouseDovrebbeEssereLettoEScartato;
    [Test]
    procedure ConLaChatApertaDovrebbeDareIlPulsanteDellaChatEGirareColMouse;
    [Test]
    procedure SenzaClRunIlTastoDellaVelocitaDovrebbeCorrere;
    [Test]
    procedure SensitivityDovrebbeScalareIlMouse;
    [Test]
    procedure MPitchNegativoDovrebbeInvertireIlMouse;
    [Test]
    procedure SenzaFreelookIlMouseInAvantiDovrebbeMuovere;
    [Test]
    procedure ConMLookIlMouseDovrebbeInclinareLaVistaSenzaFreelook;
    [Test]
    procedure LasciareMLookSenzaFreelookDovrebbeCentrareLaVista;
    [Test]
    procedure MFilterDovrebbeMediareDueLetture;
    [Test]
    procedure LAccelerazioneDovrebbeDipendereDallaVelocitaDelMouse;
    [Test]
    procedure ClYawSpeedDovrebbeCambiareLeFrecce;
    [Test]
    procedure CenterViewDovrebbeAnnullareIlDeltaDelloSnapshotUnaVolta;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.Input.UserCmdBuilder;

const
  ANGLE_PITCH = 0;
  ANGLE_YAW = 1;

constructor TQ3FakeMoveSettings.Create;
begin
  inherited Create;
  Values := TQ3MoveSettings.Defaults;
end;

function TQ3FakeMoveSettings.Current: TQ3MoveSettings;
begin
  Result := Values;
end;

function TQ3FakeChatState.IsActive: Boolean;
begin
  Result := Active;
end;

function TQ3FakeConsoleState.IsOpen: Boolean;
begin
  Result := Open;
end;

procedure TQ3FakeMouseLook.Read(out ADeltaX, ADeltaY: Integer);
begin
  ADeltaX := X;
  ADeltaY := Y;
  X := 0;
  Y := 0;
end;

procedure TTestQ3UserCmdBuilder.Setup;
begin
  // the keys go through the bindings of the start to the buttons, as in the program
  FRig := TQ3InputRig.Create;
  FRig.Startup;
  FMouse := TQ3FakeMouseLook.Create;
  FConsole := TQ3FakeConsoleState.Create;
  FChat := TQ3FakeChatState.Create;
  FSettings := TQ3FakeMoveSettings.Create;
  FSettingsKeeper := FSettings;
  FCenter := TQ3CenterViewCommand.Create;
  FCenterKeeper := FCenter;
  FSource := TQ3UserCmdBuilder.Create(FRig.State, FRig.Buttons, FMouse, FConsole, FChat, FSettings, FCenter);
  FContext := Default(TQ3CommandContext);
  FContext.ServerTime := 1000;
  FContext.Milliseconds := 50;
  FContext.Weapon := 2;
  FContext.Sensitivity := 1;
  FContext.Gamestate := 1;
end;

procedure TTestQ3UserCmdBuilder.TearDown;
begin
  FSource := nil;
  FSettingsKeeper := nil;
  FCenterKeeper := nil;
  FRig.Free;
end;

procedure TTestQ3UserCmdBuilder.Down(AKey: Integer);
begin
  FRig.Down(AKey);
end;

procedure TTestQ3UserCmdBuilder.Up(AKey: Integer);
begin
  FRig.Up(AKey);
end;

procedure TTestQ3UserCmdBuilder.UnBindCambiatoDovrebbeCambiareIlComando;
begin
  FRig.Command('bind w +back');
  Down(Ord('W'));
  Assert.AreEqual<Integer>(-127, Command.ForwardMove);
end;

function TTestQ3UserCmdBuilder.Command: TQ3UserCmd;
var
  LRaw: TQ3HostUserCmd;
begin
  LRaw := FSource.CreateCommand(FContext);
  Move(LRaw, Result, SizeOf(Result));
end;

procedure TTestQ3UserCmdBuilder.CheckAngle(AExpected, AActual: Integer);
begin
  Assert.IsTrue(Abs(AExpected - AActual) <= 1, Format('%d <> %d', [AExpected, AActual]));
end;

procedure TTestQ3UserCmdBuilder.SenzaTastiDovrebbeAvereSoloTempoEArma;
var
  LCommand: TQ3UserCmd;
begin
  LCommand := Command;
  Assert.AreEqual<Integer>(1000, LCommand.ServerTime);
  Assert.AreEqual<Integer>(2, LCommand.Weapon);
  Assert.AreEqual<Integer>(0, LCommand.Buttons);
  Assert.AreEqual<Integer>(0, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(0, LCommand.RightMove);
  Assert.AreEqual<Integer>(0, LCommand.UpMove);
  Assert.AreEqual<Integer>(0, LCommand.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.ITastiDiMovimentoDovrebberoCorrereA127;
var
  LCommand: TQ3UserCmd;
begin
  Down(Ord('W'));
  Down(Ord('D'));
  LCommand := Command;
  Assert.AreEqual<Integer>(127, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(127, LCommand.RightMove);
  // BUTTON_ANY, and no BUTTON_WALKING
  Assert.AreEqual<Integer>(2048, LCommand.Buttons);
end;

procedure TTestQ3UserCmdBuilder.ShiftDovrebbeCamminare;
var
  LCommand: TQ3UserCmd;
begin
  Down(Ord('S'));
  Down(Ord('A'));
  Down(VK_SHIFT);
  LCommand := Command;
  Assert.AreEqual<Integer>(-64, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(-64, LCommand.RightMove);
  Assert.AreEqual<Integer>(16 or 2048, LCommand.Buttons);
end;

procedure TTestQ3UserCmdBuilder.TastiOppostiSiDovrebberoAnnullare;
begin
  Down(Ord('W'));
  Down(Ord('S'));
  Assert.AreEqual<Integer>(0, Command.ForwardMove);
end;

procedure TTestQ3UserCmdBuilder.SaltoEAbbassamentoDovrebberoMuovereInVerticale;
begin
  Down(VK_SPACE);
  Assert.AreEqual<Integer>(127, Command.UpMove);
  Up(VK_SPACE);
  Command;
  Down(Ord('C'));
  Assert.AreEqual<Integer>(-127, Command.UpMove);
end;

procedure TTestQ3UserCmdBuilder.LoSparoDovrebbePremereIlPulsante;
begin
  Down(VK_CONTROL);
  Assert.AreEqual<Integer>(1 or 2048, Command.Buttons);
end;

procedure TTestQ3UserCmdBuilder.UnToccoDiSparoDovrebbeEssereMandatoUnaVolta;
begin
  Down(VK_CONTROL);
  Up(VK_CONTROL);
  Assert.AreEqual<Integer>(1, Command.Buttons);
  Assert.AreEqual<Integer>(0, Command.Buttons);
end;

procedure TTestQ3UserCmdBuilder.UnTastoLasciatoNelFrameDovrebbeValereMeta;
begin
  Down(Ord('W'));
  Up(Ord('W'));
  Assert.AreEqual<Integer>(63, Command.ForwardMove);
  Assert.AreEqual<Integer>(0, Command.ForwardMove);
end;

procedure TTestQ3UserCmdBuilder.IlMouseDovrebbeGirareLaVista;
var
  LCommand: TQ3UserCmd;
begin
  // right and down turn right (the yaw decreases) and look down (the pitch increases); 100 * 5 * 0.022 = 11 degrees
  FMouse.X := 100;
  FMouse.Y := 100;
  LCommand := Command;
  CheckAngle(Trunc(-11.0 * 65536 / 360) and $FFFF, LCommand.Angles[ANGLE_YAW]);
  CheckAngle(Trunc(11.0 * 65536 / 360), LCommand.Angles[ANGLE_PITCH]);
  // the view stays where it was turned
  Assert.AreEqual<Integer>(LCommand.Angles[ANGLE_YAW], Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.SenzaSensibilitaIlMouseNonDovrebbeMuovere;
begin
  FContext.Sensitivity := 0;
  FMouse.X := 100;
  Assert.AreEqual<Integer>(0, Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.ConAltIlMouseDovrebbeMuovereIlGiocatore;
var
  LCommand: TQ3UserCmd;
begin
  Down(VK_MENU);
  // 20 * 5 * 0.25 = 25
  FMouse.X := 20;
  FMouse.Y := -20;
  LCommand := Command;
  Assert.AreEqual<Integer>(25, LCommand.RightMove);
  Assert.AreEqual<Integer>(25, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(0, LCommand.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.LaVistaNonDovrebbeInclinarsiPiuDi90GradiPerComando;
begin
  FMouse.Y := 100000;
  Assert.AreEqual<Integer>(16384, Command.Angles[ANGLE_PITCH]);
end;

procedure TTestQ3UserCmdBuilder.LeFrecceDovrebberoGirareA140GradiAlSecondo;
begin
  // 50 ms at 140 degrees a second: 7 degrees
  Down(VK_LEFT);
  CheckAngle(Trunc(7.0 * 65536 / 360), Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.UnNuovoGamestateDovrebbeAzzerareLaVista;
begin
  FMouse.X := 100;
  Command;
  FContext.Gamestate := 2;
  Assert.AreEqual<Integer>(0, Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.ConLaConsoleApertaDovrebbeDareSoloIlPulsanteDellaChat;
begin
  FConsole.Open := True;
  Assert.AreEqual(2, Command.Buttons);
end;

procedure TTestQ3UserCmdBuilder.ConLaConsoleApertaIlMouseDovrebbeEssereLettoEScartato;
var
  LCommand: TQ3UserCmd;
begin
  FConsole.Open := True;
  FMouse.X := 100;
  LCommand := Command;
  Assert.AreEqual(0, LCommand.Angles[ANGLE_YAW]);
  Assert.AreEqual(0, FMouse.X);
end;

procedure TTestQ3UserCmdBuilder.ConLaChatApertaDovrebbeDareIlPulsanteDellaChatEGirareColMouse;
var
  LCommand: TQ3UserCmd;
begin
  FChat.Active := True;
  FMouse.X := 100;
  LCommand := Command;
  Assert.AreEqual(2, LCommand.Buttons);
  Assert.AreNotEqual<Integer>(0, LCommand.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.SenzaClRunIlTastoDellaVelocitaDovrebbeCorrere;
var
  LCommand: TQ3UserCmd;
begin
  FSettings.Values.Run := 0;
  Down(Ord('W'));
  LCommand := Command;
  Assert.AreEqual<Integer>(64, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(16 or 2048, LCommand.Buttons);
  Down(VK_SHIFT);
  LCommand := Command;
  Assert.AreEqual<Integer>(127, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(2048, LCommand.Buttons);
end;

procedure TTestQ3UserCmdBuilder.SensitivityDovrebbeScalareIlMouse;
begin
  // 10 * 10 * 0.022 = 2.2 degrees to the right
  FSettings.Values.Sensitivity := 10;
  FMouse.X := 10;
  CheckAngle(Trunc(-2.2 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.MPitchNegativoDovrebbeInvertireIlMouse;
begin
  FSettings.Values.MousePitch := -0.022;
  FMouse.Y := 100;
  CheckAngle(Trunc(-11.0 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_PITCH]);
end;

procedure TTestQ3UserCmdBuilder.SenzaFreelookIlMouseInAvantiDovrebbeMuovere;
var
  LCommand: TQ3UserCmd;
begin
  // forwardmove = -0.25 * 20 * 5; the yaw turns all the same
  FSettings.Values.FreeLook := 0;
  FMouse.X := 100;
  FMouse.Y := 20;
  LCommand := Command;
  Assert.AreEqual<Integer>(-25, LCommand.ForwardMove);
  Assert.AreEqual<Integer>(0, LCommand.Angles[ANGLE_PITCH]);
  CheckAngle(Trunc(-11.0 * 65536 / 360) and $FFFF, LCommand.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.ConMLookIlMouseDovrebbeInclinareLaVistaSenzaFreelook;
var
  LCommand: TQ3UserCmd;
begin
  FSettings.Values.FreeLook := 0;
  FRig.Command('bind x +mlook');
  Down(Ord('X'));
  FMouse.Y := 100;
  LCommand := Command;
  CheckAngle(Trunc(11.0 * 65536 / 360), LCommand.Angles[ANGLE_PITCH]);
  Assert.AreEqual<Integer>(0, LCommand.ForwardMove);
end;

procedure TTestQ3UserCmdBuilder.LasciareMLookSenzaFreelookDovrebbeCentrareLaVista;
begin
  FSettings.Values.FreeLook := 0;
  FContext.DeltaPitch := 1000;
  FRig.Command('bind x +mlook');
  Down(Ord('X'));
  FMouse.Y := 100;
  Command;
  Up(Ord('X'));
  Assert.AreEqual<Integer>(64536, Command.Angles[ANGLE_PITCH]);
end;

procedure TTestQ3UserCmdBuilder.MFilterDovrebbeMediareDueLetture;
begin
  // 100 counts: 50 in the frame they come, 50 in the next one
  FSettings.Values.MouseFilter := True;
  FMouse.X := 100;
  CheckAngle(Trunc(-5.5 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_YAW]);
  CheckAngle(Trunc(-11.0 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_YAW]);
  CheckAngle(Trunc(-11.0 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.LAccelerazioneDovrebbeDipendereDallaVelocitaDelMouse;
begin
  // 100 counts in 50 ms: rate 2, sensitivity 5 + 2 * 1, 700 * 0.022 = 15.4 degrees
  FSettings.Values.MouseAccel := 1;
  FMouse.X := 100;
  CheckAngle(Trunc(-15.4 * 65536 / 360) and $FFFF, Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.ClYawSpeedDovrebbeCambiareLeFrecce;
begin
  FSettings.Values.YawSpeed := 280;
  Down(VK_LEFT);
  CheckAngle(Trunc(14.0 * 65536 / 360), Command.Angles[ANGLE_YAW]);
end;

procedure TTestQ3UserCmdBuilder.CenterViewDovrebbeAnnullareIlDeltaDelloSnapshotUnaVolta;
begin
  // IN_CenterView: -SHORT2ANGLE(1000), which goes back into the command as 65536 - 1000
  FContext.DeltaPitch := 1000;
  FMouse.Y := 100;
  Command;
  FCenter.CenterView;
  Assert.AreEqual<Integer>(64536, Command.Angles[ANGLE_PITCH]);
  FMouse.Y := 100;
  CheckAngle(Trunc((11.0 - 1000 * 360 / 65536) * 65536 / 360), Command.Angles[ANGLE_PITCH]);
end;

function TQ3FakeMenuState.IsActive: Boolean;
begin
  Result := True;
end;

// CL_CmdButtons: any key catcher gives BUTTON_TALK (2)
procedure TTestQ3UserCmdBuilder.ConUnMenuDovrebbeDareIlPulsanteDellaChat;
begin
  FSource := TQ3UserCmdBuilder.Create(FRig.State, FRig.Buttons, nil, nil, nil, nil, nil, TQ3FakeMenuState.Create);
  Assert.AreEqual<Integer>(2, Command.Buttons);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3UserCmdBuilder);

end.
