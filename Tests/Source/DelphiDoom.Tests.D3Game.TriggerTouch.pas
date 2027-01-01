{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTrigger_Touch              }
{                                                                              }
{  The trigger of the map rig around its door. Expected values worked out by   }
{  hand from Trigger.cpp, no oracle.                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TriggerTouch;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>idTrigger_Touch: what is in its volume, without moving</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTriggerTouch = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Touches: Integer;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>At every frame the function gets the entity in the volume, and the targets are activated</summary>
    [Test]
    procedure DovrebbeDareAlloScriptLEntitaCheContiene;
    /// <summary>Nothing in the volume: no call</summary>
    [Test]
    procedure NonDovrebbeChiamareLoScriptSeEVuoto;
    /// <summary>Without <c>start_on</c> it waits for an activation, and a second one turns it off</summary>
    [Test]
    procedure DovrebbeAccendersiESpegnersiConLAttivazione;
    /// <summary><c>disable</c> and <c>enable</c> are the thinking, not the contents</summary>
    [Test]
    procedure DovrebbeFermarsiConDisableERipartireConEnable;
  end;

implementation

uses
  System.SysUtils, System.StrUtils, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Trigger;

const
  SMapName = 'touch';
  STouched = 'touched by door1';
  SScript = 'scriptEvent string getName();'#10 +
    'void touched( entity ent ) { sys.println( "touched by " + ent.getName() ); }'#10 +
    'void main() {}'#10;
  SHere = '"origin" "0 0 64"'#10;
  SAway = '"origin" "400 0 64"'#10;
  SOn = '"start_on" "1"'#10;
  FRAMES = 5;

procedure TTestD3GameTriggerTouch.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameTriggerTouch.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameTriggerTouch.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "trigger_touch"'#10'"name" "touch1"'#10'"size" "64 64 64"'#10'"call" "touched"'#10 +
    '"target" "hidden1"'#10 + AKeys + '}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "hidden1"'#10'"origin" "0 -300 16"'#10'"hide" "1"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

function TTestD3GameTriggerTouch.Touches: Integer;
var
  LPrinted: string;
  LFrom: Integer;
begin
  LPrinted := FRig.Scripts.Printed;
  Result := 0;
  LFrom := Pos(STouched, LPrinted);
  while LFrom > 0 do
  begin
    Inc(Result);
    LFrom := PosEx(STouched, LPrinted, LFrom + 1);
  end;
end;

procedure TTestD3GameTriggerTouch.DovrebbeDareAlloScriptLEntitaCheContiene;
begin
  Load(SHere + SOn);
  FRig.Frames(FRAMES);
  Assert.IsTrue(Touches >= FRAMES - 1, Format('%d touches: %s', [Touches, FRig.Scripts.Warnings]));
  // the door counts twice (itself and its own trigger): the static is shown and hidden in a frame, its time stays
  Assert.IsTrue(FRig.Game.FindEntity('hidden1').GetShaderParm(D3_SHADERPARM_TIMEOFFSET) <> 0,
    'the target is activated');
end;

procedure TTestD3GameTriggerTouch.NonDovrebbeChiamareLoScriptSeEVuoto;
begin
  Load(SAway + SOn);
  FRig.Frames(FRAMES);
  Assert.AreEqual(0, Touches);
  Assert.IsTrue(FRig.Game.FindEntity('hidden1').IsHidden, 'the target stays');
end;

procedure TTestD3GameTriggerTouch.DovrebbeAccendersiESpegnersiConLAttivazione;
var
  LTrigger: TD3Entity;
  LCount: Integer;
begin
  Load(SHere);
  LTrigger := FRig.Game.FindEntity('touch1');
  FRig.Frames(FRAMES);
  Assert.AreEqual(0, Touches, 'off');
  LTrigger.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
  FRig.Frames(FRAMES);
  LCount := Touches;
  Assert.IsTrue(LCount > 0, 'on');
  LTrigger.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
  // the thread of the last touch may still have to run
  FRig.Frames(1);
  LCount := Touches;
  FRig.Frames(FRAMES);
  Assert.AreEqual(LCount, Touches, 'off again');
end;

procedure TTestD3GameTriggerTouch.DovrebbeFermarsiConDisableERipartireConEnable;
var
  LTrigger: TD3Trigger;
  LCount: Integer;
begin
  Load(SHere + SOn);
  FRig.Frames(FRAMES);
  LTrigger := FRig.Game.FindEntity('touch1') as TD3Trigger;
  LTrigger.Disable;
  FRig.Frames(1);
  LCount := Touches;
  FRig.Frames(FRAMES);
  Assert.AreEqual(LCount, Touches, 'disabled');
  LTrigger.Enable;
  FRig.Frames(FRAMES);
  Assert.IsTrue(Touches > LCount, 'enabled');
end;

end.
