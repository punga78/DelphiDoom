{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - who keeps the bans                     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): SV_Ban_f        }
{  (sv_ccmds.c). Copyright (C) 1999-2005 Id Software, Inc. This unit is        }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.BanAuthority.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Net.Q3.Types;

type
  /// <summary>
  ///   Where "banUser" and "banClient" send: in 1.32 the server keeps no list of bans, the authorize server does
  /// </summary>
  IQ3BanAuthority = interface
    ['{C5A2F19E-74D0-4B83-92A6-0E3D8B61C7F4}']
    /// <summary>Asks to keep the address out; APlayer is the name the message of success says</summary>
    procedure Ban(const AAddress: TQ3NetAddress; const APlayer: AnsiString);
  end;

implementation

end.
