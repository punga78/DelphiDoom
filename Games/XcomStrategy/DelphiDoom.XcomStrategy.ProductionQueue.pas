{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom strategy library - starting the productions that wait in   }
{  the queue of a base (a comfort that OpenXcom does not have, issue 213)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomStrategy.ProductionQueue;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomSave.BaseCapacity, DelphiDoom.XcomSave.Production, DelphiDoom.XcomSave.ProductionOrder,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomStrategy.ProductionStepper;

type
  /// <summary>
  ///   The first order of the queue of a base starts when it can: money, materials, a hangar for a craft, room in
  ///   the workshop for the item and at least one engineer free. It takes all the free engineers that fit. The
  ///   queue is strict: an order that cannot start keeps the following ones waiting
  /// </summary>
  TXcomProductionQueue = class
  strict private
    FStepper: TXcomProductionStepper;
    FCapacity: TXcomBaseCapacity;
    function EngineersFor(const AOrder: TXcomProductionOrder; const ABase: TXcomBase): Integer;
    function HasHangars(const AOrder: TXcomProductionOrder; const ABase: TXcomBase): Boolean;
  public
    /// <summary>A starter of queued productions</summary>
    /// <param name="ARuleset">The ruleset of the game (not owned)</param>
    constructor Create(const ARuleset: TXcomRuleset);
    /// <summary>Frees the helpers</summary>
    destructor Destroy; override;
    /// <summary>
    ///   Starts the first order of the queue, paying its first unit, and takes it out of the queue; nil when the
    ///   queue is empty or the order cannot start now
    /// </summary>
    function StartNext(const ABase: TXcomBase; const AGame: TXcomSavedGame): TXcomProduction;
  end;

implementation

const
  SCraftCategory = 'STR_CRAFT';

{ TXcomProductionQueue }

constructor TXcomProductionQueue.Create(const ARuleset: TXcomRuleset);
begin
  inherited Create;
  FStepper := TXcomProductionStepper.Create(ARuleset);
  FCapacity := TXcomBaseCapacity.Create(ARuleset);
end;

destructor TXcomProductionQueue.Destroy;
begin
  FCapacity.Free;
  FStepper.Free;
  inherited Destroy;
end;

function TXcomProductionQueue.EngineersFor(const AOrder: TXcomProductionOrder; const ABase: TXcomBase): Integer;
begin
  Result := Max(0, Min(ABase.Engineers, FCapacity.FreeWorkshops(ABase) - AOrder.Rules.RequiredSpace));
end;

function TXcomProductionQueue.HasHangars(const AOrder: TXcomProductionOrder; const ABase: TXcomBase): Boolean;
var
  LUnits: Integer;
begin
  if AOrder.Rules.Category <> SCraftCategory then
    Exit(True);
  // as the screen of a new production: a craft takes a hangar for each unit
  LUnits := Max(1, AOrder.Amount);
  Result := FCapacity.AvailableHangars(ABase) - FCapacity.UsedHangars(ABase) >= LUnits;
end;

function TXcomProductionQueue.StartNext(const ABase: TXcomBase; const AGame: TXcomSavedGame): TXcomProduction;
var
  LOrder: TXcomProductionOrder;
  LEngineers: Integer;
begin
  Result := nil;
  if ABase.ProductionQueue.Count = 0 then
    Exit;
  LOrder := ABase.ProductionQueue[0];
  LEngineers := EngineersFor(LOrder, ABase);
  if (LEngineers = 0) or not HasHangars(LOrder, ABase) then
    Exit;
  Result := TXcomProduction.Create(LOrder.Rules, LOrder.Amount);
  if not Result.HaveEnoughMoneyForOneMoreUnit(AGame.Funds) or
    not FStepper.HaveEnoughMaterialsForOneMoreUnit(Result, ABase) then
  begin
    FreeAndNil(Result);
    Exit;
  end;
  Result.InfiniteAmount := LOrder.InfiniteAmount;
  Result.SellItems := LOrder.SellItems;
  Result.AssignedEngineers := LEngineers;
  ABase.Engineers := ABase.Engineers - LEngineers;
  ABase.AddProduction(Result);
  FStepper.StartItem(Result, ABase, AGame);
  ABase.ProductionQueue.Delete(0);
end;

end.
