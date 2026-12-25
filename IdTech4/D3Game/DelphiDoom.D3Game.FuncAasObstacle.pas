{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncAASObstacle                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncAASObstacle).    }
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
unit DelphiDoom.D3Game.FuncAasObstacle;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idFuncAASObstacle (<c>func_aas_obstacle</c>): the AAS areas with <c>AREACONTENTS_OBSTACLE</c> that touch its
  ///   bounds are switched off for the routing from the spawn with <c>start_on</c>; each <c>activate</c> switches
  ///   them.
  /// </summary>
  TD3FuncAasObstacle = class(TD3Entity)
  strict private
    FState: Boolean;
    procedure SpawnObstacle;
    procedure ApplyState;
    procedure EventActivate;
  public
    /// <summary>idFuncAASObstacle::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idFuncAASObstacle::Save: the state</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idFuncAASObstacle::Restore: the state, given again to the navigation</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idFuncAASObstacle</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>True when the areas are switched off</summary>
    property State: Boolean read FState;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Aas.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert;

const
  SFuncAasObstacleClass = 'idFuncAASObstacle';

class procedure TD3FuncAasObstacle.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SFuncAasObstacleClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3FuncAasObstacle.Create(LGame, LGame);
    end, TD3FuncAasObstacle.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncAasObstacle(ATarget).EventActivate;
    end);
end;

class procedure TD3FuncAasObstacle.SpawnClass(const AInstance: TD3Class);
begin
  TD3FuncAasObstacle(AInstance).SpawnObstacle;
end;

procedure TD3FuncAasObstacle.SpawnObstacle;
begin
  FState := SpawnArgs.GetBool('start_on');
  ApplyState;
end;

// gameLocal.SetAASAreaState( GetPhysics()->GetAbsBounds(), AREACONTENTS_OBSTACLE, state )
procedure TD3FuncAasObstacle.ApplyState;
var
  LBounds: TGeoBounds;
begin
  if not Assigned(Game) then
    Exit;
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMin),
    TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMax));
  Game.SetAasAreaState(LBounds, AREACONTENTS_OBSTACLE, FState);
end;

procedure TD3FuncAasObstacle.EventActivate;
begin
  // state ^= 1
  FState := not FState;
  ApplyState;
end;

class procedure TD3FuncAasObstacle.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteBool(TD3FuncAasObstacle(AInstance).FState);
end;

class procedure TD3FuncAasObstacle.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LObstacle: TD3FuncAasObstacle;
begin
  LObstacle := TD3FuncAasObstacle(AInstance);
  LObstacle.FState := ARestore.ReadBool;
  LObstacle.ApplyState;
end;

end.
