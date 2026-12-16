{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_mobjinfo                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_mobjinfo;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ImgList, ComCtrls, StdCtrls, Buttons, ExtCtrls,
  DelphiDoom.Ide.Composition, DelphiDoom.Ide.Vcl.TreePanel, DelphiDoom.Ide.MobjinfoCatalog;

type
  /// <summary>
  ///   The actors (mobjinfo) of a game with their fields. The tree and the list come from the catalog of the ide library;
  ///   the panel only draws them (see TIdeTreePanel)
  /// </summary>
  TFrame_Mobjinfo = class(TFrame)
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
    FCatalog: TIdeMobjinfoCatalog;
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

destructor TFrame_Mobjinfo.Destroy;
begin
  FreeAndNil(FPanel);
  FreeAndNil(FCatalog);
  inherited;
end;

procedure TFrame_Mobjinfo.Configure(const AServices: TIdeServices);
begin
  FServices := AServices;
  FCatalog := TIdeMobjinfoCatalog.Create;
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

procedure TFrame_Mobjinfo.FocusAndSelectFirstItem;
begin
  if Assigned(FPanel) then
    FPanel.FocusFirst;
end;

procedure TFrame_Mobjinfo.UpdateGameControls(const AGame: string);
begin
  if Assigned(FPanel) then
    FPanel.UpdateGame(AGame);
end;

procedure TFrame_Mobjinfo.SearchEditChange(Sender: TObject);
begin
  if Assigned(FPanel) then
    FPanel.FilterChanged;
end;

procedure TFrame_Mobjinfo.ClearFilterSpeedButtonClick(Sender: TObject);
begin
  SearchEdit.Clear;
end;

procedure TFrame_Mobjinfo.HintPanelResize(Sender: TObject);
begin
  HintEdit.Width := HintPanel.Width - 16;
end;

procedure TFrame_Mobjinfo.TreeView1Editing(Sender: TObject; ANode: TTreeNode; var AAllowEdit: Boolean);
begin
  AAllowEdit := False;
end;

procedure TFrame_Mobjinfo.TreeView1Change(Sender: TObject; ANode: TTreeNode);
begin
  if Assigned(FPanel) then
    FPanel.SelectionChanged;
end;

end.
