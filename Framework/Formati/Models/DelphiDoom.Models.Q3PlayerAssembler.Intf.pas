{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerAssembler                          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3PlayerAssembler.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>The union of legs, torso and head of CG_Player</summary>
  IQ3PlayerAssembler = interface
    ['{9C2E5B08-D7A4-4136-8F61-B3E0A94D2C57}']
    /// <summary>
    ///   Legs at AOrigin with their axes; the torso on "tag_torso" of the legs model, the head on
    ///   "tag_head" of the torso model (both rotated by the axes that CG_PlayerAngles gave).
    /// </summary>
    procedure Assemble(const ALegsModel, ATorsoModel: IMd3Model; const AOrigin: TIdVec3;
      const ALegsAxis, ATorsoAxis, AHeadAxis: TQ3Axis; const AFrames: TQ3PlayerFrames;
      out ALegs, ATorso, AHead: TQ3Entity);
    /// <summary>A weapon on "tag_weapon" of the torso (CG_AddPlayerWeapon: the gun axes start as the identity)</summary>
    procedure PositionWeapon(const ATorso: TQ3Entity; const ATorsoModel: IMd3Model; out AGun: TQ3Entity);
  end;

implementation

end.
