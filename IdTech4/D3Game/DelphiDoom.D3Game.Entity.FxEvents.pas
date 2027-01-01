{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the effect event of idEntity              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Fx.cpp (idEntityFx::StartFx) and         }
{  game\Entity.cpp (idEntity::Event_StartFx).                                  }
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
unit DelphiDoom.D3Game.Entity.FxEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityFx,
  DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The event <c>startFx</c> of <c>idEntity</c> (the monsters that teleport in, the teleporter of the characters)
  ///   and idEntityFx::StartFx that it calls
  /// </summary>
  TD3EntityFxEvents = class sealed
  public
    /// <summary>The handler on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idEntityFx::StartFx: a new effect that starts at once, at a place (on a joint of the entity if the effect
    ///   names one) and bound to the entity if asked, never to the world. Nil for an empty name.
    ///   <c>g_skipFX</c> is not ported.
    /// </summary>
    class function StartFx(const AGame: TD3GameLocal; const AFx: AnsiString; const AOrigin: TIdVec3;
      const AAxis: TIdMat3; const AEntity: TD3Entity; const ABind: Boolean): TD3EntityFx; static;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Types;

const
  SEntityFxClass = 'idEntityFx';

class procedure TD3EntityFxEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('startFx', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3Entity(ATarget);
      StartFx(LGame, AArgs[0].StringValue, LEntity.GetPhysics.GetOrigin, LEntity.GetPhysics.GetAxis, LEntity,
        True);
    end);
end;

class function TD3EntityFxEvents.StartFx(const AGame: TD3GameLocal; const AFx: AnsiString; const AOrigin: TIdVec3;
  const AAxis: TIdMat3; const AEntity: TD3Entity; const ABind: Boolean): TD3EntityFx;
var
  LArgs: TIdDict;
  LSpawned: TD3Entity;
  LZero: TIdVec3;
begin
  Result := nil;
  if AFx = '' then
    Exit;
  LArgs := TIdDict.Create;
  try
    LArgs.SetBool('start', True);
    LArgs.SetValue('fx', AFx);
    LSpawned := AGame.SpawnEntityClass(SEntityFxClass, LArgs);
  finally
    LArgs.Free;
  end;
  if not (LSpawned is TD3EntityFx) then
    Exit;
  Result := TD3EntityFx(LSpawned);

  if Result.Joint <> '' then
  begin
    LZero.Zero;
    Result.BindToJoint(AEntity, Result.Joint, True);
    Result.SetOrigin(LZero);
  end
  else
  begin
    Result.SetOrigin(AOrigin);
    Result.SetAxis(AAxis);
  end;

  // never bind to world spawn
  if ABind and (AEntity.EntityNumber <> D3_ENTITYNUM_WORLD) then
    Result.Bind(AEntity, True);
  Result.Show;
end;

end.
