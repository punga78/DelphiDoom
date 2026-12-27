{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idBeam (func_beam) on the    }
{  map of the rig (synthetic data)                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Beam;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.Beam, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  /// <summary>
  ///   idBeam (attesi da Misc.cpp, nessun oracolo del C++): the beam finds its target beam after the spawn and shows
  ///   unless start_off, its end is the origin of the target, activate shows and hides it, a target that moves (bound
  ///   to a mover) moves the end, and target and master pass through the save. Before, func_beam had no class.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBeam = class
  strict private
    FRig: TD3SavePlayerRig;
    function Beam(const AName: AnsiString): TD3Beam;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The beam that targets another is shown with its end on the origin of the target, the width and the colour of
    ///   its keys; the target is hidden and knows its master; once settled no beam thinks
    /// </summary>
    [Test]
    procedure DovrebbeMostrareIlRaggioVersoIlSuoBersaglio;
    /// <summary>A beam with start_off stays hidden until activate, and the next activate hides it</summary>
    [Test]
    procedure DovrebbeAccendereESpegnereConActivate;
    /// <summary>The target bound to a mover moves the end of the beam that targets it</summary>
    [Test]
    procedure DovrebbeSeguireIlBersaglioLegatoAUnMover;
    /// <summary>Target and master come back from the save, and the restored run goes on as the one not saved</summary>
    [Test]
    procedure DovrebbePassareDalSalvataggio;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Collision.Types,
  DelphiDoom.Collision.Intf;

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
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10;
  // as in monorail (a beam to a beam), alphalabs1 (start_off) and delta2b (the target bound to a mover)
  SEntities =
    '{'#10'"classname" "func_beam"'#10'"name" "start1"'#10'"origin" "-100 0 64"'#10'"target" "end1"'#10 +
    '"width" "12"'#10'"_color" "1 0 0"'#10'"skin" "skins/beam_red"'#10'}'#10 +
    '{'#10'"classname" "func_beam"'#10'"name" "end1"'#10'"origin" "-100 200 96"'#10'}'#10 +
    '{'#10'"classname" "func_beam"'#10'"name" "start2"'#10'"origin" "200 0 64"'#10'"target" "end2"'#10 +
    '"start_off" "1"'#10'}'#10 +
    '{'#10'"classname" "func_beam"'#10'"name" "end2"'#10'"origin" "200 200 64"'#10'}'#10 +
    '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "-300 0 64"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "func_beam"'#10'"name" "start3"'#10'"origin" "-300 -200 64"'#10'"target" "end3"'#10'}'#10 +
    '{'#10'"classname" "func_beam"'#10'"name" "end3"'#10'"origin" "-300 0 64"'#10'"bind" "mover1"'#10'}'#10;
  SScript = 'scriptEvent void moveToPos( vector pos );'#10 +
    'scriptEvent void time( float time );'#10 +
    'void main() {'#10 +
    '  sys.wait( 0.2 );'#10 +
    '  $mover1.time( 0.5 );'#10 +
    '  $mover1.moveToPos( ''-300 100 128'' );'#10 +
    '}'#10;
  SETTLE_FRAMES = 3;
  // the move starts at 0.2 s and lasts 0.5 s
  MOVE_FRAMES = 60;

procedure TTestD3GameBeam.Setup;
begin
  FRig := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
end;

procedure TTestD3GameBeam.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameBeam.Beam(const AName: AnsiString): TD3Beam;
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Rig.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3Beam, string(AName) + ' is a beam ' + FRig.Rig.Scripts.Log.Entries.Text);
  Result := TD3Beam(LEntity);
end;

class function TTestD3GameBeam.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

procedure TTestD3GameBeam.DovrebbeMostrareIlRaggioVersoIlSuoBersaglio;
var
  LStart, LEnd: TD3Beam;
