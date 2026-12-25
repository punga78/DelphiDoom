{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncSmoke                               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncSmoke).          }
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
unit DelphiDoom.D3Game.FuncSmoke;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Particle.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idFuncSmoke (<c>func_smoke</c>): emits the particles of <c>smoke</c> into gameLocal.smokeParticles while it
  ///   updates its particles (from the spawn unless <c>start_off</c>), starting the system again when it ends; the
  ///   first <c>activate</c> after the spawn with <c>start_off</c> starts it, an <c>activate</c> while it emits lets
  ///   the system end. It is not solid. Each think that emits draws one number of the game, also without the smoke
  ///   of the game (the number is part of the sequence).
  /// </summary>
  TD3FuncSmoke = class(TD3Entity)
  strict private
    FSmokeEmitter: ID3SmokeEmitter;
    FSmokeName: AnsiString;
    FSmoke: IDeclParticle;
    FSmokeTime: Integer;
    FRestart: Boolean;
    procedure SpawnSmoke;
    procedure FindSmoke;
    procedure EventActivate;
  public
    /// <summary>The smoke of the game and the particle declarations may be nil: then no particle is emitted</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ASmokeEmitter: ID3SmokeEmitter);
    /// <summary>idFuncSmoke::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idFuncSmoke::Think: nothing while dormant, with no smoke or with the time -1</summary>
    procedure Think; override;
    /// <summary>idFuncSmoke::Save: the time of the system, the particle (by name) and the restart</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idFuncSmoke::Restore: the particle is looked up again by its name</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idFuncSmoke</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>. <c>ASmokeEmitter</c> may be nil.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal; const ASmokeEmitter: ID3SmokeEmitter); static;
    /// <summary>The start time of the particle system, 0 when it is off</summary>
    property SmokeTime: Integer read FSmokeTime;
    /// <summary>Whether the system starts again when it ends</summary>
    property Restart: Boolean read FRestart;
    /// <summary>The name of the particle declaration of <c>smoke</c>, empty for none</summary>
    property SmokeName: AnsiString read FSmokeName;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SFuncSmokeClass = 'idFuncSmoke';

constructor TD3FuncSmoke.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ASmokeEmitter: ID3SmokeEmitter);
begin
  inherited Create(AWorld, AEventCanceller);
  FSmokeEmitter := ASmokeEmitter;
end;

class procedure TD3FuncSmoke.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const ASmokeEmitter: ID3SmokeEmitter);
var
  LGame: TD3GameLocal;
  LSmokeEmitter: ID3SmokeEmitter;
begin
  LGame := AGame;
  LSmokeEmitter := ASmokeEmitter;
  AClasses.Declare(SFuncSmokeClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3FuncSmoke.Create(LGame, LGame, LSmokeEmitter);
    end, TD3FuncSmoke.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncSmoke(ATarget).EventActivate;
    end);
end;

class procedure TD3FuncSmoke.SpawnClass(const AInstance: TD3Class);
begin
  TD3FuncSmoke(AInstance).SpawnSmoke;
end;

// declManager->FindType( DECL_PARTICLE, smokeName ), NULL for an empty name
procedure TD3FuncSmoke.FindSmoke;
begin
  FSmoke := nil;
  if (Length(FSmokeName) > 0) and Assigned(FSmokeEmitter) then
    FSmoke := FSmokeEmitter.FindSmoke(FSmokeName);
end;

procedure TD3FuncSmoke.SpawnSmoke;
begin
  FSmokeName := SpawnArgs.GetString('smoke');
  FindSmoke;
  if SpawnArgs.GetBool('start_off') then
  begin
    FSmokeTime := 0;
    FRestart := False;
  end
  // the original asks for a declaration: without the smoke of the game a name is enough
  else if Assigned(FSmoke) or ((Length(FSmokeName) > 0) and not Assigned(FSmokeEmitter)) then
  begin
    FSmokeTime := Game.GetTime;
    BecomeActive(D3_TH_UPDATEPARTICLES);
    FRestart := True;
  end;
  GetPhysics.SetContents(0);
end;

procedure TD3FuncSmoke.EventActivate;
begin
  if (ThinkFlags and D3_TH_UPDATEPARTICLES) <> 0 then
  begin
    FRestart := False;
    Exit;
  end;
  BecomeActive(D3_TH_UPDATEPARTICLES);
  FRestart := True;
  FSmokeTime := Game.GetTime;
end;

procedure TD3FuncSmoke.Think;
var
  LDiversity: Single;
  LEmitting: Boolean;
begin
  // if we are completely closed off from the player, don't do anything at all
  if CheckDormant or (Length(FSmokeName) = 0) or (FSmokeTime = -1) then
    Exit;
  if Assigned(FSmokeEmitter) and not Assigned(FSmoke) then
    Exit;
  if ((ThinkFlags and D3_TH_UPDATEPARTICLES) <> 0) and not IsHidden then
  begin
    LDiversity := Game.CRandomFloat;
    LEmitting := True;
    if Assigned(FSmokeEmitter) then
      LEmitting := FSmokeEmitter.EmitSmoke(FSmoke, FSmokeTime, LDiversity, GetPhysics.GetOrigin, GetPhysics.GetAxis);
    if not LEmitting then
    begin
      if FRestart then
        FSmokeTime := Game.GetTime
      else
      begin
        FSmokeTime := 0;
        BecomeInactive(D3_TH_UPDATEPARTICLES);
      end;
    end;
  end;
end;

class procedure TD3FuncSmoke.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LSmoke: TD3FuncSmoke;
begin
  LSmoke := TD3FuncSmoke(AInstance);
  ASave.WriteInt(LSmoke.FSmokeTime);
  // savefile->WriteParticle( smoke ): the name of the declaration, empty for none
  if Assigned(LSmoke.FSmoke) or not Assigned(LSmoke.FSmokeEmitter) then
    ASave.WriteString(LSmoke.FSmokeName)
  else
    ASave.WriteString('');
  ASave.WriteBool(LSmoke.FRestart);
end;

class procedure TD3FuncSmoke.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LSmoke: TD3FuncSmoke;
begin
  LSmoke := TD3FuncSmoke(AInstance);
  LSmoke.FSmokeTime := ARestore.ReadInt;
  LSmoke.FSmokeName := ARestore.ReadString;
  LSmoke.FindSmoke;
  LSmoke.FRestart := ARestore.ReadBool;
end;

end.
