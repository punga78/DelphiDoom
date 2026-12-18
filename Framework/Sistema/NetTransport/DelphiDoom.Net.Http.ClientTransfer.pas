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
  ///   INetHttpTransfer on THTTPClient.BeginGet: the client writes the body from its own thread into a memory stream
  ///   that only it touches until the request is over; then Poll hands the whole body to the thread of the game at
  ///   once. The body is not given in pieces because THTTPClient rewinds and cuts the stream when it follows a
  ///   redirect or asks again for credentials (THTTPClient.ExecuteHTTPInternal): bytes given before would be wrong.
  ///   Never tested in the suites (no network): docs\PROVE_A_MANO.md, M1
  /// </summary>
  TNetHttpClientTransfer = class(TInterfacedObject, INetHttpTransfer)
  strict private
    const
      CANCEL_WAIT_MILLISECONDS = 5000;
    var
      FClient: THTTPClient;
      FBody: TMemoryStream;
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

constructor TNetHttpClientTransfer.Create(const AUrl: string);
begin
  inherited Create;
  FClient := THTTPClient.Create;
  FBody := TMemoryStream.Create;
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
  if (FStatus = TNetHttpStatus.Running) and FResult.IsCompleted then
  begin
    Complete;
    // the thread of the client is over: the body is whole and nobody else touches it
    if FStatus = TNetHttpStatus.Done then
    begin
      SetLength(AData, FBody.Size);
      if FBody.Size > 0 then
        Move(FBody.Memory^, AData[0], FBody.Size);
    end;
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
