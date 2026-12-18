{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3TagPositioner                            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3TagPositioner.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>CG_PositionEntityOnTag and CG_PositionRotatedEntityOnTag</summary>
  IQ3TagPositioner = interface
    ['{4B7E0D29-A5C1-4F83-96D2-E0A13C8B5F74}']
    /// <summary>The entity is placed on the tag of the parent, its axes are the tag's times the parent's</summary>
    procedure PositionEntityOnTag(var AEntity: TQ3Entity; const AParent: TQ3Entity;
      const AParentModel: IMd3Model; const ATagName: AnsiString);
    /// <summary>As above, but the axes the entity has are rotated by the tag (the head on the torso)</summary>
    procedure PositionRotatedEntityOnTag(var AEntity: TQ3Entity; const AParent: TQ3Entity;
      const AParentModel: IMd3Model; const ATagName: AnsiString);
  end;

implementation

end.
