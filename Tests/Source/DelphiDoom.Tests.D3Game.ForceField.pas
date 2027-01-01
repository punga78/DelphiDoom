{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idForceField                 }
{                                                                              }
{  TD3ForceField on a map of the rig with the player: a field around the       }
{  start of the player and one far from it. Expected values worked out by hand }
{  from Misc.cpp and Force_Field.cpp: no C++ parity.                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ForceField;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.ForceField,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameForceField = class
  strict private
    FRig: TD3SavePlayerRig;
    function Field(const ARig: TD3SavePlayerRig; const AName: AnsiString): TD3ForceField;
    class function CreateRig: TD3SavePlayerRig; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   idForceField::Spawn: <c>uniform</c> gives the direction and the magnitude, the velocity is applied, the clip
    ///   model leaves the physics for the field; <c>explosion</c> is a magnitude with no direction
    /// </summary>
    [Test]
    procedure LoSpawnDovrebbeLeggereIlCampoEPrendereIlClipModel;
    /// <summary>
    ///   idForce_Field::Evaluate: the player inside the field gets the velocity of the field, not outside
    /// </summary>
    [Test]
    procedure IlGiocatoreNelCampoDovrebbeAvereLaVelocitaDelCampo;
    /// <summary>
    ///   <c>applyForce</c>: a body in the field takes the force at its next step (magnitude / mass * time), the player,
    ///   whose physics takes no forces, does not
    /// </summary>
    [Test]
    procedure IlCampoConApplyForceDovrebbeDareUnaForza;
    /// <summary>A field of monsters (monsterOnly) does not touch the player</summary>
    [Test]
    procedure UnCampoDeiMostriNonDovrebbeToccareIlGiocatore;
    /// <summary><c>activate</c> switches the field on, <c>wait</c> seconds later the field switches off again</summary>
    [Test]
    procedure LAttivazioneDovrebbeAccendereEPoiSpegnereIlCampo;
    /// <summary>idForceField::Save: the field and its thinking go through the save</summary>
    [Test]
    procedure IlCampoDovrebbePassareDalSalvataggio;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.D3Game.Physics.Impact.Intf, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.AseCube;

const
  SRoom = 'Version 2'#10 +
    '{'#10 +
    '"classname" "worldspawn"'#10 +
    '{'#10 +
    'brushDef3'#10 +
    '{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10 +
    '}'#10 +
    '}'#10 +
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "0"'#10'}'#10;
  SScript = 'void main() { }'#10;

function BoxBrush(const AHalf: Integer): AnsiString;

  function Side(const ANormal: AnsiString): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-AHalf)) +
      ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0') + Side('-1 0 0') + Side('0 1 0') + Side('0 -1 0') +
    Side('0 0 1') + Side('0 0 -1') + '}'#10'}'#10;
end;

