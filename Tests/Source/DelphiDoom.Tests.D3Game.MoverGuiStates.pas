{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the guis of the movers and   }
{  of the elevator (guiTargets, SetGuiStates, statusGui, changefloor)          }
{                                                                              }
{  Expected values worked out by hand from Mover.cpp: no C++ parity.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MoverGuiStates;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Elevator, DelphiDoom.D3Game.EntityGuiCommands,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>
  ///   The states that the movers write in the guis, on a map with a door whose <c>guiTarget</c> is a panel and an
  ///   elevator with a gui of its own and a <c>statusGui</c> panel; the gui command <c>changefloor</c> given as the
  ///   player of the original gives it (TD3EntityGuiCommands)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMoverGuiStates = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FRig: TD3MapRig;
    FCommands: TD3EntityGuiCommands;
    class function DoorText(const AName, AOrigin, AKeys: AnsiString): AnsiString; static;
    class function PanelText(const AName, AOrigin: AnsiString): AnsiString; static;
    function Door(const AName: AnsiString): TD3Door;
    function Elevator: TD3Elevator;
    function GuiState(const AEntityName, AKey: AnsiString): string;
    procedure RunToFloor(const AFloor: Integer);
    procedure RunUntilMoving;
    class function CreateSaveClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The targets of the <c>guiTarget</c> keys are found after the spawn; an unknown name is skipped</summary>
    [Test]
    procedure DovrebbeTrovareIBersagliDelleGuiDopoLoSpawn;
    /// <summary>The panel shows 1 at the start, 3 while the door opens, 2 when open, 4 when used open</summary>
    [Test]
    procedure DovrebbeMostrareLoStatoDellaPortaNelPannello;
    /// <summary>The door itself, an idMover_Binary, does not write its own guis</summary>
    [Test]
    procedure LaPortaNonDovrebbeScrivereLeSueGui;
    /// <summary>The floor in the gui of the elevator and in the status panel; 3 and no floor while it moves</summary>
    [Test]
    procedure DovrebbeMostrareIlPianoDellAscensore;
    /// <summary><c>changefloor 2</c> with the inner door open is posted, and the elevator gets there</summary>
    [Test]
    procedure ChangeFloorDovrebbePortareAlPianoConLaPortaAperta;
    /// <summary><c>changefloor 2</c> with the inner door closed asks the floor at once</summary>
    [Test]
    procedure ChangeFloorDovrebbeChiedereSubitoConLaPortaChiusa;
    /// <summary><c>changefloor</c> of the floor the elevator is on opens the doors again</summary>
    [Test]
    procedure ChangeFloorDelPianoCorrenteDovrebbeRiaprireLePorte;
    /// <summary>While the elevator moves the command is not handled: the floor does not change</summary>
    [Test]
    procedure ChangeFloorNonDovrebbeValereMentreSiMuove;
    /// <summary>
    ///   After a save and a restore into a map populated again the door still writes in the guis of its targets: the
    ///   map populated again found them before the restore, which does not touch them (they are not saved)
    /// </summary>
    [Test]
    procedure IBersagliDelleGuiDovrebberoTornareDopoIlCaricamento;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

const
  SMapName = 'moverguis';
  SNoScript = 'void main() {}'#10;
  SElevatorName = 'elev1';
  SMoveState = 'movestate';
  SFloorState = 'floor';
  MAX_FRAMES_TO_A_FLOOR = 1500;
  // the elevator waits for the inner door to close by itself (3 s of wait, 1 s to close)
  MAX_FRAMES_TO_MOVE = 1500;
  // a door opens in 1 s (63 frames)
  FRAMES_TO_OPEN_A_DOOR = 80;
  // half a second and a little more
  FRAMES_OF_HALF_A_SECOND = 40;

class function TTestD3GameMoverGuiStates.DoorText(const AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_door"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin
    + '"'#10'"size" "64 8 96"'#10'"angle" "-1"'#10'"time" "1"'#10'"no_touch" "1"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameMoverGuiStates.PanelText(const AName, AOrigin: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_static"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin + '"'#10
    + '"gui" "guis/' + AName + '.gui"'#10'}'#10;
end;

procedure TTestD3GameMoverGuiStates.Setup;
var
  LEntities: AnsiString;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FRig := TD3MapRig.Create;
  FRig.Game.EntityGuis := FGuis;
  LEntities := DoorText('gdoor', '-300 0 0', '"wait" "1"'#10'"guiTarget" "panel"'#10'"guiTarget2" "nobody"'#10
    + '"gui" "guis/gdoor.gui"'#10)
    + PanelText('panel', '-300 64 16')
    + '{'#10'"classname" "func_elevator"'#10'"name" "elev1"'#10'"origin" "0 400 0"'#10
    + '"size" "64 64 8"'#10'"floorPos_1" "0 400 0"'#10'"floorDoor_1" "fd1"'#10'"floorPos_2" "0 400 128"'#10
    + '"floorDoor_2" "fd2"'#10'"innerdoor" "in1"'#10'"gui" "guis/elev1.gui"'#10'"statusGui" "status"'#10'}'#10
    + DoorText('in1', '0 440 0', '')
    + DoorText('fd1', '0 460 0', '')
    + DoorText('fd2', '0 460 128', '')
    + PanelText('status', '200 400 16');
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + LEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the first frame binds the inner door, the second one arrives on the first floor
  FRig.Frames(2);
  FCommands := TD3EntityGuiCommands.Create(FRig.Game, FRig.Game);
end;

procedure TTestD3GameMoverGuiStates.TearDown;
begin
  FreeAndNil(FCommands);
  FreeAndNil(FRig);
  FGuis := nil;
  FGuisRef := nil;
end;

function TTestD3GameMoverGuiStates.Door(const AName: AnsiString): TD3Door;
begin
  Assert.IsTrue(FRig.Game.FindEntity(AName) is TD3Door, string(AName));
  Result := TD3Door(FRig.Game.FindEntity(AName));
end;

function TTestD3GameMoverGuiStates.Elevator: TD3Elevator;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SElevatorName) is TD3Elevator, SElevatorName);
  Result := TD3Elevator(FRig.Game.FindEntity(SElevatorName));
end;

function TTestD3GameMoverGuiStates.GuiState(const AEntityName, AKey: AnsiString): string;
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Game.FindEntity(AEntityName);
  Assert.IsNotNull(LEntity, string(AEntityName));
  Assert.IsNotNull(LEntity.Guis, string(AEntityName));
  Result := string(LEntity.Guis.Guis[0].GetStateString(AKey));
end;

procedure TTestD3GameMoverGuiStates.RunToFloor(const AFloor: Integer);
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

procedure TTestD3GameMoverGuiStates.RunUntilMoving;
var
  LFrame: Integer;
begin
  for LFrame := 1 to MAX_FRAMES_TO_MOVE do
  begin
    FRig.Frames(1);
    if Elevator.ControlsDisabled then
      Exit;
  end;
  Assert.Fail('the elevator did not start');
end;

procedure TTestD3GameMoverGuiStates.DovrebbeTrovareIBersagliDelleGuiDopoLoSpawn;
begin
  Assert.IsNotNull(Door('gdoor').GuiTargets);
  Assert.AreEqual(1, Door('gdoor').GuiTargets.Count);
  Assert.IsTrue(Door('gdoor').GuiTargets.GetTarget(0) = FRig.Game.FindEntity('panel'));
  Assert.IsNull(Door('fd1').GuiTargets, 'no guiTarget key, no list');
end;

procedure TTestD3GameMoverGuiStates.DovrebbeMostrareLoStatoDellaPortaNelPannello;
begin
  Assert.AreEqual('1', GuiState('panel', SMoveState), 'InitGuiTargets');
  Door('gdoor').UseBinaryMover(nil);
  Assert.AreEqual('3', GuiState('panel', SMoveState), 'moving to pos2');
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.IsTrue(Door('gdoor').IsOpen);
  Assert.AreEqual('2', GuiState('panel', SMoveState), 'at pos2');
  // wait 1: after a second it goes back by <returntopos1>, which does not write the state (as in the original)
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.IsTrue(Door('gdoor').MoverState = ms2To1, 'going back');
  Assert.AreEqual('2', GuiState('panel', SMoveState), 'Event_ReturnToPos1 does not call SetGuiStates');
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.AreEqual('1', GuiState('panel', SMoveState), 'at pos1');
  // used at pos2 it writes 4 at once
  Door('gdoor').UseBinaryMover(nil);
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Door('gdoor').UseBinaryMover(nil);
  Assert.AreEqual('4', GuiState('panel', SMoveState), 'used at pos2');
end;

procedure TTestD3GameMoverGuiStates.LaPortaNonDovrebbeScrivereLeSueGui;
begin
  Door('gdoor').UseBinaryMover(nil);
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.AreEqual('', GuiState('gdoor', SMoveState));
end;

procedure TTestD3GameMoverGuiStates.DovrebbeMostrareIlPianoDellAscensore;
begin
  Assert.AreEqual(1, Elevator.CurrentFloor);
  Assert.AreEqual('1', GuiState(SElevatorName, SMoveState));
  Assert.AreEqual('1', GuiState('status', SFloorState));
  Elevator.GotoFloor(2);
  RunUntilMoving;
  Assert.AreEqual('3', GuiState(SElevatorName, SMoveState), 'MOVER_1TO2 to a floor that is not the first');
  Assert.AreEqual('', GuiState('status', SFloorState), 'no floor while moving');
  RunToFloor(2);
  Assert.AreEqual('2', GuiState(SElevatorName, SMoveState));
  Assert.AreEqual('2', GuiState('status', SFloorState));
  Elevator.GotoFloor(1);
  RunUntilMoving;
  Assert.AreEqual('4', GuiState(SElevatorName, SMoveState), 'MOVER_2TO1 to the first floor');
end;

procedure TTestD3GameMoverGuiStates.ChangeFloorDovrebbePortareAlPianoConLaPortaAperta;
var
  LElevator: TD3Elevator;
begin
  LElevator := Elevator;
  Assert.IsTrue(Door('in1').IsOpen);
  Assert.IsFalse(FCommands.Handle(LElevator, LElevator, 'changefloor 2'));
  Assert.AreEqual(1, LElevator.PendingFloor, 'posted, the inner door is open');
  RunToFloor(2);
end;

procedure TTestD3GameMoverGuiStates.ChangeFloorDovrebbeChiedereSubitoConLaPortaChiusa;
var
  LElevator: TD3Elevator;
begin
  LElevator := Elevator;
  Door('in1').Close;
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.IsFalse(Door('in1').IsOpen);
  FCommands.Handle(LElevator, LElevator, 'changefloor 2');
  Assert.AreEqual(2, LElevator.PendingFloor, 'processed at once');
  Assert.IsTrue(LElevator.State = esWaitingOnDoors);
  RunToFloor(2);
end;

procedure TTestD3GameMoverGuiStates.ChangeFloorDelPianoCorrenteDovrebbeRiaprireLePorte;
var
  LElevator: TD3Elevator;
begin
  LElevator := Elevator;
  Door('in1').Close;
  Door('fd1').Close;
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.IsFalse(Door('in1').IsOpen);
  Assert.IsFalse(Door('fd1').IsOpen);
  FCommands.Handle(LElevator, LElevator, 'changefloor 1');
  FRig.Frames(FRAMES_TO_OPEN_A_DOOR);
  Assert.IsTrue(Door('in1').IsOpen);
  Assert.IsTrue(Door('fd1').IsOpen);
  Assert.AreEqual(1, LElevator.PendingFloor);
end;

procedure TTestD3GameMoverGuiStates.ChangeFloorNonDovrebbeValereMentreSiMuove;
var
  LElevator: TD3Elevator;
begin
  LElevator := Elevator;
  LElevator.GotoFloor(2);
  RunUntilMoving;
  FCommands.Handle(LElevator, LElevator, 'changefloor 1');
  RunToFloor(2);
  FRig.Frames(FRAMES_OF_HALF_A_SECOND);
  Assert.AreEqual(2, LElevator.PendingFloor, 'the command was skipped');
  Assert.AreEqual(2, LElevator.CurrentFloor);
end;

class function TTestD3GameMoverGuiStates.CreateSaveClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

procedure TTestD3GameMoverGuiStates.IBersagliDelleGuiDovrebberoTornareDopoIlCaricamento;
const
  SAVE_FRAME = 5;
var
  LMap: AnsiString;
  LSaveGuis, LRestoreGuis: TD3FakeHudGuis;
  LSaveGuisRef, LRestoreGuisRef: IInterface;
  LSaved, LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
  LDoor: TD3Entity;
  LPanel: TD3Entity;
begin
  LMap := TD3MapRig.MapText(True) + DoorText('gdoor', '-300 0 0', '"guiTarget" "panel"'#10)
    + PanelText('panel', '-300 64 16');
  LSaveGuis := TD3FakeHudGuis.Create;
  LSaveGuisRef := LSaveGuis;
  LRestoreGuis := TD3FakeHudGuis.Create;
  LRestoreGuisRef := LRestoreGuis;
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TD3SavePlayerRig.Create(LMap, SNoScript, nil, nil, LSaveGuis);
    LSaved.Frames(SAVE_FRAME);
    LSaver := TD3GameSaveGame.Create(LSaved.Rig.Game, CreateSaveClasses(LSaved.Rig), LSaved.Rig.Scripts.Machine);
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    FreeAndNil(LSaved);

    LRestored := TD3SavePlayerRig.Create(LMap, SNoScript, nil, nil, LRestoreGuis);
    // the map populated again has already serviced the <FindGuiTargets> of its spawn: the restore keeps them
    Assert.IsNotNull(TD3Door(LRestored.Rig.Game.FindEntity('gdoor')).GuiTargets, 'before the restore');
    LCatalog := LRestored.Rig.Catalog;
    LSaver := TD3GameSaveGame.Create(LRestored.Rig.Game, CreateSaveClasses(LRestored.Rig),
      LRestored.Rig.Scripts.Machine,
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
    LRestored.Frame := SAVE_FRAME;
    LRestored.Frames(1);
    LDoor := LRestored.Rig.Game.FindEntity('gdoor');
    LPanel := LRestored.Rig.Game.FindEntity('panel');
    Assert.IsTrue(LDoor is TD3Door, 'gdoor');
    Assert.IsNotNull(TD3Door(LDoor).GuiTargets, 'the gui targets after the restore');
    Assert.AreEqual(1, TD3Door(LDoor).GuiTargets.Count);
    TD3Door(LDoor).UseBinaryMover(nil);
    Assert.AreEqual('3', string(LPanel.Guis.Guis[0].GetStateString(SMoveState)));
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

end.
