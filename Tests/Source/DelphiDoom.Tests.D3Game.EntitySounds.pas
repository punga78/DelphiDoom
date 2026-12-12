{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the sounds of doors, movers, }
{  items and lights without audio                                              }
{                                                                              }
{  A game on a synthetic map with three sound shaders (rig_loop loops,         }
{  rig_shot does not, rig_hum loops and has rig_loop as altSound). The values  }
{  expected follow the C++ sources by hand: no C++ parity.                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntitySounds;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntitySounds = class
  strict private
    FRig: TD3MapRig;
    class function EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
    function Sounds(const AName: AnsiString): string;
    procedure Activate(const AName: AnsiString);
    procedure CheckDraws(const ACount: Integer);
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A door sounds when it starts to open and when it is open</summary>
    [Test]
    procedure DovrebbeSuonareAllAperturaEAllArrivoDellaPorta;
    /// <summary>Unlocking sounds, and the locked door has its sound trigger</summary>
    [Test]
    procedure DovrebbeSuonareAlloSbloccoDellaPorta;
    /// <summary>A sound of a key that is not there draws nothing</summary>
    [Test]
    procedure NonDovrebbeEstrarrePerUnaPortaSenzaSuoni;
    /// <summary>A mover plays accel and move, and only the accel channel is left at the end</summary>
    [Test]
    procedure DovrebbeSuonareDuranteIlMovimento;
    /// <summary>A looping light stops when it goes off and starts again when it comes back</summary>
    [Test]
    procedure DovrebbeFermareERiavviareIlSuonoDiUnaLuce;
    /// <summary>A light born off that waits for the trigger sounds when it is turned on</summary>
    [Test]
    procedure DovrebbeSuonareAllAccensioneDiUnaLuceInAttesa;
    /// <summary>A broken light plays the altSound with no draw</summary>
    [Test]
    procedure DovrebbeSuonareIlSuonoDiRotturaSenzaEstrarre;
    /// <summary>The lights targeted by a light lose their emitter</summary>
    [Test]
    procedure DovrebbeTogliereIlSuonoAlleLuciBersaglio;
    /// <summary>The pickup of an item</summary>
    [Test]
    procedure DovrebbeSuonareQuandoUnOggettoVienePreso;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Game.Mover;

const
  SMapName = 's';
  SNoScript = 'void main() {}'#10;
  SDoorKeys = '"size" "8 64 128"'#10'"origin" "0 -300 0"'#10'"angle" "-1"'#10'"wait" "-1"'#10;
  SLoopingLight = '"s_shader" "rig_loop"'#10'"origin" "0 0 32"'#10;
  FRAMES_OF_A_SECOND = 63;
  FLOAT_TOLERANCE = 0.000001;

class function TTestD3GameEntitySounds.EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassname + '"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameEntitySounds.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameEntitySounds.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameEntitySounds.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameEntitySounds.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

// channel=shader of every voice, in order of start
function TTestD3GameEntitySounds.Sounds(const AName: AnsiString): string;
var
  LEntity: TD3Entity;
  LIndex: Integer;
begin
  Result := '';
  LEntity := Find(AName);
  if not Assigned(LEntity.SoundEmitter) then
    Exit;
  for LIndex := 0 to LEntity.SoundEmitter.Count - 1 do
    Result := Result + Format('%d=%s;', [LEntity.SoundEmitter[LIndex].Channel,
      string(LEntity.SoundEmitter[LIndex].Shader)]);
end;

procedure TTestD3GameEntitySounds.Activate(const AName: AnsiString);
begin
  Find(AName).ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
end;

// the next number of the game is the one after ACount draws from the seed of the map
procedure TTestD3GameEntitySounds.CheckDraws(const ACount: Integer);
var
  LRandom: TIdRandom;
  LIndex: Integer;
begin
  LRandom := TIdRandom.Create(0);
  for LIndex := 1 to ACount do
    LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareAllAperturaEAllArrivoDellaPorta;
begin
  Load(EntityText('func_door', 'door2', SDoorKeys + '"snd_open" "rig_loop"'#10'"snd_opened" "rig_hum"'#10));
  Activate('door2');
  Assert.AreEqual('0=rig_loop;', Sounds('door2'));
  FRig.Frames(FRAMES_OF_A_SECOND);
  Assert.AreEqual('0=rig_loop;0=rig_hum;', Sounds('door2'));
  CheckDraws(2);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareAlloSbloccoDellaPorta;
begin
  Load(EntityText('func_door', 'door2', SDoorKeys + '"locked" "1"'#10'"snd_locked" "rig_shot"'#10 +
    '"snd_unlocked" "rig_loop"'#10));
  Assert.IsNotNull(TD3Door(Find('door2')).SoundTrigger, 'trigger del suono');
  Assert.AreEqual('', Sounds('door2'));
  Activate('door2');
  Assert.AreEqual('0=rig_loop;', Sounds('door2'));
end;

procedure TTestD3GameEntitySounds.NonDovrebbeEstrarrePerUnaPortaSenzaSuoni;
begin
  Load(EntityText('func_door', 'door2', SDoorKeys));
  Activate('door2');
  FRig.Frames(FRAMES_OF_A_SECOND);
  CheckDraws(0);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareDuranteIlMovimento;
var
  LMover: TD3Mover;
begin
  Load(EntityText('func_mover', 'mover1', '"origin" "0 -300 16"'#10'"move_time" "0.5"'#10 +
    '"snd_accel" "rig_loop"'#10'"snd_move" "rig_hum"'#10));
  LMover := TD3Mover(Find('mover1'));
  LMover.MoveToPos(TIdVec3.Create(0, -300, 116));
  FRig.Frames(3);
  // no accel time: the move starts from the linear stage
  Assert.AreEqual('3=rig_hum;', Sounds('mover1'));
  FRig.Frames(FRAMES_OF_A_SECOND);
  Assert.AreEqual('', Sounds('mover1'));
  CheckDraws(1);
end;

procedure TTestD3GameEntitySounds.DovrebbeFermareERiavviareIlSuonoDiUnaLuce;
begin
  Load(EntityText('light', 'lamp', SLoopingLight));
  Assert.AreEqual('0=rig_loop;', Sounds('lamp'));
  Activate('lamp');
  Assert.AreEqual('', Sounds('lamp'));
  Activate('lamp');
  Assert.AreEqual('0=rig_loop;', Sounds('lamp'));
  CheckDraws(2);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareAllAccensioneDiUnaLuceInAttesa;
begin
  Load(EntityText('light', 'lamp', SLoopingLight + '"start_off" "1"'#10'"s_waitfortrigger" "1"'#10));
  Assert.AreEqual('', Sounds('lamp'));
  Activate('lamp');
  Assert.AreEqual('0=rig_loop;', Sounds('lamp'));
  CheckDraws(1);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareIlSuonoDiRotturaSenzaEstrarre;
begin
  Load(EntityText('light', 'lamp', '"s_shader" "rig_hum"'#10'"origin" "0 0 32"'#10'"break" "1"'#10));
  Activate('lamp');
  Assert.AreEqual('0=rig_loop;', Sounds('lamp'));
  CheckDraws(1);
end;

procedure TTestD3GameEntitySounds.DovrebbeTogliereIlSuonoAlleLuciBersaglio;
begin
  Load(EntityText('light', 'master', SLoopingLight + '"target" "slave"'#10) +
    EntityText('light', 'slave', SLoopingLight));
  Assert.AreEqual('0=rig_loop;', Sounds('master'));
  Assert.IsNull(Find('slave').SoundEmitter);
end;

procedure TTestD3GameEntitySounds.DovrebbeSuonareQuandoUnOggettoVienePreso;
begin
  Load(EntityText('item_pickup', 'item1', '"size" "16 16 16"'#10'"origin" "0 -300 1"'#10'"inv_carry" "1"'#10 +
    '"inv_name" "key"'#10'"snd_acquire" "rig_loop"'#10) +
    EntityText('player_doommarine', 'p1', '"size" "32 32 64"'#10'"origin" "0 -300 1"'#10'"health" "50"'#10));
  Assert.AreEqual('7=rig_loop;', Sounds('item1'));
end;

end.
