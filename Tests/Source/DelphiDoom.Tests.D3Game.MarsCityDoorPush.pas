{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a door of mars_city1 that    }
{  closes on the player (the real data)                                        }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The door level2left   }
{  (an elevator door with no_touch: its trigger does not open it again;        }
{  movedir 90, 1 s) is opened, the player is put in the place of the closed    }
{  door and the door is closed: idPush pushes him along the move of the door   }
{  until the other half (level2otherdoor, of the same physics team and solid   }
{  for it) stops him; the door is blocked by him and goes back open.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityDoorPush;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityDoorPush = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   The closing door pushes the player out of its way (his origin moves along the move of the door) and, blocked by
    ///   him against its other half, goes back open
    /// </summary>
    [Test]
    procedure LaPortaCheSiChiudeDovrebbeSpingereIlGiocatoreETornareIndietro;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SDoor = 'level2left';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // the door opens in 1 s (63 frames), then waits 3 s before it closes by itself
  OPEN_FRAMES = 70;
  // the player falls on the floor of the doorway
  SETTLE_FRAMES = 20;
  // 2 s
  WATCH_FRAMES = 125;
  SStates: array[TD3MoverState] of string = ('pos1', 'pos2', '1to2', '2to1');
  // the player is pushed from the first contact (frame 3) to where the other half of the door stops him
  PUSHED_DISTANCE = 30.0;

class function TTestD3GameMarsCityDoorPush.Base: string;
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

// the physics is an interface: held in the test routine (a temporary, a local), it would outlive the engine and be
// released after the entities and the clip it points to are freed
function BlockingEntityNumberOf(const AEntity: TD3Entity): Integer;
var
  LBlocking: ID3PushBlocking;
begin
  if Supports(AEntity.GetPhysics, ID3PushBlocking, LBlocking) then
    Result := LBlocking.GetBlockingEntityNumber
  else
    Result := -1;
end;

procedure PlacePlayer(const APlayer: TD3Entity; const AOrigin: TIdVec3);
begin
  APlayer.GetPhysics.SetOrigin(AOrigin);
end;

procedure TTestD3GameMarsCityDoorPush.LaPortaCheSiChiudeDovrebbeSpingereIlGiocatoreETornareIndietro;
var
  LBase, LSave: string;
  LOutput, LTrack: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex: Integer;
  LPlayer, LEntity: TD3Entity;
  LDoor: TD3Door;
  LClosedMin, LClosedMax, LClosedOrigin, LPlace, LBefore, LAfter, LLargest: TIdVec3;
  LBlockedFrame, LReversedFrame: Integer;
  LMaxPush: Single;
  LBlocker: TD3Entity;
  LBlockerName: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255door' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LTrack := TStringBuilder.Create;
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
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      TD3MarsCityIntro.Cancel(LEngine);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      LPlayer := LEngine.Game.Game.GetLocalPlayer;
      Assert.IsNotNull(LPlayer, 'player');
      LEntity := LEngine.Game.Game.FindEntity(SDoor);
      Assert.IsTrue(LEntity is TD3Door, SDoor);
      LDoor := TD3Door(LEntity);
      Assert.IsTrue(LDoor.MoverState = msPos1, 'the door is closed at the start');
      LClosedMin := MinOf(LDoor);
      LClosedMax := MaxOf(LDoor);
      LClosedOrigin := OriginOf(LDoor);

      // open the door
      LDoor.ProcessEvent(LEngine.Game.Game.GetEvents.DoorOpen);
      for LIndex := 1 to OPEN_FRAMES do
        LEngine.RunFrame;
      Assert.IsTrue(LDoor.MoverState = msPos2, 'the door is open');

      // the player in the middle of the place of the closed door, on its floor
      LPlace := TIdVec3.Create((LClosedMin.X + LClosedMax.X) * 0.5, (LClosedMin.Y + LClosedMax.Y) * 0.5,
        LClosedMin.Z + 1);
      PlacePlayer(LPlayer, LPlace);
      for LIndex := 1 to SETTLE_FRAMES do
        LEngine.RunFrame;
      LBefore := OriginOf(LPlayer);

      // close the door on him
      LDoor.ProcessEvent(LEngine.Game.Game.GetEvents.DoorClose);
      LBlockedFrame := -1;
      LReversedFrame := -1;
      LMaxPush := 0;
      LLargest := LBefore;
      for LIndex := 1 to WATCH_FRAMES do
      begin
        LEngine.RunFrame;
        LAfter := OriginOf(LPlayer);
        if (LAfter - LBefore).Length > LMaxPush then
        begin
          LMaxPush := (LAfter - LBefore).Length;
          LLargest := LAfter;
        end;
        if (LBlockedFrame < 0) and (BlockingEntityNumberOf(LDoor) >= 0) then
        begin
          LBlockedFrame := LIndex;
          LBlocker := LEngine.Game.Game.GetEntityByNumber(BlockingEntityNumberOf(LDoor));
          if Assigned(LBlocker) then
            LBlockerName := string(LBlocker.GetName);
        end;
        if (LReversedFrame < 0) and (LDoor.MoverState = ms1To2) then
          LReversedFrame := LIndex;
        if (LIndex mod 8 = 0) or (LIndex <= 4) then
          LTrack.Append(Format(' %d:%s door %.2f %.2f player %.2f %.2f', [LIndex,
            SStates[LDoor.MoverState], OriginOf(LDoor).X, OriginOf(LDoor).Y,
            LAfter.X, LAfter.Y], TFormatSettings.Invariant));
      end;
      System.Writeln(Format('mars_city1: %s closed at %.2f %.2f %.2f (bounds %.2f %.2f %.2f .. %.2f %.2f %.2f); ' +
        'the player at %.2f %.2f %.2f before the close, pushed up to %.2f units (to %.2f %.2f %.2f); blocked at ' +
        'frame %d by %s, reversed at frame %d;%s',
        [SDoor, LClosedOrigin.X, LClosedOrigin.Y, LClosedOrigin.Z, LClosedMin.X, LClosedMin.Y, LClosedMin.Z,
        LClosedMax.X, LClosedMax.Y, LClosedMax.Z, LBefore.X, LBefore.Y, LBefore.Z, LMaxPush, LLargest.X, LLargest.Y,
        LLargest.Z, LBlockedFrame, LBlockerName, LReversedFrame, LTrack.ToString], TFormatSettings.Invariant));
      // the door slides 50 units: the player, in its way, goes with it (before the push he would stay where he was)
      Assert.IsTrue(LMaxPush > PUSHED_DISTANCE, 'the door pushes the player');
      // the other half of the door (solid for the team) stops him: the door is blocked by him and goes back open
      Assert.AreEqual(string(LPlayer.GetName), LBlockerName, 'the door blocked by the player');
      Assert.IsTrue(LReversedFrame >= LBlockedFrame, 'the blocked door goes back open');
      Assert.IsTrue(LDoor.MoverState = msPos2, 'the door is open again');
    finally
      LEngine.Free;
    end;
  finally
    LTrack.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityDoorPush);

end.
