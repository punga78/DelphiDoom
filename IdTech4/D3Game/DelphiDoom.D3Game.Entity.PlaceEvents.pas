{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of idEntity on its place       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::Event_GetAngles,   }
{  Event_DistanceTo, Event_DistanceToPoint).                                   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Entity.PlaceEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idEntity</c> that read where it is: <c>getAngles</c> (the angles of the axis of the
  ///   physics), <c>distanceTo</c> (MAX_WORLD_SIZE for no entity) and <c>distanceToPoint</c>; the distances are
  ///   <c>idVec3::LengthFast</c> of the origins
  /// </summary>
  TD3EntityPlaceEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity;

const
  // MAX_WORLD_SIZE of Lib.h: MAX_WORLD_COORD - MIN_WORLD_COORD
  MAX_WORLD_SIZE: Single = 262144.0;

class procedure TD3EntityPlaceEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getAngles', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LAngles: TIdAngles;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LAngles := TIdRotationConversions.MatToAngles(TD3Entity(ATarget).GetPhysics.GetAxis);
      LThreads.ReturnVector(TIdVec3.Create(LAngles.Pitch, LAngles.Yaw, LAngles.Roll));
    end);
  AType.AddEvent(ARegistry.Define('distanceTo', 'E', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LOther: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LOther := TD3Entity(ATarget).EntityFromArg(AArgs[0]);
      if not Assigned(LOther) then
        // just say it's really far away
        LThreads.ReturnFloat(MAX_WORLD_SIZE)
      else
        LThreads.ReturnFloat((TD3Entity(ATarget).GetPhysics.GetOrigin - LOther.GetPhysics.GetOrigin).LengthFast);
    end);
  AType.AddEvent(ARegistry.Define('distanceToPoint', 'v', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat((TD3Entity(ATarget).GetPhysics.GetOrigin - AArgs[0].VectorValue).LengthFast);
    end);
end;

end.
