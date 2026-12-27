{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the user info from the cvars              }
{                                                                              }
{  Port of Doom 3 (id Software): the declarations of ui_autoSwitch and         }
{  ui_autoReload of game\gamesys\SysCvar.cpp (the user info cvars that the     }
{  game reads) and the user info that idSessionLocal makes of the cvars        }
{  CVAR_USERINFO (cvarSystem->MoveCVarsToDict) for the local client.           }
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
unit DelphiDoom.D3Game.UserInfoCVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Game.UserInfo.Intf;

type
  /// <summary>
  ///   The user info of the single player: the cvars CVAR_USERINFO of the cvar system, read at every request (a
  ///   <c>set ui_autoSwitch 0</c> of the console is seen at once; the original sends it at the next frame)
  /// </summary>
  TD3UserInfoCVars = class(TInterfacedObject, ID3UserInfo)
  strict private
    FSystem: ICVarSystem;
  public
    /// <summary>
    ///   Registers <c>ui_autoSwitch</c> and <c>ui_autoReload</c> (a variable that is already there keeps its value)
    /// </summary>
    constructor Create(const ASystem: ICVarSystem);
    /// <inheritdoc/>
    function GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.CVar.Types, DelphiDoom.Console.CVar.Variable, DelphiDoom.Scanner.IdDict;

constructor TD3UserInfoCVars.Create(const ASystem: ICVarSystem);
const
  USER_INFO_FLAGS = CVAR_GAME or CVAR_USERINFO or CVAR_ARCHIVE or CVAR_BOOL;
begin
  inherited Create;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create('ASystem');
  FSystem := ASystem;
  FSystem.Register(TCVarDefinition.Create('ui_autoSwitch', '1', USER_INFO_FLAGS, 'auto switch weapon'));
  FSystem.Register(TCVarDefinition.Create('ui_autoReload', '1', USER_INFO_FLAGS, 'auto reload weapon'));
  // set by the console when it opens and closes
  FSystem.Register(TCVarDefinition.Create('ui_chat', '0',
    CVAR_GAME or CVAR_USERINFO or CVAR_BOOL or CVAR_ROM or CVAR_CHEAT, 'player is chatting'));
end;

function TD3UserInfoCVars.GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString): Boolean;
var
  LInfo: TIdDict;
begin
  // a single player: the local client is the only one
  LInfo := FSystem.MoveCVarsToDict(CVAR_USERINFO);
  Result := Assigned(LInfo) and LInfo.GetBool(AKey);
end;

end.
