{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the commands of the guis of  }
{  the entities (idEntity::HandleGuiCommands) on a synthetic map               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityGuiCommands;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.EntityGuiCommands, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>
  ///   TD3EntityGuiCommands on a map with a panel that has a gui, a switch that targets it and a hidden entity: the
  ///   commands are given as the player of the original gives them (the entity that handles them is the switch).
  ///   Expected values read from game\Entity.cpp, no oracle of the C++
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityGuiCommands = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FRig: TD3MapRig;
    FCommands: TD3EntityGuiCommands;
    function CountPrefix(const APrefix: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary><c>activate</c> alone: the targets of the entity of the gui, whose guis are triggered, and its mode 1</summary>
    [Test]
    procedure ActivateDovrebbeAttivareIBersagliDellEntitaDellaGui;
    /// <summary><c>activate name</c>: the entity of that name gets activate the next time; <c>close</c> gives true</summary>
    [Test]
    procedure ActivateConUnNomeDovrebbeAttivareQuellEntita;
    /// <summary><c>setkeyval</c>: the key in the spawn args of the entity named, and its guis updated</summary>
    [Test]
    procedure SetKeyValDovrebbeAggiornareLeChiaviELeGui;
    /// <summary><c>setshaderparm</c> and <c>turkeyscore</c> on the entity of the gui</summary>
    [Test]
    procedure SetShaderParmETurkeyScoreDovrebberoScrivereSullEntitaDellaGui;
    /// <summary><c>runScript</c>: the function starts on a thread of its own; one that is not there is an error</summary>
    [Test]
    procedure RunScriptDovrebbeAvviareLaFunzioneOFallire;
    /// <summary>An unknown command and <c>print</c> are read and skipped; nothing without entities or commands</summary>
    [Test]
    procedure DovrebbeSaltareIComandiSconosciuti;
    /// <summary>
    ///   idEntity::FixupLocalizedStrings: a value of the map that is an id of the language is its text in the spawn
    ///   args and in the gui (mc_underground names the script of a button so); the ids compare case sensitive
    /// </summary>
    [Test]
    procedure IValoriDellaLinguaDovrebberoDiventareIlLoroTesto;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity;

const
  SMapName = 'guicommands';
  SEntities = '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "0 64 16"'#10 +
    '"gui" "guis/panel.gui"'#10'"gui_parm1" "0"'#10'"gui_parm2" "#str_00300"'#10'"gui_parm3" "#STR_00300"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "switch"'#10'"origin" "64 0 16"'#10'"target" "panel"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "hidden1"'#10'"origin" "0 -64 16"'#10'"hide" "1"'#10'}'#10;
  SScript = 'void gui_func() { sys.println( "gui function ran" ); }'#10'void main() { }'#10;

{ TTestD3GameEntityGuiCommands }

procedure TTestD3GameEntityGuiCommands.Setup;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FGuis.AddString('#str_00300', 'gui_func');
  FGuis.AddString('#STR_00300', 'not asked');
  FRig := TD3MapRig.Create;
  FRig.Game.EntityGuis := FGuis;
  FRig.AddMap(SMapName, SScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
  FCommands := TD3EntityGuiCommands.Create(FRig.Game, FRig.Game);
end;

procedure TTestD3GameEntityGuiCommands.TearDown;
begin
  FreeAndNil(FCommands);
  FreeAndNil(FRig);
  FGuis := nil;
  FGuisRef := nil;
end;

function TTestD3GameEntityGuiCommands.CountPrefix(const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FGuis.Lines do
    if Copy(LLine, 1, Length(APrefix)) = APrefix then
      Inc(Result);
end;

procedure TTestD3GameEntityGuiCommands.ActivateDovrebbeAttivareIBersagliDellEntitaDellaGui;
var
  LSwitch: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  Assert.IsFalse(FCommands.Handle(LSwitch, LSwitch, 'activate'));
  Assert.AreEqual(1, CountPrefix('guis/panel.gui TRIGGER '), FGuis.Lines.Text);
  Assert.AreEqual(Single(1), LSwitch.GetShaderParm(D3_SHADERPARM_MODE));
end;

procedure TTestD3GameEntityGuiCommands.ActivateConUnNomeDovrebbeAttivareQuellEntita;
var
  LSwitch, LHidden: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  LHidden := FRig.Game.FindEntity('hidden1');
  Assert.IsTrue(LHidden.IsHidden);
  Assert.IsTrue(FCommands.Handle(LSwitch, LSwitch, 'activate hidden1 ; close'));
  Assert.IsTrue(LHidden.IsHidden, 'activate is posted, not processed now');
  Assert.AreEqual(0, CountPrefix('guis/panel.gui TRIGGER '), 'not the targets');
  FRig.Frames(1);
  Assert.IsFalse(LHidden.IsHidden, FRig.Scripts.Warnings);
  Assert.AreEqual(Single(1), LSwitch.GetShaderParm(D3_SHADERPARM_MODE));
end;

procedure TTestD3GameEntityGuiCommands.SetKeyValDovrebbeAggiornareLeChiaviELeGui;
var
  LSwitch, LPanel: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  LPanel := FRig.Game.FindEntity('panel');
  FCommands.Handle(LSwitch, LSwitch, 'setkeyval panel gui_parm1 7; setkeyval nobody gui_parm1 8');
  Assert.AreEqual('7', string(LPanel.SpawnArgs.GetString('gui_parm1')));
  Assert.AreEqual('7', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')));
end;

procedure TTestD3GameEntityGuiCommands.SetShaderParmETurkeyScoreDovrebberoScrivereSullEntitaDellaGui;
var
  LSwitch, LPanel: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  LPanel := FRig.Game.FindEntity('panel');
  FCommands.Handle(LSwitch, LPanel, 'setshaderparm 4 0.5; turkeyscore 100; turkeyscore 150');
  Assert.AreEqual(Single(0.5), LPanel.GetShaderParm(4));
  Assert.AreEqual('250', string(LPanel.Guis.Guis[0].GetStateString('score')));
  Assert.AreEqual(Single(0), LSwitch.GetShaderParm(4), 'the entity that handles the commands is not touched');
end;

procedure TTestD3GameEntityGuiCommands.RunScriptDovrebbeAvviareLaFunzioneOFallire;
var
  LSwitch: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  FCommands.Handle(LSwitch, LSwitch, 'runScript gui_func');
  FRig.Frames(1);
  Assert.Contains(FRig.Scripts.Printed, 'gui function ran');
  Assert.WillRaise(
    procedure
    begin
      FCommands.Handle(LSwitch, LSwitch, 'runScript missing_func');
    end, ED3GameException);
end;

procedure TTestD3GameEntityGuiCommands.DovrebbeSaltareIComandiSconosciuti;
var
  LSwitch: TD3Entity;
begin
  LSwitch := FRig.Game.FindEntity('switch');
  Assert.IsTrue(FCommands.Handle(LSwitch, LSwitch, 'unknown ; print hello there ; close'));
  Assert.IsFalse(FCommands.Handle(nil, LSwitch, 'close'));
  Assert.IsFalse(FCommands.Handle(LSwitch, nil, 'close'));
  Assert.IsFalse(FCommands.Handle(LSwitch, LSwitch, ''));
  Assert.WillRaise(
    procedure
    begin
      TD3EntityGuiCommands.Create(nil, FRig.Game).Free;
    end, EArgumentNilException);
end;

procedure TTestD3GameEntityGuiCommands.IValoriDellaLinguaDovrebberoDiventareIlLoroTesto;
var
  LPanel: TD3Entity;
begin
  LPanel := FRig.Game.FindEntity('panel');
  Assert.AreEqual('gui_func', string(LPanel.SpawnArgs.GetString('gui_parm2')));
  Assert.AreEqual('gui_func', string(LPanel.Guis.Guis[0].GetStateString('gui_parm2')));
  Assert.AreEqual('#STR_00300', string(LPanel.SpawnArgs.GetString('gui_parm3')));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityGuiCommands);

end.
