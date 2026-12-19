{******************************************************************************}
{                                                                              }
{  DelphiDoom: frm_ConfirmReplace                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit frm_ConfirmReplace;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls;

type
  TConfirmReplaceDialog = class(TForm)
    btnReplace: TButton;
    lblConfirmation: TLabel;
    btnSkip: TButton;
    btnCancel: TButton;
    btnReplaceAll: TButton;
    Image1: TImage;
    /// <summary>Gives the form the question icon of Windows</summary>
    procedure FormCreate(Sender: TObject);
    /// <summary>Forgets the global reference to the form</summary>
    procedure FormDestroy(Sender: TObject);
  public
    /// <summary>Sets the question for the text and places the form near the occurrence inside the editor rectangle</summary>
    procedure PrepareShow(const AEditorRect: TRect; AX, AY1, AY2: integer;
      const AReplaceText: string);
    class var
      /// <summary>The question form of the editor, nil while it is not shown</summary>
      Instance: TConfirmReplaceDialog;
  end;

implementation

{$R *.DFM}

resourcestring
  SAskReplaceText = 'Replace this occurence of "%s"?';

{ TConfirmReplaceDialog }

//==============================================================================
//
// TConfirmReplaceDialog.FormCreate
//
//==============================================================================
procedure TConfirmReplaceDialog.FormCreate(Sender: TObject);
begin
  Image1.Picture.Icon.Handle := LoadIcon(0, IDI_QUESTION);
end;

//==============================================================================
//
// TConfirmReplaceDialog.FormDestroy
//
//==============================================================================
procedure TConfirmReplaceDialog.FormDestroy(Sender: TObject);
begin
  TConfirmReplaceDialog.Instance := nil;
end;

//==============================================================================
//
// TConfirmReplaceDialog.PrepareShow
//
//==============================================================================
procedure TConfirmReplaceDialog.PrepareShow(const AEditorRect: TRect;
  AX, AY1, AY2: integer; const AReplaceText: string);
var
  LNW, LNH: integer;
begin
  lblConfirmation.Caption := Format(SAskReplaceText, [AReplaceText]);
  LNW := AEditorRect.Right - AEditorRect.Left;
  LNH := AEditorRect.Bottom - AEditorRect.Top;

  if LNW <= Width then
    AX := AEditorRect.Left - (Width - LNW) div 2
  else
  begin
    if AX + Width > AEditorRect.Right then
      AX := AEditorRect.Right - Width;
  end;
  if AY2 > AEditorRect.Top + MulDiv(LNH, 2, 3) then
    AY2 := AY1 - Height - 4
  else
    Inc(AY2, 4);
  SetBounds(AX, AY2, Width, Height);
end;

end.

