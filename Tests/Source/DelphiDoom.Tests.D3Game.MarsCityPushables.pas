{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - what idPush moves on         }
{  mars_city1 besides the player (the real data)                               }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. With the intro       }
{  cancelled: the player walks into a carton box (moveable_cartonbox1, a       }
{  rigid body from its ASE model) and pushes it; the door level2left closes on }
{  a carton box and on a zombie (monster_zombie_jumpsuit, the physics of the   }
{  monsters) put in its place, pushes them and is blocked against its other    }
{  half.                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityPushables;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityPushables = class
  strict private
    class function Base: string; static;
  public
    /// <summary>The player that walks forward into a carton box pushes it along (PUSHFL_ONLYMOVEABLE of SlideMove)</summary>
    [Test]
    procedure IlGiocatoreCheCamminaDovrebbeSpingereUnaScatola;
    /// <summary>The closing door pushes a carton box out of its way and is blocked by it against its other half</summary>
    [Test]
    procedure LaPortaCheSiChiudeDovrebbeSpingereUnaScatola;
    /// <summary>The closing door pushes a zombie out of its way and is blocked by it against its other half</summary>
    [Test]
    procedure LaPortaCheSiChiudeDovrebbeSpingereUnoZombi;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MoverBinary,
  DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SDoor = 'level2left';
  // the other half of the door, in the same physics team
  SOtherHalf = 'level2otherdoor';
  SBox = 'moveable_cartonbox1';
  SZombie = 'monster_zombie_jumpsuit';
  SBoxName = 't25_box';
  SZombieName = 't25_zombie';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // the door opens in 1 s (63 frames)
  OPEN_FRAMES = 70;
  // what is put in the doorway falls on its floor
  SETTLE_FRAMES = 30;
  // 2 s
  WATCH_FRAMES = 125;
  // the player walks along +x from the start: the box is put in front of him
  // (the box is 30 units wide; the wall of the start room is about 80 units ahead of the player)
  BOX_AHEAD = 40.0;
  BOX_ABOVE = 24.0;
  WALK_FRAMES = 90;
  // a box pushed by the walk goes along +x at least this much
  WALK_PUSH = 16.0;
  // what the closing door pushes goes along with it (it slides 50 units) at least this much
  DOOR_PUSH = 10.0;
  // towards the other half (-y) from the middle of the closed place of the door
  PLACE_OFFSET = 10.0;

type
  TEngineRun = reference to procedure(const AEngine: TD3Engine);

class function TTestD3GameMarsCityPushables.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

// the physics is an interface: held in the test routine (a temporary, a local), it would outlive the engine and be
// released after the entities and the clip it points to are freed
function OriginOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetOrigin;
end;

function MinOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetAbsBoundsMin;
end;

function MaxOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetAbsBoundsMax;
end;

function BlockingEntityNumberOf(const AEntity: TD3Entity): Integer;
var
  LBlocking: ID3PushBlocking;
begin
  if Supports(AEntity.GetPhysics, ID3PushBlocking, LBlocking) then
    Result := LBlocking.GetBlockingEntityNumber
  else
    Result := -1;
end;

function IsPushableBody(const AEntity: TD3Entity): Boolean;
var
  LBody: ID3PushBody;
begin
  Result := Supports(AEntity.GetPhysics, ID3PushBody, LBody) and LBody.IsPushable;
end;

function SpawnAt(const AEngine: TD3Engine; const AClassName, AName: AnsiString; const AOrigin: TIdVec3): TD3Entity;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    LArgs.SetValue('name', AName);
    LArgs.SetValue('origin', AnsiString(Format('%.2f %.2f %.2f', [AOrigin.X, AOrigin.Y, AOrigin.Z],
      TFormatSettings.Invariant)));
    Assert.IsTrue(AEngine.Game.Game.SpawnEntityDef(LArgs, Result), string(AClassName));
  finally
    LArgs.Free;
  end;
  Assert.IsNotNull(Result, string(AName));
end;

procedure Frames(const AEngine: TD3Engine; const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    AEngine.RunFrame;
end;

procedure RunOnMap(const ABase: string; const ARun: TEngineRun);
var
  LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
begin
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255push' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := ABase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(ABase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      TD3MarsCityIntro.Cancel(LEngine);
      Frames(LEngine, START_FRAMES);
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      ARun(LEngine);
    finally
      LEngine.Free;
    end;
  finally
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

// the door level2left opened, then closed on what was put near the middle of its closed place; the result says how
// far the thing went with the door and who blocked one of the two halves of the team (the other half closes towards
// the first one: the thing between them blocks the half that pushes it into the other)
procedure CloseDoorOn(const AEngine: TD3Engine; const AClassName, AName: AnsiString; out AMaxPush: Single;
  out ABlockerName: string; out ABlockedFrame, AReversedFrame: Integer);
var
  LEntity, LThing, LBlocker, LOtherHalf, LBlockedHalf: TD3Entity;
  LDoor: TD3Door;
  LClosedMin, LClosedMax, LPlace, LBefore, LAfter: TIdVec3;
  LIndex: Integer;
  LTrack, LBlockedHalfName: string;
begin
  LTrack := '';
  LBlockedHalfName := '';
  LEntity := AEngine.Game.Game.FindEntity(SDoor);
  Assert.IsTrue(LEntity is TD3Door, SDoor);
  LDoor := TD3Door(LEntity);
  LOtherHalf := AEngine.Game.Game.FindEntity(SOtherHalf);
  Assert.IsNotNull(LOtherHalf, SOtherHalf);
  Assert.IsTrue(LDoor.MoverState = msPos1, 'the door is closed at the start');
  LClosedMin := MinOf(LDoor);
  LClosedMax := MaxOf(LDoor);

  LDoor.ProcessEvent(AEngine.Game.Game.GetEvents.DoorOpen);
  Frames(AEngine, OPEN_FRAMES);
  Assert.IsTrue(LDoor.MoverState = msPos2, 'the door is open');

  // the open door starts 17 units from the middle of its closed place: the zombie (42 units wide) put in the middle
  // would be inside it, so the thing goes a little towards the other half
  LPlace := TIdVec3.Create((LClosedMin.X + LClosedMax.X) * 0.5, (LClosedMin.Y + LClosedMax.Y) * 0.5 - PLACE_OFFSET,
    LClosedMin.Z + 1);
  LThing := SpawnAt(AEngine, AClassName, AName, LPlace);
  Frames(AEngine, SETTLE_FRAMES);
  Assert.IsTrue(IsPushableBody(LThing), 'a pushable physics');
  LBefore := OriginOf(LThing);

  LDoor.ProcessEvent(AEngine.Game.Game.GetEvents.DoorClose);
  AMaxPush := 0;
  ABlockedFrame := -1;
  AReversedFrame := -1;
  ABlockerName := '';
  for LIndex := 1 to WATCH_FRAMES do
  begin
    AEngine.RunFrame;
    LAfter := OriginOf(LThing);
    if Abs(LAfter.Y - LBefore.Y) > AMaxPush then
      AMaxPush := Abs(LAfter.Y - LBefore.Y);
    if ABlockedFrame < 0 then
    begin
      LBlockedHalf := nil;
      if BlockingEntityNumberOf(LDoor) >= 0 then
        LBlockedHalf := LDoor
      else if BlockingEntityNumberOf(LOtherHalf) >= 0 then
        LBlockedHalf := LOtherHalf;
      if Assigned(LBlockedHalf) then
      begin
        ABlockedFrame := LIndex;
        LBlockedHalfName := string(LBlockedHalf.GetName);
        LBlocker := AEngine.Game.Game.GetEntityByNumber(BlockingEntityNumberOf(LBlockedHalf));
        if Assigned(LBlocker) then
          ABlockerName := string(LBlocker.GetName);
      end;
    end;
    if (AReversedFrame < 0) and (LDoor.MoverState = ms1To2) then
      AReversedFrame := LIndex;
    if LIndex mod 8 = 0 then
      LTrack := LTrack + Format(' %d: door %.2f %s %.2f', [LIndex, OriginOf(LDoor).Y, string(AName), LAfter.Y],
        TFormatSettings.Invariant);
  end;
  System.Writeln(Format('mars_city1: %s closed on %s (%s) at %.2f %.2f %.2f: pushed up to %.2f units along the door; ' +
    '%s blocked at frame %d by %s, reversed at frame %d, door open again at the end: %s;%s',
    [SDoor, AName, AClassName, LBefore.X, LBefore.Y, LBefore.Z, AMaxPush, LBlockedHalfName, ABlockedFrame, ABlockerName,
    AReversedFrame, BoolToStr(LDoor.MoverState = msPos2, True), LTrack], TFormatSettings.Invariant));
end;

procedure TTestD3GameMarsCityPushables.IlGiocatoreCheCamminaDovrebbeSpingereUnaScatola;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LPlayer, LBox: TD3Entity;
      LStart, LBoxStart, LBoxEnd, LPlayerEnd: TIdVec3;
      LIndex: Integer;
      LTrack: TStringBuilder;
    begin
      LPlayer := AEngine.Game.Game.GetLocalPlayer;
      Assert.IsNotNull(LPlayer, 'player');
      LStart := OriginOf(LPlayer);
      LBox := SpawnAt(AEngine, SBox, SBoxName, TIdVec3.Create(LStart.X + BOX_AHEAD, LStart.Y, LStart.Z + BOX_ABOVE));
      Assert.IsTrue((LBox is TD3Moveable) and Assigned(TD3Moveable(LBox).Body), 'the box has a rigid body');
      Frames(AEngine, SETTLE_FRAMES);
      LBoxStart := OriginOf(LBox);

      LTrack := TStringBuilder.Create;
      try
        AEngine.Game.TestUsercmds.SetMoves(127, 0, 0);
        for LIndex := 1 to WALK_FRAMES do
        begin
          AEngine.RunFrame;
          if LIndex mod 10 = 0 then
            LTrack.Append(Format(' %d: player %.2f box %.2f', [LIndex, OriginOf(LPlayer).X, OriginOf(LBox).X],
              TFormatSettings.Invariant));
        end;
        AEngine.Game.TestUsercmds.SetMoves(0, 0, 0);
        System.Writeln('mars_city1: the walk into the box,' + LTrack.ToString);
      finally
        LTrack.Free;
      end;
      LBoxEnd := OriginOf(LBox);
      LPlayerEnd := OriginOf(LPlayer);
      System.Writeln(Format('mars_city1: the player walked from %.2f %.2f %.2f to %.2f %.2f %.2f; the box %s from ' +
        '%.2f %.2f %.2f to %.2f %.2f %.2f (mass %.2f)',
        [LStart.X, LStart.Y, LStart.Z, LPlayerEnd.X, LPlayerEnd.Y, LPlayerEnd.Z, SBox, LBoxStart.X, LBoxStart.Y,
        LBoxStart.Z, LBoxEnd.X, LBoxEnd.Y, LBoxEnd.Z, TD3Moveable(LBox).Body.GetMass], TFormatSettings.Invariant));
      Assert.IsTrue(LBoxEnd.X - LBoxStart.X > WALK_PUSH, 'the player pushes the box along');
      Assert.IsTrue(LPlayerEnd.X > LBoxStart.X - BOX_AHEAD, 'the player walked');
    end);
end;

procedure TTestD3GameMarsCityPushables.LaPortaCheSiChiudeDovrebbeSpingereUnaScatola;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LMaxPush: Single;
      LBlocker: string;
      LBlockedFrame, LReversedFrame: Integer;
    begin
      CloseDoorOn(AEngine, SBox, SBoxName, LMaxPush, LBlocker, LBlockedFrame, LReversedFrame);
      Assert.IsTrue(LMaxPush > DOOR_PUSH, 'the door pushes the box');
      Assert.AreEqual(string(SBoxName), LBlocker, 'the door blocked by the box');
      Assert.IsTrue(LReversedFrame >= LBlockedFrame, 'the blocked door goes back open');
    end);
end;

procedure TTestD3GameMarsCityPushables.LaPortaCheSiChiudeDovrebbeSpingereUnoZombi;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LMaxPush: Single;
      LBlocker: string;
      LBlockedFrame, LReversedFrame: Integer;
    begin
      CloseDoorOn(AEngine, SZombie, SZombieName, LMaxPush, LBlocker, LBlockedFrame, LReversedFrame);
      Assert.IsTrue(LMaxPush > DOOR_PUSH, 'the door pushes the zombie');
      Assert.AreEqual(string(SZombieName), LBlocker, 'the door blocked by the zombie');
      Assert.IsTrue(LReversedFrame >= LBlockedFrame, 'the blocked door goes back open');
    end);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityPushables);

end.
