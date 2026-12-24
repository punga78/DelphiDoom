{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom debriefing library - the color of an     }
{  element of an interface against a copy of the code of the three screens     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomDebriefing.InterfaceColorsParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomEngine.Resources.Intf;

type
  [TestFixture]
  [Category('xcom-debriefing')]
  TTestXcomInterfaceColorsParity = class
  public
    [Test]
    procedure DovrebbeDareLoStessoColoreDelleTreeSchermate;
    [Test]
    procedure DovrebbeDareZeroSenzaInterfacciaOElemento;
  end;

implementation

uses
  DelphiDoom.XcomEngine.RuleInterface, DelphiDoom.XcomDebriefing.InterfaceColors,
  DelphiDoom.Tests.XcomEngine.World;

/// <summary>The body that DebriefingState, FollowUp and ManageAlienContainmentState had</summary>
function OldColor(const AResources: IXcomResources; const AInterface, AElement: string): Integer;
var
  LInterface: TXcomRuleInterface;
  LElement: TXcomInterfaceElement;
begin
  Result := 0;
  LInterface := AResources.GetInterface(AInterface);
  if Assigned(LInterface) and LInterface.TryGetElement(AElement, LElement) then
    Result := LElement.Color;
end;

function NewResources: IXcomResources;
var
  LResources: TFakeResources;
begin
  LResources := TFakeResources.Create;
  Result := LResources;
  LResources.AddInterface('debriefing',
    '{type: debriefing, elements: [{id: errorMessage, color: 244}, {id: errorPalette, color: 7}, {id: text}]}');
  LResources.AddInterface('manageContainment',
    '{type: manageContainment, elements: [{id: errorMessage, color: 15}]}');
end;

procedure TTestXcomInterfaceColorsParity.DovrebbeDareLoStessoColoreDelleTreeSchermate;
var
  LResources: IXcomResources;
  LInterface, LElement: string;
begin
  LResources := NewResources;
  for LInterface in ['debriefing', 'manageContainment', 'missing'] do
    for LElement in ['errorMessage', 'errorPalette', 'text', 'missing'] do
      Assert.AreEqual(OldColor(LResources, LInterface, LElement),
        TXcomInterfaceColors.ColorOf(LResources, LInterface, LElement), LInterface + '/' + LElement);
  Assert.AreEqual(244, TXcomInterfaceColors.ColorOf(LResources, 'debriefing', 'errorMessage'));
  Assert.AreEqual(XCOM_UNSET, TXcomInterfaceColors.ColorOf(LResources, 'debriefing', 'text'));
end;

procedure TTestXcomInterfaceColorsParity.DovrebbeDareZeroSenzaInterfacciaOElemento;
var
  LResources: IXcomResources;
begin
  LResources := NewResources;
  Assert.AreEqual(0, TXcomInterfaceColors.ColorOf(LResources, 'missing', 'errorMessage'));
  Assert.AreEqual(0, TXcomInterfaceColors.ColorOf(LResources, 'manageContainment', 'errorPalette'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomInterfaceColorsParity);

end.
