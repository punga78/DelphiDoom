{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - two fake datagram sockets }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.DualSocketFakes;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>An IPv4 socket that keeps what it is sent and gives back what it is told</summary>
  TFakeSocket4 = class(TInterfacedObject, INetDatagramSocket)
  public
    Sent: TList<TNetDatagramAddress>;
    Inbox: TQueue<TNetDatagramAddress>;
    /// <summary>Takes its parts from the caller</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
  end;

  /// <summary>The same on IPv6</summary>
  // stile-ok: S05 i due finti sono una coppia
  TFakeSocket6 = class(TInterfacedObject, INetDatagramSocket6)
  public
    Sent: TList<TNetDatagramAddress6>;
    Inbox: TQueue<TNetDatagramAddress6>;
    /// <summary>Takes its parts from the caller</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
  end;

implementation

constructor TFakeSocket4.Create;
begin
  inherited Create;
  Sent := TList<TNetDatagramAddress>.Create;
  Inbox := TQueue<TNetDatagramAddress>.Create;
end;

destructor TFakeSocket4.Destroy;
begin
  Inbox.Free;
  Sent.Free;
  inherited Destroy;
end;

procedure TFakeSocket4.Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
begin
  Sent.Add(AAddress);
end;

function TFakeSocket4.Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
begin
  AData := TBytes.Create(4);
  Result := Inbox.Count > 0;
  if Result then
    AAddress := Inbox.Dequeue;
end;

function TFakeSocket4.LocalPort: Word;
begin
  Result := 0;
end;

constructor TFakeSocket6.Create;
begin
  inherited Create;
  Sent := TList<TNetDatagramAddress6>.Create;
  Inbox := TQueue<TNetDatagramAddress6>.Create;
end;

destructor TFakeSocket6.Destroy;
begin
  Inbox.Free;
  Sent.Free;
  inherited Destroy;
end;

procedure TFakeSocket6.Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
begin
  Sent.Add(AAddress);
end;

function TFakeSocket6.Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
begin
  AData := TBytes.Create(6);
  Result := Inbox.Count > 0;
  if Result then
    AAddress := Inbox.Dequeue;
end;

function TFakeSocket6.LocalPort: Word;
begin
  Result := 0;
end;

end.
