{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of idActor and idAI of the Doom 3 game library       }
{  (spawn state and activation, synthetic data, no renderer)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AI;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAI = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    function AI(const AName: AnsiString): TD3AI;
    procedure Activate(const AName: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereLoStatoDalleChiavi;
    [Test]
    procedure DovrebbeEssereSolidaEPensare;
    [Test]
    procedure DovrebbeNascereNascostaEScollegataDalClip;
    [Test]
    procedure DovrebbeTornareSolidaConShow;
    [Test]
    procedure DovrebbeNascondereCioCheELegatoALei;
    [Test]
    procedure DovrebbeEseguireIlCostruttoreDellOggettoQuandoPensa;
    [Test]
    procedure DovrebbeRifiutareUnTipoDiOggettoSconosciuto;
    [Test]
    procedure DovrebbeAvvisareSeTestaEAllegatiNonPossonoNascere;
    [Test]
    procedure DovrebbeDareSaluteUnoSeManca;
    [Test]
    procedure DovrebbeRicordareLAttivazione;
    [Test]
    procedure DovrebbeMostrarsiEAvvisareSenzaLaChiaveDellaCinematica;
    [Test]
    procedure NonDovrebbeEssereToltaDaUnaCinematica;
    /// <summary>idGameLocal::SetCamera kills the active monsters that have an enemy</summary>
    [Test]
    procedure ConUnNemicoDovrebbeEssereToltaDaUnaCinematica;
    [Test]
    procedure DovrebbeGirareDellImbardataDataDaUnaSpintaEAzzerarla;
  end;

implementation

uses
  DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.ScriptObject, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.PushWorld,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SScript =
    'object character { float value; void init(); };'#10 +
    'void character::init() { sys.println( "init ran" ); }'#10;
  SDefinitions =
    'entityDef ai_thing { "spawnclass" "idAI" "size" "16 16 64" "health" "20" }'#10 +
    'entityDef func_static { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef func_cameraview { "spawnclass" "idCameraView" }'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai1"'#10 +
    '"origin" "0 200 40"'#10 +
    '"scriptobject" "character"'#10 +
    '"rank" "2"'#10 +
    '"fov" "180"'#10 +
    '"pain_delay" "0.5"'#10 +
    '"snd_chatter" "rig_chatter"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai2"'#10 +
    '"origin" "0 300 40"'#10 +
    '"hide" "1"'#10 +
    '"team" "0"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai3"'#10 +
    '"origin" "0 400 40"'#10 +
    '"num_cinematics" "1"'#10 +
    '}'#10 +
    '// entity 6'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai4"'#10 +
    '"origin" "0 -200 40"'#10 +
    '"health" "0"'#10 +
    '"use_combat_bbox" "1"'#10 +
    '"def_head" "some_head"'#10 +
    '"def_attach" "some_item"'#10 +
    '}'#10 +
    '// entity 7'#10 +
    '{'#10 +
    '"classname" "func_static"'#10 +
    '"name" "chair1"'#10 +
    '"origin" "0 200 40"'#10 +
    '"bind" "ai1"'#10 +
    '}'#10 +
    '// entity 8'#10 +
    '{'#10 +
    '"classname" "func_cameraview"'#10 +
    '"name" "camera1"'#10 +
    '}'#10 +
    '// entity 9'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai5"'#10 +
    '"origin" "200 200 40"'#10 +
    '"cinematic_remove" "1"'#10 +
    '}'#10 +
    '// entity 10'#10 +
    '{'#10 +
    '"classname" "func_static"'#10 +
    '"name" "crate1"'#10 +
    '"cinematic_remove" "1"'#10 +
    '}'#10;
  SUnknownType =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_thing"'#10 +
    '"name" "ai9"'#10 +
    '"scriptobject" "no_such_object"'#10 +
    '}'#10;

procedure TTestD3GameAI.Setup;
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
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True) + SUnknownType);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/ai.def', SDefinitions);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  // the binds and the hiding are events of the first frames
  for LFrame := 1 to 3 do
    FComposition.Runner.RunFrame(LFrame);
end;

procedure TTestD3GameAI.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameAI.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameAI.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
  LEntity: TD3AI;
