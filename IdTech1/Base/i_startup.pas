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
  Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  DelphiDoom.Engine.RunMode.Intf;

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

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TStartupConsoleRoutines = class sealed // stile-ok: S05 classe delle routine accanto alla form
  public
    /// <summary>
    ///   Gives the run mode (composition root): without a window (-nowindow) the console is never made and the
    ///   text goes only to the buffer of the standard output
    /// </summary>
    class procedure SUC_ConfigureRunMode(const ARunMode: IEngineRunMode); static;

    /// <summary>Creates and shows the start up console; nothing without a window</summary>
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

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TStartupData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      suc_enabled: boolean = true;
    class var
      StartUpConsoleForm: TStartUpConsoleForm;
      startupformactive: boolean;
      suc_wasdisabled: boolean;
      gamemodeset: boolean;
      suc_progress2parm: integer;
      // given by the composition root (SUC_ConfigureRunMode)
      runmode: IEngineRunMode;
  end;

const
  SMissingRunMode = 'SUC_ConfigureRunMode() was not called: the run mode is missing';

//==============================================================================
//
// SUC_ConfigureRunMode
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_ConfigureRunMode(const ARunMode: IEngineRunMode);
begin
  TStartupData.runmode := ARunMode;
end;

//==============================================================================
//
// SUC_Open
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Open;
begin
  if not Assigned(TStartupData.runmode) then
    I_Error(SMissingRunMode);
  // without a window the console is not made: every other routine looks at startupformactive
  if TStartupData.runmode.IsWindowless then
    Exit;
  Screen.Cursor := crHourGlass;
  TStartupData.StartUpConsoleForm := TStartUpConsoleForm.Create(nil);
  TStartupData.StartUpConsoleForm.Show;
  TStartupData.startupformactive := true;
end;

