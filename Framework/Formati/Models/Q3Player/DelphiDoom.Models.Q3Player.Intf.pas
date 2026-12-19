{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - Quake III player models, contracts          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3Player.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>What animation.cfg says: the options of the model and its animations</summary>
  IQ3AnimationConfig = interface
    /// <summary>Getter of Footsteps; qfNormal unless animation.cfg says otherwise.</summary>
    ['{7E1C4A52-93B8-4D06-A5F2-C81D0B6E3947}']
    function GetFootsteps: TQ3Footsteps;
    /// <summary>Getter of Gender; qgMale unless animation.cfg says otherwise.</summary>
    function GetGender: TQ3Gender;
    /// <summary>Getter of FixedLegs; False unless the keyword is present.</summary>
    function GetFixedLegs: Boolean;
    /// <summary>Getter of FixedTorso; False unless the keyword is present.</summary>
    function GetFixedTorso: Boolean;
    /// <summary>Getter of HeadOffset; a zero vector unless the file has a "headoffset" line.</summary>
    function GetHeadOffset: TIdVec3;
    /// <summary>Getter of Animations.</summary>
    /// <exception cref="EArgumentOutOfRangeException">AIndex is below 0 or not below Q3_MAX_TOTAL_ANIMATIONS.</exception>
    function GetAnimation(const AIndex: Integer): TQ3Animation;
    /// <summary>Which footstep sounds the model uses: normal, boot, flesh, mech or energy.</summary>
    property Footsteps: TQ3Footsteps read GetFootsteps;
    /// <summary>Gender from the "sex" line: female if it starts with f, neuter with n, male otherwise.</summary>
    property Gender: TQ3Gender read GetGender;
    /// <summary>"fixedlegs": the legs always face where the torso faces</summary>
    property FixedLegs: Boolean read GetFixedLegs;
    /// <summary>"fixedtorso": the torso does not pitch</summary>
    property FixedTorso: Boolean read GetFixedTorso;
    /// <summary>Offset of the head from its tag, three coordinates in model units, from "headoffset".</summary>
    property HeadOffset: TIdVec3 read GetHeadOffset;
    /// <summary>The animation AIndex, 0 to Q3_MAX_TOTAL_ANIMATIONS - 1; raises EArgumentOutOfRangeException otherwise</summary>
    property Animations[const AIndex: Integer]: TQ3Animation read GetAnimation;
  end;

implementation

end.
