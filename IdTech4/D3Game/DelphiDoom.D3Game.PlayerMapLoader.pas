{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the player spawned after the map is       }
{  loaded                                                                      }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (ExecuteMapChange, the  }
{  call to game->SpawnPlayer after InitFromNewMap). The frames that let the    }
{  map settle are not ported.                                                  }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerMapLoader;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   <c>ID3MapLoader</c> that loads the map with another loader and then spawns the player of a client, as the
  ///   session of the original does for each one (single player: client 0). If the player cannot be spawned the map
  ///   is unloaded and the error goes on to the caller.
  /// </summary>
  TD3PlayerMapLoader = class(TInterfacedObject, ID3MapLoader)
  strict private
    FLoader: ID3MapLoader;
    FGame: TD3GameLocal;
    FClientNum: Integer;
  public
    /// <summary>Over the loader of the maps and its game (not owned)</summary>
    constructor Create(const ALoader: ID3MapLoader; const AGame: TD3GameLocal; const AClientNum: Integer = 0);
    /// <summary>The map, then idGameLocal::SpawnPlayer</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>Of the inner loader</summary>
    procedure UnloadMap;
  end;

implementation

constructor TD3PlayerMapLoader.Create(const ALoader: ID3MapLoader; const AGame: TD3GameLocal;
  const AClientNum: Integer);
begin
  inherited Create;
  FLoader := ALoader;
  FGame := AGame;
  FClientNum := AClientNum;
end;

procedure TD3PlayerMapLoader.LoadMap(const AMapName: AnsiString);
begin
  FLoader.LoadMap(AMapName);
  try
    FGame.SpawnPlayer(FClientNum);
  except
    FLoader.UnloadMap;
    raise;
  end;
end;

procedure TD3PlayerMapLoader.UnloadMap;
begin
  FLoader.UnloadMap;
end;

end.
