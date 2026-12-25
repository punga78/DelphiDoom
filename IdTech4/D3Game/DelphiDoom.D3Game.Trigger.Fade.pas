{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTrigger_Fade                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Trigger.cpp (idTrigger_Fade, the class   }
{  of trigger_fade). It fades the view of the local player and then activates  }
{  its targets.                                                                }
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
unit DelphiDoom.D3Game.Trigger.Fade;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Trigger;

type
  /// <summary>
  ///   idTrigger_Fade: <c>activate</c> fades the view of the local player to <c>fadeColor</c> in <c>fadeTime</c>
  ///   seconds and activates the targets when the fade ends; without a local player it does nothing
  /// </summary>
  TD3TriggerFade = class(TD3Trigger)
  strict private
    procedure EventTrigger(const AActivator: TD3Entity);
  public
    /// <summary>Registers the Activate handler of the class in its event table.</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.Player;

const
  SFadeColorKey = 'fadeColor';
  SDefaultFadeColor = '0, 0, 0, 1';
  SFadeTimeKey = 'fadeTime';
  SDefaultFadeTime = '0.5';

class procedure TD3TriggerFade.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TriggerFade(ATarget).EventTrigger(TD3TriggerFade(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

procedure TD3TriggerFade.EventTrigger(const AActivator: TD3Entity);
var
  LFadeColor: TIdVec4;
  LFadeTime: Integer;
  LPlayer: TD3Entity;
begin
  if not Assigned(Game) then
    Exit;
  LPlayer := Game.GetLocalPlayer;
  if not (LPlayer is TD3Player) then
    Exit;
  LFadeColor := SpawnArgs.GetVec4(SFadeColorKey, SDefaultFadeColor);
  LFadeTime := TDoomScriptConvert.SecToMs(SpawnArgs.GetFloat(SFadeTimeKey, SDefaultFadeTime));
  TD3Player(LPlayer).FadeView(LFadeColor, LFadeTime);
  PostEventMS(Game.GetEvents.ActivateTargets, LFadeTime, [EntityArg(AActivator)]);
end;

end.
