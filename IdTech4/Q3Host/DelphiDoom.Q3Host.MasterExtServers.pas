{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - getserversExt: the request to a master }
{  and the servers of its answer                                               }
{                                                                              }
{  Format of the dpmaster protocol and of ioquake3, with no source of ioquake3  }
{  in the repository and no answer of the C (see MasterExtResponse). The       }
{  lists of the menus hold IPv4 addresses only: the IPv4 servers of an answer  }
{  go to them through TQ3LanServers.AddMasterServers (the same path as         }
{  getserversResponse), the IPv6 ones are counted and kept apart.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterExtServers;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.UiLanServers,
  DelphiDoom.Q3Host.MasterExt.Types;

type
  /// <summary>
  ///   "getserversExt game protocol [keywords]" and the getserversExtResponse that comes back. It does not send
  ///   anything: the owner sends the text of Request where it can (only an IPv4 transport exists today)
  /// </summary>
  TQ3MasterExtServers = class
  strict private
    var
      // not owned: its owner keeps it alive
      FLan: TQ3LanServers;
      FPrint: TProc<AnsiString>;
      FIpv6Servers: TArray<TQ3ExtServerAddress>;
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>);
    /// <summary>
    ///   The text of the request: AGame (com_gamename), then the arguments of globalservers from the third (the
    ///   protocol and the keywords: ipv4, ipv6, empty, full)
    /// </summary>
    class function Request(const AGame: AnsiString; const AArguments: TArray<AnsiString>): AnsiString; static;
    /// <summary>
    ///   False when the datagram is not a getserversExtResponse; otherwise the servers go to the lists (IPv4) or are
    ///   kept (IPv6) and the answer is printed
    /// </summary>
    function TryResponse(const AData: TBytes): Boolean;
    /// <summary>The IPv6 servers of the answers since the last Clear</summary>
    property Ipv6Servers: TArray<TQ3ExtServerAddress> read FIpv6Servers;
    /// <summary>Forgets the IPv6 servers</summary>
    procedure Clear;
  end;

implementation

uses
  DelphiDoom.Q3Host.MasterExtResponse;

resourcestring
  SResponse = 'CL_ServersResponsePacket'#10;
  SParsed = '%d servers parsed (total %d), %d IPv6 not listed'#10;

constructor TQ3MasterExtServers.Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>);
begin
  inherited Create;
  if not Assigned(ALan) then
    raise EArgumentNilException.Create('ALan');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FLan := ALan;
  FPrint := APrint;
end;

procedure TQ3MasterExtServers.Clear;
begin
  FIpv6Servers := nil;
end;

class function TQ3MasterExtServers.Request(const AGame: AnsiString; const AArguments: TArray<AnsiString>): AnsiString;
var
  LIndex: Integer;
begin
  Result := 'getserversExt ' + AGame + ' ';
  if Length(AArguments) > 2 then
    Result := Result + AArguments[2];
  for LIndex := 3 to High(AArguments) do
    Result := Result + ' ' + AArguments[LIndex];
end;

function TQ3MasterExtServers.TryResponse(const AData: TBytes): Boolean;
var
  LServers: TArray<TQ3ExtServerAddress>;
  LIpv4: TArray<TQ3ServerAddress>;
  LAddress: TQ3ServerAddress;
  LServer: TQ3ExtServerAddress;
  LTotal: Integer;
begin
  Result := TQ3MasterExtResponse.Matches(AData);
  if not Result then
    Exit;
  FPrint(AnsiString(SResponse));
  LServers := TQ3MasterExtResponse.Parse(AData);
  LIpv4 := nil;
  for LServer in LServers do
    if LServer.Family = sfIp then
    begin
      Move(LServer.Ip[0], LAddress.Ip[0], SizeOf(LAddress.Ip));
      LAddress.Port := LServer.Port;
      LIpv4 := LIpv4 + [LAddress];
    end
    else
      FIpv6Servers := FIpv6Servers + [LServer];
  LTotal := FLan.AddMasterServers(LIpv4);
  FPrint(AnsiString(Format(SParsed, [Length(LServers), LTotal, Length(LServers) - Length(LIpv4)])));
end;

end.
