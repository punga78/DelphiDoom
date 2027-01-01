{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the event startFx            }
{                                                                              }
{  Expected values worked out by hand from Fx.cpp (idEntityFx::StartFx) and    }
{  Entity.cpp (Event_StartFx): no C++ parity. Before the port the event had    }
{  no handler (the imps that teleport in, on alphalabs1).                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityFxEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityFx, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>An entity that starts an effect by its event, on a synthetic map</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityFxEvents = class
  strict private
    FRig: TD3MapRig;
    function Panel: TD3Entity;
    function FindFx: TD3EntityFx;
    procedure StartFx(const AName: AnsiString);
  public
    /// <summary>The rig with its map</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The effect is born where the entity is, bound to it, and starts by itself</summary>
    [Test]
    procedure DovrebbeFarNascereLEffettoLegatoAllEntita;
    /// <summary>An empty name (a key that the monster has not) starts nothing</summary>
    [Test]
    procedure SenzaNomeNonDovrebbeFareNulla;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef;

const
  SMapName = 'startfx';

procedure TTestD3GameEntityFxEvents.Setup;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "40 -60 32"'#10'"size" "8 8 8"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(1);
end;

procedure TTestD3GameEntityFxEvents.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameEntityFxEvents.Panel: TD3Entity;
begin
  Result := FRig.Game.FindEntity('panel');
  Assert.IsNotNull(Result, 'panel');
end;

function TTestD3GameEntityFxEvents.FindFx: TD3EntityFx;
var
  LIndex: Integer;
begin
  Result := nil;
  for LIndex := 0 to FRig.Game.NumEntities - 1 do
    if FRig.Game.GetEntityByNumber(LIndex) is TD3EntityFx then
      Exit(TD3EntityFx(FRig.Game.GetEntityByNumber(LIndex)));
end;

procedure TTestD3GameEntityFxEvents.StartFx(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TDoomScriptConvert.StringArg(AName);
  Assert.IsTrue(Panel.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('startFx'), LArgs), 'a handler of startFx');
end;

procedure TTestD3GameEntityFxEvents.DovrebbeFarNascereLEffettoLegatoAllEntita;
var
  LFx: TD3EntityFx;
  LDistance: TIdVec3;
begin
  StartFx('rig_shot_fx');
  LFx := FindFx;
  Assert.IsNotNull(LFx, 'the effect');
  LDistance := LFx.GetPhysics.GetOrigin - Panel.GetPhysics.GetOrigin;
  Assert.AreEqual(Single(0), LDistance.Length, 1e-3, 'where the entity is');
  Assert.AreEqual<TObject>(Panel, LFx.GetBindMaster, 'bound to it');
  Assert.IsFalse(LFx.IsHidden);
  FRig.Frames(2);
  Assert.IsTrue(LFx.Started > 0, 'started');
end;

procedure TTestD3GameEntityFxEvents.SenzaNomeNonDovrebbeFareNulla;
begin
  StartFx('');
  Assert.IsNull(FindFx, 'no effect');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityFxEvents);

end.
