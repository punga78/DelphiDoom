{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the items of the story                    }
{                                                                              }
{  Port of Doom 3 (id Software): the CLASS_DECLARATION lines of game\Item.cpp. }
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
unit DelphiDoom.D3Game.Item.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local;

type
  /// <summary>The declaration of the items of the story and of the classes around the objectives</summary>
  TD3ItemClasses = class
  public
    /// <summary>
    ///   Declares <c>idPDAItem</c>, <c>idVideoCDItem</c>, <c>idObjective</c> (subclasses of <c>idItem</c>, declared by
    ///   <c>TD3Item.Declare</c>), <c>idItemRemover</c> and <c>idObjectiveComplete</c>. Call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Item,
  DelphiDoom.D3Game.Item.Pda, DelphiDoom.D3Game.Item.VideoCd, DelphiDoom.D3Game.Objective,
  DelphiDoom.D3Game.ItemRemover, DelphiDoom.D3Game.ObjectiveComplete;

const
  SItemClass = 'idItem';
  SPdaItemClass = 'idPDAItem';
  SVideoCdItemClass = 'idVideoCDItem';
  SObjectiveClass = 'idObjective';
  SItemRemoverClass = 'idItemRemover';
  SObjectiveCompleteClass = 'idObjectiveComplete';

class procedure TD3ItemClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  AClasses.Declare(SPdaItemClass, SItemClass,
    function: TD3Class
    begin
      Result := TD3PdaItem.Create(LGame, LGame, LRegistry);
    end, TD3Item.SpawnClass);
  AClasses.Declare(SVideoCdItemClass, SItemClass,
    function: TD3Class
    begin
      Result := TD3VideoCdItem.Create(LGame, LGame, LRegistry);
    end, TD3Item.SpawnClass);
  TD3Objective.DeclareEvents(AClasses.Declare(SObjectiveClass, SItemClass,
    function: TD3Class
    begin
      Result := TD3Objective.Create(LGame, LGame, LRegistry);
    end, TD3Objective.SpawnClass), AEvents);
  TD3ItemRemover.DeclareEvents(AClasses.Declare(SItemRemoverClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3ItemRemover.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3ObjectiveComplete.DeclareEvents(AClasses.Declare(SObjectiveCompleteClass, SItemRemoverClass,
    function: TD3Class
    begin
      Result := TD3ObjectiveComplete.Create(LGame, LGame);
    end, TD3ObjectiveComplete.SpawnClass), AEvents);
end;

end.
