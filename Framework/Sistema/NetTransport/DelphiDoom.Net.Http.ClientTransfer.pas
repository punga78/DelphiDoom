{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - a file fetched with the HTTP client of  }
{  the RTL (System.Net.HttpClient), in the background                          }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Http.ClientTransfer;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Types, System.Net.HttpClient,
  DelphiDoom.Net.Http.Intf;

type
  /// <summary>
  ///   INetHttpTransfer on THTTPClient.BeginGet: the client writes the body from its own thread into a stream that keeps
  ///   the bytes under a lock, and Poll hands them to the thread of the game. Never tested in the suites (no network):
  ///   docs\PROVE_A_MANO.md, M1
  /// </summary>
  TNetHttpClientTransfer = class(TInterfacedObject, INetHttpTransfer)
  strict private
    const
      CANCEL_WAIT_MILLISECONDS = 5000;
    type
      // the body as it arrives: only appended, read and emptied by Poll
      TBodyStream = class(TStream)
      strict private
        FLock: TCriticalSection;
        FPending: TBytes;
        FLength: Integer;
        FPosition: Int64;
      public
        constructor Create;
        destructor Destroy; override;
        function Read(var ABuffer; ACount: Longint): Longint; override;
        function Write(const ABuffer; ACount: Longint): Longint; override;
        function Seek(const AOffset: Int64; AOrigin: TSeekOrigin): Int64; override;
        function Take: TBytes;
      end;
    var
      FClient: THTTPClient;
      FBody: TBodyStream;
      FResult: IAsyncResult;
      FStatus: TNetHttpStatus;
      FCode: Integer;
      FError: string;
    procedure Complete;
  public
    /// <summary>Starts fetching AUrl; a URL that cannot even be asked for gives a transfer that has failed</summary>
    constructor Create(const AUrl: string);
    destructor Destroy; override;
    /// <inheritdoc/>
    function Poll(out AData: TBytes): TNetHttpStatus;
    /// <inheritdoc/>
    function ResponseCode: Integer;
    /// <inheritdoc/>
    function ErrorText: string;
    /// <inheritdoc/>
    procedure Cancel;
  end;

implementation

resourcestring
  // the text of curl_easy_strerror(CURLE_HTTP_RETURNED_ERROR), what the C prints for an answer of 400 or more
  SHttpError = 'HTTP response code said error';
  SCancelled = 'the transfer was cancelled';

{ TNetHttpClientTransfer.TBodyStream }

constructor TNetHttpClientTransfer.TBodyStream.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
end;

destructor TNetHttpClientTransfer.TBodyStream.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

function TNetHttpClientTransfer.TBodyStream.Read(var ABuffer; ACount: Longint): Longint;
begin
  // the body is never read back by the client
  Result := 0;
end;

function TNetHttpClientTransfer.TBodyStream.Write(const ABuffer; ACount: Longint): Longint;
begin
  FLock.Acquire;
  try
    if FLength + ACount > Length(FPending) then
      SetLength(FPending, (FLength + ACount) * 2);
    if ACount > 0 then
      Move(ABuffer, FPending[FLength], ACount);
    Inc(FLength, ACount);
    Inc(FPosition, ACount);
  finally
    FLock.Release;
  end;
  Result := ACount;
end;

function TNetHttpClientTransfer.TBodyStream.Seek(const AOffset: Int64; AOrigin: TSeekOrigin): Int64;
begin
  // only appended: every position is the end
  FLock.Acquire;
  try
    Result := FPosition;
  finally
    FLock.Release;
  end;
end;

function TNetHttpClientTransfer.TBodyStream.Take: TBytes;
begin
  FLock.Acquire;
  try
    Result := Copy(FPending, 0, FLength);
    FLength := 0;
  finally
    FLock.Release;
  end;
end;

{ TNetHttpClientTransfer }

constructor TNetHttpClientTransfer.Create(const AUrl: string);
begin
  inherited Create;
  FClient := THTTPClient.Create;
  FBody := TBodyStream.Create;
  FStatus := TNetHttpStatus.Running;
  try
    FResult := FClient.BeginGet(nil, AUrl, FBody);
  except
    on E: Exception do
    begin
      FStatus := TNetHttpStatus.Failed;
      FError := E.Message;
    end;
  end;
end;

destructor TNetHttpClientTransfer.Destroy;
begin
  if Assigned(FResult) and not FResult.IsCompleted then
  begin
    FResult.Cancel;
    // the thread of the client writes into the body until it sees the cancel; a network that hangs is not waited for
    // longer than this, and then client and body are left to that thread (freeing them would be worse than a leak)
    if FResult.AsyncWaitEvent.WaitFor(CANCEL_WAIT_MILLISECONDS) <> TWaitResult.wrSignaled then
    begin
      FResult := nil;
      inherited Destroy;
      Exit;
    end;
  end;
  FResult := nil;
  FClient.Free;
  FBody.Free;
  inherited Destroy;
end;

procedure TNetHttpClientTransfer.Complete;
var
  LResponse: IHTTPResponse;
begin
  try
    LResponse := THTTPClient.EndAsyncHTTP(FResult);
    FCode := LResponse.StatusCode;
    if FCode >= 400 then
    begin
      FStatus := TNetHttpStatus.Failed;
      FError := SHttpError;
    end
    else
      FStatus := TNetHttpStatus.Done;
  except
    on E: Exception do
    begin
      FStatus := TNetHttpStatus.Failed;
      FError := E.Message;
    end;
  end;
end;

function TNetHttpClientTransfer.Poll(out AData: TBytes): TNetHttpStatus;
begin
  AData := nil;
  if FStatus = TNetHttpStatus.Running then
  begin
    // the bytes of the last write come with the end
    if FResult.IsCompleted then
      Complete;
    AData := FBody.Take;
  end;
  Result := FStatus;
end;

function TNetHttpClientTransfer.ResponseCode: Integer;
begin
  Result := FCode;
end;

function TNetHttpClientTransfer.ErrorText: string;
begin
  Result := FError;
end;

procedure TNetHttpClientTransfer.Cancel;
begin
  if FStatus <> TNetHttpStatus.Running then
    Exit;
  if Assigned(FResult) and not FResult.IsCompleted then
    FResult.Cancel;
  FStatus := TNetHttpStatus.Failed;
  FError := SCancelled;
end;

end.
