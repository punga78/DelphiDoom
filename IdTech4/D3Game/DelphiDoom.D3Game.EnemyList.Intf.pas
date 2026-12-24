{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the enemy lists of the actors (contract)  }
{                                                                              }
{  What idActor::enemyList and idActor::enemyNode (game\Actor.h) are for the   }
{  game: who has chosen an actor as its enemy, in the order they chose it.     }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EnemyList.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The enemy lists of the actors of a game. The original links the <c>enemyNode</c> of an AI into the
  ///   <c>enemyList</c> of the actor it attacks (an AI or the player); here the lists hold references of the world
  ///   (<c>idEntityPtr</c> values, 0 for none), so that an entity that is gone is simply not resolved any more, as the
  ///   original takes its node out when it is deleted. A game that does not support it (Supports on the game or on
  ///   the world of the senses) has no lists: every actor has no enemies.
  /// </summary>
  ID3EnemyLists = interface
    ['{3F8C2A61-7D94-4B1E-A5C0-E62D19B4F873}']
    /// <summary>
    ///   <c>enemyNode.AddToEnd( target->enemyList )</c>: the enemy goes at the end of the list of the target, out of
    ///   the list it was in (idLinkList::AddToEnd removes the node first)
    /// </summary>
    procedure AddToEnd(const AEnemy, ATarget: Integer);
    /// <summary><c>enemyNode.Remove()</c>: nothing if the enemy is in no list</summary>
    procedure Remove(const AEnemy: Integer);
    /// <summary><c>enemyNode.ListHead()</c>: the target whose list holds the enemy, 0 if none</summary>
    function ListHead(const AEnemy: Integer): Integer;
    /// <summary>The list of the target from <c>enemyList.Next()</c> on, empty if none</summary>
    function GetEnemies(const ATarget: Integer): TArray<Integer>;
    /// <summary>Every list empty (a new map)</summary>
    procedure Clear;
  end;

implementation

end.
