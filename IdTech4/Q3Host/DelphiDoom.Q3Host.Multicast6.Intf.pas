{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the IPv6 multicast group of a server   }
{                                                                              }
{  NET_JoinMulticast6 and NET_LeaveMulticast6 (code/qcommon/net_ip.c) of       }
{  ioquake3, as the server calls them. Based on the ioquake3 source code       }
{  (https://ioquake3.org). Copyright (C) 1999-2005 Id Software, Inc. and the   }
{  ioquake3 contributors. Licensed under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Multicast6.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

type
  /// <summary>The multicast group of the server: joined when it starts to run, left at its shutdown</summary>
  IQ3ServerMulticast = interface
    ['{4B7E2D90-5A16-4C38-A1F9-07D3B6C2E851}']
    /// <summary>NET_JoinMulticast6</summary>
    procedure Join;
    /// <summary>NET_LeaveMulticast6</summary>
    procedure Leave;
  end;

implementation

end.
