{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_states                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_states;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ImgList, ComCtrls, StdCtrls, Buttons, ExtCtrls,
  DelphiDoom.Ide.Composition, DelphiDoom.Ide.Vcl.TreePanel, DelphiDoom.Ide.StateCatalog;

type
  /// <summary>
  ///   The states of a game with their fields. The tree and the list come from the catalog of the ide library;
  ///   the panel only draws them (see TIdeTreePanel)
  /// </summary>
  TFrame_States = class(TFrame)
    ToolbarPanel: TPanel;
    EditorPanel: TPanel;
    Splitter1: TSplitter;
    DetailPanel: TPanel;
    Panel1: TPanel;
    SearchEdit: TEdit;
    ClearFilterSpeedButton: TSpeedButton;
    HintPanel: TPanel;
    HintEdit: TEdit;
    TreeView1: TTreeView;
    ListView1: TListView;
    /// <summary>Fills the tree again after the filter text changed</summary>
    procedure SearchEditChange(Sender: TObject);
    /// <summary>Clears the filter text</summary>
    procedure ClearFilterSpeedButtonClick(Sender: TObject);
    /// <summary>Keeps the text box as wide as its panel</summary>
    procedure HintPanelResize(Sender: TObject);
    /// <summary>Does not allow the nodes to be edited</summary>
    procedure TreeView1Editing(Sender: TObject; ANode: TTreeNode;
      var AAllowEdit: Boolean);
    /// <summary>Shows the text, the fields and the example of the selected node</summary>
    procedure TreeView1Change(Sender: TObject; ANode: TTreeNode);
  private
    { Private declarations }
    FServices: TIdeServices;
    FPanel: TIdeTreePanel;
    FCatalog: TIdeStateCatalog;
  public
    { Public declarations }
    destructor Destroy; override;
    /// <summary>Gives the panel the services it needs; the panel is empty until the game is set</summary>
    procedure Configure(const AServices: TIdeServices);
    /// <summary>Shows the data of the game in the tree</summary>
    procedure UpdateGameControls(const AGame: string);
    /// <summary>Puts the focus on the first node of the tree</summary>
    procedure FocusAndSelectFirstItem;
  end;

implementation

{$R *.dfm}

uses
  DelphiDoom.Ide.Types, DelphiDoom.Ide.Outline;

destructor TFrame_States.Destroy;
begin
  FreeAndNil(FPanel);
  FreeAndNil(FCatalog);
  inherited;
end;

procedure TFrame_States.Configure(const AServices: TIdeServices);
begin
  FServices := AServices;
  FCatalog := TIdeStateCatalog.Create;
  FPanel := TIdeTreePanel.Create(TreeView1, ListView1, SearchEdit, ClearFilterSpeedButton,
    HintEdit, HintPanel, nil,
    function(const AGame: string): Boolean
    begin
      Result := FCatalog.Load(FServices.GameLibrary, AGame);
    end,
    function(const AFilter: string): TIdeOutline
    begin
      Result := FCatalog.BuildOutline(AFilter);
    end,
    function(const AText: string; const ALevel: Integer): TArray<TIdeRow>
    begin
      Result := FCatalog.RowsFor(AText);
    end);
end;

procedure TFrame_States.FocusAndSelectFirstItem;
begin
  if Assigned(FPanel) then
    FPanel.FocusFirst;
end;

procedure TFrame_States.UpdateGameControls(const AGame: string);
begin
  if Assigned(FPanel) then
    FPanel.UpdateGame(AGame);
end;

procedure TFrame_States.SearchEditChange(Sender: TObject);
begin
  if Assigned(FPanel) then
    FPanel.FilterChanged;
end;

procedure TFrame_States.ClearFilterSpeedButtonClick(Sender: TObject);
begin
  SearchEdit.Clear;
end;

procedure TFrame_States.HintPanelResize(Sender: TObject);
begin
  HintEdit.Width := HintPanel.Width - 16;
end;

procedure TFrame_States.TreeView1Editing(Sender: TObject; ANode: TTreeNode; var AAllowEdit: Boolean);
begin
  AAllowEdit := False;
end;

procedure TFrame_States.TreeView1Change(Sender: TObject; ANode: TTreeNode);
begin
  if Assigned(FPanel) then
    FPanel.SelectionChanged;
end;

end.
