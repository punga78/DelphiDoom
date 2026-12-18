{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerAnimator                           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3PlayerAnimator.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>CG_PlayerAnimation: the two levels of the animation of a player (legs and torso)</summary>
  IQ3PlayerAnimator = interface
    ['{C3B85D17-6F02-4A94-A7E1-9D4F0B2C6E38}']
    /// <summary>The time is the caller's (cg.time); AHaste is the haste power-up (speed 1.5)</summary>
    procedure Animate(var APlayer: TQ3PlayerEntity; const ATime, ALegsAnim, ATorsoAnim: Integer;
      const AHaste: Boolean; out AFrames: TQ3PlayerFrames);
  end;

implementation

end.
