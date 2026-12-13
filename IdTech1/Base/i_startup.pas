//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  StartUp Form
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_startup;

{$I Doom32.inc}

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls;

type
  TStartUpConsoleForm = class(TForm)
    Memo1: TMemo;
    GamePanel: TPanel;
    GameLabel: TLabel;
    StartUpProgressBar: TProgressBar;
    StartUpProgressBar2: TProgressBar;
    NetPanel: TPanel;
    NetMsgLabel: TLabel;
    AbortNetButton: TButton;
    /// <summary>Sets the caption and the double buffering of the console</summary>
    procedure FormCreate(Sender: TObject);
    /// <summary>Stops the game while it waits for the other nodes</summary>
    procedure AbortNetButtonClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

//==============================================================================
//
// SUC_Open
//
//==============================================================================
procedure SUC_Open;

//==============================================================================
//
// SUC_Close
//
//==============================================================================
procedure SUC_Close;

//==============================================================================
//
// SUC_Outproc
//
//==============================================================================
procedure SUC_Outproc(const AText: string);

//==============================================================================
//
// SUC_Progress
//
//==============================================================================
procedure SUC_Progress(const APosition: integer);

//==============================================================================
//
// SUC_SetGameMode
//
//==============================================================================
procedure SUC_SetGameMode(const AGameName: string);

//==============================================================================
//
// SUC_GetHandle
//
//==============================================================================
function SUC_GetHandle: HWND;

//==============================================================================
//
// SUC_Enable
//
//==============================================================================
procedure SUC_Enable;

//==============================================================================
//
// SUC_Disable
//
//==============================================================================
procedure SUC_Disable;

//==============================================================================
//
// SUC_SecondaryProgressInit
//
//==============================================================================
procedure SUC_SecondaryProgressInit(const APosition: integer);

//==============================================================================
//
// SUC_SecondaryProgressDone
//
//==============================================================================
procedure SUC_SecondaryProgressDone;

//==============================================================================
//
// SUC_SecondaryProgress
//
//==============================================================================
procedure SUC_SecondaryProgress(const APosition: integer);

//==============================================================================
//
// SUC_StartingNetwork
//
//==============================================================================
procedure SUC_StartingNetwork(const AMessage: string);

//==============================================================================
//
// SUC_FinishedNetwork
//
//==============================================================================
procedure SUC_FinishedNetwork;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TStartupConsoleRoutines = class sealed // stile-ok: S05 classe delle routine accanto alla form
  public
    /// <summary>Creates and shows the start up console</summary>
    class procedure SUC_Open; static;

    /// <summary>Releases the start up console</summary>
    class procedure SUC_Close; static;

    /// <summary>Writes a text to the console</summary>
    class procedure SUC_Outproc(const AText: string); static;

    /// <summary>Moves the progress bar</summary>
    class procedure SUC_Progress(const APosition: integer); static;

    /// <summary>Shows the name of the game, only the first time</summary>
    class procedure SUC_SetGameMode(const AGameName: string); static;

    /// <summary>Window of the console; 0 when it is closed</summary>
    class function SUC_GetHandle: HWND; static;

    /// <summary>Resumes the writing to the console</summary>
    class procedure SUC_Enable; static;

    /// <summary>Suspends the writing to the console</summary>
    class procedure SUC_Disable; static;

    /// <summary>Shows the second progress bar with the given total</summary>
    class procedure SUC_SecondaryProgressInit(const APosition: integer); static;

    /// <summary>Hides the second progress bar</summary>
    class procedure SUC_SecondaryProgressDone; static;

    /// <summary>Moves the second progress bar</summary>
    class procedure SUC_SecondaryProgress(const APosition: integer); static;

    /// <summary>Shows the panel of the network synchronization</summary>
    class procedure SUC_StartingNetwork(const AMessage: string); static;

    /// <summary>Hides the panel of the network synchronization</summary>
    class procedure SUC_FinishedNetwork; static;
  end;

implementation

{$R *.dfm}

uses
  d_delphi,
  d_main,
  i_io,
  i_system;

var
  StartUpConsoleForm: TStartUpConsoleForm;
  startupformactive: boolean = false;
  suc_enabled: boolean = true;

