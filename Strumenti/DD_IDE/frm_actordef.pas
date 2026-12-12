{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_actordef                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_actordef;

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
  SynHighlighterActorDef,
  DelphiDoom.Ide.Composition,
  DelphiDoom.Ide.Vcl.ExampleEdit,
  DelphiDoom.Ide.Vcl.ListPanel;

type
  /// <summary>
  ///   The functions an actor definition can call. The rows, the filter and the order come from the table of the ide library;
  ///   the panel only draws them (see TIdeListPanel)
  /// </summary>
  TFrame_Actordef = class(TFrame)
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
    procedure ListView1Data(Sender: TObject; AItem: TListItem);
    procedure ListView1Compare(Sender: TObject; AItem1, AItem2: TListItem;
      AData: Integer; var ACompare: Integer);
    procedure ListView1ColumnClick(Sender: TObject; AColumn: TListColumn);
    procedure SearchEditChange(Sender: TObject);
    procedure ClearFilterSpeedButtonClick(Sender: TObject);
    procedure ListView1Change(Sender: TObject; AItem: TListItem;
      AChange: TItemChange);
    procedure DeclPanelResize(Sender: TObject);
  private
    { Private declarations }
    FServices: TIdeServices;
    FPanel: TIdeListPanel;
    FSynEdit1: TIdeExampleSynEdit;
    FSynPasSyn1: TSynActordefSyn;
    procedure OnExampleChange(Sender: TObject);
  public
    { Public declarations }
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Gives the panel the services it needs; the panel is empty until the game is set</summary>
    procedure Configure(const AServices: TIdeServices);
    procedure UpdateGameControls(const AGame: string);
    procedure FocusAndSelectFirstItem;
  end;

implementation

{$R *.dfm}

uses
  DelphiDoom.Ide.LibraryTable,
  DelphiDoom.Ide.ActorDefFunctionTable;

constructor TFrame_Actordef.Create(AOwner: TComponent);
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

  FSynPasSyn1 := TSynActordefSyn.Create(Self);

  FSynEdit1.Highlighter := FSynPasSyn1;
  FSynEdit1.ReadOnly := True;
end;

destructor TFrame_Actordef.Destroy;
begin
  FreeAndNil(FPanel);
  inherited;
end;

procedure TFrame_Actordef.Configure(const AServices: TIdeServices);
var
  LTable: TIdeLibraryTable;
begin
  FServices := AServices;
  FSynEdit1.UseStore(FServices.CreateExampleStore('actordeffuncs', '.txt'));
  LTable := TIdeActorDefFunctionTable.Create;
  FPanel := TIdeListPanel.Create(ListView1, SearchEdit, ClearFilterSpeedButton, DeclEdit,
    DeclPanel, FSynEdit1, LTable, 0);
end;

procedure TFrame_Actordef.OnExampleChange(Sender: TObject);
begin
  if FSynEdit1.Modified then
    FSynEdit1.SaveExample;
end;

procedure TFrame_Actordef.FocusAndSelectFirstItem;
begin
  if Assigned(FPanel) then
    FPanel.FocusFirst;
end;

procedure TFrame_Actordef.UpdateGameControls(const AGame: string);
begin
  if Assigned(FPanel) then
    FPanel.UpdateGame(FServices.GameLibrary, AGame);
end;

procedure TFrame_Actordef.ListView1Data(Sender: TObject; AItem: TListItem);
begin
  //
end;

procedure TFrame_Actordef.ListView1Compare(Sender: TObject; AItem1, AItem2: TListItem;
  AData: Integer; var ACompare: Integer);
begin
  // the table gives the rows already sorted
  ACompare := 0;
end;

procedure TFrame_Actordef.ListView1ColumnClick(Sender: TObject; AColumn: TListColumn);
begin
  if Assigned(FPanel) then
    FPanel.ColumnClicked(AColumn);
end;

procedure TFrame_Actordef.SearchEditChange(Sender: TObject);
begin
  if Assigned(FPanel) then
    FPanel.FilterChanged;
end;

procedure TFrame_Actordef.ClearFilterSpeedButtonClick(Sender: TObject);
begin
  SearchEdit.Clear;
end;

procedure TFrame_Actordef.ListView1Change(Sender: TObject; AItem: TListItem; AChange: TItemChange);
begin
  if Assigned(FPanel) then
    FPanel.SelectionChanged;
end;

procedure TFrame_Actordef.DeclPanelResize(Sender: TObject);
begin
  DeclEdit.Width := DeclPanel.Width - 16;
end;

end.
