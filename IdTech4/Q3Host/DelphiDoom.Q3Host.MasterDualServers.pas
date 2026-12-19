{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - "globalservers" for a master that has  }
{  an IPv4 or an IPv6 address                                                  }
{                                                                              }
{  The choice of ioquake3 (CL_GlobalServers_f asks an IPv6 master with         }
{  getserversExt) written from its description: no source of ioquake3 in the   }
{  repository, so no answer of the C. The IPv4 way is the one of 1.32 and is   }
{  not changed (TQ3MasterServers).                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterDualServers;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.UiLanServers,
  DelphiDoom.Q3Host.MasterServers, DelphiDoom.Q3Host.MasterExtServers;

type
  /// <summary>The address of the name of a master (the resolver of the program); False when it has none</summary>
  TQ3MasterAddressResolve = reference to function(const AName: AnsiString;
    out AAddress: TQ3NetAddressEx): Boolean;

  /// <summary>Sends AText out of band to the master at AAddress (NET_OutOfBandPrint)</summary>
  TQ3MasterAddressSend = reference to procedure(const AAddress: TQ3NetAddressEx; const AText: AnsiString);

  /// <summary>
  ///   "globalservers": the master is resolved; an IPv6 one gets "getserversExt" (it may answer with IPv6 servers),
  ///   anything else the "getservers" of <c>TQ3MasterServers</c>, which sends by name through its own send. The
  ///   answers of both kinds are read here. Not collected by the browser of the program yet: no IPv6 socket is
  ///   opened by it
  /// </summary>
  TQ3MasterDualServers = class
  strict private
    var
      // not owned: their owner keeps them alive
      FLan: TQ3LanServers;
      FPrint: TProc<AnsiString>;
      FIpv4: TQ3MasterServers;
      FExt: TQ3MasterExtServers;
      FResolve: TQ3MasterAddressResolve;
      FSend: TQ3MasterAddressSend;
      FGameName: AnsiString;
  public
    const
      /// <summary>The game name of getserversExt (com_gamename of ioquake3)</summary>
      DEFAULT_GAME_NAME = 'Quake3Arena';
    /// <summary>EArgumentNilException when something is missing; AGameName is DEFAULT_GAME_NAME when empty</summary>
    constructor Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>; const AIpv4: TQ3MasterServers;
      const AExt: TQ3MasterExtServers; const AResolve: TQ3MasterAddressResolve; const ASend: TQ3MasterAddressSend;
      const AGameName: AnsiString);
    /// <summary>
    ///   CL_GlobalServers_f: AArguments are Cmd_Argv (the first is "globalservers"); ARestricted is fs_restrict (a
    ///   demo: the keyword "demo")
    /// </summary>
    procedure GlobalServers(const AArguments: TArray<AnsiString>; ARestricted: Boolean);
    /// <summary>A datagram out of band: False when it is neither getserversResponse nor getserversExtResponse</summary>
    function TryResponse(const AData: TBytes): Boolean;
  end;

implementation

resourcestring
  SRequesting = 'Requesting servers from the master...'#10;

constructor TQ3MasterDualServers.Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>;
  const AIpv4: TQ3MasterServers; const AExt: TQ3MasterExtServers; const AResolve: TQ3MasterAddressResolve;
  const ASend: TQ3MasterAddressSend; const AGameName: AnsiString);
begin
  inherited Create;
  if not Assigned(ALan) then
    raise EArgumentNilException.Create('ALan');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  if not Assigned(AIpv4) then
    raise EArgumentNilException.Create('AIpv4');
  if not Assigned(AExt) then
    raise EArgumentNilException.Create('AExt');
  if not Assigned(AResolve) then
    raise EArgumentNilException.Create('AResolve');
  if not Assigned(ASend) then
    raise EArgumentNilException.Create('ASend');
  FLan := ALan;
  FPrint := APrint;
  FIpv4 := AIpv4;
  FExt := AExt;
  FResolve := AResolve;
  FSend := ASend;
  if AGameName = '' then
    FGameName := DEFAULT_GAME_NAME
  else
    FGameName := AGameName;
end;

procedure TQ3MasterDualServers.GlobalServers(const AArguments: TArray<AnsiString>; ARestricted: Boolean);
var
  LAddress: TQ3NetAddressEx;
  LText: AnsiString;
begin
  if (Length(AArguments) < 3) or not FResolve(AnsiString(FIpv4.MasterName), LAddress) or
    (TQ3NetAddressExType(LAddress.AddressType) <> naxIp6) then
  begin
    // usage, IPv4 master or a name without address: the way of 1.32
    FIpv4.GlobalServers(AArguments, ARestricted);
    Exit;
  end;
  FPrint(AnsiString(SRequesting));
  // reset the list, waiting for response
  FLan.BeginMasterRequest(StrToIntDef(string(AArguments[1]), 0));
  LText := TQ3MasterExtServers.Request(FGameName, AArguments);
  if ARestricted then
    LText := LText + ' demo';
  LAddress.Port := TQ3MasterServers.PORT_MASTER;
  FSend(LAddress, LText);
end;

function TQ3MasterDualServers.TryResponse(const AData: TBytes): Boolean;
begin
  Result := FExt.TryResponse(AData) or FIpv4.TryResponse(AData);
end;

end.
