{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the periodic movers on a     }
{  game that loads synthetic maps                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MoverPeriodic;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMoverPeriodic = class
  strict private
    FRig: TD3MapRig;
    class function MoverText(const AClassName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AClassName, AKeys: AnsiString);
    function Mover: TD3Entity;
    procedure Activate;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A rotater with no <c>start_on</c> stays still</summary>
    [Test]
    procedure DovrebbeRestareFermoSenzaStartOn;
    /// <summary><c>start_on</c> turns, a second <c>activate</c> stops</summary>
    [Test]
    procedure DovrebbeRuotareConStartOnEFermarsiConActivate;
    /// <summary>The bobber leaves its origin and stays within its swing (2 * height * 2 * sqrt( 1/2 ))</summary>
    [Test]
    procedure DovrebbeOscillareInVerticale;
    /// <summary>The pendulum rolls, with the frequency of its length</summary>
    [Test]
    procedure DovrebbeFarOscillareIlPendolo;
    /// <summary>A frequency that is not positive is an error</summary>
    [Test]
    procedure DovrebbeRifiutareUnaFrequenzaNulla;
    /// <summary>The riser rises <c>height</c> units a second for <c>time</c> seconds</summary>
    [Test]
    procedure DovrebbeSalireConActivate;
    /// <summary>A visible riser with <c>hide</c> is hidden by <c>activate</c></summary>
    [Test]
    procedure DovrebbeNascondereIlRiserVisibileConHide;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types;

const
  SMapName = 'm';
  SNoScript = 'void main() {}'#10;
  ORIGIN_Z = 100;
  BOBBER_SWING = 45.26;
  MOVE_TOLERANCE = 0.01;
  AXIS_TOLERANCE = 0.0001;

class function TTestD3GameMoverPeriodic.MoverText(const AClassName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "m1"'#10'"origin" "0 200 100"'#10
    + '"size" "32 32 32"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameMoverPeriodic.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameMoverPeriodic.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameMoverPeriodic.Load(const AClassName, AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + MoverText(AClassName, AKeys));
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(1);
end;

function TTestD3GameMoverPeriodic.Mover: TD3Entity;
begin
  Result := FRig.Game.FindEntity('m1');
  Assert.IsNotNull(Result, 'm1');
end;

procedure TTestD3GameMoverPeriodic.Activate;
begin
  Mover.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Mover);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeRestareFermoSenzaStartOn;
begin
  Load('func_rotating', '');
  FRig.Frames(30);
  Assert.AreEqual(Double(1), Double(Mover.GetPhysics.GetAxis.Rows[0].X), AXIS_TOLERANCE);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeRuotareConStartOnEFermarsiConActivate;
var
  LX: Single;
begin
  Load('func_rotating', '"start_on" "1"'#10);
  FRig.Frames(30);
  LX := Mover.GetPhysics.GetAxis.Rows[0].X;
  Assert.IsTrue(LX < 0.9, 'turned');
  Activate;
  FRig.Frames(1);
  LX := Mover.GetPhysics.GetAxis.Rows[0].X;
  FRig.Frames(30);
  Assert.AreEqual(Double(LX), Double(Mover.GetPhysics.GetAxis.Rows[0].X), AXIS_TOLERANCE);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeOscillareInVerticale;
var
  LZ: Single;
begin
  Load('func_bobbing', '"height" "16"'#10);
  FRig.Frames(60);
  LZ := Mover.GetPhysics.GetOrigin.Z;
  Assert.IsTrue(LZ > ORIGIN_Z + 1, 'moved');
  // half period 2 s: the swing is (2 * height) * 2 * sqrt( 1/2 )
  Assert.IsTrue(LZ <= ORIGIN_Z + BOBBER_SWING + MOVE_TOLERANCE, 'within the swing');
end;

procedure TTestD3GameMoverPeriodic.DovrebbeFarOscillareIlPendolo;
begin
  Load('func_pendulum', '');
  FRig.Frames(20);
  // the roll turns the y axis out of the horizontal plane
  Assert.IsTrue(Abs(Mover.GetPhysics.GetAxis.Rows[1].Z) > AXIS_TOLERANCE);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeRifiutareUnaFrequenzaNulla;
begin
  Assert.WillRaise(
    procedure
    begin
      Load('func_pendulum', '"freq" "0"'#10);
    end, ED3GameException);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeSalireConActivate;
begin
  Load('func_riser', '"time" "1"'#10'"height" "64"'#10);
  Assert.AreEqual(Double(ORIGIN_Z), Double(Mover.GetPhysics.GetOrigin.Z), MOVE_TOLERANCE);
  Activate;
  FRig.Frames(90);
  Assert.AreEqual(Double(ORIGIN_Z + 64), Double(Mover.GetPhysics.GetOrigin.Z), MOVE_TOLERANCE);
end;

procedure TTestD3GameMoverPeriodic.DovrebbeNascondereIlRiserVisibileConHide;
begin
  Load('func_riser', '"hide" "1"'#10);
  // the hide key hides it at spawn: the first activate shows it, the second one hides it
  Assert.IsTrue(Mover.IsHidden);
  Activate;
  Assert.IsFalse(Mover.IsHidden);
  Activate;
  Assert.IsTrue(Mover.IsHidden);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMoverPeriodic);

end.
