{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_options                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_options;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, ImgList;

type
  TOptionsForm = class(TForm)
    Panel1: TPanel;
    RunDelphiDoomButton: TButton;
    Button2: TButton;
    PageControl1: TPageControl;
    TabSheet1: TTabSheet;
    DelphiDoomDirEdit: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    DelphiHereticDirEdit: TEdit;
    Label3: TLabel;
    DelphiHexenDirEdit: TEdit;
    DelphiDoomDirButton: TButton;
    DelphiHereticDirButton: TButton;
    DelphiHexenDirButton: TButton;
    TabSheet2: TTabSheet;
    ListView1: TListView;
    IconsImageList: TImageList;
    Label4: TLabel;
    DelphiStrifeDirEdit: TEdit;
    DelphiStrifeDirButton: TButton;
    /// <summary>Asks for the folder of DelphiDoom</summary>
    procedure DelphiDoomDirButtonClick(Sender: TObject);
    /// <summary>Asks for the folder of DelphiHeretic</summary>
    procedure DelphiHereticDirButtonClick(Sender: TObject);
    /// <summary>Asks for the folder of DelphiHexen</summary>
    procedure DelphiHexenDirButtonClick(Sender: TObject);
    /// <summary>Shows the properties of the game that was double clicked and updates the list</summary>
    procedure ListView1DblClick(Sender: TObject);
    /// <summary>Shows the first page of the options</summary>
    procedure FormCreate(Sender: TObject);
    /// <summary>Asks for the folder of DelphiStrife</summary>
    procedure DelphiStrifeDirButtonClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
    /// <summary>The window of the options; true when the user confirmed</summary>
    class function OptionsFormDlg: boolean; static;
  end;

implementation

{$R *.dfm}

uses
  FileCtrl,
  Launcher_defs,
  Launcher_gameproperties;

class function TOptionsForm.OptionsFormDlg: boolean;
var
  LFrm: TOptionsForm;
  LI: integer;
  LIdx: integer;
  LItem: TListItem;
begin
  result := false;
  LFrm := TOptionsForm.Create(nil);
  try
    LFrm.DelphiDoomDirEdit.Text := TLauncherDefaultsRoutines.gamepaths[Ord(ge_doom)];
    LFrm.DelphiHereticDirEdit.Text := TLauncherDefaultsRoutines.gamepaths[Ord(ge_heretic)];
    LFrm.DelphiHexenDirEdit.Text := TLauncherDefaultsRoutines.gamepaths[Ord(ge_hexen)];
    LFrm.DelphiStrifeDirEdit.Text := TLauncherDefaultsRoutines.gamepaths[Ord(ge_strife)];

    LFrm.ListView1.Items.Clear;
    LIdx := 0;
    for LI := 0 to Ord(NUMGAMETYPES) - 1 do
    begin
      LItem := LFrm.ListView1.Items.Insert(LIdx);
      LItem.Caption := TLauncherDefaultsRoutines.gameinfo[LIdx].description;
      LItem.ImageIndex := Ord(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);
      inc(LIdx);
    end;

    LFrm.ShowModal;
    if LFrm.ModalResult = mrOK then
    begin
      TLauncherDefaultsRoutines.gamepaths[Ord(ge_doom)] := LFrm.DelphiDoomDirEdit.Text;
      TLauncherDefaultsRoutines.gamepaths[Ord(ge_heretic)] := LFrm.DelphiHereticDirEdit.Text;
      TLauncherDefaultsRoutines.gamepaths[Ord(ge_hexen)] := LFrm.DelphiHexenDirEdit.Text;
      TLauncherDefaultsRoutines.gamepaths[Ord(ge_strife)] := LFrm.DelphiStrifeDirEdit.Text;
      result := true;
    end;
  finally
    LFrm.Free;
  end;
end;

procedure TOptionsForm.DelphiDoomDirButtonClick(Sender: TObject);
var
  LS: string;
begin
  if SelectDirectory('Choose DelphiDoom directory', '', LS) then
    DelphiDoomDirEdit.Text := LS;
end;

procedure TOptionsForm.DelphiHereticDirButtonClick(Sender: TObject);
var
  LS: string;
begin
  if SelectDirectory('Choose DelphiHeretic directory', '', LS) then
    DelphiHereticDirEdit.Text := LS;
end;

procedure TOptionsForm.DelphiHexenDirButtonClick(Sender: TObject);
var
  LS: string;
begin
  if SelectDirectory('Choose DelphiHexen directory', '', LS) then
    DelphiHexenDirEdit.Text := LS;
end;

procedure TOptionsForm.ListView1DblClick(Sender: TObject);
var
  LIdx: integer;
begin
  if Assigned(ListView1.Selected) then
  begin
    LIdx := ListView1.Selected.Index;
    if (LIdx >= 0) and (LIdx < Ord(NUMGAMETYPES)) then
    begin
      if TGamePropertiesForm.GamePropertiesDialog(@TLauncherDefaultsRoutines.gameinfo[LIdx]) then
      begin
        ListView1.Items[LIdx].Caption := TLauncherDefaultsRoutines.gameinfo[LIdx].description;
        ListView1.Items[LIdx].ImageIndex := Ord(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);
      end;
      exit;
    end;
  end;
  MessageBeep(0);
end;

procedure TOptionsForm.FormCreate(Sender: TObject);
begin
  PageControl1.ActivePageIndex := 0;
end;

procedure TOptionsForm.DelphiStrifeDirButtonClick(Sender: TObject);
var
  LS: string;
begin
  if SelectDirectory('Choose DelphiStrife directory', '', LS) then
    DelphiStrifeDirEdit.Text := LS;
end;

end.