var
  suc_wasdisabled: boolean = false;

var
  gamemodeset: boolean = false;

var
  suc_progress2parm: integer;

procedure SUC_Open;
begin
  TStartupConsoleRoutines.SUC_Open;
end;

procedure SUC_Close;
begin
  TStartupConsoleRoutines.SUC_Close;
end;

procedure SUC_Outproc(const AText: string);
begin
  TStartupConsoleRoutines.SUC_Outproc(AText);
end;

procedure SUC_Progress(const APosition: integer);
begin
  TStartupConsoleRoutines.SUC_Progress(APosition);
end;

procedure SUC_SetGameMode(const AGameName: string);
begin
  TStartupConsoleRoutines.SUC_SetGameMode(AGameName);
end;

function SUC_GetHandle: HWND;
begin
  Result := TStartupConsoleRoutines.SUC_GetHandle;
end;

procedure SUC_Enable;
begin
  TStartupConsoleRoutines.SUC_Enable;
end;

procedure SUC_Disable;
begin
  TStartupConsoleRoutines.SUC_Disable;
end;

procedure SUC_SecondaryProgressInit(const APosition: integer);
begin
  TStartupConsoleRoutines.SUC_SecondaryProgressInit(APosition);
end;

procedure SUC_SecondaryProgressDone;
begin
  TStartupConsoleRoutines.SUC_SecondaryProgressDone;
end;

procedure SUC_SecondaryProgress(const APosition: integer);
begin
  TStartupConsoleRoutines.SUC_SecondaryProgress(APosition);
end;

procedure SUC_StartingNetwork(const AMessage: string);
begin
  TStartupConsoleRoutines.SUC_StartingNetwork(AMessage);
end;

procedure SUC_FinishedNetwork;
begin
  TStartupConsoleRoutines.SUC_FinishedNetwork;
end;

//==============================================================================
//
// SUC_Open
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Open;
begin
  Screen.Cursor := crHourGlass;
  StartUpConsoleForm := TStartUpConsoleForm.Create(nil);
  StartUpConsoleForm.Show;
  startupformactive := true;
end;

//==============================================================================
//
// SUC_Close
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Close;
begin
  if startupformactive then
  begin
    startupformactive := false;
    StartUpConsoleForm.Free;
    Screen.Cursor := crDefault;
  end;
end;

//==============================================================================
//
// SUC_Outproc
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Outproc(const AText: string);
var
  LClean: string;
  LIndex, LCount: integer;
