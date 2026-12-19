{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the rules a saved game asks of Mod    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.ItemRule.Intf;

{$I DelphiDoom.XcomSave.inc}

interface

type
  /// <summary>RuleItem as the saved game uses it to name an item: its type</summary>
  IXcomItemRule = interface
    /// <summary>Returns the type of the item.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000003}']
    function ItemType: string;
  end;

implementation

end.
