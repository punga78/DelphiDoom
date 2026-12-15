{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the recording of a demo                }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_Record_f,    }
{  CL_WriteDemoMessage and CL_StopRecord_f of cl_main.c. Copyright (C)         }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientDemoRecorder;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.ServerMessageParser,
  DelphiDoom.Net.Q3.DemoWriter, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ClientState,
  DelphiDoom.Q3Host.ClientDemo.Intf;

type
  /// <summary>IQ3ClientDemoRecorder over the writer of the game files (fs_homepath)</summary>
  TQ3ClientDemoRecorder = class(TInterfacedObject, IQ3ClientDemoRecorder)
  strict private
    FState: TQ3ClientState;
    FFiles: IGameFileWriter;
    FCoder: IQ3HuffmanCoder;
    FPrint: IQ3HostConsole;
    FFile: IGameWriteFile;
    FDemo: TQ3DemoWriter;
    FWaiting: Boolean;
    function GamestateMessage(const AParser: TQ3ServerMessageParser): TBytes;
  public
    /// <summary>The state is not owned: it must live as long as the recorder. APrint (may be nil) is told when it
    ///   stops</summary>
    constructor Create(const AState: TQ3ClientState; const AFiles: IGameFileWriter; const ACoder: IQ3HuffmanCoder;
      const APrint: IQ3HostConsole = nil);
    destructor Destroy; override;
    /// <inheritdoc/>
    function IsRecording: Boolean;
    /// <inheritdoc/>
    function IsWaiting: Boolean;
    /// <inheritdoc/>
    function Start(const AFileName: string; const AParser: TQ3ServerMessageParser;
      AServerMessageSequence: Integer): Boolean;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    procedure MessageReceived(ASequence: Integer; const AData: TBytes; AUncompressed: Boolean);
  end;

implementation

uses
  DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.Message,
  DelphiDoom.Net.Q3.EntityStateCodec;

resourcestring
  SStopped = 'Stopped demo.';
  SGamestateOverflow = 'The gamestate of the demo does not fit in a message';

{ TQ3ClientDemoRecorder }

constructor TQ3ClientDemoRecorder.Create(const AState: TQ3ClientState; const AFiles: IGameFileWriter;
  const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ACoder) then
    raise EArgumentNilException.Create('ACoder');
  FState := AState;
  FFiles := AFiles;
  FCoder := ACoder;
  FPrint := APrint;
end;

destructor TQ3ClientDemoRecorder.Destroy;
begin
  Stop;
  inherited Destroy;
end;

function TQ3ClientDemoRecorder.IsRecording: Boolean;
begin
  Result := Assigned(FDemo);
end;

function TQ3ClientDemoRecorder.IsWaiting: Boolean;
begin
  Result := Assigned(FDemo) and FWaiting;
end;

// the gamestate of CL_Record_f, byte by byte as the C writes it
function TQ3ClientDemoRecorder.GamestateMessage(const AParser: TQ3ServerMessageParser): TBytes;
var
  LBuffer: TBytes;
  LMessage: TQ3Message;
  LCodec: TQ3EntityStateCodec;
  LNull, LBaseline: TQ3EntityState;
  LText: AnsiString;
  LIndex: Integer;
begin
  SetLength(LBuffer, Q3_MAX_MSGLEN);
  LCodec := nil;
  LMessage := TQ3NetFactory.CreateMessage(FCoder);
  try
    LCodec := TQ3NetFactory.CreateEntityStateCodec;
    LMessage.Init(LBuffer, Length(LBuffer));
    LMessage.Bitstream;
    // all server->client messages now acknowledge
    LMessage.WriteLong(FState.ReliableSequence);
    LMessage.WriteByte(Q3_SVC_GAMESTATE);
    LMessage.WriteLong(FState.ServerCommandSequence);
    // the configstrings that have an offset, empty ones included
    for LIndex := 0 to Q3_MAX_CONFIGSTRINGS - 1 do
      if FState.TryGetConfigString(LIndex, LText) then
      begin
        LMessage.WriteByte(Q3_SVC_CONFIGSTRING);
        LMessage.WriteShort(LIndex);
        LMessage.WriteBigString(LText);
      end;
    FillChar(LNull, SizeOf(LNull), 0);
    for LIndex := 0 to Q3_MAX_GENTITIES - 1 do
    begin
      LBaseline := AParser.Baseline(LIndex);
      if LBaseline.Number = 0 then
        Continue;
      LMessage.WriteByte(Q3_SVC_BASELINE);
      LCodec.WriteDelta(LMessage, @LNull, @LBaseline, True);
    end;
    LMessage.WriteByte(Q3_SVC_EOF);
    LMessage.WriteLong(FState.ConnectedClientNumber);
    LMessage.WriteLong(FState.ChecksumFeed);
    // the end of the message
    LMessage.WriteByte(Q3_SVC_EOF);
    if LMessage.Overflowed then
      raise EQ3DemoException.Create(SGamestateOverflow);
    Result := Copy(LMessage.Data, 0, LMessage.CurSize);
  finally
    LCodec.Free;
    LMessage.Free;
  end;
end;

function TQ3ClientDemoRecorder.Start(const AFileName: string; const AParser: TQ3ServerMessageParser;
  AServerMessageSequence: Integer): Boolean;
var
  LFile: IGameWriteFile;
  LData: TBytes;
begin
  if not Assigned(AParser) then
    raise EArgumentNilException.Create('AParser');
  Stop;
  LData := GamestateMessage(AParser);
  FFile := FFiles.OpenFileWrite(AFileName);
  if not Assigned(FFile) then
    Exit(False);
  // the closure holds the file, not the recorder
  LFile := FFile;
  FDemo := TQ3DemoWriter.Create(
    procedure(ABytes: TBytes)
    begin
      LFile.Write(ABytes);
    end);
  // don't start saving messages until a non-delta compressed message is received
  FWaiting := True;
  FDemo.WriteMessage(AServerMessageSequence - 1, LData);
  Result := True;
end;

procedure TQ3ClientDemoRecorder.Stop;
begin
  if not Assigned(FDemo) then
    Exit;
  try
    FDemo.WriteEnd;
    FFile.Flush;
  finally
    FreeAndNil(FDemo);
    FFile := nil;
    FWaiting := False;
  end;
  if Assigned(FPrint) then
    FPrint.Print(AnsiString(SStopped + #10));
end;

procedure TQ3ClientDemoRecorder.MessageReceived(ASequence: Integer; const AData: TBytes; AUncompressed: Boolean);
begin
  if not Assigned(FDemo) then
    Exit;
  if AUncompressed then
    FWaiting := False;
  if not FWaiting then
    FDemo.WriteMessage(ASequence, AData);
end;

end.
