{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_message                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_message;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls;

type
  TfrmMessage = class(TForm)
    Image1: TImage;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Panel1: TPanel;
    Button1: TButton;
    Label6: TLabel;
    /// <summary>Sets the caption of the window to the title of the application</summary>
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
    /// <summary>Shows a text of up to six lines in the message window</summary>
    class procedure IDEMessage(const AText: string); static;
  end;

implementation

{$R *.dfm}

//==============================================================================
//
// TfrmMessage.FormCreate
//
//==============================================================================
procedure TfrmMessage.FormCreate(Sender: TObject);
begin
  Caption := Application.Title;
end;

//==============================================================================
//
// IDEMessage
//
//==============================================================================
class procedure TfrmMessage.IDEMessage(const AText: string);
var
  LLines: TStringList;
  LForm: TfrmMessage;
begin
  LLines := TStringList.Create;
  LLines.Text := AText;
  while LLines.Count < 6 do
    LLines.Add('');
  LForm := TfrmMessage.Create(nil);
  try
    LForm.Label1.Caption := LLines.Strings[0];
    LForm.Label2.Caption := LLines.Strings[1];
    LForm.Label3.Caption := LLines.Strings[2];
    LForm.Label4.Caption := LLines.Strings[3];
    LForm.Label5.Caption := LLines.Strings[4];
    LForm.Label6.Caption := LLines.Strings[5];
    LForm.ShowModal;
  finally
    LForm.Free;
  end;
  LLines.Free;
end;

end.
