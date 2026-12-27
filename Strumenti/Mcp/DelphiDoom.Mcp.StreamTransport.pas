{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - transport over two streams (stdio of MCP)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.StreamTransport;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf;

type
  /// <summary>
  ///   The stdio transport of MCP over any two streams: each message is one line of UTF-8 ended
  ///   by a line feed (a carriage return before it is dropped). The program gives it the handles
  ///   of stdin and stdout; the bytes are never translated by the console code page
  /// </summary>
  TMcpStreamTransport = class(TInterfacedObject, IMcpTransport)
  strict private
    FInput: TStream;
    FOutput: TStream;
    FOwnsStreams: Boolean;
    FMaxMessageBytes: Integer;
    FBuffer: TBytes;
    FBufferPosition: Integer;
    FBufferCount: Integer;
    FLine: TBytesStream;
    FLineTooLarge: Boolean;
    function FillBuffer: Boolean;
    procedure AppendToLine(AStart, ACount: Integer);
    function TakeLine: string;
  public
    /// <summary>
    ///   AInput gives the bytes of the messages, AOutput receives the answers; with AOwnsStreams
    ///   the transport frees them
    /// </summary>
    constructor Create(AInput, AOutput: TStream; AOwnsStreams: Boolean;
      AMaxMessageBytes: Integer = MCP_MAX_MESSAGE_BYTES);
    /// <summary>Frees the line buffer and, when owned, the streams</summary>
    destructor Destroy; override;
    /// <summary>The next line; False at the end of the input. A last line without line feed counts</summary>
    function ReadMessage(out AMessage: string): Boolean;
    /// <summary>Writes the message as UTF-8 and a line feed</summary>
    procedure WriteMessage(const AMessage: string);
  end;

implementation

const
  BUFFER_SIZE = 65536;
  LINE_FEED = 10;
  CARRIAGE_RETURN = 13;

resourcestring
  SMessageTooLarge = 'Message longer than %d bytes: skipped';
  SMessageWithLineFeed = 'A message of the stdio transport cannot contain a line feed';
  SNoStream = 'The transport needs an input and an output stream';
  SInvalidUtf8 = 'Parse error: the message is not valid UTF-8';

{ TMcpStreamTransport }

constructor TMcpStreamTransport.Create(AInput, AOutput: TStream; AOwnsStreams: Boolean;
  AMaxMessageBytes: Integer);
begin
  inherited Create;
  if not Assigned(AInput) or not Assigned(AOutput) then
    raise EMcpException.Create(SNoStream);
  FInput := AInput;
  FOutput := AOutput;
  FOwnsStreams := AOwnsStreams;
  FMaxMessageBytes := AMaxMessageBytes;
  SetLength(FBuffer, BUFFER_SIZE);
  FLine := TBytesStream.Create;
end;

destructor TMcpStreamTransport.Destroy;
begin
  FLine.Free;
  if FOwnsStreams then
  begin
    FInput.Free;
    FOutput.Free;
  end;
  inherited Destroy;
end;

function TMcpStreamTransport.FillBuffer: Boolean;
begin
  FBufferPosition := 0;
  FBufferCount := FInput.Read(FBuffer[0], Length(FBuffer));
  if FBufferCount < 0 then
    FBufferCount := 0;
  Result := FBufferCount > 0;
end;

procedure TMcpStreamTransport.AppendToLine(AStart, ACount: Integer);
begin
  if (ACount <= 0) or FLineTooLarge then
    Exit;
  // the rest of a line over the limit is read and thrown away, so that the next line is whole
  if FLine.Size + ACount > FMaxMessageBytes then
  begin
    FLineTooLarge := True;
    FLine.Clear;
    Exit;
  end;
  FLine.WriteBuffer(FBuffer[AStart], ACount);
end;

function TMcpStreamTransport.TakeLine: string;
var
  LBytes: TBytes;
  LLength: Integer;
  LTooLarge: Boolean;
begin
  LTooLarge := FLineTooLarge;
  LLength := FLine.Size;
  LBytes := Copy(FLine.Bytes, 0, LLength);
  FLine.Clear;
  FLineTooLarge := False;
  if LTooLarge then
    raise EMcpMessageTooLargeException.CreateFmt(SMessageTooLarge, [FMaxMessageBytes]);
  if (LLength > 0) and (LBytes[LLength - 1] = CARRIAGE_RETURN) then
    Dec(LLength);
  try
    Result := TEncoding.UTF8.GetString(LBytes, 0, LLength);
  except
    // TEncoding.UTF8 refuses the invalid sequences: the line is lost, the next one is read
    on E: EEncodingError do
      raise EMcpInvalidEncodingException.Create(SInvalidUtf8);
  end;
end;

function TMcpStreamTransport.ReadMessage(out AMessage: string): Boolean;
var
  LIndex: Integer;
begin
  AMessage := '';
  while True do
  begin
    if (FBufferPosition >= FBufferCount) and not FillBuffer then
    begin
      // end of the input: a last line without line feed is still a message
      if (FLine.Size = 0) and not FLineTooLarge then
        Exit(False);
      AMessage := TakeLine;
      Exit(True);
    end;
    LIndex := FBufferPosition;
    while (LIndex < FBufferCount) and (FBuffer[LIndex] <> LINE_FEED) do
      Inc(LIndex);
    AppendToLine(FBufferPosition, LIndex - FBufferPosition);
    if LIndex < FBufferCount then
    begin
      FBufferPosition := LIndex + 1;
      AMessage := TakeLine;
      Exit(True);
    end;
    FBufferPosition := FBufferCount;
  end;
end;

procedure TMcpStreamTransport.WriteMessage(const AMessage: string);
var
  LBytes: TBytes;
begin
  if Pos(#10, AMessage) > 0 then
    raise EMcpException.Create(SMessageWithLineFeed);
  LBytes := TEncoding.UTF8.GetBytes(AMessage + #10);
  FOutput.WriteBuffer(LBytes[0], Length(LBytes));
end;

end.
