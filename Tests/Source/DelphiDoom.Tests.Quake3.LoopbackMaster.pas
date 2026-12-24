{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - a fake master server on the loopback               }
{                                                                              }
{  127.0.0.1:27950 and [::1]:27950 (the port of the masters is fixed in the    }
{  program, so the test takes it too). It does what dpmaster does with what    }
{  it gets: a heartbeat is answered with "getinfo" to whoever sent it, an      }
{  infoResponse lists the server, "getservers" and "getserversExt" are         }
{  answered with the list. Nothing leaves the machine.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.LoopbackMaster;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>The master: Pump handles what arrived, Log keeps it ("4 heartbeat", "6 getserversExt ...")</summary>
  TQ3LoopbackMaster = class
  public
    const
      PORT_MASTER = 27950;
      CHALLENGE = 'ddmaster';
  strict private
    var
      FSocket4: INetDatagramSocket;
      FSocket6: INetDatagramSocket6;
      FLog: TStringList;
      FServerPort4: Word;
      FServerPort6: Word;
      FInfo4: string;
      FInfo6: string;
    class function Packet(const AText: AnsiString): TBytes; static;
    class function TextOf(const AData: TBytes): string; static;
    function ServerList(AExtended: Boolean): TBytes;
    procedure Handle4(const AFrom: TNetDatagramAddress; const AText: string);
    procedure Handle6(const AFrom: TNetDatagramAddress6; const AText: string);
  public
    /// <summary>Opens the two sockets on the networks given; ENetException when a port is taken</summary>
    constructor Create(const AUdp: INetUdp; const AUdp6: INetUdp6);
    destructor Destroy; override;
    /// <summary>Reads and answers everything that arrived on the two sockets</summary>
    procedure Pump;
    /// <summary>What arrived, one line a datagram: the family and the first word or the whole request</summary>
    property Log: TStringList read FLog;
    /// <summary>The port of the server that sent the heartbeat on IPv4 (0 before)</summary>
    property ServerPort4: Word read FServerPort4;
    /// <summary>The port of the server that sent the heartbeat on IPv6 (0 before)</summary>
    property ServerPort6: Word read FServerPort6;
    /// <summary>The infoResponse of the server on IPv4 ("" before)</summary>
    property Info4: string read FInfo4;
    /// <summary>The infoResponse of the server on IPv6 ("" before)</summary>
    property Info6: string read FInfo6;
  end;

implementation

constructor TQ3LoopbackMaster.Create(const AUdp: INetUdp; const AUdp6: INetUdp6);
begin
  inherited Create;
  FLog := TStringList.Create;
  FSocket4 := AUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, PORT_MASTER));
  FSocket6 := AUdp6.Open(TNetDatagramAddress6.Loopback(PORT_MASTER));
end;

destructor TQ3LoopbackMaster.Destroy;
begin
  FSocket6 := nil;
  FSocket4 := nil;
  FLog.Free;
  inherited Destroy;
end;

class function TQ3LoopbackMaster.Packet(const AText: AnsiString): TBytes;
begin
  SetLength(Result, 4 + Length(AText));
  FillChar(Result[0], 4, $FF);
  Move(AText[1], Result[4], Length(AText));
end;

// the text after the four 0xFF, "" for anything else
class function TQ3LoopbackMaster.TextOf(const AData: TBytes): string;
var
  LText: AnsiString;
begin
  if (Length(AData) <= 4) or (AData[0] <> $FF) then
    Exit('');
  SetString(LText, PAnsiChar(@AData[4]), Length(AData) - 4);
  Result := string(LText);
end;

// getserversResponse and getserversExtResponse with the servers that are listed
function TQ3LoopbackMaster.ServerList(AExtended: Boolean): TBytes;
var
  LLoopback6: TNetDatagramAddress6;
  LIndex: Integer;
begin
  if AExtended then
    Result := Packet('getserversExtResponse')
  else
    Result := Packet('getserversResponse');
  if FInfo4 <> '' then
    Result := Result + [Ord('\'), 127, 0, 0, 1, Hi(FServerPort4), Lo(FServerPort4)];
  if AExtended and (FInfo6 <> '') then
  begin
    LLoopback6 := TNetDatagramAddress6.Loopback(0);
    Result := Result + [Ord('/')];
    for LIndex := 0 to High(LLoopback6.Ip) do
      Result := Result + [LLoopback6.Ip[LIndex]];
    Result := Result + [Hi(FServerPort6), Lo(FServerPort6)];
  end;
  Result := Result + [Ord('\'), Ord('E'), Ord('O'), Ord('T'), 0, 0, 0];
end;

procedure TQ3LoopbackMaster.Handle4(const AFrom: TNetDatagramAddress; const AText: string);
begin
  if AText.StartsWith('heartbeat ') then
  begin
    FLog.Add('4 ' + AText.TrimRight);
    FServerPort4 := AFrom.Port;
    FSocket4.Send(AFrom, Packet('getinfo ' + CHALLENGE));
  end
  else if AText.StartsWith('infoResponse') then
  begin
    FLog.Add('4 infoResponse');
    FInfo4 := AText;
  end
  else if AText.StartsWith('getservers') then
  begin
    FLog.Add('4 ' + AText);
    FSocket4.Send(AFrom, ServerList(AText.StartsWith('getserversExt')));
  end;
end;

procedure TQ3LoopbackMaster.Handle6(const AFrom: TNetDatagramAddress6; const AText: string);
begin
  if AText.StartsWith('heartbeat ') then
  begin
    FLog.Add('6 ' + AText.TrimRight);
    FServerPort6 := AFrom.Port;
    FSocket6.Send(AFrom, Packet('getinfo ' + CHALLENGE));
  end
  else if AText.StartsWith('infoResponse') then
  begin
    FLog.Add('6 infoResponse');
    FInfo6 := AText;
  end
  else if AText.StartsWith('getservers') then
  begin
    FLog.Add('6 ' + AText);
    FSocket6.Send(AFrom, ServerList(AText.StartsWith('getserversExt')));
  end;
end;

procedure TQ3LoopbackMaster.Pump;
var
  LFrom: TNetDatagramAddress;
  LFrom6: TNetDatagramAddress6;
  LData: TBytes;
begin
  while FSocket4.Receive(LFrom, LData) do
    Handle4(LFrom, TextOf(LData));
  while FSocket6.Receive(LFrom6, LData) do
    Handle6(LFrom6, TextOf(LData));
end;

end.
