{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom debriefing library - the color of an element of an         }
{  interface of the ruleset                                                    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomDebriefing.InterfaceColors;

{$I DelphiDoom.XcomDebriefing.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Resources.Intf;

type
  /// <summary>The colors that the screens of the debriefing read from the interfaces</summary>
  TXcomInterfaceColors = class
  public
    /// <summary>The color of AElement of the interface AInterface; 0 when either of them is not there</summary>
    class function ColorOf(const AResources: IXcomResources; const AInterface, AElement: string): Integer; static;
  end;

implementation

uses
  DelphiDoom.XcomEngine.RuleInterface;

class function TXcomInterfaceColors.ColorOf(const AResources: IXcomResources;
  const AInterface, AElement: string): Integer;
var
  LInterface: TXcomRuleInterface;
  LElement: TXcomInterfaceElement;
begin
  Result := 0;
  LInterface := AResources.GetInterface(AInterface);
  if Assigned(LInterface) and LInterface.TryGetElement(AElement, LElement) then
    Result := LElement.Color;
end;

end.
