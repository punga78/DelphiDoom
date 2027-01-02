{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idActivator                  }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idActivator): no C++      }
{  parity. The lift of enpro carries one (func_activator_1), which opens the   }
{  hatches it goes through; before the port the class was missing and the      }
{  entity did not spawn.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Activator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Activator, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   A <c>func_activator</c> in a trigger that targets a light of many levels, on a synthetic map with a player
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameActivator = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AActivatorKeys, ATriggerKeys: AnsiString; const AMore: AnsiString = '');
    function Activator: TD3Activator;
    function Crossings: Integer;
    procedure Activate;
  public
    /// <summary>The rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>With <c>start_off</c> it does not think until it is activated, and stops at the first trigger</summary>
    [Test]
    procedure DovrebbeToccareIlTriggerUnaVoltaEFermarsi;
    /// <summary>With <c>stay_on</c> it fires the trigger again and again, until it is activated</summary>
    [Test]
    procedure ConStayOnDovrebbeContinuareFinoAllAttivazione;
    /// <summary>A trigger for the player only is crossed without an effect (<c>idTrigger_Multi::Event_Touch</c>)</summary>
    [Test]
    procedure NonDovrebbeFarScattareUnTriggerDelSoloGiocatore;
    /// <summary>It is a box of side 8 that nothing hits</summary>
    [Test]
    procedure DovrebbeEssereUnaScatolaSenzaContenuto;
    /// <summary>Bound to a mover, as on the lift, it fires the trigger when the mover takes it there</summary>
    [Test]
    procedure LegatoAUnMoverDovrebbeToccareIlTriggerAlPassaggio;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Light, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.Types;

const
  SMapName = 'activator';
  LAMP_LEVELS = 100;
  SIDE = 8.0;
  // the box of the clip is one unit larger on each side (CM_BOX_EPSILON)
  SIDE_TOLERANCE = 2.01;

procedure TTestD3GameActivator.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameActivator.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameActivator.Load(const AActivatorKeys, ATriggerKeys, AMore: AnsiString);
begin
  FRig.AddMap(SMapName, 'scriptEvent void moveToPos( vector pos );'#10'scriptEvent void time( float time );'#10 +
    'void go() { $mover1.time( 1 ); $mover1.moveToPos( ''0 0 32'' ); }'#10'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_activator"'#10'"name" "activator"'#10 + AActivatorKeys + '}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Multi"'#10'"name" "crossed"'#10 +
    '"origin" "0 0 32"'#10'"size" "16 16 16"'#10'"target" "lamp"'#10 + ATriggerKeys + '}'#10 + AMore +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 32 32"'#10'"levels" "' +
    AnsiString(IntToStr(LAMP_LEVELS)) + '"'#10'"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameActivator.Activator: TD3Activator;
begin
  Assert.IsNotNull(FRig.Game.FindEntity('activator'), 'the activator spawned');
  Result := FRig.Game.FindEntity('activator') as TD3Activator;
end;

function TTestD3GameActivator.Crossings: Integer;
begin
  // each activation takes a level from the light
  Result := LAMP_LEVELS - (FRig.Game.FindEntity('lamp') as TD3Light).CurrentLevel;
end;

procedure TTestD3GameActivator.Activate;
begin
  Assert.IsTrue(Activator.ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.GetLocalPlayer));
end;

procedure TTestD3GameActivator.DovrebbeToccareIlTriggerUnaVoltaEFermarsi;
begin
  Load('"origin" "0 0 32"'#10'"start_off" "1"'#10, '"noClient" "1"'#10'"wait" "0.05"'#10);
  FRig.Frames(5);
  Assert.AreEqual(0, Crossings, 'it does not start by itself');
  Activate;
  FRig.Frames(20);
  Assert.AreEqual(1, Crossings, 'the first trigger stops it');
  Assert.AreEqual(0, Activator.ThinkFlags and D3_TH_THINK);
  Activate;
  FRig.Frames(20);
  Assert.AreEqual(2, Crossings, 'activated again, it fires again');
end;

procedure TTestD3GameActivator.ConStayOnDovrebbeContinuareFinoAllAttivazione;
var
  LCrossings: Integer;
begin
  Load('"origin" "0 0 32"'#10'"stay_on" "1"'#10, '"noClient" "1"'#10'"wait" "0.05"'#10);
  Assert.IsTrue(Activator.StayOn);
  FRig.Frames(30);
  LCrossings := Crossings;
  // 30 frames of 16 ms, one activation every 50 ms at the most
  Assert.IsTrue((LCrossings >= 5) and (LCrossings <= 10), IntToStr(LCrossings) + ' activations');
  Activate;
  FRig.Frames(30);
  Assert.AreEqual(LCrossings, Crossings, 'an activation switches it off');
  Activate;
  FRig.Frames(30);
  Assert.IsTrue(Crossings > LCrossings, 'and on again');
end;

procedure TTestD3GameActivator.NonDovrebbeFarScattareUnTriggerDelSoloGiocatore;
begin
  Load('"origin" "0 0 32"'#10'"stay_on" "1"'#10, '"wait" "0.05"'#10);
  FRig.Frames(20);
  Assert.AreEqual(0, Crossings);
end;

procedure TTestD3GameActivator.DovrebbeEssereUnaScatolaSenzaContenuto;
var
  LSize: TIdVec3;
begin
  Load('"origin" "0 0 32"'#10, '"noClient" "1"'#10);
  LSize := Activator.GetPhysics.GetAbsBoundsMax - Activator.GetPhysics.GetAbsBoundsMin;
  Assert.AreEqual(SIDE, LSize.X, SIDE_TOLERANCE);
  Assert.AreEqual(SIDE, LSize.Z, SIDE_TOLERANCE);
  Assert.AreEqual(0, Activator.GetPhysics.GetContents);
end;

procedure TTestD3GameActivator.LegatoAUnMoverDovrebbeToccareIlTriggerAlPassaggio;
begin
  Load('"origin" "0 -128 32"'#10'"stay_on" "1"'#10'"bind" "mover1"'#10, '"noClient" "1"'#10'"wait" "-1"'#10,
    '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "0 -128 32"'#10'"size" "4 4 4"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Multi"'#10'"name" "start"'#10 +
    '"noTouch" "1"'#10'"call" "go"'#10'}'#10);
  FRig.Frames(20);
  Assert.AreEqual(0, Crossings, 'the mover has not moved');
  Assert.IsTrue(FRig.Game.FindEntity('start').ProcessEntityEvent(FRig.Game.GetEvents.Activate,
    FRig.Game.GetLocalPlayer));
  FRig.Frames(90);
  Assert.AreEqual(1, Crossings, 'the trigger fired on the way');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameActivator);

end.