function FieldText(const AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_forcefield"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10 +
    '"origin" "' + AOrigin + '"'#10 + AKeys + BoxBrush(64) + '}'#10;
end;

class function TTestD3GameForceField.CreateRig: TD3SavePlayerRig;
begin
  // ff1 around the player (100 0 20), on; ff2 far from it; ff3 of the monsters around the player; ff4 an explosion
  Result := TD3SavePlayerRig.Create(SRoom +
    FieldText('ff1', '100 0 40', '"uniform" "0 -400 10"'#10'"playerOnly" "1"'#10'"start_on" "1"'#10) +
    FieldText('ff2', '-300 -300 40', '"uniform" "0 400 0"'#10'"wait" "0.5"'#10) +
    FieldText('ff3', '100 0 40', '"uniform" "0 0 300"'#10'"monsterOnly" "1"'#10) +
    FieldText('ff4', '300 300 40', '"explosion" "200"'#10), SScript);
end;

procedure TTestD3GameForceField.Setup;
begin
  FRig := CreateRig;
end;

procedure TTestD3GameForceField.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameForceField.Field(const ARig: TD3SavePlayerRig; const AName: AnsiString): TD3ForceField;
var
  LEntity: TD3Entity;
begin
  LEntity := ARig.Rig.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3ForceField, string(AName));
  Result := TD3ForceField(LEntity);
end;

procedure TTestD3GameForceField.LoSpawnDovrebbeLeggereIlCampoEPrendereIlClipModel;
var
  LField: TD3ForceField;
begin
  LField := Field(FRig, 'ff1');
  Assert.AreEqual(Ord(ffUniform), Ord(LField.FieldType));
  Assert.AreEqual(Ord(faVelocity), Ord(LField.ApplyType));
  Assert.AreEqual(Single(Sqrt(400 * 400 + 10 * 10)), LField.Magnitude, 0.001);
  Assert.AreEqual(Single(-400 / Sqrt(400 * 400 + 10 * 10)), LField.Dir.Y, 0.0001);
  Assert.IsNotNull(LField.FieldClipModel, 'the clip model of the field');
  Assert.AreEqual(0, LField.GetPhysics.GetNumClipModels, 'no clip model left in the physics');
  Assert.IsTrue((LField.ThinkFlags and D3_TH_THINK) <> 0, 'start_on');
  Assert.IsTrue((Field(FRig, 'ff2').ThinkFlags and D3_TH_THINK) = 0);
  Assert.AreEqual(Ord(ffExplosion), Ord(Field(FRig, 'ff4').FieldType));
  Assert.AreEqual(Single(200), Field(FRig, 'ff4').Magnitude, 0);
end;

procedure TTestD3GameForceField.IlGiocatoreNelCampoDovrebbeAvereLaVelocitaDelCampo;
var
  LPlayer: TD3Entity;
  LVelocity: ID3LinearVelocity;
  LBody: ID3BodyVelocity;
begin
  FRig.Frames(2);
  LPlayer := FRig.Rig.Game.GetLocalPlayer;
  Assert.IsTrue(Supports(LPlayer.GetPhysics, ID3LinearVelocity, LVelocity), 'the physics of the player');
  Assert.IsTrue(Supports(LPlayer.GetPhysics, ID3BodyVelocity, LBody));
  // ff1 (start_on) has pushed the player in the frames: it starts again from still
  Assert.AreEqual(Single(-400), LVelocity.GetLinearVelocity.Y, 0.5, 'pushed by the think of ff1');
  LBody.SetBodyLinearVelocity(TIdVec3.Create(0, 0, 0), 0);
  // the field far away does nothing
  Field(FRig, 'ff2').Evaluate;
  Assert.AreEqual(Single(0), LVelocity.GetLinearVelocity.Y, 0.001);
  Field(FRig, 'ff1').Evaluate;
  Assert.AreEqual(Single(-400), LVelocity.GetLinearVelocity.Y, 0.001);
  Assert.AreEqual(Single(10), LVelocity.GetLinearVelocity.Z, 0.001);
  Assert.AreEqual(Single(0), LVelocity.GetLinearVelocity.X, 0.001);
end;

procedure TTestD3GameForceField.IlCampoConApplyForceDovrebbeDareUnaForza;
const
  FORCE = 50000;
var
  LRig: TD3SavePlayerRig;
  LBox: TD3Entity;
  LBody, LPlayer: ID3LinearVelocity;
  LInvMass: Single;
begin
  LRig := TD3SavePlayerRig.Create(SRoom +
    '{'#10'"classname" "moveable_box"'#10'"name" "box"'#10'"model" "models/cube.ase"'#10 +
    '"origin" "-300 -300 60"'#10'"density" "0.5"'#10'"nodrop" "1"'#10'}'#10 +
    FieldText('push', '-300 -300 60', '"uniform" "0 50000 0"'#10'"applyForce" "1"'#10) +
    FieldText('here', '100 0 40', '"uniform" "0 50000 0"'#10'"applyForce" "1"'#10'"start_on" "1"'#10), SScript,
    TArray<AnsiString>.Create('models/cube.ase'), TArray<AnsiString>.Create(TD3AseCube.Text));
  try
    Assert.AreEqual(Ord(faForce), Ord(Field(LRig, 'push').ApplyType));
    LBox := LRig.Rig.Game.FindEntity('box');
    Assert.IsTrue(Supports(LBox.GetPhysics, ID3LinearVelocity, LBody), 'a rigid body');
    LInvMass := LBox.GetImpactInfo(0, LBox.GetPhysics.GetOrigin).InvMass;
    Assert.IsTrue(LInvMass > 0, 'with a mass');
    Field(LRig, 'push').Evaluate;
    Assert.AreEqual(Single(0), LBody.GetLinearVelocity.Y, 0.001, 'not before the step');
    LRig.Frames(1);
    Assert.AreEqual(Single(FORCE * LInvMass * 0.016), LBody.GetLinearVelocity.Y, FORCE * LInvMass * 0.016 * 0.05,
      'the force of one step');
    Assert.IsTrue(Supports(LRig.Rig.Game.GetLocalPlayer.GetPhysics, ID3LinearVelocity, LPlayer));
    Assert.AreEqual(Single(0), LPlayer.GetLinearVelocity.Y, 0.001, 'the player takes no forces');
    Assert.IsFalse(LRig.Rig.Scripts.Log.Entries.Text.Contains('applyForce'), 'no warning');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameForceField.UnCampoDeiMostriNonDovrebbeToccareIlGiocatore;
var
  LVelocity: ID3LinearVelocity;
  LBody: ID3BodyVelocity;
begin
  FRig.Frames(2);
  Assert.IsTrue(Supports(FRig.Rig.Game.GetLocalPlayer.GetPhysics, ID3LinearVelocity, LVelocity));
  Assert.IsTrue(Supports(FRig.Rig.Game.GetLocalPlayer.GetPhysics, ID3BodyVelocity, LBody));
  LBody.SetBodyLinearVelocity(TIdVec3.Create(0, 0, 0), 0);
  Field(FRig, 'ff3').Evaluate;
  Assert.AreEqual(Single(0), LVelocity.GetLinearVelocity.Z, 0, 'the player is not a monster');
end;

procedure TTestD3GameForceField.LAttivazioneDovrebbeAccendereEPoiSpegnereIlCampo;
var
  LField: TD3ForceField;
  LArgs: TDoomScriptEventArgs;
begin
  LField := Field(FRig, 'ff2');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(LField.ProcessEvent(FRig.Rig.Game.GetEvents.Activate, LArgs), 'activate');
  Assert.IsTrue((LField.ThinkFlags and D3_TH_THINK) <> 0, 'on');
  // 0.5 s at 16 ms a frame
  FRig.Frames(40);
  Assert.IsTrue((LField.ThinkFlags and D3_TH_THINK) = 0, 'off after wait');
end;

procedure TTestD3GameForceField.IlCampoDovrebbePassareDalSalvataggio;
var
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  FRig.Frames(3);
  LStream := TMemoryStream.Create;
  LRestored := nil;
  try
    LTable := TD3SaveClassTable.Create(FRig.Rig.Classes);
    LClasses := LTable;
    TD3WorldSaveClasses.RegisterClasses(LTable);
    LTable.RegisterClass('idPlainStart', nil, nil);
    LSaver := TD3GameSaveGame.Create(FRig.Rig.Game, LClasses, FRig.Rig.Scripts.Machine);
    try
      Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    LRestored := CreateRig;
    // the field that the spawn of the restored map switches off: the save switches it on again
    Field(LRestored, 'ff1').BecomeInactive(D3_TH_THINK);
    LTable := TD3SaveClassTable.Create(LRestored.Rig.Classes);
    LClasses := LTable;
    TD3WorldSaveClasses.RegisterClasses(LTable);
    LTable.RegisterClass('idPlainStart', nil, nil);
    LCatalog := LRestored.Rig.Catalog;
    LSaver := TD3GameSaveGame.Create(LRestored.Rig.Game, LClasses, LRestored.Rig.Scripts.Machine,
      function(const AName: AnsiString): TCollisionMaterial
      begin
        Result := LCatalog.FindMaterial(string(AName));
      end);
    try
      LStream.Position := 0;
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
    Assert.AreEqual(Field(FRig, 'ff1').Magnitude, Field(LRestored, 'ff1').Magnitude, 0);
    Assert.AreEqual(Ord(faVelocity), Ord(Field(LRestored, 'ff1').ApplyType));
    Assert.IsTrue((Field(LRestored, 'ff1').ThinkFlags and D3_TH_THINK) <> 0, 'thinking again');
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameForceField);

end.
