{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_classes                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_classes;

interface

uses
  Windows,
  Messages,
  SysUtils,
  Variants,
  Classes,
  Graphics,
  Controls,
  Forms,
  Dialogs,
  ImgList,
  ComCtrls,
  StdCtrls,
  Buttons,
  ExtCtrls,
  SynEdit,
  SynHighlighterDDScript,
  DelphiDoom.Ide.Composition,
  DelphiDoom.Ide.Vcl.ExampleEdit,
  DelphiDoom.Ide.Vcl.TreePanel,
  DelphiDoom.Ide.ClassCatalog;

type
  /// <summary>
  ///   The classes a script can use, with their declarations. The tree comes from the class
  ///   catalog of the ide library; the panel only draws it (see TIdeTreePanel)
  /// </summary>
  TFrame_Classes = class(TFrame)
    ToolbarPanel: TPanel;
    EditorPanel: TPanel;
    Splitter1: TSplitter;
    DetailPanel: TPanel;
    Panel1: TPanel;
    SearchEdit: TEdit;
    ClearFilterSpeedButton: TSpeedButton;
    DeclPanel: TPanel;
    DeclEdit: TEdit;
    TreeView1: TTreeView;
    /// <summary>Fills the tree again after the filter text changed</summary>
    procedure SearchEditChange(Sender: TObject);
    /// <summary>Clears the filter text</summary>
    procedure ClearFilterSpeedButtonClick(Sender: TObject);
    /// <summary>Keeps the text box as wide as its panel</summary>
    procedure DeclPanelResize(Sender: TObject);
    /// <summary>Does not allow the nodes to be edited</summary>
    procedure TreeView1Editing(Sender: TObject; ANode: TTreeNode;
      var AAllowEdit: Boolean);
    /// <summary>Shows the text and the example of the selected node</summary>
    procedure TreeView1Change(Sender: TObject; ANode: TTreeNode);
  private
    { Private declarations }
    FServices: TIdeServices;
    FPanel: TIdeTreePanel;
    FCatalog: TIdeClassCatalog;
    FSynEdit1: TIdeExampleSynEdit;
    FSynPasSyn1: TSynDDScriptSyn;
    procedure OnExampleChange(Sender: TObject);
  public
    { Public declarations }
    constructor Create(AOwner: TComponent); override;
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
  DelphiDoom.Ide.Outline;

constructor TFrame_Classes.Create(AOwner: TComponent);
begin
  inherited;

  FSynEdit1 := TIdeExampleSynEdit.Create(Self);
  FSynEdit1.Parent := DetailPanel;
  FSynEdit1.Align := alClient;
  FSynEdit1.Highlighter := nil;
  FSynEdit1.OnChange := OnExampleChange;
  FSynEdit1.Gutter.ShowLineNumbers := True;
  FSynEdit1.Gutter.AutoSize := True;
  FSynEdit1.MaxScrollWidth := 255;
  FSynEdit1.WantTabs := True;

  FSynPasSyn1 := TSynDDScriptSyn.Create(Self);

  FSynEdit1.Highlighter := FSynPasSyn1;
  FSynEdit1.ReadOnly := True;
end;

destructor TFrame_Classes.Destroy;
begin
  FreeAndNil(FPanel);
  FreeAndNil(FCatalog);
  inherited;
end;

procedure TFrame_Classes.Configure(const AServices: TIdeServices);
begin
  FServices := AServices;
  FSynEdit1.UseStore(FServices.CreateExampleStore('classes', '.ddscript'));
  FCatalog := TIdeClassCatalog.Create;
  FPanel := TIdeTreePanel.Create(TreeView1, nil, SearchEdit, ClearFilterSpeedButton,
    DeclEdit, DeclPanel, FSynEdit1,
    function(const AGame: string): Boolean
    begin
      Result := FCatalog.Load(FServices.GameLibrary, AGame);
    end,
    function(const AFilter: string): TIdeOutline
    begin
      Result := FCatalog.BuildOutline(AFilter);
    end,
    nil);
end;

procedure TFrame_Classes.OnExampleChange(Sender: TObject);
begin
  if FSynEdit1.Modified then
    FSynEdit1.SaveExample;
end;

procedure TFrame_Classes.FocusAndSelectFirstItem;
begin
  if Assigned(FPanel) then
    FPanel.FocusFirst;
end;

procedure TFrame_Classes.UpdateGameControls(const AGame: string);
begin
  if Assigned(FPanel) then
    FPanel.UpdateGame(AGame);
end;

procedure TFrame_Classes.SearchEditChange(Sender: TObject);
begin
  if Assigned(FPanel) then
    FPanel.FilterChanged;
end;

procedure TFrame_Classes.ClearFilterSpeedButtonClick(Sender: TObject);
begin
  SearchEdit.Clear;
end;

procedure TFrame_Classes.DeclPanelResize(Sender: TObject);
begin
  DeclEdit.Width := DeclPanel.Width - 16;
end;

procedure TFrame_Classes.TreeView1Editing(Sender: TObject; ANode: TTreeNode; var AAllowEdit: Boolean);
begin
  AAllowEdit := False;
end;

procedure TFrame_Classes.TreeView1Change(Sender: TObject; ANode: TTreeNode);
begin
  if Assigned(FPanel) then
    FPanel.SelectionChanged;
end;

end.
