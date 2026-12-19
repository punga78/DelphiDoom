{******************************************************************************}
{                                                                              }
{  DelphiDoom: main                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit main;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ExtCtrls, Buttons, ComCtrls, Menus, ActnList, ImgList,
  frm_projectmanager, AppEvnts, StdActns, StdCtrls,
  frm_unitfunctions, frm_constants, frm_variables, frm_classes, frm_types,
  frm_actordef, frm_mobjinfo, frm_states, frm_sprites,
  frm_scripteditor,
  DelphiDoom.Ide.Types, DelphiDoom.Ide.Intf, DelphiDoom.Ide.Project,
  DelphiDoom.Ide.ProjectItem, DelphiDoom.Ide.MainPresenter, DelphiDoom.Ide.Views.Intf,
  DelphiDoom.Ide.Composition;

type
  /// <summary>
  ///   The main window of the ide. It shows the project, the tabs of the editors, the panels of
  ///   the library and the messages; what happens when the user asks something is decided by
  ///   TIdeMainPresenter, which this window gives the names the user chose
  /// </summary>
  TForm1 = class(TForm, IIdeMainView)
    AboutButton1: TSpeedButton;
    ActionQuit: TAction;
    ActionAbout: TAction;
    ActionRedo: TAction;
    ActionUndo: TAction;
    ActionSaveAs: TAction;
    ActionSave: TAction;
    ActionOpenProject: TAction;
    ActionNewProject: TAction;
    ActionList1: TActionList;
    Bevel1: TBevel;
    ExitButton1: TSpeedButton;
    ImageList1: TImageList;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    MenuItem12: TMenuItem;
    MenuItem13: TMenuItem;
    MenuItem14: TMenuItem;
    MenuItem16: TMenuItem;
    MenuItem17: TMenuItem;
    MenuItem18: TMenuItem;
    MenuItem19: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem20: TMenuItem;
    MenuItem21: TMenuItem;
    MenuItem22: TMenuItem;
    MenuItem23: TMenuItem;
    MenuItem24: TMenuItem;
    MenuItem25: TMenuItem;
    MenuItem26: TMenuItem;
    MenuItem27: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    MenuItem9: TMenuItem;
    NewButton1: TSpeedButton;
    OpenButton1: TSpeedButton;
    PageControl1: TPageControl;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel11: TPanel;
    Panel5: TPanel;
    Panel7: TPanel;
    LibraryPanel: TPanel;
    RedoButton1: TSpeedButton;
    SaveAsButton1: TSpeedButton;
    SaveButton1: TSpeedButton;
    SaveProjectDialog: TSaveDialog;
    LibrarySplitter: TSplitter;
    Splitter2: TSplitter;
    Splitter3: TSplitter;
    UndoButton1: TSpeedButton;
    PageControl2: TPageControl;
    TabSheet1: TTabSheet;
    Frame_ProjectManager1: TFrame_ProjectManager;
    ActionGoToLineNumber: TAction;
    OpenProjectDialog: TOpenDialog;
    StatusBar1: TStatusBar;
    ApplicationEvents1: TApplicationEvents;
    AddNewActorDialog1: TOpenDialog;
    AddNewScriptDialog1: TOpenDialog;
    EditCut1: TEditCut;
    EditCopy1: TEditCopy;
    EditPaste1: TEditPaste;
    EditSelectAll1: TEditSelectAll;
    EditDelete1: TEditDelete;
    SelectAll1: TMenuItem;
    EditUndo1: TEditUndo;
    NewActor1: TMenuItem;
    NewScript1: TMenuItem;
    NewCompiledScript1: TMenuItem;
    AddNewCompiledScriptDialog1: TOpenDialog;
    BottomPageControl: TPageControl;
    OutputTabSheet: TTabSheet;
    MessagesListBox: TListBox;
    ActionFind: TAction;
    ActionReplace: TAction;
    ActionSearchAgain: TAction;
    ActionProjectDeleteItem: TAction;
    N1: TMenuItem;
    GeneratePK31: TMenuItem;
    GeneratePK3SaveDialog: TSaveDialog;
    PopupMenu1: TPopupMenu;
    Clearmessages1: TMenuItem;
    SaveMessages1: TMenuItem;
    N2: TMenuItem;
    Copy1: TMenuItem;
    SaveMessagesDialog: TSaveDialog;
    Panel2: TPanel;
    LibraryButton1: TSpeedButton;
    LibraryPageControl: TPageControl;
    FunctionsTabSheet: TTabSheet;
    TabSheet3: TTabSheet;
    Frame_UnitFunctions1: TFrame_UnitFunctions;
    Frame_Constants1: TFrame_Constants;
    TabSheet2: TTabSheet;
    Frame_Variables1: TFrame_Variables;
    TabSheet4: TTabSheet;
    Frame_Classes1: TFrame_Classes;
    TabSheet5: TTabSheet;
    Frame_Types1: TFrame_Types;
    TabSheet6: TTabSheet;
    Frame_Actordef1: TFrame_Actordef;
    TabSheet7: TTabSheet;
    Frame_Mobjinfo1: TFrame_Mobjinfo;
    TabSheet8: TTabSheet;
    Frame_States1: TFrame_States;
    TabSheet9: TTabSheet;
    Frame_Sprites1: TFrame_Sprites;
    /// <summary>Shows the about box</summary>
    procedure ActionAboutExecute(Sender: TObject);
    /// <summary>Starts a new project</summary>
    procedure ActionNewProjectExecute(Sender: TObject);
    /// <summary>Opens a project</summary>
    procedure ActionOpenProjectExecute(Sender: TObject);
    /// <summary>Closes the window</summary>
    procedure ActionQuitExecute(Sender: TObject);
    /// <summary>Redoes the last undone change</summary>
    procedure ActionRedoExecute(Sender: TObject);
    /// <summary>Saves the project under a new name</summary>
    procedure ActionSaveAsExecute(Sender: TObject);
    /// <summary>Saves the project</summary>
    procedure ActionSaveExecute(Sender: TObject);
    /// <summary>Undoes the last change</summary>
    procedure ActionUndoExecute(Sender: TObject);
    /// <summary>Asks to save the changes and cancels the close if the user wants to stay</summary>
    procedure FormCloseQuery(Sender: TObject; var ACanClose: boolean);
    /// <summary>Sets up the library panel, the page of the library and the list of messages</summary>
    procedure FormCreate(Sender: TObject);
    /// <summary>Asks the active script editor to go to a line</summary>
    procedure ActionGoToLineNumberExecute(Sender: TObject);
    /// <summary>Shows the hint of the control under the mouse in the status bar</summary>
    procedure ApplicationEvents1Hint(Sender: TObject);
    /// <summary>Asks for the actor lists to add to the project</summary>
    procedure Frame_ProjectManager1AddActorButton1Click(Sender: TObject);
    /// <summary>Opens the editor of the item that is selected in the project tree</summary>
    procedure Frame_ProjectManager1TreeView1DblClick(Sender: TObject);
    /// <summary>Asks for the scripts to add to the project</summary>
    procedure Frame_ProjectManager1AddScriptButton1Click(Sender: TObject);
    /// <summary>Asks for the compiled scripts to add to the project</summary>
    procedure Frame_ProjectManager1AddCompiledScriptButton1Click(
      Sender: TObject);
    /// <summary>Frees the tabs that were closed</summary>
    procedure ApplicationEvents1Idle(Sender: TObject; var ADone: Boolean);
    /// <summary>Asks the active script editor to show the search dialog</summary>
    procedure ActionFindExecute(Sender: TObject);
    /// <summary>Asks the active script editor to show the replace dialog</summary>
    procedure ActionReplaceExecute(Sender: TObject);
    /// <summary>Asks the active script editor to search again</summary>
    procedure ActionSearchAgainExecute(Sender: TObject);
    /// <summary>Allows the rename of the items of the project tree that the presenter allows</summary>
    procedure Frame_ProjectManager1TreeView1Editing(Sender: TObject;
      ANode: TTreeNode; var AAllowEdit: Boolean);
    /// <summary>Renames the item of the project tree and gives back the name the presenter keeps</summary>
    procedure Frame_ProjectManager1TreeView1Edited(Sender: TObject;
      ANode: TTreeNode; var AText: String);
    /// <summary>Draws a message of the list in the color of its kind</summary>
    procedure MessagesListBoxDrawItem(AControl: TWinControl; AIndex: Integer;
      ARect: TRect; AState: TOwnerDrawState); // stile-ok: S10 firma dell'evento VCL
    /// <summary>Enables the commands of the edit menu when an editor is open</summary>
    procedure MenuItem3Click(Sender: TObject);
    /// <summary>Deletes the item that is selected in the project tree</summary>
    procedure ActionProjectDeleteItemExecute(Sender: TObject);
    /// <summary>Enables the command that generates the pk3 file when the project can make one</summary>
    procedure MenuItem10Click(Sender: TObject);
    /// <summary>Generates the pk3 file of the project</summary>
    procedure GeneratePK31Click(Sender: TObject);
    /// <summary>Copies the selected message</summary>
    procedure Copy1Click(Sender: TObject);
    /// <summary>Empties the list of messages</summary>
    procedure Clearmessages1Click(Sender: TObject);
    /// <summary>Saves the messages to a file</summary>
    procedure SaveMessages1Click(Sender: TObject);
    /// <summary>Opens or closes the library panel</summary>
    procedure LibraryButton1Click(Sender: TObject);
    /// <summary>Presses the library button when the panel is wide enough to show its page</summary>
    procedure LibraryPanelResize(Sender: TObject);
    /// <summary>Frees the presenter and the services</summary>
    procedure FormDestroy(Sender: TObject);
    /// <summary>Starts the drag of a tab</summary>
    procedure PageControl1MouseDown(Sender: TObject; AButton: TMouseButton;
      AShift: TShiftState; AX, AY: Integer);
    /// <summary>Moves the tab to the place where it was dropped</summary>
    procedure PageControl1DragDrop(Sender, ASource: TObject; AX, AY: Integer);
    /// <summary>Accepts a tab dragged over the tabs</summary>
    procedure PageControl1DragOver(Sender, ASource: TObject; AX, AY: Integer;
      AState: TDragState; var AAccept: Boolean);
    /// <summary>Passes the choice of the game to the project manager</summary>
    procedure Frame_ProjectManager1GameTypeComboBoxChange(Sender: TObject);
  private
    FServices: TIdeServices;
    FPresenter: TIdeMainPresenter;
    FFileDialogs: IIdeFileDialogs;
    function ActiveEditorFrame: TFrame;
    function FindItemEditor(const AItem: TIdeProjectItem): TFrame_ScriptEditor;
    procedure SyncMessages;
    { IIdeMainView }
    procedure CloseAllEditors;
    procedure ShowProject(const AProject: TIdeProject);
    procedure SetCaptions(const AWindowCaption, ATabCaption: string);
    procedure OpenEditor(const AItem: TIdeProjectItem);
    procedure CloseEditor(const AItem: TIdeProjectItem);
    function HasEditor(const AItem: TIdeProjectItem): Boolean;
    procedure ActivateEditor(const AItem: TIdeProjectItem; const ACaption: string);
    procedure UpdateLibraryGame(const AGame: string);
  public
    /// <summary>
    ///   Gives the window the services it needs, and the window owns them from now on (it frees
    ///   them when it is destroyed). It must be called before Start
    /// </summary>
    procedure Configure(const AServices: TIdeServices);
    /// <summary>Opens the project of the command line, or starts a new one</summary>
    procedure Start(const ACommandLineProject: string);
    class var
      /// <summary>The main window, created by the program</summary>
      Instance: TForm1;
  end;

implementation

{$R *.dfm}

{ TForm1 }

uses
  DelphiDoom.Ide.Win.FileDialogs;

const
  MESSAGE_COLORS: array[TIdeMessageKind] of TColor = (
    TColor($100020), // normal
    TColor($208020), // info
    TColor($4040FF), // warning
    TColor($2020FF)  // error
  );

//==============================================================================
//
// TForm1.Configure
//
//==============================================================================
procedure TForm1.Configure(const AServices: TIdeServices);
begin
  FServices := AServices;
  FFileDialogs := TVclIdeFileDialogs.Create(OpenProjectDialog, SaveProjectDialog,
    AddNewActorDialog1, AddNewScriptDialog1, AddNewCompiledScriptDialog1,
    GeneratePK3SaveDialog, SaveMessagesDialog);
  FServices.Log.OnChanged :=
    procedure
    begin
      SyncMessages;
    end;
  FPresenter := TIdeMainPresenter.Create(Self, FServices.FileSystem, FServices.Log,
    FServices.Clock, FServices.MessageDialogs, FFileDialogs, FServices.Busy, FServices.Clipboard,
    FServices.GameLibrary, FServices.Pk3Builder,
    function: string
    begin
      Result := FServices.VersionText;
    end, FServices.Title);
  Frame_UnitFunctions1.Configure(FServices);
  Frame_Constants1.Configure(FServices);
  Frame_Variables1.Configure(FServices);
  Frame_Classes1.Configure(FServices);
  Frame_Types1.Configure(FServices);
  Frame_Actordef1.Configure(FServices);
  Frame_Mobjinfo1.Configure(FServices);
  Frame_States1.Configure(FServices);
  Frame_Sprites1.Configure(FServices);
end;

//==============================================================================
//
// TForm1.Start
//
//==============================================================================
procedure TForm1.Start(const ACommandLineProject: string);
begin
  FPresenter.Start(ACommandLineProject);
end;

//==============================================================================
//
// TForm1.FormCreate
//
//==============================================================================
procedure TForm1.FormCreate(Sender: TObject);
begin
  Scaled := False;
  LibraryPanel.Width := 16;
  LibraryPageControl.ActivePageIndex := 0;
  MessagesListBox.Style := lbOwnerDrawFixed;
end;

//==============================================================================
//
// TForm1.FormDestroy
//
//==============================================================================
procedure TForm1.FormDestroy(Sender: TObject);
begin
  if Assigned(FServices) then
    FServices.Log.OnChanged := nil;
  FreeAndNil(FPresenter);
  FreeAndNil(FServices);
end;

//==============================================================================
//
// TForm1.FormCloseQuery
//
//==============================================================================
procedure TForm1.FormCloseQuery(Sender: TObject; var ACanClose: boolean);
begin
  ACanClose := FPresenter.CheckCanClose;
end;

//==============================================================================
//
// the actions
//
//==============================================================================
procedure TForm1.ActionNewProjectExecute(Sender: TObject);
begin
  FPresenter.NewProject;
end;

procedure TForm1.ActionAboutExecute(Sender: TObject);
begin
  FPresenter.About;
end;

procedure TForm1.ActionOpenProjectExecute(Sender: TObject);
begin
  FPresenter.OpenProject;
end;

procedure TForm1.ActionQuitExecute(Sender: TObject);
begin
  Close;
end;

procedure TForm1.ActionRedoExecute(Sender: TObject);
begin
  FPresenter.Redo;
end;

procedure TForm1.ActionSaveAsExecute(Sender: TObject);
begin
  FPresenter.SaveAs;
end;

procedure TForm1.ActionSaveExecute(Sender: TObject);
begin
  FPresenter.Save;
end;

procedure TForm1.ActionUndoExecute(Sender: TObject);
begin
  FPresenter.Undo;
end;

//==============================================================================
//
// TForm1.ActiveEditorFrame
//
//==============================================================================
function TForm1.ActiveEditorFrame: TFrame;
var
  LI: integer;
  LITab: TTabSheet;
begin
  LITab := PageControl1.ActivePage;
  if not Assigned(LITab) then
  begin
    Result := nil;
    Exit;
  end;

  for LI := 0 to LITab.ComponentCount - 1 do
    if LITab.Components[LI].InheritsFrom(TFrame) then
    begin
      Result := LITab.Components[LI] as TFrame;
      Exit;
    end;

  Result := nil;
end;

procedure TForm1.ActionGoToLineNumberExecute(Sender: TObject);
var
  LFrm: TFrame;
begin
  LFrm := ActiveEditorFrame;
  if LFrm is TFrame_ScriptEditor then
    (LFrm as TFrame_ScriptEditor).GoToLineNumber;
end;

procedure TForm1.ActionFindExecute(Sender: TObject);
var
  LFrm: TFrame;
begin
  LFrm := ActiveEditorFrame;
  if LFrm is TFrame_ScriptEditor then
    (LFrm as TFrame_ScriptEditor).ShowSearchDialog;
end;

procedure TForm1.ActionReplaceExecute(Sender: TObject);
var
  LFrm: TFrame;
begin
  LFrm := ActiveEditorFrame;
  if LFrm is TFrame_ScriptEditor then
    (LFrm as TFrame_ScriptEditor).ShowReplaceDialog;
end;

procedure TForm1.ActionSearchAgainExecute(Sender: TObject);
var
  LFrm: TFrame;
begin
  LFrm := ActiveEditorFrame;
  if LFrm is TFrame_ScriptEditor then
    (LFrm as TFrame_ScriptEditor).SearchAgain;
end;

procedure TForm1.ApplicationEvents1Hint(Sender: TObject);
begin
  StatusBar1.Panels[0].Text := Application.Hint;
end;

//==============================================================================
//
// the buttons and the tree of the project manager
//
//==============================================================================
procedure TForm1.Frame_ProjectManager1AddActorButton1Click(Sender: TObject);
begin
  FPresenter.AddItems(ikActor);
end;

procedure TForm1.Frame_ProjectManager1AddScriptButton1Click(Sender: TObject);
begin
  FPresenter.AddItems(ikScript);
end;

procedure TForm1.Frame_ProjectManager1AddCompiledScriptButton1Click(Sender: TObject);
begin
  FPresenter.AddItems(ikCompiledScript);
end;

procedure TForm1.Frame_ProjectManager1TreeView1DblClick(Sender: TObject);
begin
  if Assigned(Frame_ProjectManager1.TreeView1.Selected) then
    FPresenter.EditItem(Frame_ProjectManager1.TreeView1.Selected.Text);
end;

procedure TForm1.ActionProjectDeleteItemExecute(Sender: TObject);
begin
  if Assigned(Frame_ProjectManager1.TreeView1.Selected) then
    FPresenter.DeleteItem(Frame_ProjectManager1.TreeView1.Selected.Text);
end;

procedure TForm1.Frame_ProjectManager1TreeView1Editing(Sender: TObject;
  ANode: TTreeNode; var AAllowEdit: Boolean);
begin
  AAllowEdit := FPresenter.CanRename(ANode.Text, not Assigned(ANode.Parent));
end;

procedure TForm1.Frame_ProjectManager1TreeView1Edited(Sender: TObject;
  ANode: TTreeNode; var AText: String);
begin
  AText := FPresenter.Rename(ANode.Text, AText, not Assigned(ANode.Parent));
end;

procedure TForm1.Frame_ProjectManager1GameTypeComboBoxChange(Sender: TObject);
begin
  Frame_ProjectManager1.GameTypeComboBoxChange(Sender);
end;

//==============================================================================
//
// the menus
//
//==============================================================================
procedure TForm1.MenuItem3Click(Sender: TObject);
var
  LB: Boolean;
begin
  LB := ActiveEditorFrame <> nil; // stile-ok: S14 e' una funzione: Assigned() non compila (E2036)
  ActionFind.Enabled := LB;
  ActionGoToLineNumber.Enabled := LB;
  ActionReplace.Enabled := LB;
  ActionSearchAgain.Enabled := LB;
end;

procedure TForm1.MenuItem10Click(Sender: TObject);
begin
  GeneratePK31.Enabled := FPresenter.CanGeneratePk3;
end;

procedure TForm1.GeneratePK31Click(Sender: TObject);
begin
  FPresenter.GeneratePk3;
end;

//==============================================================================
//
// the tabs of the editors
//
//==============================================================================
procedure TForm1.ApplicationEvents1Idle(Sender: TObject; var ADone: Boolean);
var
  LI: integer;
begin
  for LI := PageControl1.PageCount - 1 downto 0 do
    if not PageControl1.Pages[LI].Enabled then
      PageControl1.Pages[LI].Free;
  ADone := True;
end;

function TForm1.FindItemEditor(const AItem: TIdeProjectItem): TFrame_ScriptEditor;
var
  LTabSheet: TTabSheet;
  LI, LJ: integer;
  LFrm: TFrame;
begin
  for LI := PageControl1.PageCount - 1 downto 0 do
  begin
    LTabSheet := PageControl1.Pages[LI];
    for LJ := 0 to LTabSheet.ComponentCount - 1 do
      if LTabSheet.Components[LJ] is TFrame then
      begin
        LFrm := LTabSheet.Components[LJ] as TFrame;
        if (LFrm.Parent = LTabSheet) and (LFrm is TFrame_ScriptEditor) then
          if (LFrm as TFrame_ScriptEditor).Item = AItem then
          begin
            Result := LFrm as TFrame_ScriptEditor;
            Exit;
          end;
      end;
  end;
  Result := nil;
end;

procedure TForm1.CloseAllEditors;
var
  LI: integer;
begin
  for LI := PageControl1.PageCount - 1 downto 0 do
    PageControl1.Pages[LI].Free;
end;

procedure TForm1.ShowProject(const AProject: TIdeProject);
begin
  Frame_ProjectManager1.AttachProject(AProject);
end;

procedure TForm1.SetCaptions(const AWindowCaption, ATabCaption: string);
begin
  if not Assigned(PageControl2.ActivePage) then
    Exit;
  PageControl2.ActivePage.Caption := ATabCaption;
  Caption := AWindowCaption;
end;

procedure TForm1.OpenEditor(const AItem: TIdeProjectItem);
var
  LFrm: TFrame_ScriptEditor;
  LTabSheet: TTabSheet;
begin
  LFrm := FindItemEditor(AItem);
  if Assigned(LFrm) then
  begin
    if LFrm.Parent is TTabSheet then
    begin
      PageControl1.ActivePage := (LFrm.Parent as TTabSheet);
      Exit;
    end;
  end;

  LTabSheet := TTabSheet.Create(self);
  LTabSheet.PageControl := PageControl1;
  LTabSheet.Align := alClient;
  LTabSheet.Caption := AItem.RelativePath;
  PageControl1.ActivePage := LTabSheet;

  LFrm := TFrame_ScriptEditor.Create(LTabSheet);
  LFrm.Parent := LTabSheet;
  LFrm.Align := alClient;
  LFrm.Configure(FServices, AItem);
end;

procedure TForm1.CloseEditor(const AItem: TIdeProjectItem);
var
  LFrm: TFrame_ScriptEditor;
begin
  LFrm := FindItemEditor(AItem);
  if Assigned(LFrm) then
    if LFrm.Parent is TTabSheet then
      (LFrm.Parent as TTabSheet).Free;
end;

function TForm1.HasEditor(const AItem: TIdeProjectItem): Boolean;
var
  LFrm: TFrame_ScriptEditor;
begin
  LFrm := FindItemEditor(AItem);
  Result := Assigned(LFrm) and (LFrm.Parent is TTabSheet);
end;

procedure TForm1.ActivateEditor(const AItem: TIdeProjectItem; const ACaption: string);
var
  LFrm: TFrame_ScriptEditor;
begin
  LFrm := FindItemEditor(AItem);
  if Assigned(LFrm) and (LFrm.Parent is TTabSheet) then
  begin
    PageControl1.ActivePage := (LFrm.Parent as TTabSheet);
    PageControl1.ActivePage.Caption := ACaption;
  end;
end;

procedure TForm1.UpdateLibraryGame(const AGame: string);
begin
  Frame_UnitFunctions1.UpdateGameControls(AGame);
  Frame_Constants1.UpdateGameControls(AGame);
  Frame_Variables1.UpdateGameControls(AGame);
  Frame_Classes1.UpdateGameControls(AGame);
  Frame_Types1.UpdateGameControls(AGame);
  Frame_Actordef1.UpdateGameControls(AGame);
  Frame_Mobjinfo1.UpdateGameControls(AGame);
  Frame_States1.UpdateGameControls(AGame);
  Frame_Sprites1.UpdateGameControls(AGame);
end;

//==============================================================================
//
// the message list
//
//==============================================================================
procedure TForm1.SyncMessages;
var
  LI: integer;
begin
  MessagesListBox.Items.BeginUpdate;
  try
    MessagesListBox.Items.Clear;
    for LI := 0 to FServices.Log.Count - 1 do
      MessagesListBox.Items.AddObject(FServices.Log[LI].Text,
        Pointer(MESSAGE_COLORS[FServices.Log[LI].Kind]));
    MessagesListBox.ItemIndex := MessagesListBox.Items.Count - 1;
  finally
    MessagesListBox.Items.EndUpdate;
  end;
end;

procedure TForm1.MessagesListBoxDrawItem(AControl: TWinControl;
  AIndex: Integer; ARect: TRect; AState: TOwnerDrawState); // stile-ok: S10 firma dell'evento VCL
var
  LLogColor: TColor;
begin
  with AControl as TListBox do
  begin
    LLogColor := TColor(Items.Objects[AIndex]);
    if LLogColor = MESSAGE_COLORS[mkError] then
      Canvas.Font.Style := [fsBold]
    else
      Canvas.Font.Style := [];

    Canvas.FillRect(ARect);
    Canvas.Font.Color := LLogColor;
    Canvas.TextOut(ARect.Left + 2, ARect.Top, Items[AIndex]);
  end;
end;

procedure TForm1.Copy1Click(Sender: TObject);
begin
  FPresenter.CopyMessage(MessagesListBox.ItemIndex);
end;

procedure TForm1.Clearmessages1Click(Sender: TObject);
begin
  FPresenter.ClearMessages;
end;

procedure TForm1.SaveMessages1Click(Sender: TObject);
begin
  FPresenter.SaveMessages;
end;

//==============================================================================
//
// the layout of the window
//
//==============================================================================
procedure TForm1.LibraryButton1Click(Sender: TObject);
var
  LWidth: integer;
begin
  if LibraryButton1.Down then
  begin
    if LibraryPanel.Width < 128 then
    begin
      if (Screen.WorkAreaWidth > 2000) and (ClientWidth > 1500) then
        LWidth := 768
      else if (Screen.WorkAreaWidth > 1500) and (ClientWidth > 1200) then
        LWidth := 512
      else if ClientWidth > 799 then
        LWidth := 296
      else
        LWidth := ClientWidth div 4;
      LibraryPanel.Width := LWidth;
    end;
  end
  else
    LibraryPanel.Width := 16;
end;

procedure TForm1.LibraryPanelResize(Sender: TObject);
begin
  LibraryButton1.Down := LibraryPanel.Width >= 128;
end;

procedure TForm1.PageControl1MouseDown(Sender: TObject;
  AButton: TMouseButton; AShift: TShiftState; AX, AY: Integer);
begin
   PageControl1.BeginDrag(False);
end;

procedure TForm1.PageControl1DragDrop(Sender, ASource: TObject; AX,
  AY: Integer);
const
  TCM_GETITEMRECT = $130A;
var
  LI: Integer;
  LR: TRect;
begin
  if Sender <> PageControl1 then
    Exit;
  for LI := 0 to PageControl1.PageCount - 1 do
  begin
    PageControl1.Perform(TCM_GETITEMRECT, LI, lParam(@LR));
    if PtInRect(LR, Point(AX, AY)) then
    begin
      if LI <> PageControl1.ActivePage.PageIndex then
        PageControl1.ActivePage.PageIndex := LI;
      Exit;
    end;
  end;
end;

procedure TForm1.PageControl1DragOver(Sender, ASource: TObject; AX,
  AY: Integer; AState: TDragState; var AAccept: Boolean);
begin
  AAccept := Sender = PageControl1;
end;

end.
