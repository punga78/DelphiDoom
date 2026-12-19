{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the AI state of a unit kept as data  }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.RawUnitAI;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.Yaml.Intf, DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.UnitAI.Intf;

type
  /// <summary>
  ///   Until AIModule is ported, the "AI" node of a saved unit is kept as it was read and written back as it
  ///   is (the C++ loads it into an AIModule and saves that: the two agree on a file that the C++ wrote)
  /// </summary>
  TXcomRawUnitAI = class(TInterfacedObject, IXcomUnitAI)
  strict private
    FNode: IYamlNode;
  public
    /// <summary>Creates the AI holding the raw YAML node of the saved AI.</summary>
    constructor Create(const ANode: IYamlNode);
    /// <summary>Returns the raw YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Resets the AI.</summary>
    procedure Reset;
    /// <summary>Frees the patrol target.</summary>
    procedure FreePatrolTarget;
  end;

implementation

constructor TXcomRawUnitAI.Create(const ANode: IYamlNode);
begin
  inherited Create;
  FNode := ANode;
end;

function TXcomRawUnitAI.Save: IYamlNode;
begin
  Result := FNode;
end;

procedure TXcomRawUnitAI.Reset;
begin
  // nothing to reset: the data are not interpreted
end;

procedure TXcomRawUnitAI.FreePatrolTarget;
begin
  // the patrol node is not tracked
end;

end.
