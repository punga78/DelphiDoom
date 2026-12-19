{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the user info of a client                 }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.UserInfo.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   gameLocal.userInfo[ clientNum ]: the cvars of a client marked CVAR_USERINFO, as the session gives them to the
  ///   game (idGameLocal::SetUserInfo)
  /// </summary>
  ID3UserInfo = interface
    ['{3C8E5A17-92D4-4B6F-A1E0-6F2B7D49C835}']
    /// <summary>userInfo[ clientNum ].GetBool( key ): false if the key is missing</summary>
    function GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString): Boolean;
  end;

implementation

end.
