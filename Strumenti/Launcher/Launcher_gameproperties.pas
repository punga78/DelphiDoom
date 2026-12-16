{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_gameproperties                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_gameproperties;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, Launcher_defs;

type
  TGamePropertiesForm = class(TForm)
    Panel1: TPanel;
    RunDelphiDoomButton: TButton;
    Button2: TButton;
    DescriptionEdit: TEdit;
    Label1: TLabel;
    MainWADEdit: TEdit;
    Label2: TLabel;
    SelectMainWADButton: TButton;
    SelectPWADsButton: TButton;
    PWADEdit: TEdit;
    Label3: TLabel;
    Label4: TLabel;
    GameEngineComboBox: TComboBox;
    OpenPWADDialog: TOpenDialog;
    OpenMainWADDialog: TOpenDialog;
    AdditionalParamsEdit: TEdit;
    Label5: TLabel;
    /// <summary>Asks for the main WAD file and puts its name in the box</summary>
    procedure SelectMainWADButtonClick(Sender: TObject);
    /// <summary>Asks for the WAD files to load and puts their names in the box</summary>
    procedure SelectPWADsButtonClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
    /// <summary>Edits a game of the list; true when the user confirmed</summary>
    class function GamePropertiesDialog(AGi: Pgameinfo_t): boolean; static;
  end;

implementation

{$R *.dfm}

class function TGamePropertiesForm.GamePropertiesDialog(AGi: Pgameinfo_t): boolean;
var
  LFrm: TGamePropertiesForm;
begin
  result := false;
  LFrm := TGamePropertiesForm.Create(nil);
  try
    LFrm.DescriptionEdit.Text := AGi.description;
    LFrm.MainWADEdit.Text := AGi.mainwad;
    LFrm.PWADEdit.Text := AGi.pwad;
    LFrm.AdditionalParamsEdit.Text := AGi.extracmdline;
    if Ord(AGi.gameengine) < LFrm.GameEngineComboBox.Items.Count then
      LFrm.GameEngineComboBox.ItemIndex := Ord(AGi.gameengine)
    else
      LFrm.GameEngineComboBox.ItemIndex := 0;
    LFrm.ShowModal;
    if LFrm.ModalResult = mrOK then
    begin
      result := true;
      AGi.description := LFrm.DescriptionEdit.Text;
      AGi.mainwad := LFrm.MainWADEdit.Text;
      AGi.pwad := LFrm.PWADEdit.Text;
      AGi.extracmdline := LFrm.AdditionalParamsEdit.Text;
      AGi.gameengine := gameengine_t(LFrm.GameEngineComboBox.ItemIndex);

    end;
  finally
    LFrm.Free;
  end;
end;

procedure TGamePropertiesForm.SelectMainWADButtonClick(Sender: TObject);
begin
  if OpenMainWADDialog.Execute then
    MainWADEdit.Text := OpenMainWADDialog.FileName;
end;

procedure TGamePropertiesForm.SelectPWADsButtonClick(Sender: TObject);
var
  LI: integer;
  LS: string;
begin
  if OpenPWADDialog.Execute then
  begin
    if OpenPWADDialog.Files.Count = 1 then
      PWADEdit.Text := OpenPWADDialog.FileName
    else
    begin
      LS := '';
      for LI := 0 to OpenPWADDialog.Files.Count - 1 do
        LS := '"' + OpenPWADDialog.Files.Strings[LI] + '" ';
      PWADEdit.Text := Trim(LS);
    end;
  end;
end;

end.
