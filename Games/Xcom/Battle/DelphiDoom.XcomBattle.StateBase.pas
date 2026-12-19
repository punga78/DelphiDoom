{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the common part of the steps of the  }
{  battle that carry an action (BattleState) Derived from OpenXcom (the        }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.StateBase;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomBattle.Action, DelphiDoom.XcomBattle.State.Intf, DelphiDoom.XcomBattle.Game.Intf;

type
  /// <summary>
  ///   A step with the game it belongs to and its own copy of the action (the C++ BattleState holds a
  ///   BattleAction by value): the base of the steps that spend time units or move a unit
  /// </summary>
  TXcomBattleStateBase = class(TInterfacedObject, IXcomBattleState)
  strict private
    FAction: TXcomBattleAction;
  strict protected
    FGame: IXcomBattlescapeGame;
    property ActionData: TXcomBattleAction read FAction;
  public
    /// <param name="AAction">The action to copy; nil starts an empty one</param>
    /// <summary>Creates the state for the game and the action.</summary>
    constructor Create(const AGame: IXcomBattlescapeGame; const AAction: TXcomBattleAction = nil);
    destructor Destroy; override;
    /// <summary>Starts the state; implemented by the descendants.</summary>
    procedure Init; virtual; abstract;
    /// <summary>Advances the state; implemented by the descendants.</summary>
    procedure Think; virtual; abstract;
    /// <summary>Cancels the state; does nothing by default.</summary>
    procedure Cancel; virtual;
    /// <summary>Ends the state; does nothing by default.</summary>
    procedure Deinit; virtual;
    /// <summary>Returns the name of the state; implemented by the descendants.</summary>
    function StateName: string; virtual; abstract;
    /// <summary>Returns the action of the state.</summary>
    function Action: TXcomBattleAction;
  end;

implementation

constructor TXcomBattleStateBase.Create(const AGame: IXcomBattlescapeGame; const AAction: TXcomBattleAction);
begin
  inherited Create;
  FGame := AGame;
  FAction := TXcomBattleAction.Create;
  if Assigned(AAction) then
    FAction.Assign(AAction);
end;

destructor TXcomBattleStateBase.Destroy;
begin
  FAction.Free;
  inherited Destroy;
end;

procedure TXcomBattleStateBase.Cancel;
begin
end;

procedure TXcomBattleStateBase.Deinit;
begin
end;

function TXcomBattleStateBase.Action: TXcomBattleAction;
begin
  Result := FAction;
end;

end.
