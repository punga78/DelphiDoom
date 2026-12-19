{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - what the heartbeat to the masters      }
{  needs from its owner                                                        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_main.c       }
{  (SV_MasterHeartbeat). Copyright (C) 1999-2005 Id Software, Inc. This unit   }
{  is derived from the Quake III Arena source code and is therefore available  }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterHeartbeat.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types;

const
  /// <summary>MAX_MASTER_SERVERS of server.h</summary>
  Q3_MAX_MASTER_SERVERS = 5;

type
  /// <summary>com_dedicated and sv_master1 to sv_master5, as the heartbeat reads and writes them</summary>
  IQ3HeartbeatSettings = interface
    ['{6D3B8E52-1F94-4A07-B2C6-85E0A3D917F4}']
    /// <summary>com_dedicated: 1 is a LAN server, 2 an internet server (the only one that sends heartbeats)</summary>
    function Dedicated: Integer;
    /// <summary>The string of sv_master1 + AIndex (AIndex 0 to 4)</summary>
    function MasterName(AIndex: Integer): AnsiString;
    /// <summary>The modified flag of the variable: set when the string changes, until the heartbeat clears it</summary>
    function MasterModified(AIndex: Integer): Boolean;
    /// <summary>modified := qfalse</summary>
    procedure ClearMasterModified(AIndex: Integer);
    /// <summary>Cvar_Set( sv_master[i]->name, "" ): a name that did not resolve is forgotten</summary>
    procedure ClearMaster(AIndex: Integer);
  end;

  /// <summary>NET_StringToAdr: the names of the masters are resolved by whoever owns the network</summary>
  // stile-ok: S05 le due interfacce sono il contratto unico dell'heartbeat
  IQ3MasterResolver = interface
    ['{A94C21D7-5E08-4B63-9F1A-C7D2E6B04835}']
    /// <summary>
    ///   False when the name has no address; otherwise AAddress is NA_IP with the port in the order of the network
    ///   as netadr_t keeps it
    /// </summary>
    function Resolve(const AName: AnsiString; out AAddress: TQ3NetAddress): Boolean;
  end;

  /// <summary>NET_OutOfBandPrint( NS_SERVER, address, text ): one datagram out of band to the address</summary>
  TQ3HeartbeatSend = reference to procedure(const AAddress: TQ3NetAddress; const AText: AnsiString);

implementation

end.
