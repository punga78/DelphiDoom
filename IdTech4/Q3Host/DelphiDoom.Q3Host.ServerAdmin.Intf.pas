{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - what the operator commands see         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): client_t as     }
{  sv_ccmds.c reads it. Copyright (C) 1999-2005 Id Software, Inc. This unit    }
{  is derived from the Quake III Arena source code and is therefore available  }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerAdmin.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.ServerSnapshots;

type
  /// <summary>A slot of the server as the operator commands see it</summary>
  TQ3AdminClient = record
    Phase: TQ3ServerClientPhase;
    Name: AnsiString;
    Score: Integer;
    Ping: Integer;
    QPort: Integer;
    Rate: Integer;
    LastPacketTime: Integer;
    AddressText: AnsiString;
    /// <summary>netchan.remoteAddress, what "banUser" sends</summary>
    Address: TQ3NetAddress;
    IsBot: Boolean;
    /// <summary>NA_LOOPBACK: the player of the process, who cannot be kicked</summary>
    IsHost: Boolean;
    Userinfo: AnsiString;
  end;

  /// <summary>The server of the operator commands</summary>
  IQ3ServerAdmin = interface // stile-ok: S05 il record e' il tipo che l'interfaccia restituisce
    ['{B4D81E62-35A9-4C0F-9E72-6A1C58F0D397}']
    /// <summary>com_sv_running</summary>
    function IsRunning: Boolean;
    /// <summary>The level that runs</summary>
    function MapName: AnsiString;
    /// <summary>sv_maxclients</summary>
    function MaxClients: Integer;
    /// <summary>svs.time</summary>
    function Time: Integer;
    /// <summary>The slot; only the phase when it is free</summary>
    function Client(ASlot: Integer): TQ3AdminClient;
    /// <summary>Cvar_InfoString of the variables of the server with the flag</summary>
    function InfoString(ABit: Integer): AnsiString;
    /// <summary>The entities in each sector of the world tree (sv_worldSectors)</summary>
    function SectorEntityCounts: TArray<Integer>;
    /// <summary>SV_DropClient with "was kicked"; the zombie times out from now</summary>
    procedure Kick(ASlot: Integer);
    /// <summary>SV_SendServerCommand to everybody</summary>
    procedure Broadcast(const AText: AnsiString);
  end;

implementation

end.
