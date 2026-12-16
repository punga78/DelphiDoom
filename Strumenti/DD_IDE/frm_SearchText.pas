{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_SearchText                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_SearchText;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, DelphiDoom.Ide.SearchHistory;

type
  /// <summary>The "Find" dialog; its drop down list is kept by TIdeSearchHistory</summary>
  TTextSearchDialog = class(TForm)
    Label1: TLabel;
    cbSearchText: TComboBox;
    rgSearchDirection: TRadioGroup;
    gbSearchOptions: TGroupBox;
    cbSearchCaseSensitive: TCheckBox;
    cbSearchWholeWords: TCheckBox;
    cbSearchFromCursor: TCheckBox;
    cbSearchSelectedOnly: TCheckBox;
    btnOK: TButton;
    btnCancel: TButton;
    cbRegularExpression: TCheckBox;
    /// <summary>Remembers the search text in the history when the dialog is accepted</summary>
    procedure FormCloseQuery(Sender: TObject; var ACanClose: Boolean);
  private
    function GetSearchBackwards: boolean;
    function GetSearchCaseSensitive: boolean;
    function GetSearchFromCursor: boolean;
    function GetSearchInSelection: boolean;
    function GetSearchText: string;
    function GetSearchTextHistory: string;
    function GetSearchWholeWords: boolean;
    procedure SetSearchBackwards(AValue: boolean);
    procedure SetSearchCaseSensitive(AValue: boolean);
    procedure SetSearchFromCursor(AValue: boolean);
    procedure SetSearchInSelection(AValue: boolean);
    procedure SetSearchText(const AValue: string);
    procedure SetSearchTextHistory(const AValue: string);
    procedure SetSearchWholeWords(AValue: boolean);
    procedure SetSearchRegularExpression(const AValue: boolean);
    function GetSearchRegularExpression: boolean;
  public
    /// <summary>Tells whether to search backwards</summary>
    property SearchBackwards: boolean read GetSearchBackwards
      write SetSearchBackwards;
    /// <summary>Tells whether the case matters</summary>
    property SearchCaseSensitive: boolean read GetSearchCaseSensitive
      write SetSearchCaseSensitive;
    /// <summary>Tells whether to start from the cursor</summary>
    property SearchFromCursor: boolean read GetSearchFromCursor
      write SetSearchFromCursor;
    /// <summary>Tells whether to search only in the selection</summary>
    property SearchInSelectionOnly: boolean read GetSearchInSelection
      write SetSearchInSelection;
    /// <summary>The text to search for</summary>
    property SearchText: string read GetSearchText write SetSearchText;
    /// <summary>The history of the search texts, one per line</summary>
    property SearchTextHistory: string read GetSearchTextHistory
      write SetSearchTextHistory;
    /// <summary>Tells whether to match whole words only</summary>
    property SearchWholeWords: boolean read GetSearchWholeWords
      write SetSearchWholeWords;
    /// <summary>Tells whether the search text is a regular expression</summary>
    property SearchRegularExpression: boolean read GetSearchRegularExpression
      write SetSearchRegularExpression;
  end;

implementation

{$R *.DFM}

{ TTextSearchDialog }

//==============================================================================
//
// TTextSearchDialog.GetSearchBackwards
//
//==============================================================================
function TTextSearchDialog.GetSearchBackwards: boolean;
begin
  Result := rgSearchDirection.ItemIndex = 1;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchCaseSensitive
//
//==============================================================================
function TTextSearchDialog.GetSearchCaseSensitive: boolean;
begin
  Result := cbSearchCaseSensitive.Checked;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchFromCursor
//
//==============================================================================
function TTextSearchDialog.GetSearchFromCursor: boolean;
begin
  Result := cbSearchFromCursor.Checked;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchInSelection
//
//==============================================================================
function TTextSearchDialog.GetSearchInSelection: boolean;
begin
  Result := cbSearchSelectedOnly.Checked;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchRegularExpression
//
//==============================================================================
function TTextSearchDialog.GetSearchRegularExpression: boolean;
begin
  Result := cbRegularExpression.Checked;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchText
//
//==============================================================================
function TTextSearchDialog.GetSearchText: string;
begin
  Result := cbSearchText.Text;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchTextHistory
//
//==============================================================================
function TTextSearchDialog.GetSearchTextHistory: string;
var
  LHistory: TIdeSearchHistory;
begin
  LHistory := TIdeSearchHistory.Create;
  try
    LHistory.LoadFromText(cbSearchText.Items.Text);
    Result := LHistory.AsText;
  finally
    LHistory.Free;
  end;
end;

//==============================================================================
//
// TTextSearchDialog.GetSearchWholeWords
//
//==============================================================================
function TTextSearchDialog.GetSearchWholeWords: boolean;
begin
  Result := cbSearchWholeWords.Checked;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchBackwards
//
//==============================================================================
procedure TTextSearchDialog.SetSearchBackwards(AValue: boolean);
begin
  rgSearchDirection.ItemIndex := Ord(AValue);
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchCaseSensitive
//
//==============================================================================
procedure TTextSearchDialog.SetSearchCaseSensitive(AValue: boolean);
begin
  cbSearchCaseSensitive.Checked := AValue;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchFromCursor
//
//==============================================================================
procedure TTextSearchDialog.SetSearchFromCursor(AValue: boolean);
begin
  cbSearchFromCursor.Checked := AValue;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchInSelection
//
//==============================================================================
procedure TTextSearchDialog.SetSearchInSelection(AValue: boolean);
begin
  cbSearchSelectedOnly.Checked := AValue;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchText
//
//==============================================================================
procedure TTextSearchDialog.SetSearchText(const AValue: string);
begin
  cbSearchText.Text := AValue;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchTextHistory
//
//==============================================================================
procedure TTextSearchDialog.SetSearchTextHistory(const AValue: string);
begin
  cbSearchText.Items.Text := AValue;
end;

//==============================================================================
//
// TTextSearchDialog.SetSearchWholeWords
//
//==============================================================================
procedure TTextSearchDialog.SetSearchWholeWords(AValue: boolean);
begin
  cbSearchWholeWords.Checked := AValue;
end;

procedure TTextSearchDialog.SetSearchRegularExpression(
  const AValue: boolean);
begin
  cbRegularExpression.Checked := AValue;
end;

{ event handlers }

//==============================================================================
//
// TTextSearchDialog.FormCloseQuery
//
//==============================================================================
procedure TTextSearchDialog.FormCloseQuery(Sender: TObject;
  var ACanClose: Boolean);
var
  LS: string;
  LHistory: TIdeSearchHistory;
begin
  if ModalResult = mrOK then
  begin
    LS := cbSearchText.Text;
    if LS <> '' then
    begin
      // the text goes to the front of the list (once), then the box shows it again
      LHistory := TIdeSearchHistory.Create;
      try
        LHistory.LoadFromText(cbSearchText.Items.Text);
        LHistory.Remember(LS);
        cbSearchText.Items.Text := LHistory.AsText;
      finally
        LHistory.Free;
      end;
      cbSearchText.Text := LS;
    end;
  end;
end;

end.

