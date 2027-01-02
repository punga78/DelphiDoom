{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of the actor classes      }
{                                                                              }
{  Port of Doom 3 (id Software): the CLASS_DECLARATION lines of idActor, idAI  }
{  and idAI_Vagary (game\Actor.cpp, ai\AI_events.cpp, ai\AI_Vagary.cpp).      }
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
unit DelphiDoom.D3Game.AI.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.Figures.Intf,
  DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>
  ///   Declares <c>idAFAttachment</c>, <c>idActor</c>, <c>idAI</c> and <c>idAI_Vagary</c>, which are not in
  ///   <c>TD3WorldClasses</c> (the numbers of the types of the golden files stay): call it after
  ///   <c>TD3AnimatedClasses.Declare</c> and before <c>TD3ClassSystem.Init</c>.
  /// </summary>
  TD3AIClasses = class sealed
  public
    /// <summary>The four classes with their events, spawn functions and factories</summary>
    /// <param name="AGravity">g_gravity; nil for the default value</param>
    /// <param name="AFigures">the declarations of the figures (<c>ragdoll</c>); nil: no actor has a ragdoll</param>
    /// <param name="ASmokeEmitter">the smoke of the game for the particles of the AIs; nil without it</param>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents; const AGame: TD3GameLocal;
      const ADefinitions: TDoomScriptEventRegistry; const AAnimation: ID3Animation;
      const AGravity: ID3GravityCVar = nil; const AFigures: ID3ArticulatedFigures = nil;
      const ASmokeEmitter: ID3SmokeEmitter = nil); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.AI.Events, DelphiDoom.D3Game.Actor.Events,
  DelphiDoom.D3Game.AI.MissileEvents, DelphiDoom.D3Game.AI.EnemyEvents, DelphiDoom.D3Game.EnemyList.Events,
  DelphiDoom.D3Game.AI.CombatEvents, DelphiDoom.D3Game.AI.MeleeEvents, DelphiDoom.D3Game.AI.CharacterEvents,
  DelphiDoom.D3Game.AI.CombatNodeEvents, DelphiDoom.D3Game.AI.TravelEvents, DelphiDoom.D3Game.AI.CoverEvents,
  DelphiDoom.D3Game.AI.BurnEvents, DelphiDoom.D3Game.AI.JumpEvents, DelphiDoom.D3Game.AI.VagaryEvents,
  DelphiDoom.D3Game.AI.FlyEvents;

const
  SGibbableClass = 'idAFEntity_Gibbable';
  SActorClass = 'idActor';
  SAnimatedEntityClass = 'idAnimatedEntity';
  SAttachmentClass = 'idAFAttachment';
  SAIClass = 'idAI';
  SVagaryClass = 'idAI_Vagary';

class procedure TD3AIClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const ADefinitions: TDoomScriptEventRegistry; const AAnimation: ID3Animation;
  const AGravity: ID3GravityCVar; const AFigures: ID3ArticulatedFigures; const ASmokeEmitter: ID3SmokeEmitter);
var
  LGame: TD3GameLocal;
  LAnimation: ID3Animation;
  LGravity: ID3GravityCVar;
  LFigures: ID3ArticulatedFigures;
  LSmokeEmitter: ID3SmokeEmitter;
  LType: TD3TypeInfo;
  LActorType: TD3TypeInfo;
  LCreateAI: TD3InstanceFactory;
begin
  LGame := AGame;
  LAnimation := AAnimation;
  LGravity := AGravity;
  LFigures := AFigures;
  LSmokeEmitter := ASmokeEmitter;
  AClasses.Declare(SAttachmentClass, SAnimatedEntityClass,
    function: TD3Class
    begin
      Result := TD3AFAttachment.Create(LGame, LGame, LAnimation);
    end, TD3Entity.SpawnClass);
  LActorType := AClasses.Declare(SActorClass, SGibbableClass,
    function: TD3Class
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor.Create(LGame, LGame, LAnimation);
      if Assigned(LFigures) then
        LActor.SetFigureServices(LFigures, LGravity);
      Result := LActor;
    end, TD3Actor.SpawnClass);
  TD3ActorEvents.Declare(LActorType, ADefinitions);
  TD3EnemyListEvents.Declare(LActorType, ADefinitions, AGame);
  LCreateAI :=
    function: TD3Class
    var
      LAI: TD3AI;
    begin
      LAI := TD3AI.Create(LGame, LGame, LAnimation, LGravity, LSmokeEmitter);
      if Assigned(LFigures) then
        LAI.SetFigureServices(LFigures, LGravity);
      Result := LAI;
    end;
  LType := AClasses.Declare(SAIClass, SActorClass, LCreateAI, TD3AI.SpawnClass);
  TD3AI.DeclareEvents(LType, AEvents);
  TD3AIEvents.Declare(LType, ADefinitions, AGame);
  TD3AIMissileEvents.Declare(LType, ADefinitions, AGame);
  TD3AIEnemyEvents.Declare(LType, ADefinitions, AGame);
  TD3AICombatEvents.Declare(LType, ADefinitions, AGame);
  TD3AIMeleeEvents.Declare(LType, ADefinitions, AGame);
  TD3AICharacterEvents.Declare(LType, ADefinitions, AGame);
  TD3AICombatNodeEvents.Declare(LType, ADefinitions, AGame);
  TD3AITravelEvents.Declare(LType, ADefinitions, AGame);
  TD3AICoverEvents.Declare(LType, ADefinitions, AGame);
  TD3AIBurnEvents.Declare(LType, ADefinitions, AGame);
  TD3AIJumpEvents.Declare(LType, ADefinitions, AGame);
  TD3AIFlyEvents.Declare(LType, ADefinitions, AGame);
  // the vagary has no member of its own: the spawn is the one of idAI, called once
  TD3AIVagaryEvents.Declare(AClasses.Declare(SVagaryClass, SAIClass, LCreateAI, TD3AI.SpawnClass), ADefinitions,
    AGame);
end;

end.
