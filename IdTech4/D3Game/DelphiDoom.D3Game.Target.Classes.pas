{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the CLASS_DECLARATION lines of the targets  }
{                                                                              }
{  Declares in a class system idTarget and the subclasses of game\Target.cpp   }
{  that are ported.                                                            }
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
unit DelphiDoom.D3Game.Target.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local;

type
  /// <summary>The declaration of the target classes</summary>
  TD3TargetClasses = class
  public
    /// <summary>
    ///   Declares <c>idTarget</c> and its ported subclasses. They are not in <c>TD3WorldClasses</c>, so that the
    ///   numbers of the types of the golden files stay: call it after that and before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Target,
  DelphiDoom.D3Game.Target.Remove, DelphiDoom.D3Game.Target.Show, DelphiDoom.D3Game.Target.Damage,
  DelphiDoom.D3Game.Target.SetShaderParm, DelphiDoom.D3Game.Target.SetShaderTime,
  DelphiDoom.D3Game.Target.FadeEntity, DelphiDoom.D3Game.Target.SessionCommand,
  DelphiDoom.D3Game.Target.EndLevel, DelphiDoom.D3Game.Target.LightFadeIn, DelphiDoom.D3Game.Target.LightFadeOut,
  DelphiDoom.D3Game.Target.Tip, DelphiDoom.D3Game.Target.GiveEmail, DelphiDoom.D3Game.Target.GiveSecurity,
  DelphiDoom.D3Game.Target.SetPrimaryObjective, DelphiDoom.D3Game.Target.CallObjectFunction;

const
  STargetClass = 'idTarget';

class procedure TD3TargetClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
begin
  AClasses.Declare(STargetClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Target.Create(AGame, AGame);
    end, TD3Entity.SpawnClass);

  TD3TargetRemove.DeclareEvents(AClasses.Declare('idTarget_Remove', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetRemove.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetShow.DeclareEvents(AClasses.Declare('idTarget_Show', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetShow.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetDamage.DeclareEvents(AClasses.Declare('idTarget_Damage', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetDamage.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetSetShaderParm.DeclareEvents(AClasses.Declare('idTarget_SetShaderParm', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSetShaderParm.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetSetShaderTime.DeclareEvents(AClasses.Declare('idTarget_SetShaderTime', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSetShaderTime.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetFadeEntity.DeclareEvents(AClasses.Declare('idTarget_FadeEntity', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetFadeEntity.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetSessionCommand.DeclareEvents(AClasses.Declare('idTarget_SessionCommand', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSessionCommand.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetEndLevel.DeclareEvents(AClasses.Declare('idTarget_EndLevel', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetEndLevel.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetLightFadeIn.DeclareEvents(AClasses.Declare('idTarget_LightFadeIn', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetLightFadeIn.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetLightFadeOut.DeclareEvents(AClasses.Declare('idTarget_LightFadeOut', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetLightFadeOut.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetTip.DeclareEvents(AClasses.Declare('idTarget_Tip', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetTip.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetGiveEmail.DeclareEvents(AClasses.Declare('idTarget_GiveEmail', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetGiveEmail.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetGiveSecurity.DeclareEvents(AClasses.Declare('idTarget_GiveSecurity', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetGiveSecurity.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetSetPrimaryObjective.DeclareEvents(AClasses.Declare('idTarget_SetPrimaryObjective', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSetPrimaryObjective.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetCallObjectFunction.DeclareEvents(AClasses.Declare('idTarget_CallObjectFunction', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetCallObjectFunction.Create(AGame, AGame);
    end, TD3Entity.SpawnClass), AEvents);
end;

end.