begin
  FRig.Frames(SETTLE_FRAMES);
  LStart := Beam('start1');
  LEnd := Beam('end1');
  Assert.IsFalse(LStart.IsHidden, 'shown after the match of the target');
  Assert.IsTrue(LEnd.IsHidden, 'a beam with no target stays hidden');
  Assert.IsTrue(LStart.TargetBeam = LEnd, 'the target');
  Assert.IsTrue(LEnd.MasterBeam = LStart, 'the master');
  Assert.IsTrue(LStart.BeamEnd.Compare(TIdVec3.Create(-100, 200, 96)), 'the end on the origin of the target');
  Assert.AreEqual(Single(12), LStart.GetShaderParm(11), 'SHADERPARM_BEAM_WIDTH');
  Assert.AreEqual(Single(1), LStart.GetShaderParm(D3_SHADERPARM_RED), '_color');
  Assert.AreEqual(Single(0), LStart.GetShaderParm(D3_SHADERPARM_GREEN), '_color');
  Assert.AreEqual('_BEAM', string(LStart.ModelName));
  Assert.AreEqual(0, LStart.ThinkFlags, 'no think once presented');
  Assert.AreEqual(0, LEnd.ThinkFlags, 'no think once presented');
end;

procedure TTestD3GameBeam.DovrebbeAccendereESpegnereConActivate;
var
  LStart: TD3Beam;
begin
  FRig.Frames(SETTLE_FRAMES);
  LStart := Beam('start2');
  Assert.IsTrue(LStart.IsHidden, 'start_off');
  Assert.IsTrue(LStart.TargetBeam = Beam('end2'), 'the target is matched anyway');
  LStart.ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LStart);
  Assert.IsFalse(LStart.IsHidden, 'activate shows it');
  Assert.IsTrue(LStart.BeamEnd.Compare(TIdVec3.Create(200, 200, 64)), 'the end set by Show');
  LStart.ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LStart);
  Assert.IsTrue(LStart.IsHidden, 'and hides it');
end;

procedure TTestD3GameBeam.DovrebbeSeguireIlBersaglioLegatoAUnMover;
var
  LStart, LEnd: TD3Beam;
begin
  FRig.Frames(SETTLE_FRAMES);
  LStart := Beam('start3');
  LEnd := Beam('end3');
  Assert.IsTrue(LStart.BeamEnd.Compare(TIdVec3.Create(-300, 0, 64)), 'the end before the move');
  FRig.Frames(MOVE_FRAMES);
  Assert.IsTrue(LEnd.GetPhysics.GetOrigin.Compare(TIdVec3.Create(-300, 100, 128), 0.01),
    'the target moved with the mover');
  Assert.IsTrue(LStart.BeamEnd.Compare(LEnd.GetPhysics.GetOrigin), 'the end follows the target');
end;

procedure TTestD3GameBeam.DovrebbePassareDalSalvataggio;
const
  SAVE_FRAMES = 20;
var
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
  LReference: TD3SavePlayerRig;
  LCatalog: ICollisionMaterialCatalog;
  LRig: TD3MapRig;
begin
  LStream := TMemoryStream.Create;
  LReference := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
  try
    LReference.Frames(SETTLE_FRAMES + SAVE_FRAMES);
    LSaver := TD3GameSaveGame.Create(LReference.Rig.Game, CreateClasses(LReference.Rig),
      LReference.Rig.Scripts.Machine);
    try
      Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    // the restore into the game of the fixture, populated again
    LRig := FRig.Rig;
    LCatalog := LRig.Catalog;
    LSaver := TD3GameSaveGame.Create(LRig.Game, CreateClasses(LRig), LRig.Scripts.Machine,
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
    FRig.Frame := LReference.Frame;
    Assert.IsTrue(Beam('start1').TargetBeam = Beam('end1'), 'the target');
    Assert.IsTrue(Beam('end3').MasterBeam = Beam('start3'), 'the master');
    Assert.IsTrue(Beam('start3').BeamEnd.Compare(LReference.Rig.Game.FindEntity('end3').GetPhysics.GetOrigin),
      'the end in the move');
    LReference.Frames(MOVE_FRAMES);
    FRig.Frames(MOVE_FRAMES);
    Assert.IsTrue(Beam('start3').BeamEnd.Compare(TD3Beam(LReference.Rig.Game.FindEntity('start3')).BeamEnd),
      'the restored run goes on as the one not saved');
    Assert.IsTrue(Beam('start3').BeamEnd.Compare(TIdVec3.Create(-300, 100, 128), 0.01), 'at the end of the move');
  finally
    LReference.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameBeam);

end.
