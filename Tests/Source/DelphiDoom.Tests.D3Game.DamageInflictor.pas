{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the inflictor and the        }
{  attacker of the damage of idTarget_Damage and of a crushing idPlat, seen by }
{  idAI::Pain, idAI::Killed (special_damage, the targets) on a game of the     }
{  composition root (synthetic data)                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.DamageInflictor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   Target.cpp:143 and Mover.cpp:4226 give <c>this, this</c> to Damage: the inflictor is the target or the plat,
  ///   not the world; AI.cpp reads <c>special_damage</c> of the inflictor and activates its targets with the attacker
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameDamageInflictor = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    function Find(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
    function SpecialDamage: Single;
  public
    /// <summary>A map with an AI, two target_damage, a plat and the door the AI targets</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TargetDamageDovrebbeDareIlSuoSpecialDamageAllIA;
    [Test]
    procedure LaPiattaformaCheSchiacciaDovrebbeDareIlSuoSpecialDamage;
    [Test]
    procedure LaMorteDaTargetDamageDovrebbeAttivareITargetConLui;
    [Test]
    procedure IlDannoNonLetaleAllIANonDovrebbeEstrarreNumeriCasuali;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Random, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.ScriptObject, DelphiDoom.D3Game.MoverBinary,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SScript =
    'object monster { float AI_SPECIAL_DAMAGE; void init(); };'#10 +
    'void monster::init() { }'#10;
  SDefinitions =
    'entityDef ai_thing { "spawnclass" "idAI" "size" "16 16 64" "health" "20" }'#10 +
    'entityDef target_damage { "spawnclass" "idTarget_Damage" }'#10 +
    'entityDef func_plat { "spawnclass" "idPlat" }'#10 +
    'entityDef damage_small { "damage" "5" }'#10 +
    'entityDef damage_big { "damage" "50" }'#10 +
    'entityDef damage_moverCrush { "damage" "3" }'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai1"'#10 +
    '"origin" "0 200 40"'#10 +
    '"scriptobject" "monster"'#10 +
    '"target" "door1"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "target_damage"'#10 +
    '"name" "hurt"'#10 +
    '"target" "ai1"'#10 +
    '"def_damage" "damage_small"'#10 +
    '"special_damage" "2"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "target_damage"'#10 +
    '"name" "kill"'#10 +
    '"target" "ai1"'#10 +
    '"def_damage" "damage_big"'#10 +
    '"special_damage" "7"'#10 +
    '}'#10 +
    '// entity 6'#10 +
    '{'#10 +
    '"classname" "func_plat"'#10 +
    '"name" "plat1"'#10 +
    '"origin" "300 200 100"'#10 +
    '"size" "64 64 8"'#10 +
    '"time" "1"'#10 +
    '"damage" "1"'#10 +
    '"special_damage" "3"'#10 +
    '}'#10;
  SSpecialDamage = 'AI_SPECIAL_DAMAGE';

procedure TTestD3GameDamageInflictor.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LFrame: Integer;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/damage.def', SDefinitions);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  for LFrame := 1 to 3 do
    FComposition.Runner.RunFrame(LFrame);
end;

procedure TTestD3GameDamageInflictor.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameDamageInflictor.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

procedure TTestD3GameDamageInflictor.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(Find(AName).ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

function TTestD3GameDamageInflictor.SpecialDamage: Single;
var
  LObject: TDoomScriptObject;
  LOffset: Integer;
begin
  LObject := FComposition.Machine.Entities.ObjectOf(Find('ai1').EntityNumber);
  Assert.IsNotNull(LObject, 'the script object of ai1');
  LOffset := LObject.GetVariable(SSpecialDamage, evFloat);
  Assert.IsTrue(LOffset >= 0, SSpecialDamage);
  Result := PSingle(LObject.DataPtr(LOffset, SizeOf(Single)))^;
end;

procedure TTestD3GameDamageInflictor.TargetDamageDovrebbeDareIlSuoSpecialDamageAllIA;
begin
  Assert.AreEqual(Double(0), Double(SpecialDamage), 'before');
  Activate('hurt');
  Assert.AreEqual(15, Find('ai1').Health, 'damage_small');
  // the inflictor is the target_damage (the world has no special_damage)
  Assert.AreEqual(Double(2), Double(SpecialDamage));
end;

procedure TTestD3GameDamageInflictor.LaPiattaformaCheSchiacciaDovrebbeDareIlSuoSpecialDamage;
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(Find('ai1'));
  // idPlat::Event_PartBlocked (nothing posts it in the port: idPush is not ported)
  Assert.IsTrue(Find('plat1').ProcessEvent(FComposition.Machine.Events.FindEvent('<partblocked>'), LArgs));
  Assert.AreEqual(17, Find('ai1').Health, 'damage_moverCrush');
  Assert.AreEqual(Double(3), Double(SpecialDamage));
end;

procedure TTestD3GameDamageInflictor.LaMorteDaTargetDamageDovrebbeAttivareITargetConLui;
var
  LDoor: TD3Entity;
begin
  Activate('kill');
  Assert.IsTrue(Find('ai1').Health <= 0, 'killed');
  Assert.AreEqual(Double(7), Double(SpecialDamage), 'idAI::Killed reads the inflictor too');
  // idAI::Killed: ActivateTargets( attacker ), the target_damage
  LDoor := Find('door1');
  Assert.IsTrue(LDoor is TD3MoverBinary, LDoor.ClassName);
  Assert.IsTrue(TD3MoverBinary(LDoor).GetActivator = Find('kill'), 'the door is activated by the target_damage');
end;

procedure TTestD3GameDamageInflictor.IlDannoNonLetaleAllIANonDovrebbeEstrarreNumeriCasuali;
var
  LExpected: TIdRandom;
begin
  // idAI::Pain: idActor::Pain (no pain sound keys here), blink_time = 0, AI_SPECIAL_DAMAGE; no draw: the draw of the
  // blink moves to the next CheckBlink (an AI with no model has no blink anim and never draws it)
  FComposition.Game.SetRandomSeed(1234);
  LExpected := TIdRandom.Create(1234);
  Activate('hurt');
  Assert.AreEqual(15, Find('ai1').Health);
  Assert.AreEqual(Double(LExpected.RandomFloat), Double(FComposition.Game.RandomFloat), 'the same sequence');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameDamageInflictor);

end.
