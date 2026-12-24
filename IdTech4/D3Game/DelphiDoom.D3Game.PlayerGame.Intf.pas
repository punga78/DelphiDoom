{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the player asks the game             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerGame.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   What idPlayer and its weapon read of gameLocal beyond ID3EntityGame: the number of the frame, the skill, the
  ///   user info, the render world and the location entities. A game that does not support it (the fakes of the
  ///   tests) leaves the player at frame 0, skill 1, with the defaults of the user info, without render lights and
  ///   without locations.
  /// </summary>
  ID3PlayerGame = interface
    ['{A5D03E6B-1F7C-4E92-8B34-C9E26F0A57D1}']
    /// <summary>gameLocal.framenum</summary>
    function GetFrameNum: Integer;
    /// <summary>g_skill</summary>
    function GetPlayerSkill: Integer;
    /// <summary>
    ///   gameLocal.userInfo[ clientNum ].GetBool( key ); with no user info given to the game the defaults of the
    ///   cvars (<c>ADefault</c>)
    /// </summary>
    function GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString; const ADefault: Boolean): Boolean;
    /// <summary>gameRenderWorld; nil without one</summary>
    function GetRenderWorld: ID3RenderWorld;
    /// <summary>idGameLocal::LocationForPoint: the location entity of the area of the point, nil if none</summary>
    function LocationForPoint(const APoint: TIdVec3): TD3Entity;
  end;

implementation

end.
