{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the enemy lists of the actors             }
{                                                                              }
{  The behaviour of the two idLinkList members enemyList and enemyNode of      }
{  idActor (game\Actor.h, idlib\containers\LinkList.h: AddToEnd removes the    }
{  node first, Remove, ListHead, the order of Next) on references of the       }
{  world instead of pointers.                                                  }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EnemyLists;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Game.EnemyList.Intf;

type
  /// <summary>
  ///   The enemy lists of a game: for every target the enemies in the order they were added, and for every enemy the
  ///   list it is in (an enemy is in one list at most, as a node of idLinkList is)
  /// </summary>
  TD3EnemyLists = class(TInterfacedObject, ID3EnemyLists)
  strict private
    FHeads: TDictionary<Integer, Integer>;
    FLists: TObjectDictionary<Integer, TList<Integer>>;
  public
    /// <summary>No list</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idLinkList::AddToEnd of the node of the enemy into the list of the target</summary>
    procedure AddToEnd(const AEnemy, ATarget: Integer);
    /// <summary>idLinkList::Remove of the node of the enemy</summary>
    procedure Remove(const AEnemy: Integer);
    /// <summary>idLinkList::ListHead of the node of the enemy (0 when it is in no list)</summary>
    function ListHead(const AEnemy: Integer): Integer;
    /// <summary>The enemies of the target in their order</summary>
    function GetEnemies(const ATarget: Integer): TArray<Integer>;
    /// <summary>Every list empty</summary>
    procedure Clear;
  end;

implementation

constructor TD3EnemyLists.Create;
begin
  inherited Create;
  FHeads := TDictionary<Integer, Integer>.Create;
  FLists := TObjectDictionary<Integer, TList<Integer>>.Create([doOwnsValues]);
end;

destructor TD3EnemyLists.Destroy;
begin
  FLists.Free;
  FHeads.Free;
  inherited Destroy;
end;

procedure TD3EnemyLists.AddToEnd(const AEnemy, ATarget: Integer);
var
  LList: TList<Integer>;
begin
  if (AEnemy = 0) or (ATarget = 0) then
    Exit;
  Remove(AEnemy);
  if not FLists.TryGetValue(ATarget, LList) then
  begin
    LList := TList<Integer>.Create;
    FLists.Add(ATarget, LList);
  end;
  LList.Add(AEnemy);
  FHeads.Add(AEnemy, ATarget);
end;

procedure TD3EnemyLists.Remove(const AEnemy: Integer);
var
  LTarget: Integer;
  LList: TList<Integer>;
begin
  if not FHeads.TryGetValue(AEnemy, LTarget) then
    Exit;
  FHeads.Remove(AEnemy);
  if FLists.TryGetValue(LTarget, LList) then
  begin
    LList.Remove(AEnemy);
    if LList.Count = 0 then
      FLists.Remove(LTarget);
  end;
end;

function TD3EnemyLists.ListHead(const AEnemy: Integer): Integer;
begin
  if not FHeads.TryGetValue(AEnemy, Result) then
    Result := 0;
end;

function TD3EnemyLists.GetEnemies(const ATarget: Integer): TArray<Integer>;
var
  LList: TList<Integer>;
begin
  if FLists.TryGetValue(ATarget, LList) then
    Result := LList.ToArray
  else
    Result := nil;
end;

procedure TD3EnemyLists.Clear;
begin
  FLists.Clear;
  FHeads.Clear;
end;

end.
