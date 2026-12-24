{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - a group that describes itself with a procedure    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.CallbackGroup;

interface

uses
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf;

type
  /// <summary>A procedure that writes the functions of a unit of script</summary>
  TScriptDescribeProcedure = reference to procedure(const ATable: IScriptFunctionTable);

  /// <summary>
  ///   The unit of script of a group that is not yet a class (PS_GAME, PS_OVERLAY): its functions
  ///   are written by a procedure
  /// </summary>
  TScriptCallbackGroup = class(TInterfacedObject, IScriptFunctionGroup)
  strict private
    FUnitName: string;
    FDescribe: TScriptDescribeProcedure;
  public
    /// <summary>
    ///   Creates the group of the unit AUnitName; ADescribe is called to write its functions when the group is described.
    /// </summary>
    /// <exception cref="EArgumentNilException">If the procedure is nil</exception>
    constructor Create(const AUnitName: string; const ADescribe: TScriptDescribeProcedure);
    /// <summary>
    /// Gives the name of the script unit this group stands for.
    /// </summary>
    /// <returns>The unit name passed to the constructor.</returns>
    function UnitName: string;
    /// <summary>
    /// Runs the callback so that it writes the functions of the unit into the table.
    /// </summary>
    /// <param name="ATable">Table that receives the declarations and code addresses.</param>
    procedure Describe(const ATable: IScriptFunctionTable);
  end;

implementation

uses
  System.SysUtils;

{ TScriptCallbackGroup }

constructor TScriptCallbackGroup.Create(const AUnitName: string;
  const ADescribe: TScriptDescribeProcedure);
begin
  inherited Create;
  if not Assigned(ADescribe) then
    raise EArgumentNilException.Create('ADescribe');
  FUnitName := AUnitName;
  FDescribe := ADescribe;
end;

function TScriptCallbackGroup.UnitName: string;
begin
  Result := FUnitName;
end;

procedure TScriptCallbackGroup.Describe(const ATable: IScriptFunctionTable);
begin
  FDescribe(ATable);
end;

end.
