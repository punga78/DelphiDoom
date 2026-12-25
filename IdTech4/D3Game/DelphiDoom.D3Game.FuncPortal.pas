{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncPortal                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncPortal).         }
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
unit DelphiDoom.D3Game.FuncPortal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idFuncPortal (<c>func_portal</c>): the area portal that touches its bounds grown by 32 units is closed
  ///   (<c>start_on</c>) or open from the spawn, and each <c>activate</c> switches it. Nothing without a portal (or
  ///   without a render world: the portal is then 0).
  /// </summary>
  TD3FuncPortal = class(TD3Entity)
  strict private
    FPortal: Integer;
    FState: Boolean;
    procedure SpawnPortal;
    procedure ApplyState;
    procedure EventActivate;
  public
    /// <summary>idFuncPortal::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idFuncPortal::Save: the portal and its state</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idFuncPortal::Restore: the portal and its state, given again to the render world</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idFuncPortal</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>The handle of the portal, 0 for none</summary>
    property Portal: Integer read FPortal;
    /// <summary>True when the portal is closed (PS_BLOCK_ALL)</summary>
    property State: Boolean read FState;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Portals.Intf, DelphiDoom.D3Render.Types;

const
  SFuncPortalClass = 'idFuncPortal';
  // GetAbsBounds().Expand( 32.0f )
  PORTAL_BOUNDS_EXPANSION = 32.0;

class procedure TD3FuncPortal.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SFuncPortalClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3FuncPortal.Create(LGame, LGame);
    end, TD3FuncPortal.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncPortal(ATarget).EventActivate;
    end);
end;

class procedure TD3FuncPortal.SpawnClass(const AInstance: TD3Class);
begin
  TD3FuncPortal(AInstance).SpawnPortal;
end;

procedure TD3FuncPortal.SpawnPortal;
var
  LPortals: ID3GamePortals;
  LExpansion: TIdVec3;
begin
  FPortal := 0;
  FState := False;
  if not Assigned(Game) or not Supports(Game, ID3GamePortals, LPortals) then
    Exit;
  LExpansion := TIdVec3.Create(PORTAL_BOUNDS_EXPANSION, PORTAL_BOUNDS_EXPANSION, PORTAL_BOUNDS_EXPANSION);
  FPortal := LPortals.FindPortal(GetPhysics.GetAbsBoundsMin - LExpansion, GetPhysics.GetAbsBoundsMax + LExpansion);
  if FPortal > 0 then
  begin
    FState := SpawnArgs.GetBool('start_on');
    ApplyState;
  end;
end;

// gameLocal.SetPortalState( portal, state ? PS_BLOCK_ALL : PS_BLOCK_NONE )
procedure TD3FuncPortal.ApplyState;
var
  LPortals: ID3GamePortals;
begin
  if not Assigned(Game) or not Supports(Game, ID3GamePortals, LPortals) then
    Exit;
  if FState then
    LPortals.SetPortalState(FPortal, D3_PS_BLOCK_ALL)
  else
    LPortals.SetPortalState(FPortal, D3_PS_BLOCK_NONE);
end;

procedure TD3FuncPortal.EventActivate;
begin
  if FPortal > 0 then
  begin
    FState := not FState;
    ApplyState;
  end;
end;

class procedure TD3FuncPortal.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LPortal: TD3FuncPortal;
begin
  LPortal := TD3FuncPortal(AInstance);
  ASave.WriteInt(LPortal.FPortal);
  ASave.WriteBool(LPortal.FState);
end;

class procedure TD3FuncPortal.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LPortal: TD3FuncPortal;
begin
  LPortal := TD3FuncPortal(AInstance);
  LPortal.FPortal := ARestore.ReadInt;
  LPortal.FState := ARestore.ReadBool;
  // as the original, also for the portal 0 (SetPortalState does nothing for it)
  LPortal.ApplyState;
end;

end.
