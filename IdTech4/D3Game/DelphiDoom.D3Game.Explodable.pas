{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idExplodable                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idExplodable).        }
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
unit DelphiDoom.D3Game.Explodable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idExplodable (<c>func_explosion</c>): a hidden entity that explodes when activated: the radius damage of
  ///   <c>def_damage</c> if the key is there, the sound <c>snd_explode</c>, the model shown from the time of the
  ///   explosion, removed after two seconds, then its targets. No state of its own in the save (as the original).
  /// </summary>
  TD3Explodable = class(TD3Entity)
  strict private
    procedure EventExplode(const AActivator: TD3Entity);
  public
    /// <summary>idExplodable::Spawn: hidden</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idExplodable</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.RadiusDamage.Intf;

const
  SExplodableClass = 'idExplodable';
  SDefaultDamage: AnsiString = 'damage_explosion';
  // PostEventMS( &EV_Remove, 2000 )
  REMOVE_DELAY = 2000;
  // the default damagePower of idGameLocal::RadiusDamage
  DAMAGE_POWER = 1.0;

class procedure TD3Explodable.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SExplodableClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Explodable.Create(LGame, LGame);
    end, TD3Explodable.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Explodable(ATarget).EventExplode(TD3Explodable(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3Explodable.SpawnClass(const AInstance: TD3Class);
begin
  TD3Explodable(AInstance).Hide;
end;

procedure TD3Explodable.EventExplode(const AActivator: TD3Entity);
var
  LDamage: AnsiString;
  LRadiusDamage: ID3RadiusDamage;
  LLength: Integer;
begin
  // idDict::GetString with a default is true only when the key is there
  LRadiusDamage := Game.GetRadiusDamage;
  if SpawnArgs.GetString('def_damage', SDefaultDamage, LDamage) and Assigned(LRadiusDamage) then
    LRadiusDamage.RadiusDamage(GetPhysics.GetOrigin, AActivator, AActivator, Self, Self, LDamage, DAMAGE_POWER);

  StartSound('snd_explode', D3_SND_CHANNEL_ANY, 0, LLength);

  // Show() updates the visuals after the shader parms
  SetShaderParm(D3_SHADERPARM_RED, 1.0);
  SetShaderParm(D3_SHADERPARM_GREEN, 1.0);
  SetShaderParm(D3_SHADERPARM_BLUE, 1.0);
  SetShaderParm(D3_SHADERPARM_ALPHA, 1.0);
  SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -(Game.GetTime * D3_MS2SEC));
  // SHADERPARM_DIVERSITY
  SetShaderParm(D3_SHADERPARM_ACTIVE, 0.0);
  Show;

  PostEventMS(Game.GetEvents.Remove, REMOVE_DELAY);

  ActivateTargets(AActivator);
end;

end.
