{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - a web in memory (INetHttp): the files it has, the  }
{  URLs asked and transfers that end when the test says                        }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.HttpFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Http.Intf;

type
  /// <summary>
  ///   A transfer of the web in memory: each Poll gives the next piece of the file (ChunkSize bytes), then Done; a file
  ///   the web does not have fails with 404 at the first Poll, as a server that refuses with a code does
  /// </summary>
  TFakeHttpTransfer = class(TInterfacedObject, INetHttpTransfer)
  strict private
    FData: TBytes;
    FOffset: Integer;
    FChunkSize: Integer;
    FCode: Integer;
    FStatus: TNetHttpStatus;
    FError: string;
    FCancelled: Boolean;
  public
    /// <summary>AFound: the web has the file; ACode: the code of the answer</summary>
    constructor Create(const AData: TBytes; AFound: Boolean; ACode, AChunkSize: Integer);
    /// <inheritdoc/>
    function Poll(out AData: TBytes): TNetHttpStatus;
    /// <inheritdoc/>
    function ResponseCode: Integer;
    /// <inheritdoc/>
    function ErrorText: string;
    /// <inheritdoc/>
    procedure Cancel;
    /// <summary>Cancel was called</summary>
    property Cancelled: Boolean read FCancelled;
  end;

  /// <summary>The web in memory: the files by URL, the URLs asked in order and the last transfer</summary>
  // stile-ok: S05 i finti della rete in memoria stanno insieme
  TFakeHttp = class(TInterfacedObject, INetHttp)
  strict private
    FFiles: TDictionary<string, TBytes>;
    FAsked: TList<string>;
    FLast: TFakeHttpTransfer;
    FLastIntf: INetHttpTransfer;
    FChunkSize: Integer;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    function Get(const AUrl: string): INetHttpTransfer;
    /// <summary>A file the web has</summary>
    procedure Put(const AUrl: string; const AData: TBytes);
    /// <summary>The URLs asked, in order</summary>
    function Asked: TArray<string>;
    /// <summary>The bytes each Poll gives (default 100)</summary>
    property ChunkSize: Integer read FChunkSize write FChunkSize;
    /// <summary>The last transfer started; nil before the first</summary>
    property Last: TFakeHttpTransfer read FLast;
  end;

implementation

resourcestring
  SHttpError = 'HTTP response code said error';
  SCancelled = 'cancelled';

{ TFakeHttpTransfer }

constructor TFakeHttpTransfer.Create(const AData: TBytes; AFound: Boolean; ACode, AChunkSize: Integer);
begin
  inherited Create;
  FData := AData;
  FChunkSize := AChunkSize;
  FStatus := TNetHttpStatus.Running;
  FCode := ACode;
  if not AFound then
  begin
    FStatus := TNetHttpStatus.Failed;
    FError := SHttpError;
  end;
end;

function TFakeHttpTransfer.Poll(out AData: TBytes): TNetHttpStatus;
var
  LSize: Integer;
begin
  AData := nil;
  if FStatus = TNetHttpStatus.Running then
  begin
    LSize := Length(FData) - FOffset;
    if LSize > FChunkSize then
      LSize := FChunkSize;
    AData := Copy(FData, FOffset, LSize);
    Inc(FOffset, LSize);
    if FOffset >= Length(FData) then
      FStatus := TNetHttpStatus.Done;
  end;
  Result := FStatus;
end;

function TFakeHttpTransfer.ResponseCode: Integer;
begin
  Result := FCode;
end;

function TFakeHttpTransfer.ErrorText: string;
begin
  Result := FError;
end;

procedure TFakeHttpTransfer.Cancel;
begin
  if FStatus <> TNetHttpStatus.Running then
    Exit;
  FCancelled := True;
  FStatus := TNetHttpStatus.Failed;
  FError := SCancelled;
end;

{ TFakeHttp }

constructor TFakeHttp.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
  FAsked := TList<string>.Create;
  FChunkSize := 100;
end;

destructor TFakeHttp.Destroy;
begin
  FLastIntf := nil;
  FAsked.Free;
  FFiles.Free;
  inherited Destroy;
end;

function TFakeHttp.Get(const AUrl: string): INetHttpTransfer;
const
  HTTP_OK = 200;
  HTTP_NOT_FOUND = 404;
var
  LData: TBytes;
begin
  FAsked.Add(AUrl);
  if FFiles.TryGetValue(AUrl, LData) then
    FLast := TFakeHttpTransfer.Create(LData, True, HTTP_OK, FChunkSize)
  else
    FLast := TFakeHttpTransfer.Create(nil, False, HTTP_NOT_FOUND, FChunkSize);
  FLastIntf := FLast;
  Result := FLastIntf;
end;

procedure TFakeHttp.Put(const AUrl: string; const AData: TBytes);
begin
  FFiles.AddOrSetValue(AUrl, AData);
end;

function TFakeHttp.Asked: TArray<string>;
begin
  Result := FAsked.ToArray;
end;

end.
