{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom interface library - what a list asks of its combo box      }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomUi.ComboBoxLink;

{$I DelphiDoom.XcomUi.inc}

interface

type
  /// <summary>
  ///   The part of ComboBox that its TextList uses (the C++ gives the list a ComboBox *): choosing a row selects the
  ///   item and closes the list. The reference is not counted: the combo box owns the list
  /// </summary>
  IXcomComboBoxLink = interface
    /// <summary>Sets the index of the selected option.</summary>
    ['{A41D7E92-30C6-4B85-9F17-D2E8C06B35A1}']
    procedure SetSelected(ASelected: Integer);
    /// <summary>Opens or closes the popup list.</summary>
    procedure ToggleList;
  end;

implementation

end.
