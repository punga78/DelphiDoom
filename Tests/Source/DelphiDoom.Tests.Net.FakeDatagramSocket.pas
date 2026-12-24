{******************************************************************************}
{                                                                              }
{  DelphiDoom: a datagram socket in memory                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.FakeDatagramSocket;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf;

type
  /// <summary>A datagram socket in memory: what it is given to receive and what was sent through it</summary>
  TFakeDatagramSocket = class(TInterfacedObject, INetDatagramSocket)
  strict private
    FIncoming: TQueue<TPair<TNetDatagramAddress, TBytes>>;
    FSent: TList<TPair<TNetDatagramAddress, TBytes>>;
  public
    /// <summary>Nothing to receive, nothing sent</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Queues a datagram that Receive will give</summary>
    procedure Arrive(const AFrom: TNetDatagramAddress; const AData: TBytes);
    /// <summary>Keeps the datagram in Sent</summary>
    procedure Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
    /// <summary>The next queued datagram</summary>
    function Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
    /// <summary>Always 0</summary>
    function LocalPort: Word;
    /// <summary>What Send was given, in order</summary>
    property Sent: TList<TPair<TNetDatagramAddress, TBytes>> read FSent;
  end;

implementation

constructor TFakeDatagramSocket.Create;
begin
  inherited Create;
  FIncoming := TQueue<TPair<TNetDatagramAddress, TBytes>>.Create;
  FSent := TList<TPair<TNetDatagramAddress, TBytes>>.Create;
end;

destructor TFakeDatagramSocket.Destroy;
begin
  FreeAndNil(FSent);
  FreeAndNil(FIncoming);
  inherited Destroy;
end;

procedure TFakeDatagramSocket.Arrive(const AFrom: TNetDatagramAddress; const AData: TBytes);
begin
  FIncoming.Enqueue(TPair<TNetDatagramAddress, TBytes>.Create(AFrom, AData));
end;

procedure TFakeDatagramSocket.Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
begin
  FSent.Add(TPair<TNetDatagramAddress, TBytes>.Create(AAddress, AData));
end;

function TFakeDatagramSocket.Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
var
  LItem: TPair<TNetDatagramAddress, TBytes>;
begin
  Result := FIncoming.Count > 0;
  if not Result then
    Exit;
  LItem := FIncoming.Dequeue;
  AAddress := LItem.Key;
  AData := LItem.Value;
end;

function TFakeDatagramSocket.LocalPort: Word;
begin
  Result := 0;
end;

end.
