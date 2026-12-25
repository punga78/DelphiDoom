{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the bans of the authorize server       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): SV_Ban_f and    }
{  SV_BanNum_f (sv_ccmds.c). Copyright (C) 1999-2005 Id Software, Inc. This    }
{  unit is derived from the Quake III Arena source code and is therefore       }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.AuthorizeBan;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.BanAuthority.Intf,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>
  ///   Sends "banUser a.b.c.d" out of band to authorize.quake3arena.com:27952. As the C, a name that did not
  ///   resolve is not asked again and the following bans are silently lost. Differences: without a resolver or a
  ///   send (a server that does not listen) the name does not resolve; a peer over IPv6 (not in 1.32) has no
  ///   address to send and is only said
  /// </summary>
  TQ3AuthorizeBan = class(TInterfacedObject, IQ3BanAuthority)
  strict private
    const
      // PORT_AUTHORIZE
      PORT_AUTHORIZE = 27952;
    var
      FResolver: IQ3MasterResolver;
      FSend: TQ3HeartbeatSend;
      FPrint: IQ3HostConsole;
      FAddress: TQ3NetAddress;
    function Resolved: Boolean;
    class function Dotted(const AAddress: TQ3NetAddress): string; static;
  public
    /// <summary>AResolver and ASend may be nil; EArgumentNilException when APrint is missing</summary>
    constructor Create(const AResolver: IQ3MasterResolver; const ASend: TQ3HeartbeatSend;
      const APrint: IQ3HostConsole);
    /// <inheritdoc/>
    procedure Ban(const AAddress: TQ3NetAddress; const APlayer: AnsiString);
  end;

implementation

const
  SAuthorizeName: AnsiString = 'authorize.quake3arena.com';
  SResolving: AnsiString = 'Resolving %s'#10;
  SCouldNotResolve: AnsiString = 'Couldn''t resolve address'#10;
  SResolvedTo: AnsiString = '%s resolved to %s:%d'#10;
  SBanned: AnsiString = '%s was banned from coming back'#10;
  SNoIpv6Ban: AnsiString = 'The authorize server cannot ban an IPv6 address'#10;

constructor TQ3AuthorizeBan.Create(const AResolver: IQ3MasterResolver; const ASend: TQ3HeartbeatSend;
  const APrint: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FResolver := AResolver;
  FSend := ASend;
  FPrint := APrint;
  // svs is all zeros: not NA_BAD, and no first byte
  FAddress := Default(TQ3NetAddress);
end;

class function TQ3AuthorizeBan.Dotted(const AAddress: TQ3NetAddress): string;
begin
  Result := Format('%d.%d.%d.%d', [AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3]]);
end;

// "look up the authorize server's IP"
function TQ3AuthorizeBan.Resolved: Boolean;
begin
  if (FAddress.Ip[0] = 0) and (FAddress.AddressType <> Ord(natBad)) then
  begin
    FPrint.Print(AnsiString(Format(string(SResolving), [string(SAuthorizeName)])));
    if not Assigned(FResolver) or not Assigned(FSend) or not FResolver.Resolve(SAuthorizeName, FAddress) then
    begin
      // NET_StringToAdr leaves NA_BAD behind
      FAddress := Default(TQ3NetAddress);
      FAddress.AddressType := Ord(natBad);
      FPrint.Print(SCouldNotResolve);
      Exit(False);
    end;
    // BigShort( PORT_AUTHORIZE )
    FAddress.Port := Swap(Word(PORT_AUTHORIZE));
    FPrint.Print(AnsiString(Format(string(SResolvedTo),
      [string(SAuthorizeName), Dotted(FAddress), PORT_AUTHORIZE])));
  end;
  Result := FAddress.AddressType <> Ord(natBad);
end;

procedure TQ3AuthorizeBan.Ban(const AAddress: TQ3NetAddress; const APlayer: AnsiString);
begin
  if AAddress.AddressType = Ord(natIp6Peer) then
  begin
    FPrint.Print(SNoIpv6Ban);
    Exit;
  end;
  if not Resolved then
    Exit;
  FSend(FAddress, AnsiString('banUser ' + Dotted(AAddress)));
  FPrint.Print(AnsiString(Format(string(SBanned), [string(APlayer)])));
end;

end.
