{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idEarthQuake                 }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idEarthQuake): no C++     }
{  parity. alphalabs1 has one (func_earthquake_1); before the port the class   }
{  was missing and the entity did not spawn.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EarthQuake;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.EarthQuake, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A <c>func_earthquake</c> that targets a light, on a synthetic map with a player</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEarthQuake = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AQuakeKeys: AnsiString);
    function Quake: TD3EarthQuake;
    function LampIsOn: Boolean;
    procedure Activate(const AByItself: Boolean = False);
  public
    /// <summary>The rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   A <c>triggered</c> quake activates its targets, then does not answer for <c>wait</c> plus or minus
    ///   <c>random</c> seconds
    /// </summary>
    [Test]
    procedure DovrebbeAttivareIBersagliEPoiNonRispondereFinoAllAttesa;
    /// <summary>Without <c>triggered</c> it starts by itself; another disables and enables it</summary>
    [Test]
    procedure SenzaTriggeredDovrebbePartireDaSoloEdEssereSpento;
    /// <summary>No <c>wait</c> and no <c>shakeTime</c>: it is removed after the quake</summary>
    [Test]
    procedure SenzaAttesaDovrebbeSparire;
    /// <summary>No <c>wait</c>: with a <c>shakeTime</c> it goes when the shake ends, and the spawn warns</summary>
    [Test]
    procedure SenzaAttesaMaConLaScossaDovrebbeSparireAllaFine;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Light, DelphiDoom.D3Game.Entity;

const
  SMapName = 'quake';

procedure TTestD3GameEarthQuake.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameEarthQuake.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameEarthQuake.Load(const AQuakeKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_earthquake"'#10'"name" "quake"'#10'"origin" "0 0 32"'#10'"target" "lamp"'#10 +
    AQuakeKeys + '}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 32 32"'#10'"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameEarthQuake.Quake: TD3EarthQuake;
begin
  Assert.IsNotNull(FRig.Game.FindEntity('quake'), 'the quake spawned');
  Result := FRig.Game.FindEntity('quake') as TD3EarthQuake;
end;

function TTestD3GameEarthQuake.LampIsOn: Boolean;
begin
  // each activation switches the light of one level
  Result := (FRig.Game.FindEntity('lamp') as TD3Light).CurrentLevel <> 0;
end;

procedure TTestD3GameEarthQuake.Activate(const AByItself: Boolean);
var
  LActivator: TD3Entity;
begin
  LActivator := FRig.Game.GetLocalPlayer;
  if AByItself then
    LActivator := Quake;
  Assert.IsTrue(Quake.ProcessEntityEvent(FRig.Game.GetEvents.Activate, LActivator));
end;

procedure TTestD3GameEarthQuake.DovrebbeAttivareIBersagliEPoiNonRispondereFinoAllAttesa;
var
  LTime: Integer;
begin
  Load('"triggered" "1"'#10'"wait" "0.5"'#10'"random" "0.1"'#10);
  Assert.IsTrue(LampIsOn, 'a triggered quake does not start by itself');
  LTime := FRig.Game.Time;
  Activate;
  Assert.IsFalse(LampIsOn, 'the target activated');
  Assert.IsTrue((Quake.NextTriggerTime >= LTime + 400) and (Quake.NextTriggerTime <= LTime + 600),
    'the next time: wait plus or minus random');
  Activate;
  Assert.IsFalse(LampIsOn, 'no answer before that time');
  while FRig.Game.Time < Quake.NextTriggerTime do
    FRig.Frames(1);
  Activate;
  Assert.IsTrue(LampIsOn, 'it answers again');
end;

procedure TTestD3GameEarthQuake.SenzaTriggeredDovrebbePartireDaSoloEdEssereSpento;
begin
  Load('"wait" "5"'#10'"random" "0"'#10);
  Assert.IsTrue(LampIsOn, 'not before wait');
  Activate;
  Assert.IsTrue(Quake.Disabled, 'an activation of somebody else disables it');
  Assert.IsTrue(LampIsOn, 'and does not run it');
  Activate(True);
  Assert.IsTrue(LampIsOn, 'its own event does nothing while it is disabled');
  Activate;
  Assert.IsFalse(Quake.Disabled, 'enabled again');
  Assert.IsFalse(LampIsOn, 'and runs at once');
  Activate(True);
  Assert.IsTrue(LampIsOn, 'its own event runs it');
end;

procedure TTestD3GameEarthQuake.SenzaAttesaDovrebbeSparire;
begin
  Load('"triggered" "1"'#10'"wait" "0"'#10);
  Activate;
  Assert.IsFalse(LampIsOn, 'the target activated');
  FRig.Frames(2);
  Assert.IsNull(FRig.Game.FindEntity('quake'), 'removed');
end;

procedure TTestD3GameEarthQuake.SenzaAttesaMaConLaScossaDovrebbeSparireAllaFine;
begin
  Load('"triggered" "1"'#10'"wait" "0"'#10'"shakeTime" "0.2"'#10);
  Assert.Contains(FRig.Scripts.Warnings, 'shakeTime is not ported');
  Activate;
  FRig.Frames(5);
  Assert.IsNotNull(FRig.Game.FindEntity('quake'), 'there while it shakes');
  // 0.2 seconds of frames of 16 ms and a margin
  FRig.Frames(12);
  Assert.IsNull(FRig.Game.FindEntity('quake'), 'removed after the shake');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEarthQuake);

end.
