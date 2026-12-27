{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the playback of a demo                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_PlayDemo_f   }
{  and CL_ReadDemoMessage of cl_main.c. Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientDemoPlayer;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.EntityStateCodec,
  DelphiDoom.Net.Q3.PlayerStateCodec, DelphiDoom.Net.Q3.ServerMessageParser, DelphiDoom.Net.Q3.DemoReader,
  DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientServerTime, DelphiDoom.Q3Host.ClientDemo.Intf;

type
  /// <summary>
  ///   IQ3ClientDemoPlayback: the messages of a demo go to a parser of their own, which fills the state of the
  ///   client as the ones of a server do, at the pace cl.serverTime asks for. No network
  /// </summary>
  TQ3ClientDemoPlayer = class(TInterfacedObject, IQ3ClientDemoPlayback)
  strict private
    FState: TQ3ClientState;
    FStream: TBytesStream;
    FReader: TQ3DemoReader;
    FEntityCodec: TQ3EntityStateCodec;
    FPlayerCodec: TQ3PlayerStateCodec;
    FParser: TQ3ServerMessageParser;
    FTime: TQ3ClientServerTime;
    FMilliseconds: TFunc<Integer>;
    FSequence: Integer;
    FTimedemoStart: Integer;
    FFinished: Boolean;
    FTruncated: Boolean;
    FTimeWentBack: Boolean;
    function ReadMessage: Boolean;
  public
    /// <summary>
    ///   AData is the whole file. The state is not owned. ATimedemo says whether the cvar timedemo is set,
    ///   AMilliseconds is Sys_Milliseconds (for its report), ATimeNudge reads cl_timeNudge (nil: 0). ASkipsVoip:
    ///   the client of ioquake3, whose parser skips svc_voip* (TQ3ServerMessageParser.SkipsVoip)
    /// </summary>
    constructor Create(const AState: TQ3ClientState; const ACoder: IQ3HuffmanCoder; const AData: TBytes;
      const AMilliseconds: TFunc<Integer>; const ATimedemo: TFunc<Boolean> = nil;
      const ATimeNudge: TFunc<Integer> = nil; ASkipsVoip: Boolean = False);
    destructor Destroy; override;
    /// <inheritdoc/>
    function Start: Boolean;
    /// <inheritdoc/>
    procedure AddRealTime(AMilliseconds: Integer);
    /// <inheritdoc/>
    procedure Frame;
    /// <inheritdoc/>
    function IsFinished: Boolean;
    /// <inheritdoc/>
    function IsTruncated: Boolean;
    /// <inheritdoc/>
    function TimeWentBack: Boolean;
    /// <inheritdoc/>
    function ServerMessageSequence: Integer;
    /// <inheritdoc/>
    function TimedemoFrames: Integer;
    /// <inheritdoc/>
    function TimedemoMilliseconds: Integer;
  end;

implementation

uses
  DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.ServerMessage.Intf, DelphiDoom.Q3Host.ClientMessageSink;

{ TQ3ClientDemoPlayer }

constructor TQ3ClientDemoPlayer.Create(const AState: TQ3ClientState; const ACoder: IQ3HuffmanCoder;
  const AData: TBytes; const AMilliseconds: TFunc<Integer>; const ATimedemo: TFunc<Boolean>;
  const ATimeNudge: TFunc<Integer>; ASkipsVoip: Boolean);
var
  LSink: IQ3ServerMessageSink;
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(ACoder) then
    raise EArgumentNilException.Create('ACoder');
  if not Assigned(AMilliseconds) then
    raise EArgumentNilException.Create('AMilliseconds');
  FState := AState;
  FMilliseconds := AMilliseconds;
  FStream := TBytesStream.Create(AData);
  FReader := TQ3DemoReader.Create(FStream);
  FEntityCodec := TQ3NetFactory.CreateEntityStateCodec;
  FPlayerCodec := TQ3NetFactory.CreatePlayerStateCodec;
  LSink := TQ3ClientMessageSink.Create(AState);
  FParser := TQ3NetFactory.CreateServerMessageParser(ACoder, FEntityCodec, FPlayerCodec, LSink);
  FParser.SkipsVoip := ASkipsVoip;
  FTime := TQ3ClientServerTime.Create(AState, ATimeNudge);
  FTime.DemoRead := ReadMessage;
  FTime.Timedemo := ATimedemo;
end;

destructor TQ3ClientDemoPlayer.Destroy;
begin
  FTime.Free;
  FParser.Free;
  FEntityCodec.Free;
  FPlayerCodec.Free;
  FReader.Free;
  FStream.Free;
  inherited Destroy;
end;

// CL_ReadDemoMessage: False where the C calls CL_DemoCompleted
function TQ3ClientDemoPlayer.ReadMessage: Boolean;
var
  LSequence: Integer;
  LData: TBytes;
  LRead: TQ3DemoReadResult;
begin
  if FFinished then
    Exit(False);
  LRead := FReader.ReadMessage(LSequence, LData);
  if LRead <> drMessage then
  begin
    FFinished := True;
    FTruncated := LRead = drTruncated;
    Exit(False);
  end;
  FSequence := LSequence;
  FParser.ReliableSequence := FState.ReliableSequence;
  FParser.ParseMessage(LData, Length(LData), LSequence);
  Result := True;
end;

function TQ3ClientDemoPlayer.Start: Boolean;
var
  LGamestates: Integer;
begin
  FState.DemoPlaying := True;
  LGamestates := FState.GamestateCount;
  // read demo messages until connected
  repeat
    if not ReadMessage then
      Exit(False);
  until FState.GamestateCount <> LGamestates;
  Result := True;
end;

procedure TQ3ClientDemoPlayer.AddRealTime(AMilliseconds: Integer);
begin
  FTime.AddRealTime(AMilliseconds);
end;

procedure TQ3ClientDemoPlayer.Frame;
var
  LFrames: Integer;
begin
  if FFinished then
    Exit;
  LFrames := FTime.TimedemoFrames;
  if not FTime.SetGameTime then
  begin
    FTimeWentBack := True;
    FFinished := True;
    Exit;
  end;
  if (LFrames = 0) and (FTime.TimedemoFrames > 0) then
    FTimedemoStart := FMilliseconds();
end;

function TQ3ClientDemoPlayer.IsFinished: Boolean;
begin
  Result := FFinished;
end;

function TQ3ClientDemoPlayer.IsTruncated: Boolean;
begin
  Result := FTruncated;
end;

function TQ3ClientDemoPlayer.TimeWentBack: Boolean;
begin
  Result := FTimeWentBack;
end;

function TQ3ClientDemoPlayer.ServerMessageSequence: Integer;
begin
  Result := FSequence;
end;

function TQ3ClientDemoPlayer.TimedemoFrames: Integer;
begin
  Result := FTime.TimedemoFrames;
end;

function TQ3ClientDemoPlayer.TimedemoMilliseconds: Integer;
begin
  Result := 0;
  if FTime.TimedemoFrames > 0 then
    Result := FMilliseconds() - FTimedemoStart;
end;

end.
