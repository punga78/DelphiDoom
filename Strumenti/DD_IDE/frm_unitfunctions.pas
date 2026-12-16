{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_unitfunctions                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_unitfunctions;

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
  DelphiDoom.Ide.Vcl.ListPanel;

type
  /// <summary>
  ///   The procedures and functions of the units a script can use (the list starts sorted by unit). The rows, the filter and the order come from the table of the ide library;
  ///   the panel only draws them (see TIdeListPanel)
  /// </summary>
  TFrame_UnitFunctions = class(TFrame)
    ToolbarPanel: TPanel;
    EditorPanel: TPanel;
    Splitter1: TSplitter;
    DetailPanel: TPanel;
    Panel1: TPanel;
    ListView1: TListView;
    SearchEdit: TEdit;
    ClearFilterSpeedButton: TSpeedButton;
    DeclPanel: TPanel;
    DeclEdit: TEdit;
    /// <summary>The rows come from the table, so nothing is done here (the list is not virtual)</summary>
    procedure ListView1Data(Sender: TObject; AItem: TListItem);
    /// <summary>Leaves the order alone: the table gives the rows already sorted</summary>
    procedure ListView1Compare(Sender: TObject; AItem1, AItem2: TListItem;
      AData: Integer; var ACompare: Integer);
    /// <summary>Sorts the list by the column that the user clicked</summary>
    procedure ListView1ColumnClick(Sender: TObject; AColumn: TListColumn);
    /// <summary>Fills the list again after the filter text changed</summary>
    procedure SearchEditChange(Sender: TObject);
    /// <summary>Clears the filter text</summary>
    procedure ClearFilterSpeedButtonClick(Sender: TObject);
    /// <summary>Shows the declaration and the example of the selected row</summary>
    procedure ListView1Change(Sender: TObject; AItem: TListItem;
      AChange: TItemChange);
    /// <summary>Keeps the declaration box as wide as its panel</summary>
    procedure DeclPanelResize(Sender: TObject);
  private
    { Private declarations }
    FServices: TIdeServices;
    FPanel: TIdeListPanel;
    FSynEdit1: TIdeExampleSynEdit;
    FSynPasSyn1: TSynDDScriptSyn;
    procedure OnExampleChange(Sender: TObject);
  public
    { Public declarations }
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Gives the panel the services it needs; the panel is empty until the game is set</summary>
    procedure Configure(const AServices: TIdeServices);
    /// <summary>Shows the data of the game in the list</summary>
    procedure UpdateGameControls(const AGame: string);
    /// <summary>Puts the focus on the first row of the list</summary>
    procedure FocusAndSelectFirstItem;
  end;

implementation

{$R *.dfm}

uses
  DelphiDoom.Ide.LibraryTable,
  DelphiDoom.Ide.UnitFunctionTable;

constructor TFrame_UnitFunctions.Create(AOwner: TComponent);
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

destructor TFrame_UnitFunctions.Destroy;
begin
  FreeAndNil(FPanel);
  inherited;
end;

procedure TFrame_UnitFunctions.Configure(const AServices: TIdeServices);
var
  LTable: TIdeLibraryTable;
begin
  FServices := AServices;
  FSynEdit1.UseStore(FServices.CreateExampleStore('funcs', '.ddscript'));
  LTable := TIdeUnitFunctionTable.Create;
  FPanel := TIdeListPanel.Create(ListView1, SearchEdit, ClearFilterSpeedButton, DeclEdit,
    DeclPanel, FSynEdit1, LTable, 2);
end;

procedure TFrame_UnitFunctions.OnExampleChange(Sender: TObject);
begin
  if FSynEdit1.Modified then
    FSynEdit1.SaveExample;
end;

procedure TFrame_UnitFunctions.FocusAndSelectFirstItem;
begin
  if Assigned(FPanel) then
    FPanel.FocusFirst;
end;

procedure TFrame_UnitFunctions.UpdateGameControls(const AGame: string);
begin
  if Assigned(FPanel) then
    FPanel.UpdateGame(FServices.GameLibrary, AGame);
end;

procedure TFrame_UnitFunctions.ListView1Data(Sender: TObject; AItem: TListItem);
begin
  //
end;

procedure TFrame_UnitFunctions.ListView1Compare(Sender: TObject; AItem1, AItem2: TListItem;
  AData: Integer; var ACompare: Integer);
begin
  // the table gives the rows already sorted
  ACompare := 0;
end;

procedure TFrame_UnitFunctions.ListView1ColumnClick(Sender: TObject; AColumn: TListColumn);
begin
  if Assigned(FPanel) then
    FPanel.ColumnClicked(AColumn);
end;

procedure TFrame_UnitFunctions.SearchEditChange(Sender: TObject);
begin
  if Assigned(FPanel) then
    FPanel.FilterChanged;
end;

procedure TFrame_UnitFunctions.ClearFilterSpeedButtonClick(Sender: TObject);
begin
  SearchEdit.Clear;
end;

procedure TFrame_UnitFunctions.ListView1Change(Sender: TObject; AItem: TListItem; AChange: TItemChange);
begin
  if Assigned(FPanel) then
    FPanel.SelectionChanged;
end;

procedure TFrame_UnitFunctions.DeclPanelResize(Sender: TObject);
begin
  DeclEdit.Width := DeclPanel.Width - 16;
end;

end.
