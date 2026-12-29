{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of a corpse that burns away    }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (idAI::Event_PreBurn,   }
{  Event_Burn, Event_ClearBurn).                                               }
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
unit DelphiDoom.D3Game.AI.BurnEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   What the scripts do to a dead monster before they remove it: <c>preBurn</c> (it casts no shadow any more),
  ///   <c>burn</c> (the shader parameter with which its materials dissolve, from now) and <c>clearBurn</c> (as
  ///   before, for one that is resurrected). The smoke of <c>burn</c> (<c>SpawnParticles</c> of
  ///   <c>smoke_burnParticleSystem</c>, on the joints of the AI) is not ported.
  /// </summary>
  TD3AIBurnEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI;

const
  SHADERPARM_TIME_OF_DEATH = 7;
  SNoShadowsKey = 'noshadows';

class procedure TD3AIBurnEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('preBurn'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // for now this just turns shadows off
      TD3AI(ATarget).NoShadow := True;
    end);
  AType.AddEvent(ARegistry.Define('burn'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).SetShaderParm(SHADERPARM_TIME_OF_DEATH, LGame.Time * D3_MS2SEC);
    end);
  AType.AddEvent(ARegistry.Define('clearBurn'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).NoShadow := TD3AI(ATarget).SpawnArgs.GetBool(SNoShadowsKey);
      TD3AI(ATarget).SetShaderParm(SHADERPARM_TIME_OF_DEATH, 0);
    end);
end;

end.
