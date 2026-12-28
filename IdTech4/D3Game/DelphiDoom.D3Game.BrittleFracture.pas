{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBrittleFracture without the shards      }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.h, BrittleFracture.cpp   }
{  (Spawn, Break, IsBroken, Killed, Event_Activate, Event_Touch, the sound of  }
{  Shatter). Based on the Doom 3 GPL Source Code (id Software).                }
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
unit DelphiDoom.D3Game.BrittleFracture;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idBrittleFracture (<c>func_fracture</c>): a pane that takes damage (<c>health</c> 40, <c>bleed</c>); killed it
  ///   activates its targets and breaks (no more damage, contents <c>CONTENTS_RENDERMODEL | CONTENTS_TRIGGER</c>),
  ///   unless <c>disableFracture</c>, which <c>activate</c> clears (breaking a pane already dead); touched once broken
  ///   it shatters.
  /// </summary>
  /// <remarks>
  ///   Deviation: the shards are not ported (the windings of the render model cut by Fracture_r, a rigid body each,
  ///   their decals and their fall). The pane keeps the clip model of its map model with its contents; the first
  ///   touch after the break plays <c>snd_shatter</c>, makes the pane not solid and removes it after
  ///   SHARD_ALIVE_TIME, as if every shard had dropped at once. <c>fx</c> is not started (idEntityFx::StartFx is not
  ///   ported).
  /// </remarks>
  TD3BrittleFracture = class(TD3Entity)
  strict private
    FDisableFracture: Boolean;
    FShattered: Boolean;
    FMaxShardArea: Single;
    FShardMass: Single;
    procedure SpawnFracture;
    procedure Break;
    procedure Shatter;
    procedure EventActivate;
    procedure EventTouch(const AOther: TD3Entity);
  public
    /// <summary>idBrittleFracture::Spawn: the settings, the health and the damage</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idBrittleFracture::Save without the shards: disableFracture and whether it shattered</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idBrittleFracture::Restore without the shards; the contents of a broken pane again</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idBrittleFracture</c> (superclass <c>idEntity</c>) with <c>activate</c> and <c>&lt;touch&gt;</c>;
    ///   call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>idBrittleFracture::Killed: the targets and the break, unless the fracture is disabled</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>idBrittleFracture::IsBroken: it takes no more damage</summary>
    function IsBroken: Boolean;
    /// <summary>The first touch after the break shattered it</summary>
    property Shattered: Boolean read FShattered;
    /// <summary>disableFracture of the spawn, cleared by <c>activate</c></summary>
    property DisableFracture: Boolean read FDisableFracture;
    /// <summary>maxShardArea, clamped to 100..10000 as the spawn does</summary>
    property MaxShardArea: Single read FMaxShardArea;
    /// <summary>shardMass, clamped to 0.001..1000</summary>
    property ShardMass: Single read FShardMass;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SBrittleFractureClass = 'idBrittleFracture';
  // const int SHARD_ALIVE_TIME = 5000
  SHARD_ALIVE_TIME = 5000;

class procedure TD3BrittleFracture.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LType := AClasses.Declare(SBrittleFractureClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3BrittleFracture.Create(LGame, LGame);
    end, TD3BrittleFracture.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BrittleFracture(ATarget).EventActivate;
    end);
  LType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BrittleFracture(ATarget).EventTouch(TD3BrittleFracture(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3BrittleFracture.SpawnClass(const AInstance: TD3Class);
begin
  TD3BrittleFracture(AInstance).SpawnFracture;
end;

procedure TD3BrittleFracture.SpawnFracture;
begin
  // the size and the mass of the shards; the other settings (decal, radii, velocity scales, density, friction,
  // bouncyness, fx) are read only by the shards, which are not ported
  FMaxShardArea := TIdMath.ClampFloat(100, 10000, SpawnArgs.GetFloat('maxShardArea', '200'));
  FShardMass := TIdMath.ClampFloat(0.001, 1000.0, SpawnArgs.GetFloat('shardMass', '20'));

  FDisableFracture := SpawnArgs.GetBool('disableFracture', '0');
  ChangeHealth(SpawnArgs.GetInt('health', '40'));
  TakeDamage := True;

  // FIXME of the original: set "bleed" so idProjectile calls AddDamageEffect
  SpawnArgs.SetBool('bleed', True);
end;

function TD3BrittleFracture.IsBroken: Boolean;
begin
  Result := not TakeDamage;
end;

procedure TD3BrittleFracture.Break;
begin
  TakeDamage := False;
  GetPhysics.SetContents(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER);
end;

procedure TD3BrittleFracture.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
begin
  if not FDisableFracture then
  begin
    ActivateTargets(Self);
    Break;
  end;
end;

procedure TD3BrittleFracture.EventActivate;
begin
  FDisableFracture := False;
  if Health <= 0 then
    Break;
end;

procedure TD3BrittleFracture.EventTouch(const AOther: TD3Entity);
begin
  if not IsBroken or FShattered then
    Exit;
  Shatter;
end;

procedure TD3BrittleFracture.Shatter;
var
  LLength: Integer;
begin
  StartSound('snd_shatter', D3_SND_CHANNEL_ANY, 0, LLength);
  // every shard dropped: nothing left to touch, the entity goes when the last one would have faded
  FShattered := True;
  GetPhysics.SetContents(0);
  PostEventMS(Game.GetEvents.Remove, SHARD_ALIVE_TIME);
end;

class procedure TD3BrittleFracture.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LFracture: TD3BrittleFracture;
begin
  LFracture := TD3BrittleFracture(AInstance);
  ASave.WriteBool(LFracture.FDisableFracture);
  ASave.WriteBool(LFracture.FShattered);
end;

class procedure TD3BrittleFracture.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LFracture: TD3BrittleFracture;
begin
  LFracture := TD3BrittleFracture(AInstance);
  LFracture.FDisableFracture := ARestore.ReadBool;
  LFracture.FShattered := ARestore.ReadBool;
  if LFracture.FShattered then
    LFracture.GetPhysics.SetContents(0)
  else if LFracture.IsBroken then
    LFracture.GetPhysics.SetContents(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER);
end;

end.
