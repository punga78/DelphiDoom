{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTarget_SetKeyVal and the   }
{  UpdateChangeableSpawnArgs of idLight                                        }
{                                                                              }
{  Expected values worked out by hand from Target.cpp and Light.cpp: no C++    }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TargetSetKeyVal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Light, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>
  ///   A <c>target_setkeyval</c> that targets a panel with a gui and a light with a sound, on a synthetic map
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTargetSetKeyVal = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FRig: TD3MapRig;
    procedure Load(const AKeyVals, ALightKeys: AnsiString);
    procedure Activate;
    function Lamp: TD3Light;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The pairs go to the spawn arguments of the targets; the value is all after the first separator; a pair with
    ///   no key or no separator is skipped
    /// </summary>
    [Test]
    procedure DovrebbeScrivereLeCoppieNegliArgomentiDeiBersagli;
    /// <summary>A key <c>gui_</c> (case ignored) goes to the guis too and is kept as written by the scripts</summary>
    [Test]
    procedure DovrebbeScrivereLeChiaviGuiNelleGui;
    /// <summary>The guis take the <c>gui_parm</c> keys again (UpdateChangeableSpawnArgs)</summary>
    [Test]
    procedure DovrebbeAggiornareIParametriDelleGui;
    /// <summary>The light reads its colour and its sound again from the keys</summary>
    [Test]
    procedure LaLuceDovrebbeRileggereColoreESuono;
    /// <summary>The sound of the light starts again with one random draw, none with <c>s_diversity</c></summary>
    [Test]
    [TestCase('SenzaDiversita', 'False')]
    [TestCase('ConDiversita', 'True')]
    procedure LaLuceDovrebbeEstrarreUnNumeroSenzaDiversita(const AWithDiversity: Boolean);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity;

const
  SMapName = 'setkeyval';
  FLOAT_TOLERANCE = 1e-6;

procedure TTestD3GameTargetSetKeyVal.Setup;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FRig := TD3MapRig.Create;
  FRig.Game.EntityGuis := FGuis;
end;

procedure TTestD3GameTargetSetKeyVal.TearDown;
begin
  FreeAndNil(FRig);
  FGuis := nil;
  FGuisRef := nil;
end;

procedure TTestD3GameTargetSetKeyVal.Load(const AKeyVals, ALightKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "0 64 16"'#10 +
    '"gui" "guis/panel.gui"'#10'"gui_parm1" "0"'#10'}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 -64 64"'#10'"light_radius" "100 100 100"'#10 +
    '"_color" "1 0 0"'#10 + ALightKeys + '}'#10 +
    '{'#10'"classname" "target_setkeyval"'#10'"name" "skv"'#10'"origin" "0 -200 16"'#10 +
    '"target" "panel"'#10'"target1" "lamp"'#10'"target2" "nobody"'#10 + AKeyVals + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

procedure TTestD3GameTargetSetKeyVal.Activate;
begin
  Assert.IsTrue(FRig.Game.FindEntity('skv').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
end;

function TTestD3GameTargetSetKeyVal.Lamp: TD3Light;
begin
  Assert.IsTrue(FRig.Game.FindEntity('lamp') is TD3Light);
  Result := TD3Light(FRig.Game.FindEntity('lamp'));
end;

procedure TTestD3GameTargetSetKeyVal.DovrebbeScrivereLeCoppieNegliArgomentiDeiBersagli;
var
  LPanel: TD3Entity;
  LKeys: Integer;
begin
  Load('"keyval" "text;hello;world"'#10'"keyval1" ";nokey"'#10'"keyval2" "noseparator"'#10 +
    '"keyval3" "empty;"'#10, '');
  LPanel := FRig.Game.FindEntity('panel');
  LKeys := LPanel.SpawnArgs.GetNumKeyVals;
  Activate;
  Assert.AreEqual('hello;world', string(LPanel.SpawnArgs.GetString('text')));
  Assert.AreEqual(LKeys + 2, LPanel.SpawnArgs.GetNumKeyVals, 'text and empty: the pairs with no key are skipped');
  Assert.AreEqual('missing', string(LPanel.SpawnArgs.GetString('noseparator', 'missing')));
  Assert.IsTrue(LPanel.SpawnArgs.FindKeyIndex('empty') >= 0, 'an empty value is set');
  Assert.AreEqual('hello;world', string(Lamp.SpawnArgs.GetString('text')), 'every target');
end;

procedure TTestD3GameTargetSetKeyVal.DovrebbeScrivereLeChiaviGuiNelleGui;
var
  LPanel: TD3Entity;
begin
  Load('"keyval" "GUI_status;on"'#10'"keyval1" "other;1"'#10, '');
  Activate;
  LPanel := FRig.Game.FindEntity('panel');
  Assert.AreEqual('on', string(LPanel.Guis.Guis[0].GetStateString('GUI_status')));
  Assert.AreEqual('', string(LPanel.Guis.Guis[0].GetStateString('other')), 'not a gui key');
  Assert.AreEqual('on', string(LPanel.Guis.Written.GetString('GUI_status')), 'kept for the save');
end;

procedure TTestD3GameTargetSetKeyVal.DovrebbeAggiornareIParametriDelleGui;
var
  LPanel: TD3Entity;
begin
  Load('"keyval" "gui_parm1;5"'#10, '');
  LPanel := FRig.Game.FindEntity('panel');
  Assert.AreEqual('0', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')));
  Activate;
  Assert.AreEqual('5', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')));
end;

procedure TTestD3GameTargetSetKeyVal.LaLuceDovrebbeRileggereColoreESuono;
begin
  Load('"keyval" "_color;0 1 0"'#10'"keyval1" "s_shader;rig_hum"'#10, '"s_shader" "rig_loop"'#10);
  Assert.AreEqual(Double(1), Double(Lamp.RenderLight.ShaderParms[D3_SHADERPARM_RED]), FLOAT_TOLERANCE);
  Assert.IsNotNull(Lamp.SoundEmitter);
  Assert.AreEqual('rig_loop', string(Lamp.SoundEmitter[0].Shader));
  Activate;
  Assert.AreEqual(Double(0), Double(Lamp.RenderLight.ShaderParms[D3_SHADERPARM_RED]), FLOAT_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Lamp.RenderLight.ShaderParms[D3_SHADERPARM_GREEN]), FLOAT_TOLERANCE);
  Assert.IsNotNull(Lamp.SoundEmitter);
  Assert.AreEqual(1, Lamp.SoundEmitter.Count, 'the emitter was freed: only the new sound');
  Assert.AreEqual('rig_hum', string(Lamp.SoundEmitter[0].Shader));
end;

procedure TTestD3GameTargetSetKeyVal.LaLuceDovrebbeEstrarreUnNumeroSenzaDiversita(const AWithDiversity: Boolean);
var
  LRandom: TIdRandom;
  LLightKeys: AnsiString;
begin
  LLightKeys := '"s_shader" "rig_loop"'#10;
  if AWithDiversity then
    LLightKeys := LLightKeys + '"s_diversity" "0.5"'#10;
  Load('"keyval" "_color;0 1 0"'#10, LLightKeys);
  FRig.Game.SetRandomSeed(0);
  Activate;
  LRandom := TIdRandom.Create(0);
  if not AWithDiversity then
    LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

end.
