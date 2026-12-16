{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_about                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_about;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, XPMan;

type
  TAboutForm = class(TForm)
    Button2: TButton;
    Label1: TLabel;
    Label2: TLabel;
    Image1: TImage;
    XPManifest1: TXPManifest;
    /// <summary>Closes the about box</summary>
    procedure Button2Click(Sender: TObject);
    /// <summary>Prepares the about box with the version of the program</summary>
    procedure FormCreate(Sender: TObject);
  private
    { Private declarations }
    class function I_VersionBuilt(const AFileName: string = ''): string; static;
  public
    { Public declarations }
  end;

implementation

{$R *.dfm}

procedure TAboutForm.Button2Click(Sender: TObject);
begin
  Close;
end;

class function TAboutForm.I_VersionBuilt(const AFileName: string): string;
var
  LFileName: string;
  LVsize: LongWord;
  LZero: LongWord;
  LBuffer: PByteArray;
  LRes: pointer;
  LLen: LongWord;
  LI: integer;
begin
  LFileName := AFileName;
  if LFileName = '' then
    LFileName := ParamStr(0);
  LVsize := GetFileVersionInfoSize(PChar(LFileName), LZero);
  if LVsize = 0 then
  begin
    result := '';
    exit;
  end;

  GetMem(LBuffer, LVsize + 1);
  GetFileVersionInfo(PChar(LFileName), 0, LVsize, LBuffer);
  VerQueryValue(LBuffer, '\StringFileInfo\040904E4\FileVersion', LRes, LLen);
  result := '';
  for LI := 0 to LLen - 1 do
  begin
    if PChar(LRes)^ = #0 then
      break;
    result := result + PChar(LRes)^;
    LRes := PChar(LRes) + 1; // one character (2 bytes), and no pointer cut to 32 bit
  end;
  FreeMem(pointer(LBuffer), LVsize + 1);
end;

procedure TAboutForm.FormCreate(Sender: TObject);
var
  LVb: string;
begin
  LVb := I_VersionBuilt;
  if LVb = '' then
    LVb := '1.9';
  Label1.Caption := 'DelphiDoom Launcher version ' + LVb;
end;

end.
