{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the states of the animations of the       }
{  player that its damage asks for                                             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerAnimationStates.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   What idPlayer::Damage, Pain and Killed ask of the idActor part of the player: the states of the death, the
  ///   pain switch and the pain animations (TD3PlayerAnimation implements it)
  /// </summary>
  ID3PlayerAnimationStates = interface
    ['{9D2E61B4-7A35-4C8F-B0E9-3F14C6A85D72}']
    /// <summary>idActor::SetAnimState: an error of the game if the function or the channel is unknown</summary>
    procedure SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer);
    /// <summary>idActor::allowPain</summary>
    function GetAllowPain: Boolean;
    /// <summary>idActor::animPrefix</summary>
    function GetAnimPrefix: AnsiString;
    /// <summary>animator.HasAnim</summary>
    function HasAnim(const AName: AnsiString): Boolean;
    /// <summary>idActor::SetWaitState( "" )</summary>
    procedure ClearWaitState;
    /// <summary>animator.ClearAllJoints: the joint mods (the hips of AdjustBodyAngles) go</summary>
    procedure ClearAllJoints;
  end;

implementation

end.
