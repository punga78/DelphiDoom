{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3LerpFrameRunner                          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3LerpFrameRunner.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>CG_SetLerpFrameAnimation, CG_RunLerpFrame and CG_ClearLerpFrame: one level of animation in time</summary>
  IQ3LerpFrameRunner = interface
    /// <summary>
    /// Switches the frame to a new animation: stores the number, resolves its index without the
    /// toggle bit and schedules the first frame after the animation's initial lerp time.
    /// </summary>
    /// <exception cref="EQ3PlayerException">The index is outside the configured animations.</exception>
    ['{5A0E9C73-B1D4-4F28-86E5-3C7D2B9A1F60}']
    procedure SetAnimation(var AFrame: TQ3LerpFrame; const ANewAnimation: Integer);
    /// <summary>
    /// Resets the frame to the first frame of an animation with no blending.
    /// </summary>
    /// <param name="AAnimationNumber">Animation number, toggle bit allowed.</param>
    /// <param name="ATime">Current time in milliseconds; becomes the frame and old frame time.</param>
    /// <exception cref="EQ3PlayerException">The animation number is out of range.</exception>
    procedure Clear(var AFrame: TQ3LerpFrame; const AAnimationNumber, ATime: Integer);
    /// <summary>
    /// Advances the frame to time ATime: switches animation if needed, steps to the next frame when
    /// the current one has elapsed (looping, stopping at the end, or reversing as the animation says)
    /// and recomputes BackLerp, the weight of the old frame.
    /// </summary>
    /// <param name="ASpeedScale">Multiplier of the frame number; 1 normal, 1.5 for haste.</param>
    /// <param name="ATime">Current time in milliseconds.</param>
    /// <remarks>When animations are disabled the frames are set to 0 with BackLerp 0 and nothing else changes.</remarks>
    procedure Run(var AFrame: TQ3LerpFrame; const ANewAnimation: Integer; const ASpeedScale: Single; const ATime: Integer);
  end;

implementation

end.
