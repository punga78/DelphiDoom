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
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

//==============================================================================
//
// IDEMessage
//
//==============================================================================
procedure IDEMessage(const AX: string);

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
procedure IDEMessage(const AX: string);
var
  LS: TStringList;
  LF: TfrmMessage;
begin
  LS := TStringList.Create;
  LS.Text := AX;
  while LS.Count < 6 do
    LS.Add('');
  LF := TfrmMessage.Create(nil);
  try
    LF.Label1.Caption := LS.Strings[0];
    LF.Label2.Caption := LS.Strings[1];
    LF.Label3.Caption := LS.Strings[2];
    LF.Label4.Caption := LS.Strings[3];
    LF.Label5.Caption := LS.Strings[4];
    LF.Label6.Caption := LS.Strings[5];
    LF.ShowModal;
  finally
    LF.Free;
  end;
  LS.Free;
end;

end.
