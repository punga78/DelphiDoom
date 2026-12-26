{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what idPlayer asks of its animations      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerAnimation.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.PlayerView.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The idActor part of idPlayer as the player calls it: spawn, the steps of Think, the AI_* variables, the
  ///   states of the script. The player does not know the animator (TD3PlayerAnimation implements it).
  /// </summary>
  ID3PlayerAnimation = interface
    ['{6A0E3D58-C21B-4F7A-8E94-1B5D7C2F6A39}']
    /// <summary>The spawn of the animator and of the script object; false: nothing active</summary>
    function Spawn(const AEntityNumber: Integer; const AName: AnsiString; const ASpawnArgs: TIdDict): Boolean;
    /// <summary>idPlayer::AdjustBodyAngles</summary>
    procedure AdjustBodyAngles(const AInput: TD3PlayerBodyInput);
    /// <summary>idPlayer::Teleport: legsYaw and idealLegsYaw 0, oldViewYaw the yaw of the view</summary>
    procedure ResetLegsYaw(const AViewYaw: Single);
    /// <summary>
    ///   The flags of idPlayer::Move; <c>AFrozen</c> (a cinematic or an influence of level 2) clears them but
    ///   AI_ONGROUND, which is <c>AFrozenOnGround</c> (the influence of level 2)
    /// </summary>
    procedure UpdateMoveConditions(const AFrozen, AFrozenOnGround: Boolean; const AMotion: TD3PlayerMotion);
    /// <summary>idPlayer::UpdateConditions</summary>
    procedure UpdateConditions(const AInput: TD3PlayerConditionInput);
    /// <summary>idActor::UpdateScript</summary>
    procedure UpdateScript;
    /// <summary>idActor::UpdateAnimState</summary>
    procedure UpdateAnimState;
    /// <summary>idActor::SetState( name ), with UpdateScript when <c>AUpdate</c></summary>
    procedure SetState(const AName: AnsiString; const AUpdate: Boolean);
    /// <summary>The script part of idPlayer::EnterCinematic</summary>
    procedure EnterCinematic(const ADead: Boolean);
    /// <summary>The script part of idPlayer::ExitCinematic</summary>
    procedure ExitCinematic;
    /// <summary>An AI_* variable of the script object</summary>
    procedure SetFlag(const AName: AnsiString; const AValue: Boolean);
    /// <summary>The value of an AI_* variable</summary>
    function GetFlag(const AName: AnsiString): Boolean;
    /// <summary>idActor::animPrefix</summary>
    procedure SetAnimPrefix(const APrefix: AnsiString);
    /// <summary>
    ///   The idActor part of idPlayer::Save: the animator, the states of head, torso and legs, the script and its
    ///   state, the body angles
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The idActor part of idPlayer::Restore into the animations the spawn made on the same map</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

const
  /// <summary>The names of the variables of idPlayer::LinkScriptVariables</summary>
  SPlayerForward = 'AI_FORWARD';
  SPlayerBackward = 'AI_BACKWARD';
  SPlayerStrafeLeft = 'AI_STRAFE_LEFT';
  SPlayerStrafeRight = 'AI_STRAFE_RIGHT';
  SPlayerAttackHeld = 'AI_ATTACK_HELD';
  SPlayerWeaponFired = 'AI_WEAPON_FIRED';
  SPlayerJump = 'AI_JUMP';
  SPlayerDead = 'AI_DEAD';
  SPlayerCrouch = 'AI_CROUCH';
  SPlayerOnGround = 'AI_ONGROUND';
  SPlayerOnLadder = 'AI_ONLADDER';
  SPlayerHardLanding = 'AI_HARDLANDING';
  SPlayerSoftLanding = 'AI_SOFTLANDING';
  SPlayerRun = 'AI_RUN';
  SPlayerPain = 'AI_PAIN';
  SPlayerReload = 'AI_RELOAD';
  SPlayerTeleport = 'AI_TELEPORT';
  SPlayerTurnLeft = 'AI_TURN_LEFT';
  SPlayerTurnRight = 'AI_TURN_RIGHT';

implementation

end.