begin
  SetLength(LClean, Length(AText));
  LCount := 0;
  for LIndex := 1 to Length(AText) do
    if not (AText[LIndex] in [#8, #10]) then
    begin
      inc(LCount);
      LClean[LCount] := AText[LIndex];
    end;
  SetLength(LClean, LCount);
  I_IOprintf(LClean);

  if suc_enabled then
  begin
    StartUpConsoleForm.Memo1.Lines.BeginUpdate;

    if suc_wasdisabled then
    begin
      StartUpConsoleForm.Memo1.Lines.Text := stdoutbuffer.Text;
      suc_wasdisabled := false;
    end
    else
    begin
      if StartUpConsoleForm.Memo1.Lines.Count > 0 then
      begin
        LIndex := StartUpConsoleForm.Memo1.Lines.Count - 1;
        StartUpConsoleForm.Memo1.Lines.Delete(LIndex);
        StartUpConsoleForm.Memo1.Lines.Add(stdoutbuffer[LIndex]);
      end;
      LIndex := StartUpConsoleForm.Memo1.Lines.Count;
      while LIndex < stdoutbuffer.Count do
      begin
        StartUpConsoleForm.Memo1.Lines.Add(stdoutbuffer[LIndex]);
        inc(LIndex);
      end;
    end;

    StartUpConsoleForm.Memo1.Lines.EndUpdate;

    StartUpConsoleForm.Memo1.SelStart := Length(StartUpConsoleForm.Memo1.Lines.Text);
    StartUpConsoleForm.Memo1.SelLength := 0;
  end
  else if not suc_wasdisabled then
  begin
    suc_wasdisabled := true;
    StartUpConsoleForm.Memo1.SelStart := Length(StartUpConsoleForm.Memo1.Lines.Text);
    StartUpConsoleForm.Memo1.SelLength := 0;
  end;
end;

//==============================================================================
//
// SUC_Progress
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Progress(const APosition: integer);
begin
  StartUpConsoleForm.StartUpProgressBar.Position := APosition;
  StartUpConsoleForm.StartUpProgressBar.Repaint;
end;

//==============================================================================
//
// SUC_SetGameMode
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SetGameMode(const AGameName: string);
begin
  if not gamemodeset then
  begin
    gamemodeset := true;
    StartUpConsoleForm.GameLabel.Caption := AGameName;
    StartUpConsoleForm.GamePanel.Visible := true;
    StartUpConsoleForm.GamePanel.Repaint;
  end;
end;

//==============================================================================
//
// SUC_GetHandle
//
//==============================================================================
class function TStartupConsoleRoutines.SUC_GetHandle: HWND;
begin
  if startupformactive then
    Result := StartUpConsoleForm.Handle
  else
    Result := 0;
end;

//==============================================================================
//
// TStartUpConsoleForm.FormCreate
//
//==============================================================================
procedure TStartUpConsoleForm.FormCreate(Sender: TObject);
var
  LIndex: integer;
begin
  Caption := TMainRoutines.D_Version + ' - ' + TMainRoutines.D_VersionBuilt;

  DoubleBuffered := True;
  for LIndex := 0 to ComponentCount - 1 do
    if Components[LIndex].InheritsFrom(TWinControl) then
      if not (Components[LIndex] is TListBox) then
        (Components[LIndex] as TWinControl).DoubleBuffered := True;
end;

//==============================================================================
//
// TStartUpConsoleForm.AbortNetButtonClick
//
//==============================================================================
procedure TStartUpConsoleForm.AbortNetButtonClick(Sender: TObject);
begin
  NetPanel.Visible := False;
  I_Error('D_CheckAbort(): Network game synchronization aborted.');
end;

//==============================================================================
//
// SUC_Enable
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Enable;
begin
  suc_enabled := true;
end;

//==============================================================================
//
// SUC_Disable
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Disable;
begin
  suc_enabled := false;
end;

//==============================================================================
//
// SUC_SecondaryProgressInit
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SecondaryProgressInit(const APosition: integer);
begin
  if APosition = 0 then
    Exit;

  suc_progress2parm := APosition;
  StartUpConsoleForm.StartUpProgressBar2.Visible := true;
  StartUpConsoleForm.StartUpProgressBar2.Position := 0;
  StartUpConsoleForm.StartUpProgressBar2.Repaint;
end;

//==============================================================================
//
// SUC_SecondaryProgressDone
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SecondaryProgressDone;
begin
  StartUpConsoleForm.StartUpProgressBar2.Visible := false;
  StartUpConsoleForm.Repaint;
  suc_progress2parm := 0;
end;

//==============================================================================
//
// SUC_SecondaryProgress
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SecondaryProgress(const APosition: integer);
var
  LNewPosition: integer;
begin
  if suc_progress2parm = 0 then
    Exit;

  LNewPosition := round(APosition * StartUpConsoleForm.StartUpProgressBar2.Max / suc_progress2parm);
  if LNewPosition > StartUpConsoleForm.StartUpProgressBar2.Max then
    LNewPosition := StartUpConsoleForm.StartUpProgressBar2.Max;
  if LNewPosition <> StartUpConsoleForm.StartUpProgressBar2.Position then
  begin
    StartUpConsoleForm.StartUpProgressBar2.Position := LNewPosition;
    StartUpConsoleForm.StartUpProgressBar2.Repaint;
  end;
end;

//==============================================================================
//
// SUC_StartingNetwork
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_StartingNetwork(const AMessage: string);
begin
  printf(AMessage + #13#10);
  StartUpConsoleForm.NetMsgLabel.Caption := AMessage;
  StartUpConsoleForm.NetPanel.Visible := True;
end;

//==============================================================================
//
// SUC_FinishedNetwork
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_FinishedNetwork;
begin
  StartUpConsoleForm.NetPanel.Visible := False;
end;

end.
