{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - an IPv4 network that only resolves names           }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NameUdpFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Net.Datagram.Types,
  DelphiDoom.Net.Datagram.Intf;

type
  /// <summary>A table of names that notes what it was asked; it opens no socket</summary>
  TQ3NameUdpFake = class(TInterfacedObject, INetUdp)
  strict private
    FNames: TDictionary<string, TNetDatagramAddress>;
    FAsked: TStringList;
  public
    /// <summary>An empty table</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The name has the address</summary>
    procedure Add(const AName: string; AFirst, ASecond, AThird, AFourth: Byte);
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
    /// <inheritdoc/>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
    /// <summary>The names Resolve was asked, in order</summary>
    property Asked: TStringList read FAsked;
  end;

implementation

constructor TQ3NameUdpFake.Create;
begin
  inherited Create;
  FNames := TDictionary<string, TNetDatagramAddress>.Create;
  FAsked := TStringList.Create;
end;

destructor TQ3NameUdpFake.Destroy;
begin
  FAsked.Free;
  FNames.Free;
  inherited Destroy;
end;

procedure TQ3NameUdpFake.Add(const AName: string; AFirst, ASecond, AThird, AFourth: Byte);
begin
  FNames.AddOrSetValue(AName, TNetDatagramAddress.Create(AFirst, ASecond, AThird, AFourth, 0));
end;

function TQ3NameUdpFake.Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
begin
  Result := nil;
end;

function TQ3NameUdpFake.Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
begin
  FAsked.Add(AHost);
  AAddress := Default(TNetDatagramAddress);
  Result := FNames.TryGetValue(AHost, AAddress);
end;

end.