begin
  LEntity := AI(AName);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(LEntity.ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

procedure TTestD3GameAI.DovrebbeLeggereLoStatoDalleChiavi;
var
  LThing: TD3AI;
begin
  LThing := AI('ai1');
  Assert.AreEqual(1, LThing.Team, 'il default di idAI');
  Assert.AreEqual(0, AI('ai2').Team);
  Assert.AreEqual(2, LThing.Rank);
  Assert.AreEqual(Double(0), Double(LThing.FovDot), 0.0001);
  Assert.AreEqual(500, LThing.PainDelay);
  Assert.IsTrue(LThing.TakeDamage);
  Assert.IsTrue(LThing.ChatTime > 0, 'il prossimo verso');
end;

procedure TTestD3GameAI.DovrebbeEssereSolidaEPensare;
var
  LThing: TD3AI;
begin
  LThing := AI('ai1');
  Assert.IsFalse(LThing.IsHidden);
  Assert.AreEqual(CONTENTS_BODY, LThing.GetPhysics.GetContents);
  Assert.IsTrue(LThing.GetPhysics.GetClipModel.IsLinked);
  Assert.IsTrue((LThing.ThinkFlags and D3_TH_THINK) <> 0);
  // idAI::Spawn lifts the body by CM_CLIP_EPSILON and gives it the monster physics, which falls as in the original:
  // in the three frames of the setup the speed grows by 1066 * 0.016 and the body goes down 0.273 and 0.546
  Assert.AreEqual(Double(40) + CM_CLIP_EPSILON - 0.8187, Double(LThing.GetPhysics.GetOrigin.Z), 0.001);
  Assert.AreEqual(CONTENTS_BODY or CONTENTS_SOLID, AI('ai4').GetPhysics.GetContents);
end;

procedure TTestD3GameAI.DovrebbeNascereNascostaEScollegataDalClip;
var
  LName: AnsiString;
  LThing: TD3AI;
begin
  for LName in TArray<AnsiString>.Create('ai2', 'ai3') do
  begin
    LThing := AI(LName);
    Assert.IsTrue(LThing.IsHidden, string(LName));
    Assert.IsFalse(LThing.TakeDamage, string(LName));
    Assert.AreEqual(0, LThing.GetPhysics.GetContents, string(LName));
  end;
  Assert.IsFalse(AI('ai2').GetPhysics.GetClipModel.IsLinked, 'ai2');
  // idAI::Think runs the physics of a cinematic AI also when it is hidden, and idPhysics_Monster::Evaluate links
  // the clip model again: with no contents nothing can touch it
  Assert.IsTrue(AI('ai3').GetPhysics.GetClipModel.IsLinked, 'ai3');
end;

procedure TTestD3GameAI.DovrebbeTornareSolidaConShow;
var
  LThing: TD3AI;
begin
  LThing := AI('ai2');
  LThing.Show;
  Assert.IsFalse(LThing.IsHidden);
  Assert.IsTrue(LThing.TakeDamage);
  Assert.AreEqual(CONTENTS_BODY, LThing.GetPhysics.GetContents);
  Assert.IsTrue(LThing.GetPhysics.GetClipModel.IsLinked);
end;

procedure TTestD3GameAI.DovrebbeNascondereCioCheELegatoALei;
var
  LChair: TD3Entity;
begin
  LChair := FComposition.Game.FindEntity('chair1');
  Assert.IsTrue(LChair.GetBindMaster = AI('ai1'), 'bind');
  AI('ai1').Hide;
  Assert.IsTrue(LChair.IsHidden);
  AI('ai1').Show;
  Assert.IsFalse(LChair.IsHidden);
end;

procedure TTestD3GameAI.DovrebbeEseguireIlCostruttoreDellOggettoQuandoPensa;
var
  LObject: TDoomScriptObject;
begin
  LObject := FComposition.Machine.Entities.ObjectOf(AI('ai1').EntityNumber);
  Assert.IsTrue(LObject.HasObject);
  Assert.AreEqual('character', string(LObject.GetTypeName));
  Assert.IsFalse(FComposition.Machine.Entities.ObjectOf(AI('ai2').EntityNumber).HasObject, 'senza scriptobject');
  // the frames of the setup: the constructor runs at the first think
  Assert.IsTrue(FLog.Entries.Text.Contains('init ran'), FLog.Entries.Text);
end;

procedure TTestD3GameAI.DovrebbeRifiutareUnTipoDiOggettoSconosciuto;
begin
  FComposition.Loader.UnloadMap;
  Assert.WillRaise(
    procedure
    begin
      FComposition.Loader.LoadMap('maps/b');
    end);
end;

procedure TTestD3GameAI.DovrebbeAvvisareSeTestaEAllegatiNonPossonoNascere;
begin
  // ai4 has no model (so no head joint) and names an attachment with no entityDef
  Assert.IsTrue(FLog.Entries.Text.Contains('Joint '''' not found for ''head_joint'' on ''ai4'''), FLog.Entries.Text);
  Assert.IsTrue(FLog.Entries.Text.Contains('Couldn''t spawn ''some_item'' to attach to entity ''ai4'''),
    FLog.Entries.Text);
  Assert.IsNull(FComposition.Game.FindEntity('ai4_head'));
end;

procedure TTestD3GameAI.DovrebbeDareSaluteUnoSeManca;
begin
  Assert.AreEqual(1, AI('ai4').Health);
  Assert.AreEqual(20, AI('ai1').Health);
  Assert.IsTrue(FLog.Entries.Text.Contains('doesn''t have health set'), FLog.Entries.Text);
end;

procedure TTestD3GameAI.DovrebbeRicordareLAttivazione;
begin
  Assert.IsFalse(AI('ai1').Activated);
  Activate('ai1');
  Assert.IsTrue(AI('ai1').Activated);
end;

procedure TTestD3GameAI.DovrebbeMostrarsiEAvvisareSenzaLaChiaveDellaCinematica;
begin
  // idAI::PlayCinematic shows the AI before it looks for the key of the animation
  Activate('ai3');
  Assert.IsFalse(AI('ai3').Activated, 'una IA delle cinematiche non e'' attivata');
  Assert.IsFalse(AI('ai3').IsHidden);
  Assert.AreEqual(1, AI('ai3').CurrentCinematic);
  Assert.IsTrue(FLog.Entries.Text.Contains('missing ''anim1'' key on ai3'), FLog.Entries.Text);
end;

procedure TTestD3GameAI.NonDovrebbeEssereToltaDaUnaCinematica;
begin
  FComposition.Game.SetCamera(FComposition.Game.FindEntity('camera1'));
  FComposition.Runner.RunFrame(4);
  Assert.IsNull(FComposition.Game.FindEntity('crate1'), 'cinematic_remove toglie le altre entita''');
  Assert.IsNotNull(FComposition.Game.FindEntity('ai5'), 'una idAI senza nemico resta');
end;

procedure TTestD3GameAI.ConUnNemicoDovrebbeEssereToltaDaUnaCinematica;
begin
  AI('ai5').Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Assert.IsTrue(AI('ai5').IsActive, 'pensa');
  FComposition.Game.SetCamera(FComposition.Game.FindEntity('camera1'));
  FComposition.Runner.RunFrame(4);
  Assert.IsNull(FComposition.Game.FindEntity('ai5'));
  Assert.IsNotNull(FComposition.Game.FindEntity('ai1'), 'senza nemico resta');
end;

procedure TTestD3GameAI.DovrebbeGirareDellImbardataDataDaUnaSpintaEAzzerarla;
const
  PUSHED_YAW = 30.0;
var
  LThing: TD3AI;
  LWorld: ID3PushWorld;
  LYaw, LIdeal: Single;
begin
  // idPush gives the turn of a rotating pusher with SetDeltaViewAngles; idAI::Think (AI.cpp) adds its yaw to
  // current_yaw and ideal_yaw, rebuilds viewAxis and clears it
  LThing := AI('ai1');
  LYaw := LThing.Turning.CurrentYaw;
  LIdeal := LThing.Turning.IdealYaw;
  LWorld := TD3GamePushWorld.Create(FComposition.Game, FComposition.Game);
  LWorld.SetDeltaViewAngles(LThing, TIdAngles.Create(0, PUSHED_YAW, 0));
  Assert.AreEqual(Double(PUSHED_YAW), Double(LWorld.GetDeltaViewAngles(LThing).Yaw), 0.0001, 'kept by the actor');
  FComposition.Runner.RunFrame(4);
  Assert.AreEqual(Double(LYaw + PUSHED_YAW), Double(LThing.Turning.CurrentYaw), 0.001, 'current_yaw');
  Assert.AreEqual(Double(LIdeal + PUSHED_YAW), Double(LThing.Turning.IdealYaw), 0.001, 'ideal_yaw');
  Assert.AreEqual(Double(LYaw + PUSHED_YAW), Double(LThing.ViewAxis.Rows[0].ToYaw), 0.001, 'viewAxis');
  Assert.AreEqual(0.0, Double(LWorld.GetDeltaViewAngles(LThing).Yaw), 0.0, 'cleared by the think');
end;

end.
