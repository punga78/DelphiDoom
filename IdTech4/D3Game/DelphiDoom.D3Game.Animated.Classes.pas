{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of the animated classes   }
{                                                                              }
{  Port of Doom 3 (id Software): the CLASS_DECLARATION lines of                }
{  idAnimatedEntity, idAFEntity_Base, idAFEntity_Gibbable, idAFEntity_Generic }
{  and idAnimated (game\Entity.cpp, AFEntity.cpp, Misc.cpp).                   }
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
unit DelphiDoom.D3Game.Animated.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.Figures.Intf,
  DelphiDoom.D3Game.GravityCVar.Intf;

type
  /// <summary>
  ///   Declares the animated classes, which are not in <c>TD3WorldClasses</c> (the numbers of the types of the golden
  ///   files stay): call it before <c>TD3ClassSystem.Init</c>.
  /// </summary>
  TD3AnimatedClasses = class sealed
  public
    /// <summary>
    ///   The five classes with their events, spawn functions and factories. <c>AFigures</c> and <c>AGravity</c> are for
    ///   <c>idAFEntity_Generic</c>: without the figures it stays still (a nil gravity is the default one).
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ADefinitions: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AAnimation: ID3Animation;
      const AFigures: ID3ArticulatedFigures; const AGravity: ID3GravityCVar); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.AFEntity.Base, DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.AFEntity.Generic,
  DelphiDoom.D3Game.Animated, DelphiDoom.D3Game.Animated.Missiles;

const
  SAnimatedEntityClass = 'idAnimatedEntity';
  SBaseClass = 'idAFEntity_Base';
  SGibbableClass = 'idAFEntity_Gibbable';
  SGenericClass = 'idAFEntity_Generic';
  SAnimatedClass = 'idAnimated';

class procedure TD3AnimatedClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ADefinitions: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AAnimation: ID3Animation;
  const AFigures: ID3ArticulatedFigures; const AGravity: ID3GravityCVar);
var
  LGame: TD3GameLocal;
  LAnimation: ID3Animation;
  LFigures: ID3ArticulatedFigures;
  LGravity: ID3GravityCVar;
  LAnimatedType: TD3TypeInfo;
begin
  LGame := AGame;
  LAnimation := AAnimation;
  LFigures := AFigures;
  LGravity := AGravity;
  TD3AnimatedEntity.DeclareEvents(AClasses.Declare(SAnimatedEntityClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3AnimatedEntity.Create(LGame, LGame, LAnimation);
    end, TD3Entity.SpawnClass), ADefinitions);
  // a class with no spawn of its own gives the one above it, which is then not run twice
  AClasses.Declare(SBaseClass, SAnimatedEntityClass,
    function: TD3Class
    begin
      Result := TD3AFEntityBase.Create(LGame, LGame, LAnimation);
    end, TD3AFEntityBase.SpawnClass);
  // no spawn of its own: the one of idAFEntity_Base, which is then not run twice
  TD3AFEntityGibbable.DeclareEvents(AClasses.Declare(SGibbableClass, SBaseClass,
    function: TD3Class
    begin
      Result := TD3AFEntityGibbable.Create(LGame, LGame, LAnimation);
    end, TD3AFEntityBase.SpawnClass), ADefinitions);
  TD3AFEntityGeneric.DeclareEvents(AClasses.Declare(SGenericClass, SGibbableClass,
    function: TD3Class
    var
      LEntity: TD3AFEntityGeneric;
    begin
      LEntity := TD3AFEntityGeneric.Create(LGame, LGame, LAnimation);
      LEntity.SetFigureServices(LFigures, LGravity);
      Result := LEntity;
    end, TD3AFEntityGeneric.SpawnClass), AEvents);
  LAnimatedType := AClasses.Declare(SAnimatedClass, SGibbableClass,
    function: TD3Class
    var
      LAnimated: TD3Animated;
    begin
      LAnimated := TD3Animated.Create(LGame, LGame, LAnimation);
      LAnimated.SetFigureServices(LFigures, LGravity);
      Result := LAnimated;
    end, TD3Animated.SpawnClass);
  TD3Animated.DeclareEvents(LAnimatedType, AEvents, ADefinitions);
  TD3AnimatedMissiles.Declare(LAnimatedType, ADefinitions, AGame);
end;

end.
