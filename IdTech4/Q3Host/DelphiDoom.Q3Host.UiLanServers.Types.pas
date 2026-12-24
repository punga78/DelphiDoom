{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - one server of the lists of the menus   }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): serverInfo_t of }
{  client.h. Copyright (C) 1999-2005 Id Software, Inc. This unit is derived    }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.UiLanServers.Types;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Q3Host.UiNetAddress;

type
  /// <summary>serverInfo_t of client.h (the strings are 32 characters with the terminator)</summary>
  TQ3LanServer = record
    Address: TQ3NetAddress;
    HostName: AnsiString;
    MapName: AnsiString;
    Game: AnsiString;
    NetType: Integer;
    GameType: Integer;
    Clients: Integer;
    MaxClients: Integer;
    MinPing: Integer;
    MaxPing: Integer;
    Ping: Integer;
    Visible: Boolean;
    PunkBuster: Integer;
  end;

  /// <summary>What servercache.dat holds: the counts and the whole lists, used slots or not</summary>
  TQ3ServerCacheContent = record
    GlobalCount: Integer;
    MPlayerCount: Integer;
    FavoriteCount: Integer;
    /// <summary>MAX_GLOBAL_SERVERS entries</summary>
    Global: TArray<TQ3LanServer>;
    /// <summary>MAX_OTHER_SERVERS entries</summary>
    MPlayer: TArray<TQ3LanServer>;
    /// <summary>MAX_OTHER_SERVERS entries</summary>
    Favorites: TArray<TQ3LanServer>;
  end;

implementation

end.
