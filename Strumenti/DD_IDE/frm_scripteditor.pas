{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_scripteditor                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_scripteditor;

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, ComCtrls, Graphics,
  SynEdit, SynHighlighterMulti, SynHighlighterDDScript, SynHighlighterActorDef,
  SynHighlighterDDDisasm, SynEditSearch, SynEditRegexSearch, SynEditPrint,
  SynEditPrintTypes, SynCompletionProposal, SynUnicode,
  Buttons, Dialogs, Menus, Messages, SynEditTypes,
  DelphiDoom.Ide.Types, DelphiDoom.Ide.Intf, DelphiDoom.Ide.ProjectItem,
  DelphiDoom.Ide.ScriptEditorPresenter, DelphiDoom.Ide.Views.Intf,
  DelphiDoom.Ide.Composition;

type

  { TFrame_ScriptEditor }

  /// <summary>
  ///   One tab of the script editor: the SynEdit, the buttons and the dialogs. What the buttons do
  ///   (compile, save, the events, the hint of the parameters) is decided by its presenter
  /// </summary>
  TFrame_ScriptEditor = class(TFrame, IIdeScriptEditorView)
    Panel7: TPanel;
    Timer1: TTimer;
    Panel1: TPanel;
    CloseButton1: TSpeedButton;
    CompileButton1: TSpeedButton;
    SaveButton1: TSpeedButton;
    PrintDialog: TPrintDialog;
    CompileAndSaveButton1: TSpeedButton;
    PrintButton1: TSpeedButton;
    PrintPreviewButton1: TSpeedButton;
    PageSetupButton1: TSpeedButton;
    SavePCodeDialog1: TSaveDialog;
    EventsPopupMenu: TPopupMenu;
    N11: TMenuItem;
    N21: TMenuItem;
    N31: TMenuItem;
    N41: TMenuItem;
    N51: TMenuItem;
    N61: TMenuItem;
    N71: TMenuItem;
    N81: TMenuItem;
    N91: TMenuItem;
    N101: TMenuItem;
    N111: TMenuItem;
    N121: TMenuItem;
    N131: TMenuItem;
    N141: TMenuItem;
    N151: TMenuItem;
    N161: TMenuItem;
    N171: TMenuItem;
    N181: TMenuItem;
    N191: TMenuItem;
    N201: TMenuItem;
    EventsSpeedButton: TSpeedButton;
    /// <summary>Asks the presenter to update the tools and the hints</summary>
    procedure Timer1Timer(Sender: TObject);
    /// <summary>Closes the tab of the editor</summary>
    procedure CloseButton1Click(Sender: TObject);
    /// <summary>Compiles the script without saving the compiled code</summary>
    procedure CompileButton1Click(Sender: TObject);
    /// <summary>Saves the script</summary>
    procedure SaveButton1Click(Sender: TObject);
    /// <summary>Shows the print dialog and prints the script</summary>
    procedure PrintButton1Click(Sender: TObject);
    /// <summary>Shows the print preview of the script</summary>
    procedure PrintPreviewButton1Click(Sender: TObject);
    /// <summary>Shows the page setup dialog</summary>
    procedure PageSetupButton1Click(Sender: TObject);
    /// <summary>Compiles the script and saves the compiled code</summary>
    procedure CompileAndSaveButton1Click(Sender: TObject);
    /// <summary>Shows the menu of the events under the button</summary>
    procedure EventsSpeedButtonClick(Sender: TObject);
    /// <summary>Handles the choice of an event in the events menu: the event is looked for in the script and added if it is missing</summary>
    procedure OnEventsPopupMenuClick(Sender: TObject);
  private
    { private declarations }
    FSynEdit1: TSynEdit;
    FSynPasSyn1: TSynDDScriptSyn;
    FSynEditRegexSearch1: TSynEditRegexSearch;
    FSynEditSearch1: TSynEditSearch;
    FSynActordefSyn1: TSynActordefSyn;
    FSynDDDisasmSyn1: TSynDDDisasmSyn;
    FScpParams: TSynCompletionProposal;
    FSearchFromCaret: boolean;
    FServices: TIdeServices;
    FPresenter: TIdeScriptEditorPresenter;
    FItem: TIdeProjectItem;
    FPCodeDialog: IIdePCodeDialog;
    procedure ShowSearchReplaceDialog(AReplace: boolean);
    procedure DoSearchReplaceText(AReplace: boolean);
    procedure OnEditorChange(Sender: TObject);
    procedure scpParamsExecute(AKind: SynCompletionType; Sender: TObject;
      var AString: UnicodeString; var AX, AY: Integer; var ACanExecute: Boolean);
    procedure UpdateEventsMenuItems;
    procedure UpdateNotFound(const AText: string; const AKind: TIdeMessageKind;
      const ABackwards: Boolean);
    class function ToSynOptions(const AFlags: TIdeSearchFlags): TSynSearchOptions; static;
  public
    { public declarations }
    SynEditPrint: TSynEditPrint;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Makes the editor follow a file of the project (the tab is built by the main window)</summary>
    procedure Configure(const AServices: TIdeServices; const AItem: TIdeProjectItem);
    /// <summary>Shows the search dialog</summary>
    procedure ShowSearchDialog;
    /// <summary>Searches again with the settings of the last search</summary>
    procedure SearchAgain;
    /// <summary>Shows the replace dialog</summary>
    procedure ShowReplaceDialog;
    /// <summary>Shows the dialog to go to a line and a column and moves the caret there</summary>
    procedure GoToLineNumber;
    { IIdeScriptEditorView }
    /// <summary>Gives the text of the editor</summary>
    function EditorText: string;
    /// <summary>Moves the caret to the location and gives the focus to the editor</summary>
    procedure MoveCaretTo(const ALocation: TIdeSourceLocation);
    /// <summary>Shows the text in the editor</summary>
    procedure ShowText(const AText: string);
    /// <summary>Shows the tools that the kind of item allows</summary>
    procedure ShowTools(const AKind: TIdeItemKind);
    /// <summary>The item that the editor shows</summary>
    property Item: TIdeProjectItem read FItem;
  end;

implementation

uses
  Windows,
  DelphiDoom.Ide.Messages,
  DelphiDoom.Ide.SearchPlan,
  DelphiDoom.Ide.SearchSettings,
  DelphiDoom.Ide.Win.FileDialogs,
  frm_GotoLine, frm_SearchText, frm_ReplaceText, frm_ConfirmReplace,
  frm_PrintPreview, frm_PageSetup;

{$R *.dfm}

class function TFrame_ScriptEditor.ToSynOptions(const AFlags: TIdeSearchFlags): TSynSearchOptions;
begin
  Result := [];
  if sfPrompt in AFlags then
    Include(Result, ssoPrompt);
  if sfReplace in AFlags then
    Include(Result, ssoReplace);
  if sfReplaceAll in AFlags then
    Include(Result, ssoReplaceAll);
  if sfBackwards in AFlags then
    Include(Result, ssoBackwards);
  if sfMatchCase in AFlags then
    Include(Result, ssoMatchCase);
  if sfEntireScope in AFlags then
    Include(Result, ssoEntireScope);
  if sfSelectedOnly in AFlags then
    Include(Result, ssoSelectedOnly);
  if sfWholeWord in AFlags then
    Include(Result, ssoWholeWord);
end;

//==============================================================================
//
// TFrame_ScriptEditor.Create
//
//==============================================================================
constructor TFrame_ScriptEditor.Create(AOwner: TComponent);
var
  LFont: TFont;
begin
  inherited;

  FSynEditRegexSearch1 := TSynEditRegexSearch.Create(Self);
  FSynEditSearch1 := TSynEditSearch.Create(Self);

  FSynEdit1 := TSynEdit.Create(Self);
  FSynEdit1.Parent := Self;
  FSynEdit1.Align := alClient;
  FSynEdit1.Highlighter := nil;
  FSynEdit1.OnChange := OnEditorChange;
  FSynEdit1.Gutter.ShowLineNumbers := True;
  FSynEdit1.Gutter.AutoSize := True;
  FSynEdit1.MaxScrollWidth := 255;
  FSynEdit1.WantTabs := True;
  FSynEdit1.ReadOnly := True;

  FSynPasSyn1 := TSynDDScriptSyn.Create(Self);

  FSynActordefSyn1 := TSynActordefSyn.Create(self);
  FSynActordefSyn1.CommentAttri.Foreground := RGB(0, 128, 0);
  FSynActordefSyn1.IdentifierAttri.Foreground := RGB(0, 0, 0);
  FSynActordefSyn1.KeyAttri.Foreground := RGB(0, 0, 128);
  FSynActordefSyn1.NumberAttri.Foreground := RGB(0, 0, 255);
  FSynActordefSyn1.StringAttri.Foreground := RGB(0, 0, 255);

  FSynDDDisasmSyn1 := TSynDDDisasmSyn.Create(self);
  FSynDDDisasmSyn1.CommentAttri.Foreground := RGB(0, 128, 0);
  FSynDDDisasmSyn1.IdentifierAttri.Foreground := RGB(0, 0, 0);
  FSynDDDisasmSyn1.KeyAttri.Foreground := RGB(0, 0, 128);
  FSynDDDisasmSyn1.NumberAttri.Foreground := RGB(0, 0, 255);
  FSynDDDisasmSyn1.StringAttri.Foreground := RGB(0, 0, 255);

  SynEditPrint := TSynEditPrint.Create(self);
  SynEditPrint.Copies := 1;
  SynEditPrint.Header.FrameTypes := [ftBox, ftShaded];
  SynEditPrint.Header.DefaultFont.Charset := DEFAULT_CHARSET;
  SynEditPrint.Header.DefaultFont.Color := clBlack;
  SynEditPrint.Header.DefaultFont.Height := -13;
  SynEditPrint.Header.DefaultFont.Name := 'Arial';
  SynEditPrint.Header.DefaultFont.Style := [];
  SynEditPrint.Footer.DefaultFont.Charset := DEFAULT_CHARSET;
  SynEditPrint.Footer.DefaultFont.Color := clBlack;
  SynEditPrint.Footer.DefaultFont.Height := -13;
  SynEditPrint.Footer.DefaultFont.Name := 'Arial';
  SynEditPrint.Footer.DefaultFont.Style := [];
  SynEditPrint.Margins.Left := 25.000000000000000000;
  SynEditPrint.Margins.Right := 15.000000000000000000;
  SynEditPrint.Margins.Top := 25.000000000000000000;
  SynEditPrint.Margins.Bottom := 25.000000000000000000;
  SynEditPrint.Margins.Header := 15.000000000000000000;
  SynEditPrint.Margins.Footer := 15.000000000000000000;
  SynEditPrint.Margins.LeftHFTextIndent := 2.000000000000000000;
  SynEditPrint.Margins.RightHFTextIndent := 2.000000000000000000;
  SynEditPrint.Margins.HFInternalMargin := 0.500000000000000000;
  SynEditPrint.Margins.MirrorMargins := False;
  SynEditPrint.Font.Charset := DEFAULT_CHARSET;
  SynEditPrint.Font.Color := clWindowText;
  SynEditPrint.Font.Height := -11;
  SynEditPrint.Font.Name := 'MS Sans Serif';
  SynEditPrint.Font.Style := [];
  SynEditPrint.Colors := True;
  SynEditPrint.Highlighter := FSynPasSyn1;
  SynEditPrint.TabWidth := 2;
  SynEditPrint.Color := clWhite;

  SynEditPrint.Header.Add('$TITLE$', nil, taLeftJustify, 1);
  SynEditPrint.Footer.Add('$PAGENUM$/$PAGECOUNT$', nil, taRightJustify, 1);
  LFont := TFont.Create;
  LFont.Assign(SynEditPrint.Footer.DefaultFont);
  LFont.Size := 6;
  SynEditPrint.Footer.Add('Print Date: $DATE$. Time: $TIME$', LFont, taRightJustify, 2);
  LFont.Free;

  FScpParams := TSynCompletionProposal.Create(self);
  FScpParams.DefaultType := ctParams;
  FScpParams.Options := [scoLimitToMatchedText, scoUsePrettyText, scoUseBuiltInTimer];
  FScpParams.ClBackground := clInfoBk;
  FScpParams.Width := 262;
  FScpParams.EndOfTokenChr := '()[]. ';
  FScpParams.TriggerChars := '(';
  FScpParams.Font.Charset := DEFAULT_CHARSET;
  FScpParams.Font.Color := clWindowText;
  FScpParams.Font.Height := -11;
  FScpParams.Font.Name := 'MS Sans Serif';
  FScpParams.Font.Style := [];
  FScpParams.TitleFont.Charset := DEFAULT_CHARSET;
  FScpParams.TitleFont.Color := clBtnText;
  FScpParams.TitleFont.Height := -11;
  FScpParams.TitleFont.Name := 'MS Sans Serif';
  FScpParams.TitleFont.Style := [fsBold];
  FScpParams.OnExecute := scpParamsExecute;
  FScpParams.ShortCut := 24608;
  FScpParams.Editor := FSynEdit1;
  FScpParams.TimerInterval := 1000;
  FScpParams.EndOfTokenChr := '';
end;

//==============================================================================
//
// TFrame_ScriptEditor.Destroy
//
//==============================================================================
destructor TFrame_ScriptEditor.Destroy;
begin
  // the presenter stops following the file
  FreeAndNil(FPresenter);
  inherited;
end;

//==============================================================================
//
// TFrame_ScriptEditor.Configure
//
//==============================================================================
procedure TFrame_ScriptEditor.Configure(const AServices: TIdeServices;
  const AItem: TIdeProjectItem);
begin
  FServices := AServices;
  FItem := AItem;
  FPCodeDialog := TVclIdePCodeDialog.Create(SavePCodeDialog1);
  // the presenter asks the editor to show the text as soon as it is made
  FPresenter := TIdeScriptEditorPresenter.Create(AItem, Self, AServices.Compiler,
    AServices.GameLibrary, AServices.FileSystem, FPCodeDialog, AServices.Busy, AServices.LogIntf);
end;

//==============================================================================
//
// IIdeScriptEditorView
//
//==============================================================================
function TFrame_ScriptEditor.EditorText: string;
begin
  Result := FSynEdit1.Text;
end;

procedure TFrame_ScriptEditor.MoveCaretTo(const ALocation: TIdeSourceLocation);
begin
  FSynEdit1.CaretX := ALocation.Column;
  FSynEdit1.CaretY := ALocation.Line;
  FSynEdit1.SetFocus;
end;

procedure TFrame_ScriptEditor.ShowText(const AText: string);
begin
  FSynEdit1.Lines.Text := AText;
end;

procedure TFrame_ScriptEditor.ShowTools(const AKind: TIdeItemKind);
begin
  case AKind of
    ikScript:
      begin
        SaveButton1.Visible := True;
        FSynEdit1.Highlighter := FSynPasSyn1;
        SynEditPrint.Highlighter := FSynPasSyn1;
        CompileButton1.Visible := True;
        CompileAndSaveButton1.Visible := True;
        EventsSpeedButton.Visible := True;
        FSynEdit1.ReadOnly := False;
      end;
    ikActor:
      begin
        SaveButton1.Visible := True;
        FSynEdit1.Highlighter := FSynActordefSyn1;
        SynEditPrint.Highlighter := FSynActordefSyn1;
        FSynEdit1.ReadOnly := False;
      end;
    ikCompiledScript:
      begin
        SaveButton1.Visible := False;
        FSynEdit1.Highlighter := FSynDDDisasmSyn1;
        SynEditPrint.Highlighter := FSynDDDisasmSyn1;
        FSynEdit1.ReadOnly := True;
      end;
  else
    begin
      FSynEdit1.Highlighter := nil;
      SynEditPrint.Highlighter := nil;
    end;
  end;
  Timer1.Enabled := False;
end;

//==============================================================================
//
// TFrame_ScriptEditor.GoToLineNumber
//
//==============================================================================
procedure TFrame_ScriptEditor.GoToLineNumber;
begin
  with TfrmGotoLine.Create(self) do
  try
    Char := FSynEdit1.CaretX;
    Line := FSynEdit1.CaretY;
    ShowModal;
    if ModalResult = mrOK then
      FSynEdit1.CaretXY := CaretXY;
  finally
    Free;
  end;
  try
    FSynEdit1.SetFocus;
  except // stile-ok: S11 SetFocus raises when the editor cannot take the focus, nothing to do then
  end;
end;

//==============================================================================
//
// TFrame_ScriptEditor.Timer1Timer
//
//==============================================================================
procedure TFrame_ScriptEditor.Timer1Timer(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.UpdateControls;
end;

//==============================================================================
//
// TFrame_ScriptEditor.CloseButton1Click
//
//==============================================================================
procedure TFrame_ScriptEditor.CloseButton1Click(Sender: TObject);
begin
  if Assigned(Parent) then
    if Parent is TTabSheet then
      (Parent as TTabSheet).Enabled := False;
end;

//==============================================================================
//
// TFrame_ScriptEditor.OnEditorChange
//
//==============================================================================
procedure TFrame_ScriptEditor.OnEditorChange(Sender: TObject);
begin
  if Assigned(FPresenter) then
    FPresenter.EditorChanged(FSynEdit1.Text, FSynEdit1.Modified);
end;

//==============================================================================
//
// the search and replace dialogs
//
//==============================================================================
procedure TFrame_ScriptEditor.ShowSearchReplaceDialog(AReplace: boolean);
var
  LDlg: TTextSearchDialog;
  LSettings: TIdeSearchSettings;
begin
  LSettings := FServices.Search;
  if AReplace then
    LDlg := TTextReplaceDialog.Create(Self)
  else
    LDlg := TTextSearchDialog.Create(Self);
  with LDlg do
  try
    // assign search options
    SearchBackwards := LSettings.Backwards;
    SearchCaseSensitive := LSettings.CaseSensitive;
    SearchFromCursor := LSettings.FromCaret;
    SearchInSelectionOnly := LSettings.SelectionOnly;
    // start with last search text
    SearchText := LSettings.SearchText;
    if LSettings.TextAtCaret then
    begin
      // if something is selected search for that text
      if FSynEdit1.SelAvail and (FSynEdit1.BlockBegin.Line = FSynEdit1.BlockEnd.Line) //Birb (fix at SynEdit's SearchReplaceDemo)
      then
        SearchText := FSynEdit1.SelText
      else
        SearchText := FSynEdit1.GetWordAtRowCol(FSynEdit1.CaretXY);
    end;
    SearchTextHistory := LSettings.SearchHistory.AsText;
    if AReplace then with LDlg as TTextReplaceDialog do
    begin
      ReplaceText := LSettings.ReplaceText;
      ReplaceTextHistory := LSettings.ReplaceHistory.AsText;
    end;
    SearchWholeWords := LSettings.WholeWords;
    if ShowModal = mrOK then
    begin
      LSettings.Backwards := SearchBackwards;
      LSettings.CaseSensitive := SearchCaseSensitive;
      LSettings.FromCaret := SearchFromCursor;
      LSettings.SelectionOnly := SearchInSelectionOnly;
      LSettings.WholeWords := SearchWholeWords;
      LSettings.RegularExpression := SearchRegularExpression;
      LSettings.SearchText := SearchText;
      LSettings.SearchHistory.LoadFromText(SearchTextHistory);
      if AReplace then
        with LDlg as TTextReplaceDialog do
        begin
          LSettings.ReplaceText := ReplaceText;
          LSettings.ReplaceHistory.LoadFromText(ReplaceTextHistory);
        end;
      FSearchFromCaret := LSettings.FromCaret;
      if LSettings.SearchText <> '' then
      begin
        DoSearchReplaceText(AReplace);
        FSearchFromCaret := True;
      end;
    end;
  finally
    LDlg.Free;
  end;
end;

procedure TFrame_ScriptEditor.UpdateNotFound(const AText: string; const AKind: TIdeMessageKind;
  const ABackwards: Boolean);
begin
  MessageBeep(MB_ICONASTERISK);
  FServices.LogIntf.WriteFormat(AKind, SSearchNotFound, [AText]);
  if ABackwards then
    FSynEdit1.BlockEnd := FSynEdit1.BlockBegin
  else
    FSynEdit1.BlockBegin := FSynEdit1.BlockEnd;
  FSynEdit1.CaretXY := FSynEdit1.BlockBegin;
end;

procedure TFrame_ScriptEditor.DoSearchReplaceText(AReplace: boolean);
var
  LPlan: TIdeSearchPlan;
  LSettings: TIdeSearchSettings;
begin
  LSettings := FServices.Search;
  LPlan := TIdeSearchPlans.ForDialog(LSettings, AReplace, FSearchFromCaret);
  if LPlan.UseRegularExpression then
    FSynEdit1.SearchEngine := FSynEditRegexSearch1
  else
    FSynEdit1.SearchEngine := FSynEditSearch1;
  if FSynEdit1.SearchReplace(LSettings.SearchText, LSettings.ReplaceText,
    ToSynOptions(LPlan.Flags)) = 0 then
    UpdateNotFound(LSettings.SearchText, mkInfo, sfBackwards in LPlan.Flags);

  if Assigned(TConfirmReplaceDialog.Instance) then
    TConfirmReplaceDialog.Instance.Free;
end;

procedure TFrame_ScriptEditor.ShowSearchDialog;
begin
  ShowSearchReplaceDialog(False);
end;

procedure TFrame_ScriptEditor.SearchAgain;
var
  LPlan: TIdeSearchPlan;
  LSettings: TIdeSearchSettings;
begin
  LSettings := FServices.Search;
  if LSettings.SearchText = '' then
  begin
    ShowSearchDialog;
    Exit;
  end;

  LPlan := TIdeSearchPlans.ForSearchAgain(LSettings);
  if LPlan.UseRegularExpression then
    FSynEdit1.SearchEngine := FSynEditRegexSearch1
  else
    FSynEdit1.SearchEngine := FSynEditSearch1;
  if FSynEdit1.SearchReplace(LSettings.SearchText, '', ToSynOptions(LPlan.Flags)) = 0 then
    UpdateNotFound(LSettings.SearchText, mkNormal, sfBackwards in LPlan.Flags);

  if Assigned(TConfirmReplaceDialog.Instance) then
    TConfirmReplaceDialog.Instance.Free;
end;

procedure TFrame_ScriptEditor.ShowReplaceDialog;
begin
  ShowSearchReplaceDialog(True);
end;

//==============================================================================
//
// the buttons
//
//==============================================================================
procedure TFrame_ScriptEditor.CompileButton1Click(Sender: TObject);
begin
  FPresenter.Compile(False);
end;

procedure TFrame_ScriptEditor.CompileAndSaveButton1Click(Sender: TObject);
begin
  FPresenter.Compile(True);
end;

procedure TFrame_ScriptEditor.SaveButton1Click(Sender: TObject);
begin
  FPresenter.Save;
end;

procedure TFrame_ScriptEditor.PrintButton1Click(Sender: TObject);
begin
  if PrintDialog.Execute then
  begin
    SynEditPrint.SynEdit := FSynEdit1;
    SynEditPrint.Title := FItem.FileName;
    SynEditPrint.Print;
  end;
end;

procedure TFrame_ScriptEditor.PrintPreviewButton1Click(Sender: TObject);
begin
  SynEditPrint.SynEdit := FSynEdit1;
  SynEditPrint.Title := FItem.FileName;
  ScriptPrintPreviewDlg.Caption := 'Print Preview - ' + FItem.FileName;
  ScriptPrintPreviewDlg.SynEditPrintPreview.SynEditPrint := SynEditPrint;
  ScriptPrintPreviewDlg.ShowModal;
end;

procedure TFrame_ScriptEditor.PageSetupButton1Click(Sender: TObject);
begin
  PageSetupDlg.SetValues(SynEditPrint);
  if PageSetupDlg.ShowModal = mrOk then
    PageSetupDlg.GetValues(SynEditPrint);
end;

//==============================================================================
//
// the hint with the parameters of a function
//
//==============================================================================
procedure TFrame_ScriptEditor.scpParamsExecute(AKind: SynCompletionType; Sender: TObject;
  var AString: UnicodeString; var AX, AY: Integer; var ACanExecute: Boolean);
var
  LName, LParameters: string;
  LIndex: Integer;
begin
  ACanExecute := False;
  if Assigned(FPresenter) then
    ACanExecute := FPresenter.FindCall(TSynCompletionProposal(Sender).Editor.LineText,
      TSynCompletionProposal(Sender).Editor.CaretX,
      function(AChar: Char): Boolean
      begin
        Result := FSynEdit1.IsIdentChar(AChar);
      end, LName, LIndex, LParameters);

  if ACanExecute then
  begin
    TSynCompletionProposal(Sender).Form.CurrentIndex := LIndex;
    if LName <> TSynCompletionProposal(Sender).PreviousToken then
    begin
      TSynCompletionProposal(Sender).ItemList.Clear;
      TSynCompletionProposal(Sender).ItemList.Add(LParameters);
    end;
  end
  else
    TSynCompletionProposal(Sender).ItemList.Clear;
end;

//==============================================================================
//
// the menu of the events
//
//==============================================================================
procedure TFrame_ScriptEditor.EventsSpeedButtonClick(Sender: TObject);
var
  LP: TPoint;
begin
  UpdateEventsMenuItems;
  LP := EventsSpeedButton.ClientToScreen(Point(0, EventsSpeedButton.Height));
  EventsPopupMenu.Popup(LP.X, LP.Y);
  EventsSpeedButton.Down := False;
end;

procedure TFrame_ScriptEditor.UpdateEventsMenuItems;
var
  LI: integer;
  LCnt: integer;
begin
  LCnt := FPresenter.EventCount;
  if LCnt > EventsPopupMenu.Items.Count then
    LCnt := EventsPopupMenu.Items.Count;
  for LI := 0 to LCnt - 1 do
  begin
    EventsPopupMenu.Items[LI].Visible := True;
    EventsPopupMenu.Items[LI].Caption := FPresenter.EventCaption(LI);
    EventsPopupMenu.Items[LI].Tag := LI;
  end;
  for LI := LCnt to EventsPopupMenu.Items.Count - 1 do
  begin
    EventsPopupMenu.Items[LI].Visible := False;
    EventsPopupMenu.Items[LI].Tag := LI;
  end;
end;

procedure TFrame_ScriptEditor.OnEventsPopupMenuClick(Sender: TObject);
var
  LMitem: TMenuItem;
  LId: integer;
  LSkey, LSevent: string;
  LFHighlighter: TSynDDScriptSyn;
  LP: integer;
  LFound: boolean;
  LNewtext: string;
  LCaretoffset: integer;
begin
  LMitem := Sender as TMenuItem;
  LId := LMitem.tag;
  if LId >= FPresenter.EventCount then
    Exit;

  // is the event in the script already? The highlighter finds the "event Name" words
  LSevent := FPresenter.EventScriptName(LId);
  LFHighlighter := TSynDDScriptSyn.Create(nil);
  try
    LFHighlighter.ResetRange;
    LFHighlighter.SetLine(FSynEdit1.Lines.Text, 1);
    LP := -1;
    LFound := False;
    while not LFHighlighter.GetEol do
    begin
      if LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkKey) then
      begin
        LSkey := UpperCase(LFHighlighter.GetToken);
        if LSkey = 'EVENT' then
        begin
          LP := LFHighlighter.GetTokenPos;
          while not LFHighlighter.GetEol do
          begin
            LFHighlighter.Next;
            if LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkIdentifier) then
            begin
              if UpperCase(LFHighlighter.GetToken) = LSevent then
                LFound := True;
              Break;
            end;
            if (LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkComment)) or
               (LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkPreprocessor)) or
               (LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkSpace)) or
               (LFHighlighter.GetTokenKind = Ord(SynHighlighterDDScript.tkNull)) then
              Continue;
            Break;
          end;
          if LFound then
            Break
          else
            LP := -1;
        end;
      end;
      LFHighlighter.Next;
    end;
  finally
    LFHighlighter.Free;
  end;

  if LFound then
  begin
    FSynEdit1.SelStart := LP;
    FSynEdit1.SelEnd := LP;
    FSynEdit1.SetFocus;
    Exit;
  end;

  LNewtext := FPresenter.AppendEvent(LId, FSynEdit1.Lines.Text, LCaretoffset);
  FSynEdit1.Lines.Text := LNewtext;
  FSynEdit1.SelStart := LCaretoffset;
  FSynEdit1.SelEnd := LCaretoffset;
  FSynEdit1.SetFocus;
end;

end.
