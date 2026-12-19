{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the screen with the summary of the      }
{  events of the geoscape, which OpenXcom does not have (issue 214)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventSummaryState;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Action, DelphiDoom.XcomEngine.State,
  DelphiDoom.XcomUi.Types, DelphiDoom.XcomUi.Window, DelphiDoom.XcomUi.Text, DelphiDoom.XcomUi.TextButton,
  DelphiDoom.XcomUi.TextList, DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>
  ///   The events of the period, the newest first: when, what and about what. It has the look of the list of the
  ///   transfers that arrived (interface "itemsArriving")
  /// </summary>
  TXcomEventSummaryState = class(TXcomState)
  strict private
    FWindow: TXcomWindow;
    FBtnOk: TXcomTextButton;
    FTxtTitle: TXcomText;
    FLstEvents: TXcomTextList;
    procedure OkClick(AAction: TXcomAction);
  public
    /// <summary>The window of the summary with a line for every event, or one that says there is none</summary>
    /// <param name="AEntries">The lines, in the order they are listed</param>
    constructor Create(AHost: TXcomStateHost; const AEntries: TArray<TXcomGeoEventEntry>);
    /// <summary>The list of the events</summary>
    property Events: TXcomTextList read FLstEvents;
  end;

implementation

uses
  DelphiDoom.XcomGeoscape.EventTitles;

const
  STitle = 'Events';
  SNoEvents = 'Nothing new';

constructor TXcomEventSummaryState.Create(AHost: TXcomStateHost; const AEntries: TArray<TXcomGeoEventEntry>);
var
  LEntry: TXcomGeoEventEntry;
begin
  inherited Create(AHost);
  ToggleScreen;
  FWindow := TXcomWindow.Create(Self, 320, 184, 0, 8, wpBoth);
  FBtnOk := TXcomTextButton.Create(142, 16, 89, 166);
  FTxtTitle := TXcomText.Create(310, 17, 5, 18);
  FLstEvents := TXcomTextList.Create(Host.Options, Host.Clock, 288, 120, 8, 42);
  SetInterface('itemsArriving');
  Add(FWindow, 'window', 'itemsArriving');
  Add(FBtnOk, 'button', 'itemsArriving');
  Add(FTxtTitle, 'text1', 'itemsArriving');
  Add(FLstEvents, 'text2', 'itemsArriving');
  CenterAllSurfaces;
  FWindow.SetBackground(Host.Resources.GetSurface('BACK13.SCR'));
  FBtnOk.SetText(Tr('STR_OK'));
  FBtnOk.OnMouseClick(OkClick);
  FBtnOk.OnKeyboardPress(OkClick, Host.Options.KeyOk);
  FBtnOk.OnKeyboardPress(OkClick, Host.Options.KeyCancel);
  FTxtTitle.SetBig;
  FTxtTitle.SetAlign(haCenter);
  FTxtTitle.SetText(STitle);
  FLstEvents.SetColumns([66, 92, 130]);
  FLstEvents.SetSelectable(True);
  FLstEvents.SetBackground(FWindow);
  FLstEvents.SetMargin(2);
  for LEntry in AEntries do
    FLstEvents.AddRow([LEntry.Stamp, TXcomGeoEventTitles.ShortName(LEntry.Kind), LEntry.Detail]);
  if Length(AEntries) = 0 then
    FLstEvents.AddRow(['', SNoEvents, '']);
end;

procedure TXcomEventSummaryState.OkClick(AAction: TXcomAction);
begin
  Host.PopState;
end;

end.
