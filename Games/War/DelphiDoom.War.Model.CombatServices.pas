{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the blows and the projectiles of the model        }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.CombatServices;

{$I DelphiDoom.War.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.Combat, DelphiDoom.War.Model.Combat.Intf,
  DelphiDoom.War.CombatServices.Intf,
  DelphiDoom.War.Model.NearUnits, DelphiDoom.War.Model.Projectiles, DelphiDoom.War.Model.Attacks;

type
  /// <summary>
  ///   IWarCombatServices: puts the blows, the projectiles and the grid of the units together, and does what comes after
  ///   the states in a tic (the grid, the steps of the actions, the projectiles). It owns its own TWarCombat
  /// </summary>
  TWarCombatServices = class(TInterfacedObject, IWarCombatServices)
  strict private
    FContext: TWarModelContext;
    FCombat: TWarCombat;
    FNear: TWarNearUnits;
    FProjectiles: TWarProjectiles;
    FAttacks: TWarAttacks;
  public
    /// <summary>Creates the combat services over the model context and the state machine.</summary>
    constructor Create(const AContext: TWarModelContext; const AMachine: TWarStateMachine);
    destructor Destroy; override;
    /// <summary>Applies a melee attack from the attacker slot to the target slot.</summary>
    procedure MeleeAttack(AAttackerSlot, ATargetSlot: Integer);
    /// <summary>Applies a ranged attack from the attacker slot to the target slot.</summary>
    procedure RangeAttack(AAttackerSlot, ATargetSlot: Integer);
    /// <summary>Creates a projectile of the given type from the source toward the target and returns its identifier.</summary>
    function CreateProjectile(AProjectileType: Integer; ASourceId, ATargetId: Word; const AOrigin,
      ATarget: TWarVec2): Integer;
    /// <summary>Rebuilds the near units data used to find units close to a tile.</summary>
    procedure BuildNearUnits;
    /// <summary>Advances all projectiles by one update.</summary>
    procedure UpdateProjectiles;
    /// <summary>Collects the slots of the units within the distance of the tile.</summary>
    procedure CollectNearUnits(const ATile: TWarVec2; ADistance: Integer; AResult: TList<Integer>);
    /// <summary>Deals random damage between the minimum and the minimum plus the random part to the unit in the slot.</summary>
    procedure TakeDamage(ASlot, AMinDamage, ARndDamage: Integer);
    /// <summary>Increases the hit points of the unit in the slot.</summary>
    procedure IncreaseHp(ASlot, AHp: Integer);
    /// <summary>Decreases the hit points of the unit in the slot.</summary>
    procedure DecreaseHp(ASlot, AHp: Integer);
    /// <summary>Decreases the mana of the unit in the slot and returns whether it had enough.</summary>
    function DecreaseMana(ASlot, AMana: Integer): Boolean;
    /// <summary>Applies a melee attack from the attacker slot to a wall piece.</summary>
    procedure MeleeWallAttack(AAttackerSlot, APieceIndex: Integer);
    /// <summary>Applies a ranged attack from the attacker slot to a wall piece.</summary>
    procedure RangeWallAttack(AAttackerSlot, AWallSlot, APieceIndex: Integer);
  end;

implementation

{ TWarCombatServices }

constructor TWarCombatServices.Create(const AContext: TWarModelContext; const AMachine: TWarStateMachine);
begin
  inherited Create;
  FContext := AContext;
  FCombat := TWarCombat.Create(AContext, AMachine);
  FNear := TWarNearUnits.Create(AContext, AMachine);
  // the avoidance between units reads the same grid, built once per tic after the states
  AContext.UnitGrid := FNear.Grid;
  FAttacks := TWarAttacks.Create(AContext, AMachine, FCombat);
  FProjectiles := TWarProjectiles.Create(AContext, AMachine, FCombat, FNear, FAttacks.Melee);
  FProjectiles.WallMelee := FAttacks.WallMelee;
  FAttacks.Projectiles := FProjectiles;
end;

destructor TWarCombatServices.Destroy;
begin
  FContext.UnitGrid := nil;
  FAttacks.Free;
  FProjectiles.Free;
  FNear.Free;
  FCombat.Free;
  inherited;
end;

procedure TWarCombatServices.MeleeAttack(AAttackerSlot, ATargetSlot: Integer);
begin
  FAttacks.Melee(AAttackerSlot, ATargetSlot);
end;

procedure TWarCombatServices.RangeAttack(AAttackerSlot, ATargetSlot: Integer);
begin
  FAttacks.Range(AAttackerSlot, ATargetSlot);
end;

function TWarCombatServices.CreateProjectile(AProjectileType: Integer; ASourceId, ATargetId: Word; const AOrigin,
  ATarget: TWarVec2): Integer;
begin
  Result := FProjectiles.Launch(AProjectileType, ASourceId, ATargetId, AOrigin, ATarget);
end;

procedure TWarCombatServices.BuildNearUnits;
begin
  FNear.Build;
end;

procedure TWarCombatServices.UpdateProjectiles;
begin
  FProjectiles.UpdateAll;
end;

procedure TWarCombatServices.CollectNearUnits(const ATile: TWarVec2; ADistance: Integer; AResult: TList<Integer>);
begin
  FNear.Collect(ATile, ADistance, AResult);
end;

procedure TWarCombatServices.TakeDamage(ASlot, AMinDamage, ARndDamage: Integer);
begin
  FCombat.TakeDamage(ASlot, AMinDamage, ARndDamage);
end;

procedure TWarCombatServices.IncreaseHp(ASlot, AHp: Integer);
begin
  FCombat.IncreaseHp(ASlot, AHp);
end;

procedure TWarCombatServices.DecreaseHp(ASlot, AHp: Integer);
begin
  FCombat.DecreaseHp(ASlot, AHp);
end;

function TWarCombatServices.DecreaseMana(ASlot, AMana: Integer): Boolean;
begin
  Result := FCombat.DecreaseMana(ASlot, AMana);
end;

procedure TWarCombatServices.MeleeWallAttack(AAttackerSlot, APieceIndex: Integer);
begin
  FAttacks.WallMelee(AAttackerSlot, APieceIndex);
end;

procedure TWarCombatServices.RangeWallAttack(AAttackerSlot, AWallSlot, APieceIndex: Integer);
begin
  FAttacks.WallRange(AAttackerSlot, AWallSlot, APieceIndex);
end;

end.
