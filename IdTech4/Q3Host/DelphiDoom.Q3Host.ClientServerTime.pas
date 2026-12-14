{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the time of the client                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_SetCGameTime, CL_FirstSnapshot and CL_AdjustTimeDelta of cl_cgame.c,    }
{  the demo playback and timedemo included.                                   }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientServerTime;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the times are 32 bit ints of the C.
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientState;

type
  /// <summary>
  ///   cl.serverTime of a client that knows the clock of its server only through the snapshots: it runs with the real
  ///   time of the client (cls.realtime) plus serverTimeDelta, which each new snapshot corrects (at once when it is
  ///   off by more than half a second, by half above 100 ms, otherwise by one or two milliseconds). The result is
  ///   written in the client state, where cgame and the user commands read it; within a level it never goes back.
  ///   With DemoRead set it is a demo: the delta does not drift and the messages the time asks for are read from
  ///   the file. Left out of the C: cl_freezeDemo, pause and com_timescale (a client of a server across the
  ///   network has neither), cl_showTimeDelta, activeAction
  /// </summary>
  TQ3ClientServerTime = class
  strict private
    const
      RESET_TIME = 500;
      FAST_ADJUST_TIME = 100;
      MAXIMUM_NUDGE = 30;
      EXTRAPOLATION_MARGIN = 5;
      SNAPFLAG_NOT_ACTIVE = 2;
      NO_SNAPSHOT = -1;
      TIMEDEMO_MILLISECONDS = 50;
    var
      FState: TQ3ClientState;
      FTimeNudge: TFunc<Integer>;
      FRealTime: Integer;
      FGamestate: Integer;
      FSeenSnapshot: Integer;
      FServerTimeDelta: Integer;
      FOldServerTime: Integer;
      FOldFrameServerTime: Integer;
      FNewSnapshots: Boolean;
      FExtrapolated: Boolean;
      FActive: Boolean;
      FDemoRead: TFunc<Boolean>;
      FTimedemo: TFunc<Boolean>;
      FFirstDemoFrameSkipped: Boolean;
      FTimedemoBase: Integer;
      FTimedemoFrames: Integer;
    procedure NoteSnapshot;
    function IsPrimed: Boolean;
    procedure ReadDemoUpToTime;
    procedure ClearLevel;
    procedure FirstSnapshot(ASnapshotTime: Integer);
    procedure AdjustTimeDelta(ASnapshotTime: Integer);
    class function HalfOf(AValue: Integer): Integer; static;
  public
    /// <summary>The state is not owned. ATimeNudge reads cl_timeNudge (nil: 0)</summary>
    constructor Create(const AState: TQ3ClientState; const ATimeNudge: TFunc<Integer> = nil);
    /// <summary>cls.realtime += msec, at the start of a frame of the client</summary>
    procedure AddRealTime(AMilliseconds: Integer);
    /// <summary>
    ///   CL_SetCGameTime, once a frame after the messages of the server were read. A new gamestate starts again
    ///   (CL_ClearState). False is the ERR_DROP of the C: the snapshot is older than the one of the frame before
    /// </summary>
    function SetGameTime: Boolean;
    /// <summary>cls.state is CA_ACTIVE: a snapshot of the game has arrived</summary>
    property IsActive: Boolean read FActive;
    /// <summary>cl.serverTimeDelta: cl.serverTime = cls.realtime + serverTimeDelta - cl_timeNudge</summary>
    property ServerTimeDelta: Integer read FServerTimeDelta;
    /// <summary>CL_ReadDemoMessage, False at the end of the demo; nil (the default): not a demo</summary>
    property DemoRead: TFunc<Boolean> read FDemoRead write FDemoRead;
    /// <summary>The cvar timedemo (nil: 0): each frame of a demo is then 50 ms of the server</summary>
    property Timedemo: TFunc<Boolean> read FTimedemo write FTimedemo;
    /// <summary>clc.timeDemoFrames</summary>
    property TimedemoFrames: Integer read FTimedemoFrames;
  end;

implementation

