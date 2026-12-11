{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the idTarget classes on      }
{  synthetic maps                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Targets;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTargets = class
  strict private
    FRig: TD3MapRig;
    class function EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRimuovereIBersagliESeStesso;
    [Test]
    procedure DovrebbeMostrareIBersagliERimuoversi;
    [Test]
    procedure DovrebbeDanneggiareIBersagli;
    [Test]
    procedure DovrebbeDareColoreEParametriAiBersagli;
    [Test]
    procedure DovrebbeLasciareIlColoreSenzaLaChiave;
    [Test]
    procedure DovrebbeAlternareIlParametroConToggle;
    [Test]
    procedure DovrebbeScrivereIlTempoDeiBersagli;
    [Test]
    procedure DovrebbeSfumareIlColoreDeiBersagli;
    [Test]
    procedure DovrebbeNonPensareSenzaBersagli;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types;

const
  SMapName = 't';
  PARM_TOLERANCE = 0.001;
  // more than the 100 ms of the fade
  FADE_FRAMES = 20;

class function TTestD3GameTargets.EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassname + '"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameTargets.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameTargets.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameTargets.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() {}'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the first frame serves the events posted by the spawns (findTargets, hide)
  FRig.Frames(1);
end;

function TTestD3GameTargets.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsTrue(Assigned(Result), string(AName));
end;

procedure TTestD3GameTargets.Activate(const AName: AnsiString);
var
  LEntity: TD3Entity;
begin
  LEntity := Find(AName);
  LEntity.ProcessEntityEvent(FRig.Game.GetEvents.Activate, LEntity);
end;

procedure TTestD3GameTargets.DovrebbeRimuovereIBersagliESeStesso;
begin
  Load(EntityText('func_static', 'victim1', '') + EntityText('func_static', 'victim2', '')
    + EntityText('target_remove', 'remover', '"target" "victim1"'#10'"target1" "victim2"'#10));
  Activate('remover');
  FRig.Frames(1);
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('victim1')));
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('victim2')));
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('remover')));
end;

procedure TTestD3GameTargets.DovrebbeMostrareIBersagliERimuoversi;
begin
  Load(EntityText('func_static', 'secret', '"hide" "1"'#10)
    + EntityText('target_show', 'shower', '"target" "secret"'#10));
  Assert.IsTrue(Find('secret').IsHidden);
  Activate('shower');
  Assert.IsFalse(Find('secret').IsHidden);
  FRig.Frames(1);
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('shower')));
end;

procedure TTestD3GameTargets.DovrebbeDanneggiareIBersagli;
begin
  Load(EntityText('func_static', 'victim', '"health" "50"'#10)
    + EntityText('target_damage', 'hurt', '"target" "victim"'#10));
  Find('victim').TakeDamage := True;
  Activate('hurt');
  Assert.AreEqual(40, Find('victim').Health);
end;

procedure TTestD3GameTargets.DovrebbeDareColoreEParametriAiBersagli;
begin
  Load(EntityText('func_static', 'lamp', '')
    + EntityText('target_setshaderparm', 'painter',
    '"target" "lamp"'#10'"_color" "0.5 0.25 0"'#10'"shaderParm7" "2"'#10));
  Activate('painter');
  Assert.AreEqual(Double(0.5), Double(Find('lamp').GetColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.25), Double(Find('lamp').GetColor.Y), PARM_TOLERANCE);
  Assert.AreEqual(Double(2), Double(Find('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
end;

procedure TTestD3GameTargets.DovrebbeLasciareIlColoreSenzaLaChiave;
begin
  Load(EntityText('func_static', 'lamp', '"_color" "1 0 0"'#10)
    + EntityText('target_setshaderparm', 'painter', '"target" "lamp"'#10'"shaderParm8" "1"'#10));
  Activate('painter');
  Assert.AreEqual(Double(0), Double(Find('lamp').GetColor.Y), PARM_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Find('lamp').GetShaderParm(8)), PARM_TOLERANCE);
end;

procedure TTestD3GameTargets.DovrebbeAlternareIlParametroConToggle;
begin
  Load(EntityText('func_static', 'lamp', '')
    + EntityText('target_setshaderparm', 'switcher', '"target" "lamp"'#10'"shaderParm7" "1"'#10'"toggle" "1"'#10));
  Activate('switcher');
  Assert.AreEqual(Double(1), Double(Find('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
  Activate('switcher');
  Assert.AreEqual(Double(0), Double(Find('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
  Activate('switcher');
  Assert.AreEqual(Double(1), Double(Find('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
end;

procedure TTestD3GameTargets.DovrebbeScrivereIlTempoDeiBersagli;
begin
  Load(EntityText('func_static', 'lamp', '')
    + EntityText('target_setshadertime', 'clock', '"target" "lamp"'#10));
  FRig.Frames(5);
  Activate('clock');
  Assert.IsTrue(FRig.Game.Time > 0);
  Assert.AreEqual(Double(-FRig.Game.Time / 1000), Double(Find('lamp').GetShaderParm(D3_SHADERPARM_TIMEOFFSET)),
    PARM_TOLERANCE);
end;

procedure TTestD3GameTargets.DovrebbeSfumareIlColoreDeiBersagli;
var
  LFader: TD3Entity;
begin
  Load(EntityText('func_static', 'lamp', '"_color" "1 0 0"'#10)
    + EntityText('target_fadeentity', 'fader', '"target" "lamp"'#10'"_color" "0 1 0"'#10'"fadetime" "0.1"'#10));
  Activate('fader');
  LFader := Find('fader');
  Assert.IsTrue(LFader.Cinematic);
  FRig.Frames(3);
  Assert.IsTrue((Find('lamp').GetColor.X > 0) and (Find('lamp').GetColor.X < 1), 'a meta della sfumatura');

  FRig.Frames(FADE_FRAMES);
  Assert.AreEqual(Double(0), Double(Find('lamp').GetColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Find('lamp').GetColor.Y), PARM_TOLERANCE);
  Assert.AreEqual(0, LFader.ThinkFlags and D3_TH_THINK);
end;

procedure TTestD3GameTargets.DovrebbeNonPensareSenzaBersagli;
begin
  Load(EntityText('target_fadeentity', 'fader', '"fadetime" "0.1"'#10));
  Activate('fader');
  Assert.AreEqual(0, Find('fader').ThinkFlags and D3_TH_THINK);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTargets);

end.