//==============================================================================
//
// SUC_Close
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Close;
begin
  if TStartupData.startupformactive then
  begin
    TStartupData.startupformactive := false;
    TStartupData.StartUpConsoleForm.Free;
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
    if not CharInSet(AText[LIndex], [#8, #10]) then
    begin
      inc(LCount);
      LClean[LCount] := AText[LIndex];
    end;
  SetLength(LClean, LCount);
  TIoRoutines.I_IOprintf(LClean);

  // no console without a window: the buffer of the standard output has the text
  if not TStartupData.startupformactive then
    Exit;

  if TStartupData.suc_enabled then
  begin
    TStartupData.StartUpConsoleForm.Memo1.Lines.BeginUpdate;

    if TStartupData.suc_wasdisabled then
    begin
      TStartupData.StartUpConsoleForm.Memo1.Lines.Text := TIoRoutines.stdoutbuffer.Text;
      TStartupData.suc_wasdisabled := false;
    end
    else
    begin
      if TStartupData.StartUpConsoleForm.Memo1.Lines.Count > 0 then
      begin
        LIndex := TStartupData.StartUpConsoleForm.Memo1.Lines.Count - 1;
        TStartupData.StartUpConsoleForm.Memo1.Lines.Delete(LIndex);
        TStartupData.StartUpConsoleForm.Memo1.Lines.Add(TIoRoutines.stdoutbuffer[LIndex]);
      end;
      LIndex := TStartupData.StartUpConsoleForm.Memo1.Lines.Count;
      while LIndex < TIoRoutines.stdoutbuffer.Count do
      begin
        TStartupData.StartUpConsoleForm.Memo1.Lines.Add(TIoRoutines.stdoutbuffer[LIndex]);
        inc(LIndex);
      end;
    end;

    TStartupData.StartUpConsoleForm.Memo1.Lines.EndUpdate;

    TStartupData.StartUpConsoleForm.Memo1.SelStart := Length(TStartupData.StartUpConsoleForm.Memo1.Lines.Text);
    TStartupData.StartUpConsoleForm.Memo1.SelLength := 0;
  end
  else if not TStartupData.suc_wasdisabled then
  begin
    TStartupData.suc_wasdisabled := true;
    TStartupData.StartUpConsoleForm.Memo1.SelStart := Length(TStartupData.StartUpConsoleForm.Memo1.Lines.Text);
    TStartupData.StartUpConsoleForm.Memo1.SelLength := 0;
  end;
end;

//==============================================================================
//
// SUC_Progress
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Progress(const APosition: integer);
begin
  if not TStartupData.startupformactive then
    Exit;
  TStartupData.StartUpConsoleForm.StartUpProgressBar.Position := APosition;
  TStartupData.StartUpConsoleForm.StartUpProgressBar.Repaint;
end;

//==============================================================================
//
// SUC_SetGameMode
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SetGameMode(const AGameName: string);
begin
  if not TStartupData.startupformactive then
    Exit;
  if not TStartupData.gamemodeset then
  begin
    TStartupData.gamemodeset := true;
    TStartupData.StartUpConsoleForm.GameLabel.Caption := AGameName;
    TStartupData.StartUpConsoleForm.GamePanel.Visible := true;
    TStartupData.StartUpConsoleForm.GamePanel.Repaint;
  end;
end;

//==============================================================================
//
// SUC_GetHandle
//
//==============================================================================
class function TStartupConsoleRoutines.SUC_GetHandle: HWND;
begin
  if TStartupData.startupformactive then
    Result := TStartupData.StartUpConsoleForm.Handle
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
  TStartupData.suc_enabled := true;
end;

//==============================================================================
//
// SUC_Disable
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_Disable;
begin
  TStartupData.suc_enabled := false;
end;

//==============================================================================
//
// SUC_SecondaryProgressInit
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SecondaryProgressInit(const APosition: integer);
begin
  if (APosition = 0) or not TStartupData.startupformactive then
    Exit;

  TStartupData.suc_progress2parm := APosition;
  TStartupData.StartUpConsoleForm.StartUpProgressBar2.Visible := true;
  TStartupData.StartUpConsoleForm.StartUpProgressBar2.Position := 0;
  TStartupData.StartUpConsoleForm.StartUpProgressBar2.Repaint;
end;

//==============================================================================
//
// SUC_SecondaryProgressDone
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_SecondaryProgressDone;
begin
  if not TStartupData.startupformactive then
    Exit;
  TStartupData.StartUpConsoleForm.StartUpProgressBar2.Visible := false;
  TStartupData.StartUpConsoleForm.Repaint;
  TStartupData.suc_progress2parm := 0;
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
  if (TStartupData.suc_progress2parm = 0) or not TStartupData.startupformactive then
    Exit;

  LNewPosition := round(APosition * TStartupData.StartUpConsoleForm.StartUpProgressBar2.Max / TStartupData.suc_progress2parm);
  if LNewPosition > TStartupData.StartUpConsoleForm.StartUpProgressBar2.Max then
    LNewPosition := TStartupData.StartUpConsoleForm.StartUpProgressBar2.Max;
  if LNewPosition <> TStartupData.StartUpConsoleForm.StartUpProgressBar2.Position then
  begin
    TStartupData.StartUpConsoleForm.StartUpProgressBar2.Position := LNewPosition;
    TStartupData.StartUpConsoleForm.StartUpProgressBar2.Repaint;
  end;
end;

//==============================================================================
//
// SUC_StartingNetwork
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_StartingNetwork(const AMessage: string);
begin
  TConsolePrinter.Printf(AMessage + #13#10);
  if not TStartupData.startupformactive then
    Exit;
  TStartupData.StartUpConsoleForm.NetMsgLabel.Caption := AMessage;
  TStartupData.StartUpConsoleForm.NetPanel.Visible := True;
end;

//==============================================================================
//
// SUC_FinishedNetwork
//
//==============================================================================
class procedure TStartupConsoleRoutines.SUC_FinishedNetwork;
begin
  if not TStartupData.startupformactive then
    Exit;
  TStartupData.StartUpConsoleForm.NetPanel.Visible := False;
end;

end.