constructor TQ3ClientServerTime.Create(const AState: TQ3ClientState; const ATimeNudge: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FState := AState;
  FTimeNudge := ATimeNudge;
  ClearLevel;
end;

procedure TQ3ClientServerTime.ClearLevel;
begin
  FSeenSnapshot := NO_SNAPSHOT;
  FServerTimeDelta := 0;
  FOldServerTime := 0;
  FOldFrameServerTime := 0;
  FNewSnapshots := False;
  FExtrapolated := False;
  FActive := False;
end;

procedure TQ3ClientServerTime.AddRealTime(AMilliseconds: Integer);
begin
  Inc(FRealTime, AMilliseconds);
end;

// >> 1 of a signed int: toward minus infinity (shr is logical and div rounds toward zero)
class function TQ3ClientServerTime.HalfOf(AValue: Integer): Integer;
begin
  if AValue >= 0 then
    Result := AValue shr 1
  else
    Result := not ((not AValue) shr 1);
end;

// CL_FirstSnapshot
procedure TQ3ClientServerTime.FirstSnapshot(ASnapshotTime: Integer);
begin
  // ignore snapshots that don't have entities
  if FState.SnapshotFlags and SNAPFLAG_NOT_ACTIVE <> 0 then
    Exit;
  FActive := True;
  // set the timedelta so we are exactly on this first frame
  FServerTimeDelta := ASnapshotTime - FRealTime;
  FOldServerTime := ASnapshotTime;
  FTimedemoBase := ASnapshotTime;
end;

// cl.newSnapshots: set by the parse of a valid snapshot
procedure TQ3ClientServerTime.NoteSnapshot;
var
  LNumber, LSnapshotTime: Integer;
begin
  FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  if FState.SnapshotValid and (LNumber <> FSeenSnapshot) then
  begin
    FSeenSnapshot := LNumber;
    FNewSnapshots := True;
  end;
end;

// the part of CL_SetCGameTime before CA_ACTIVE: the first snapshot of the game makes the client active
function TQ3ClientServerTime.IsPrimed: Boolean;
var
  LNumber, LSnapshotTime: Integer;
begin
  Result := False;
  if Assigned(FDemoRead) then
  begin
    // the first snapshot must not come on the same frame as the gamestate: it would skip time
    if not FFirstDemoFrameSkipped then
    begin
      FFirstDemoFrameSkipped := True;
      Exit;
    end;
    if not FDemoRead() or (FState.GamestateCount <> FGamestate) then
      Exit;
    NoteSnapshot;
  end;
  if not FNewSnapshots then
    Exit;
  FNewSnapshots := False;
  FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  FirstSnapshot(LSnapshotTime);
  Result := FActive;
end;

// a demo is read until the current snapshot is after cl.serverTime, which cgame interpolates towards
procedure TQ3ClientServerTime.ReadDemoUpToTime;
var
  LNumber, LSnapshotTime: Integer;
begin
  if Assigned(FTimedemo) and FTimedemo() then
  begin
    Inc(FTimedemoFrames);
    FState.SetServerTime(FTimedemoBase + FTimedemoFrames * TIMEDEMO_MILLISECONDS);
  end;
  FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  while FState.ServerTime >= LSnapshotTime do
  begin
    // the end of the demo, or a new level
    if not FDemoRead() or (FState.GamestateCount <> FGamestate) then
      Exit;
    FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  end;
end;

// CL_AdjustTimeDelta. The C computes a resetTime of 100 for a local server and then always compares with RESET_TIME
procedure TQ3ClientServerTime.AdjustTimeDelta(ASnapshotTime: Integer);
var
  LNewDelta, LDeltaDelta: Integer;
begin
  FNewSnapshots := False;
  LNewDelta := ASnapshotTime - FRealTime;
  LDeltaDelta := Abs(LNewDelta - FServerTimeDelta);
  if LDeltaDelta > RESET_TIME then
  begin
    FServerTimeDelta := LNewDelta;
    FOldServerTime := ASnapshotTime;
    FState.SetServerTime(ASnapshotTime);
  end
  else if LDeltaDelta > FAST_ADJUST_TIME then
    FServerTimeDelta := HalfOf(FServerTimeDelta + LNewDelta)
  else if FExtrapolated then
  begin
    // some frame since the last snapshot had to be extrapolated: our sense of time goes back a little
    FExtrapolated := False;
    Dec(FServerTimeDelta, 2);
  end
  else
    // otherwise it moves forward, to keep the latency low
    Inc(FServerTimeDelta);
end;

function TQ3ClientServerTime.SetGameTime: Boolean;
var
  LNumber, LSnapshotTime, LNudge, LTime: Integer;
begin
  Result := True;
  if FState.GamestateCount <> FGamestate then
  begin
    FGamestate := FState.GamestateCount;
    ClearLevel;
  end;
  FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  NoteSnapshot;
  if not FActive then
  begin
    if not IsPrimed then
      Exit;
    // a demo has read a message
    FState.CurrentSnapshotNumber(LNumber, LSnapshotTime);
  end;
  if not FState.SnapshotValid or (LSnapshotTime < FOldFrameServerTime) then
    Exit(False);
  FOldFrameServerTime := LSnapshotTime;

  LNudge := 0;
  if Assigned(FTimeNudge) then
    LNudge := FTimeNudge();
  if LNudge < -MAXIMUM_NUDGE then
    LNudge := -MAXIMUM_NUDGE
  else if LNudge > MAXIMUM_NUDGE then
    LNudge := MAXIMUM_NUDGE;
  LTime := FRealTime + FServerTimeDelta - LNudge;
  // time never flows backwards, even if serverTimeDelta or cl_timeNudge changed
  if LTime < FOldServerTime then
    LTime := FOldServerTime;
  FOldServerTime := LTime;
  FState.SetServerTime(LTime);
  // almost past the latest snapshot (without timeNudge): the next one will adjust back a bit
  if FRealTime + FServerTimeDelta >= LSnapshotTime - EXTRAPOLATION_MARGIN then
    FExtrapolated := True;

  // not every frame, or a period of packet loss would make a huge adjustment
  if Assigned(FDemoRead) then
  begin
    // the delta never drifts when replaying a demo
    FNewSnapshots := False;
    ReadDemoUpToTime;
  end
  else if FNewSnapshots then
    AdjustTimeDelta(LSnapshotTime);
end;

end.
