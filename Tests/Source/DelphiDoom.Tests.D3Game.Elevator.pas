{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idElevator on a game that    }
{  loads synthetic maps                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Elevator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Elevator, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameElevator = class
  strict private
    FRig: TD3MapRig;
    class function DoorText(const AName, AOrigin, AKeys: AnsiString): AnsiString; static;
    class function EntityText(const AClassName, AName, AOrigin: AnsiString): AnsiString; static;
    procedure Load(const AElevatorKeys: AnsiString; const AInnerDoorKeys: AnsiString = '');
    function Elevator: TD3Elevator;
    function Door(const AName: AnsiString): TD3Door;
    procedure RunToFloor(const AFloor: Integer);
    procedure TeamBlocked(const AEntityName: AnsiString);
    procedure Touch(const AEntityName: AnsiString);
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The <c>floorPos_N</c> and <c>floorDoor_N</c> keys</summary>
    [Test]
    procedure DovrebbeLeggereIPiani;
    /// <summary>At the start it is on its floor: the doors of that floor open</summary>
    [Test]
    procedure DovrebbeAprireLePorteDelPrimoPiano;
    /// <summary>The floor door of another floor stays closed and disabled</summary>
    [Test]
    procedure DovrebbeLasciareDisabilitateLePorteDegliAltriPiani;
    /// <summary>The inner door is bound to the elevator</summary>
    [Test]
    procedure DovrebbeLegareLaPortaInternaAllAscensore;
    /// <summary>A floor asked while the inner door is open waits for it to close</summary>
    [Test]
    procedure DovrebbeAspettareChiusuraPortaInternaPrimaDiPartire;
    /// <summary>The arrival moves the inner door with the elevator and opens the doors of the floor</summary>
    [Test]
    procedure DovrebbeArrivareAlPianoConLaPortaInterna;
    /// <summary>A floor that is not there is ignored</summary>
    [Test]
    procedure NonDovrebbeFareNullaPerUnPianoInesistente;
    /// <summary><c>pauseOnFloor</c> delays the opening of the doors</summary>
    [Test]
    procedure DovrebbeFermarsiPrimaDiAprireSulPianoDiPausa;
    /// <summary><c>returnTime</c> and <c>returnFloor</c></summary>
    [Test]
    procedure DovrebbeTornareAlPianoDiRitorno;
    /// <summary><c>activate</c> with <c>trigger</c> goes to <c>triggerFloor</c></summary>
    [Test]
    procedure DovrebbeAndareAlPianoDelTriggerSeAttivato;
    /// <summary><c>activate</c> without <c>trigger</c> does nothing</summary>
    [Test]
    procedure NonDovrebbeMuoversiSeAttivatoSenzaTrigger;
    /// <summary>The touch of a player asks the floor of the trigger</summary>
    [Test]
    procedure DovrebbeAndareAlPianoDelTriggerSeToccatoDaUnGiocatore;
    /// <summary>The touch of an entity that is not a player is ignored</summary>
    [Test]
    procedure NonDovrebbeMuoversiSeToccatoDaUnaEntitaQualsiasi;
    /// <summary>A blocked elevator goes back</summary>
    [Test]
    procedure DovrebbeTornareIndietroSeBloccato;
    /// <summary>A blocked inner door opens the doors</summary>
    [Test]
    procedure DovrebbeRiaprireLePorteSeLaPortaInternaEBloccata;
    /// <summary>The door of a team is its move master</summary>
    [Test]
    procedure DovrebbeUsareIlMasterDellaSquadraDiPorte;
    /// <summary>At the first think the doors of the floors get the inner door as their companion</summary>
    [Test]
    procedure DovrebbeDareLaPortaInternaComeCompagnaAllePorteDeiPiani;
    /// <summary>At the first think the inner door loses <c>snd_open</c>, <c>snd_close</c> and <c>snd_opened</c></summary>
    [Test]
    procedure DovrebbeTogliereISuoniDiMovimentoAllaPortaInterna;
    /// <summary>A door of a floor that is blocked tells the inner door, which is blocked too and moves back</summary>
    [Test]
    procedure LaPortaDelPianoBloccataDovrebbeBloccareLaPortaInterna;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.MoverBinary;

const
  SMapName = 'e';
  SNoScript = 'void main() {}'#10;
  SElevatorName = 'elev1';
  STriggerKeys = '"trigger" "1"'#10'"triggerFloor" "2"'#10;
  UPPER_Z = 128;
  POSITION_TOLERANCE = 0.001;
  // more than a full cycle of a door: 1 s to open, 3 s of wait, 1 s to close
  FRAMES_OF_A_DOOR_CYCLE = 600;
  MAX_FRAMES_TO_A_FLOOR = 1500;
  // a door opens in 1 s (63 frames)
  FRAMES_TO_OPEN_THE_DOORS = 80;

class function TTestD3GameElevator.DoorText(const AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_door"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin
    + '"'#10'"size" "64 8 96"'#10'"angle" "-1"'#10'"time" "1"'#10'"no_touch" "1"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameElevator.EntityText(const AClassName, AName, AOrigin: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"size" "32 32 64"'#10
    + '"origin" "' + AOrigin + '"'#10'"health" "100"'#10'}'#10;
end;

procedure TTestD3GameElevator.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameElevator.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameElevator.Load(const AElevatorKeys: AnsiString; const AInnerDoorKeys: AnsiString);
var
  LEntities: AnsiString;
begin
  LEntities := '{'#10'"classname" "func_elevator"'#10'"name" "elev1"'#10'"origin" "0 400 0"'#10
    + '"size" "64 64 8"'#10'"floorPos_1" "0 400 0"'#10'"floorDoor_1" "fd1"'#10'"floorPos_2" "0 400 128"'#10
    + '"floorDoor_2" "fd2"'#10'"innerdoor" "in1"'#10 + AElevatorKeys + '}'#10
    + DoorText('in1', '0 440 0', AInnerDoorKeys)
    + DoorText('fd1', '0 460 0', '')
    + DoorText('fd2', '0 460 128', '')
    + DoorText('ta', '300 0 0', '"team" "t1"'#10)
    + DoorText('tb', '400 0 0', '"team" "t1"'#10)
    + EntityText('player_doommarine', 'p1', '-300 -300 20')
    + EntityText('info_player_start', 'rock1', '-400 -300 20');
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + LEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the first frame binds the inner door, the second one arrives on the first floor
  FRig.Frames(2);
end;

function TTestD3GameElevator.Elevator: TD3Elevator;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SElevatorName) is TD3Elevator, SElevatorName);
  Result := TD3Elevator(FRig.Game.FindEntity(SElevatorName));
end;

function TTestD3GameElevator.Door(const AName: AnsiString): TD3Door;
begin
  Assert.IsTrue(FRig.Game.FindEntity(AName) is TD3Door, string(AName));
  Result := TD3Door(FRig.Game.FindEntity(AName));
end;

procedure TTestD3GameElevator.RunToFloor(const AFloor: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to MAX_FRAMES_TO_A_FLOOR do
  begin
    FRig.Frames(1);
    if (Elevator.CurrentFloor = AFloor) and not Elevator.ControlsDisabled then
      Exit;
  end;
  Assert.Fail(Format('floor %d not reached', [AFloor]));
end;

procedure TTestD3GameElevator.TeamBlocked(const AEntityName: AnsiString);
var
  LArguments: TDoomScriptEventArgs;
begin
  LArguments := Default(TDoomScriptEventArgs);
  LArguments[0] := TD3Entity.EntityArg(FRig.Game.FindEntity(AEntityName));
  LArguments[1] := LArguments[0];
  Assert.IsTrue(Elevator.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<teamblocked>'), LArguments));
end;

procedure TTestD3GameElevator.Touch(const AEntityName: AnsiString);
var
  LArguments: TDoomScriptEventArgs;
begin
  LArguments := Default(TDoomScriptEventArgs);
  LArguments[0] := TD3Entity.EntityArg(FRig.Game.FindEntity(AEntityName));
  Assert.IsTrue(Elevator.ProcessEvent(FRig.Game.GetEvents.Touch, LArguments));
end;

procedure TTestD3GameElevator.DovrebbeLeggereIPiani;
var
  LFloor: TD3ElevatorFloor;
begin
  Load('');
  Assert.IsTrue(Elevator.GetFloorInfo(2, LFloor));
  Assert.AreEqual('fd2', string(LFloor.Door));
  Assert.AreEqual(Double(UPPER_Z), Double(LFloor.Position.Z), POSITION_TOLERANCE);
  Assert.IsFalse(Elevator.GetFloorInfo(3, LFloor));
  Assert.AreEqual(1, Elevator.PendingFloor);
end;

procedure TTestD3GameElevator.DovrebbeAprireLePorteDelPrimoPiano;
begin
  Load('');
  Assert.AreEqual(1, Elevator.CurrentFloor);
  Assert.IsFalse(Elevator.ControlsDisabled);
  Assert.IsTrue(Door('fd1').IsOpen);
  Assert.IsTrue(Door('in1').IsOpen);
end;

procedure TTestD3GameElevator.DovrebbeLasciareDisabilitateLePorteDegliAltriPiani;
begin
  Load('');
  Assert.IsFalse(Door('fd2').IsOpen);
  Assert.IsFalse(Door('fd2').Enabled);
  Assert.IsTrue(Door('fd1').Enabled);
  Assert.IsTrue(Door('in1').Enabled);
end;

procedure TTestD3GameElevator.DovrebbeLegareLaPortaInternaAllAscensore;
begin
  Load('');
  Assert.IsTrue(Door('in1').GetBindMaster = Elevator);
  Assert.IsFalse(Door('fd1').IsBound);
end;

procedure TTestD3GameElevator.DovrebbeAspettareChiusuraPortaInternaPrimaDiPartire;
begin
  Load('');
  Elevator.GotoFloor(2);
  Assert.AreEqual(1, Elevator.PendingFloor);
  Assert.IsTrue(Elevator.State = esIdle);
  RunToFloor(2);
  Assert.AreEqual(1, Elevator.LastFloor);
end;

procedure TTestD3GameElevator.DovrebbeArrivareAlPianoConLaPortaInterna;
begin
  Load('');
  Elevator.GotoFloor(2);
  RunToFloor(2);
  Assert.AreEqual(Double(UPPER_Z), Double(Elevator.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  Assert.AreEqual(Double(UPPER_Z), Double(Door('in1').GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  Assert.IsTrue(Door('in1').IsOpen);
  Assert.IsTrue(Door('fd2').IsOpen);
  Assert.IsFalse(Door('fd1').IsOpen);
end;

procedure TTestD3GameElevator.NonDovrebbeFareNullaPerUnPianoInesistente;
begin
  Load('');
  Elevator.GotoFloor(7);
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  Assert.AreEqual(1, Elevator.CurrentFloor);
  Assert.IsTrue(Elevator.State = esIdle);
end;

procedure TTestD3GameElevator.DovrebbeFermarsiPrimaDiAprireSulPianoDiPausa;
var
  LFrame: Integer;
begin
  Load('"pauseOnFloor" "2"'#10'"pauseTime" "1"'#10);
  Elevator.GotoFloor(2);
  for LFrame := 1 to MAX_FRAMES_TO_A_FLOOR do
  begin
    FRig.Frames(1);
    if Elevator.GetPhysics.GetOrigin.Z >= UPPER_Z - POSITION_TOLERANCE then
      Break;
  end;
  Assert.IsTrue(Elevator.ControlsDisabled);
  Assert.IsFalse(Door('fd2').IsOpen);
  FRig.Frames(80);
  Assert.IsFalse(Elevator.ControlsDisabled);
  Assert.IsTrue(Door('fd2').IsOpen);
end;

procedure TTestD3GameElevator.DovrebbeTornareAlPianoDiRitorno;
begin
  Load('"returnTime" "1"'#10'"returnFloor" "1"'#10);
  Elevator.GotoFloor(2);
  RunToFloor(2);
  RunToFloor(1);
end;

procedure TTestD3GameElevator.DovrebbeAndareAlPianoDelTriggerSeAttivato;
begin
  Load(STriggerKeys);
  Elevator.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Elevator);
  RunToFloor(2);
end;

procedure TTestD3GameElevator.NonDovrebbeMuoversiSeAttivatoSenzaTrigger;
begin
  Load('"triggerFloor" "2"'#10);
  Elevator.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Elevator);
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  Assert.AreEqual(1, Elevator.CurrentFloor);
end;

procedure TTestD3GameElevator.DovrebbeAndareAlPianoDelTriggerSeToccatoDaUnGiocatore;
begin
  Load(STriggerKeys);
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  // a touch counts only with the physics at rest
  Assert.AreEqual(0, Elevator.ThinkFlags and D3_TH_PHYSICS);
  Touch('p1');
  RunToFloor(2);
end;

procedure TTestD3GameElevator.NonDovrebbeMuoversiSeToccatoDaUnaEntitaQualsiasi;
begin
  Load(STriggerKeys);
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  Touch('rock1');
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  Assert.AreEqual(1, Elevator.CurrentFloor);
end;

procedure TTestD3GameElevator.DovrebbeTornareIndietroSeBloccato;
begin
  Load('');
  Elevator.GotoFloor(2);
  RunToFloor(2);
  TeamBlocked(SElevatorName);
  RunToFloor(1);
end;

procedure TTestD3GameElevator.DovrebbeRiaprireLePorteSeLaPortaInternaEBloccata;
begin
  Load('');
  FRig.Frames(FRAMES_OF_A_DOOR_CYCLE);
  Assert.IsFalse(Door('in1').IsOpen);
  TeamBlocked('in1');
  Assert.IsTrue(Door('in1').IsBlocked);
  Assert.IsTrue(Door('in1').IsOpen);
  Assert.IsTrue(Door('fd1').IsOpen);
end;

procedure TTestD3GameElevator.DovrebbeUsareIlMasterDellaSquadraDiPorte;
begin
  Load('');
  Assert.IsTrue(Elevator.GetDoor('tb') = Door('ta'));
  Assert.IsTrue(Elevator.GetDoor('ta') = Door('ta'));
  Assert.IsNull(Elevator.GetDoor('rock1'));
  Assert.IsNull(Elevator.GetDoor(''));
end;

procedure TTestD3GameElevator.DovrebbeDareLaPortaInternaComeCompagnaAllePorteDeiPiani;
begin
  Load('');
  Assert.AreSame(Door('in1'), Door('fd1').GetCompanion);
  Assert.AreSame(Door('in1'), Door('fd2').GetCompanion);
  Assert.IsNull(Door('in1').GetCompanion);
  Assert.IsNull(Door('ta').GetCompanion);
end;

procedure TTestD3GameElevator.DovrebbeTogliereISuoniDiMovimentoAllaPortaInterna;
const
  SSounds = '"snd_open" "rig_loop"'#10'"snd_close" "rig_loop"'#10'"snd_opened" "rig_loop"'#10;
begin
  Load('', SSounds);
  Assert.AreEqual('', string(Door('in1').SpawnArgs.GetString('snd_open', 'missing')));
  Assert.AreEqual('', string(Door('in1').SpawnArgs.GetString('snd_close', 'missing')));
  Assert.AreEqual('', string(Door('in1').SpawnArgs.GetString('snd_opened', 'missing')));
end;

procedure TTestD3GameElevator.LaPortaDelPianoBloccataDovrebbeBloccareLaPortaInterna;
var
  LArguments: TDoomScriptEventArgs;
begin
  Load('');
  // the doors of the first floor open in a second
  FRig.Frames(FRAMES_TO_OPEN_THE_DOORS);
  Assert.IsTrue(Door('in1').MoverState = msPos2, 'the inner door is open');
  Assert.IsFalse(Door('in1').IsBlocked, 'the inner door is not blocked at the start');
  LArguments := Default(TDoomScriptEventArgs);
  LArguments[0] := TD3Entity.EntityArg(Door('fd1'));
  LArguments[1] := TD3Entity.EntityArg(FRig.Game.FindEntity('p1'));
  Assert.IsTrue(Door('fd1').ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<teamblocked>'), LArguments),
    'the door answers <teamblocked>');
  Assert.IsTrue(Door('fd1').IsBlocked, 'the door of the floor is blocked');
  Assert.IsTrue(Door('in1').IsBlocked, 'idDoor::Event_TeamBlocked of the companion');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameElevator);

end.
