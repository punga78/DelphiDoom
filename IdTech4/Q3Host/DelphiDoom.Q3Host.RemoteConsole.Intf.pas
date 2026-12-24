{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the remote console of the server       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  SVC_RemoteCommand (sv_main.c). Copyright (C) 1999-2005 Id Software, Inc.    }
{  This unit is derived from the Quake III Arena source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.RemoteConsole.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Q3.Types;

type
  /// <summary>What answers an "rcon" datagram</summary>
  IQ3RemoteConsole = interface
    ['{2C9E5B14-6F3D-4A87-B1E0-8D47A3C962F5}']
    /// <summary>AArguments holds the line of the datagram, "rcon password command ...", already tokenized</summary>
    procedure Receive(const AFrom: TQ3NetAddress; const AArguments: IQ3CommandArguments);
  end;

implementation

end.
