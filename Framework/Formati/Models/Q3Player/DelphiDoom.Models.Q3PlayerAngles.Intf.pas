{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerAngles                             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3PlayerAngles.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>CG_PlayerAngles, the part that does not touch the scene: the axes of legs, torso and head</summary>
  IQ3PlayerAngles = interface
    ['{8D4F2A61-C9E3-4B75-A108-7B5E6D3C0F92}']
    /// <summary>Raises EQ3PlayerException for a movement direction out of 0 to 7</summary>
    procedure Compute(const AInput: TQ3PlayerAngleInput; var APlayer: TQ3PlayerEntity;
      out ALegs, ATorso, AHead: TQ3Axis);
  end;

implementation

end.
