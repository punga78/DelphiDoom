{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_ReplaceText                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_ReplaceText;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, frm_SearchText, DelphiDoom.Ide.SearchHistory;

type
  TTextReplaceDialog = class(TTextSearchDialog)
    Label2: TLabel;
    cbReplaceText: TComboBox;
    /// <summary>Remembers the search and replace texts in the histories when the dialog is accepted</summary>
    procedure FormCloseQuery(Sender: TObject; var ACanClose: Boolean);
  private
    function GetReplaceText: string;
    function GetReplaceTextHistory: string;
    procedure SetReplaceText(const AValue: string);
    procedure SetReplaceTextHistory(const AValue: string);
  public
    /// <summary>The text to replace with</summary>
    property ReplaceText: string read GetReplaceText write SetReplaceText;
    /// <summary>The history of the texts to replace with, one per line</summary>
    property ReplaceTextHistory: string read GetReplaceTextHistory
      write SetReplaceTextHistory;
  end;

implementation

{$R *.DFM}

{ TTextReplaceDialog }

//==============================================================================
//
// TTextReplaceDialog.GetReplaceText
//
//==============================================================================
function TTextReplaceDialog.GetReplaceText: string;
begin
  Result := cbReplaceText.Text;
end;

//==============================================================================
//
// TTextReplaceDialog.GetReplaceTextHistory
//
//==============================================================================
function TTextReplaceDialog.GetReplaceTextHistory: string;
var
  LHistory: TIdeSearchHistory;
begin
  LHistory := TIdeSearchHistory.Create;
  try
    LHistory.LoadFromText(cbReplaceText.Items.Text);
    Result := LHistory.AsText;
  finally
    LHistory.Free;
  end;
end;

//==============================================================================
//
// TTextReplaceDialog.SetReplaceText
//
//==============================================================================
procedure TTextReplaceDialog.SetReplaceText(const AValue: string);
begin
  cbReplaceText.Text := AValue;
end;

//==============================================================================
//
// TTextReplaceDialog.SetReplaceTextHistory
//
//==============================================================================
procedure TTextReplaceDialog.SetReplaceTextHistory(const AValue: string);
begin
  cbReplaceText.Items.Text := AValue;
end;

//==============================================================================
//
// TTextReplaceDialog.FormCloseQuery
//
//==============================================================================
procedure TTextReplaceDialog.FormCloseQuery(Sender: TObject;
  var ACanClose: Boolean);
var
  LS: string;
  LHistory: TIdeSearchHistory;
begin
  inherited;
  if ModalResult = mrOK then
  begin
    LS := cbReplaceText.Text;
    if LS <> '' then
    begin
      LHistory := TIdeSearchHistory.Create;
      try
        LHistory.LoadFromText(cbReplaceText.Items.Text);
        LHistory.Remember(LS);
        cbReplaceText.Items.Text := LHistory.AsText;
      finally
        LHistory.Free;
      end;
      cbReplaceText.Text := LS;
    end;
  end;
end;

end.

