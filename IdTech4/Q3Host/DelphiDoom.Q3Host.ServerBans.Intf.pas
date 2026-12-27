{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - what the bans of an ioquake3 server    }
{  need and give                                                               }
{                                                                              }
{  Based on the ioquake3 source code (https://ioquake3.org): sv_ccmds.c        }
{  (SV_RehashBans_f, SV_WriteBans) and sv_client.c (SV_IsBanned), itself       }
{  based on the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id    }
{  Software, Inc. and the ioquake3 contributors. This unit is derived from     }
{  that source and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerBans.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   The ban file on the disk: FS_BaseDir_FOpenFileRead (the home path, then the base path) and
  ///   FS_BaseDir_FOpenFileWrite_HomeState. APath is "game folder/sv_banFile", relative to those folders
  /// </summary>
  IQ3BanFile = interface
    ['{5C2E7A91-3D48-4F06-B1E9-82A6D04C7F35}']
    /// <summary>False when no folder has the file</summary>
    function Read(const APath: AnsiString; out AData: TBytes): Boolean;
    /// <summary>The file is written again with AData; False when it cannot be opened</summary>
    function Write(const APath: AnsiString; const AData: TBytes): Boolean;
  end;

  /// <summary>SV_IsBanned( from, qfalse ): what SV_DirectConnect asks first</summary>
  // stile-ok: S05 le due interfacce sono il contratto unico dei ban
  IQ3BanCheck = interface
    ['{E8B04D27-61C5-4A93-8F2D-3B7C95A1E046}']
    /// <summary>True when a ban covers the address and no exception does</summary>
    function IsBanned(const AFrom: TQ3NetAddress): Boolean;
  end;

  /// <summary>
  ///   The address of a peer as TQ3NetAddressEx: an IPv4 or loopback address is turned by itself, a peer reached over
  ///   IPv6 (natIp6Peer) by the table of the channel. False when the peer is not known
  /// </summary>
  TQ3PeerAddressOf = reference to function(const AAddress: TQ3NetAddress; out AFull: TQ3NetAddressEx): Boolean;

implementation

end.
