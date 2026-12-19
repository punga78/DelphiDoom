{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom interface library - what a scrolling control asks a list   }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomUi.ScrollableList;

{$I DelphiDoom.XcomUi.inc}

interface

type
  /// <summary>
  ///   The part of TextList that ArrowButton and ScrollBar use (the C++ gives them a TextList *): a small contract
  ///   that breaks the dependency cycle between the list and its controls. The reference is not counted: the list
  ///   owns its controls, so the controls never outlive it
  /// </summary>
  IXcomScrollableList = interface
    /// <summary>Returns the total number of rows.</summary>
    ['{5E3A9C21-7B04-4D68-A1F2-3C9D80E46B57}']
    function GetRows: Integer;
    /// <summary>Returns the number of rows visible at once.</summary>
    function GetVisibleRows: Integer;
    /// <summary>Returns the index of the first visible row.</summary>
    function GetScroll: Integer;
    /// <summary>Scrolls to the given row.</summary>
    procedure ScrollTo(AScroll: Integer);
    /// <summary>Scrolls up by one row, or to the top.</summary>
    procedure ScrollUp(AToMax: Boolean; AByWheel: Boolean = False);
    /// <summary>Scrolls down by one row, or to the bottom.</summary>
    procedure ScrollDown(AToMax: Boolean; AByWheel: Boolean = False);
    /// <summary>The list belongs to a combo box (the track of the scroll bar and the selector change shade)</summary>
    function HasComboBox: Boolean;
  end;

implementation

end.
