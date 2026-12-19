{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_GotoLine                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_GotoLine;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, SynEditTypes;

type
  TfrmGotoLine = class(TForm)
    edtCharNumber: TEdit;
    edtLineNumber: TEdit;
    Button1: TButton;
    btnGoto: TButton;
    lblLineNumber: TLabel;
    lblCharNumber: TLabel;
    /// <summary>Puts the focus on the line number box</summary>
    procedure FormShow(Sender: TObject);
  private
    function GetCaret: TBufferCoord;
    procedure SetCaret(const AValue: TBufferCoord);
    procedure SetChar(const AValue: Integer);
    procedure SetLine(const AValue: Integer);
    function GetChar: Integer;
    function GetLine: Integer;
    { Private declarations }
  public
    { Public declarations }
    /// <summary>The column to go to</summary>
    property Char : Integer read GetChar write SetChar;
    /// <summary>The line to go to</summary>
    property Line : Integer read GetLine write setLine;
    /// <summary>The line and the column to go to</summary>
    property CaretXY:TBufferCoord read GetCaret write SetCaret;
    class var
      /// <summary>The form, when a program creates it</summary>
      Instance: TfrmGotoLine;
  end;

implementation

{$R *.dfm}

{ TfrmGotoLine }

//==============================================================================
//
// TfrmGotoLine.GetCaret
//
//==============================================================================
function TfrmGotoLine.GetCaret: TBufferCoord;
begin
  Result.Char := StrToInt(edtCharNumber.Text);
  Result.Line := StrToInt(edtLineNumber.Text);
end;

//==============================================================================
//
// TfrmGotoLine.GetChar
//
//==============================================================================
function TfrmGotoLine.GetChar: Integer;
begin
  Result := StrToInt(edtCharNumber.Text)
end;

//==============================================================================
//
// TfrmGotoLine.GetLine
//
//==============================================================================
function TfrmGotoLine.GetLine: Integer;
begin
  Result := StrToInt(edtLineNumber.Text)
end;

//==============================================================================
//
// TfrmGotoLine.SetCaret
//
//==============================================================================
procedure TfrmGotoLine.SetCaret(const AValue: TBufferCoord);
begin
  edtCharNumber.Text := IntToStr(AValue.Char);
  edtLineNumber.Text := IntToStr(AValue.Line);
end;

//==============================================================================
//
// TfrmGotoLine.SetChar
//
//==============================================================================
procedure TfrmGotoLine.SetChar(const AValue: Integer);
begin
  edtCharNumber.Text := IntToStr(AValue);
end;

//==============================================================================
//
// TfrmGotoLine.SetLine
//
//==============================================================================
procedure TfrmGotoLine.SetLine(const AValue: Integer);
begin
  edtLineNumber.Text := IntToStr(AValue);
end;

//==============================================================================
//
// TfrmGotoLine.FormShow
//
//==============================================================================
procedure TfrmGotoLine.FormShow(Sender: TObject);
begin
  edtLineNumber.SetFocus;
end;

end.
