{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the console commands of the overlay                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  overlaydrawtextleft, overlaydrawpixel, overlaydrawrect... (the Cmd*         }
{  procedures of psi_overlay.pas): the player draws on the overlay from the    }
{  console, only while a level is played.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Script.Overlay.Commands;
{$I Doom32.inc}

interface

/// <summary>Adds the commands of the overlay to the console</summary>
type
  /// <summary>
  ///   The console commands of the overlay, as static methods with the names of the old free routines (issue #266). The
  ///   old name of the registration stays in the interface as a one line delegate
  /// </summary>
  TScriptOverlayCommands = class sealed
  strict private
    class procedure CmdOverlayDrawText(const AFirst, ASecond: string; const AAlign: Integer); static;
    class procedure CmdOverlayPutPixel(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawTextLeft(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawTextRight(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawTextCenter(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawRect(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawLine(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawPatch(const AFirst, ASecond: string); static;
    class procedure CmdOverlayDrawPatchStretched(const AFirst, ASecond: string); static;
  public
    /// <summary>Adds the commands of the overlay to the console</summary>
    class procedure OVR_RegisterCommands; static;
  end;

implementation

uses
  g_game,
  d_delphi,
  c_cmds,
  doomdef,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  DelphiDoom.ScriptHost.Overlay.Types,
  psi_overlay;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawText
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawText(const AFirst, ASecond: string; const AAlign: Integer);
var
  LTicks: Integer;
  LX, LY: Integer;
  LXText, LYText: string;
  LMessage: string;
  LRest: string;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if AFirst = '' then
  begin
    case AAlign of
      OVR_ALIGN_LEFT:
        TConsolePrinter.Printf('overlaydrawtextleft [ticks] [x] [y] [message]'#13#10);
      OVR_ALIGN_RIGHT:
        TConsolePrinter.Printf('overlaydrawtextright [ticks] [x] [y] [message]'#13#10);
      else
        TConsolePrinter.Printf('overlaydrawtextcenter [ticks] [x] [y] [message]'#13#10);
    end;
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  TDelphiRoutines.splitstring_ch(ASecond, LXText, LRest, ' ');
  TDelphiRoutines.splitstring_ch(LRest, LYText, LMessage, ' ');
  LX := TDelphiRoutines.atoi(LXText, -1);
  LY := TDelphiRoutines.atoi(LYText, -1);

  TScriptOverlayImports.overlay.AddText(LTicks, LMessage, AAlign, LX, LY);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayPutPixel
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayPutPixel(const AFirst, ASecond: string);
var
  LTicks: Integer;
  LX, LY: Integer;
  LXText, LYText: string;
  LRed, LGreen, LBlue: byte;
  LRedText, LGreenText, LBlueText: string;
  LRest: string;
  LTail: string;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if AFirst = '' then
  begin
    TConsolePrinter.Printf('overlayputpixel [ticks] [x] [y] [red] [green] [blue]'#13#10);
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  TDelphiRoutines.splitstring_ch(ASecond, LXText, LRest, ' ');
  TDelphiRoutines.splitstring_ch(LRest, LYText, LTail, ' ');
  LX := TDelphiRoutines.atoi(LXText, -1);
  LY := TDelphiRoutines.atoi(LYText, -1);
  TDelphiRoutines.splitstring_ch(LTail, LRedText, LRest, ' ');
  TDelphiRoutines.splitstring_ch(LRest, LGreenText, LBlueText, ' ');
  LRed := TDelphiRoutines.atoi(LRedText, 0);
  LGreen := TDelphiRoutines.atoi(LGreenText, 0);
  LBlue := TDelphiRoutines.atoi(LBlueText, 0);

  TScriptOverlayImports.overlay.AddPixel(LTicks, LRed, LGreen, LBlue, LX, LY);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawTextLeft
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawTextLeft(const AFirst, ASecond: string);
begin
  CmdOverlayDrawText(AFirst, ASecond, OVR_ALIGN_LEFT);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawTextRight
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawTextRight(const AFirst, ASecond: string);
begin
  CmdOverlayDrawText(AFirst, ASecond, OVR_ALIGN_RIGHT);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawTextCenter
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawTextCenter(const AFirst, ASecond: string);
begin
  CmdOverlayDrawText(AFirst, ASecond, OVR_ALIGN_CENTER);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawRect
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawRect(const AFirst, ASecond: string);
var
  LTicks: Integer;
  LX1, LY1, LX2, LY2: Integer;
  LRed, LGreen, LBlue: byte;
  LScanner: TScriptScanner;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if (AFirst = '') or (ASecond = '') then
  begin
    TConsolePrinter.Printf('overlaydrawrect [ticks] [x1] [y1] [x2] [y2] [red] [green] [blue]'#13#10);
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  LScanner := TScriptScanner.Create(ASecond, TEngineScannerLog.Create);

  LScanner.MustGetInteger;
  LX1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LX2 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY2 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LRed := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LGreen := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LBlue := LScanner.AsInteger;
  LScanner.Free;

  TScriptOverlayImports.overlay.AddRect(LTicks, LRed, LGreen, LBlue, LX1, LY1, LX2, LY2);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawLine
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawLine(const AFirst, ASecond: string);
var
  LTicks: Integer;
  LX1, LY1, LX2, LY2: Integer;
  LRed, LGreen, LBlue: byte;
  LScanner: TScriptScanner;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if (AFirst = '') or (ASecond = '') then
  begin
    TConsolePrinter.Printf('overlaydrawline [ticks] [x1] [y1] [x2] [y2] [red] [green] [blue]'#13#10);
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  LScanner := TScriptScanner.Create(ASecond, TEngineScannerLog.Create);

  LScanner.MustGetInteger;
  LX1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LX2 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY2 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LRed := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LGreen := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LBlue := LScanner.AsInteger;
  LScanner.Free;

  TScriptOverlayImports.overlay.AddLine(LTicks, LRed, LGreen, LBlue, LX1, LY1, LX2, LY2);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawPatch
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawPatch(const AFirst, ASecond: string);
var
  LTicks: Integer;
  LX, LY: Integer;
  LPatchName: string;
  LScanner: TScriptScanner;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if (AFirst = '') or (ASecond = '') then
  begin
    TConsolePrinter.Printf('overlaydrawpatch [ticks] [x] [y] [patch]'#13#10);
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  LScanner := TScriptScanner.Create(ASecond, TEngineScannerLog.Create);

  LScanner.MustGetInteger;
  LX := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY := LScanner.AsInteger;
  LScanner.MustGetString;
  LPatchName := LScanner.AsString;
  LScanner.Free;

  TScriptOverlayImports.overlay.AddPatch(LTicks, LPatchName, LX, LY);
end;

//==============================================================================
//
// TScriptOverlayCommands.CmdOverlayDrawPatchStretched
//
//==============================================================================
class procedure TScriptOverlayCommands.CmdOverlayDrawPatchStretched(const AFirst, ASecond: string);
var
  LTicks: Integer;
  LX1, LY1, LX2, LY2: Integer;
  LPatchName: string;
  LScanner: TScriptScanner;
begin
  if TGameSession.GameState <> GS_LEVEL then
  begin
    TConsolePrinter.Printf('Overlay drawer is available only when playing the game'#13#10);
    Exit;
  end;

  if (AFirst = '') or (ASecond = '') then
  begin
    TConsolePrinter.Printf('overlaydrawpatchstretched [ticks] [x1] [y1] [x2] [y2] [patch]'#13#10);
    Exit;
  end;

  LTicks := TDelphiRoutines.atoi(AFirst, -1);
  if LTicks < 0 then
  begin
    TConsolePrinter.Printf('Ticks must be a positive number'#13#10);
    Exit;
  end;

  LScanner := TScriptScanner.Create(ASecond, TEngineScannerLog.Create);

  LScanner.MustGetInteger;
  LX1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY1 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LX2 := LScanner.AsInteger;
  LScanner.MustGetInteger;
  LY2 := LScanner.AsInteger;
  LScanner.MustGetString;
  LPatchName := LScanner.AsString;
  LScanner.Free;

  TScriptOverlayImports.overlay.AddPatchStretched(LTicks, LPatchName, LX1, LY1, LX2, LY2);
end;

//==============================================================================
//
// OVR_RegisterCommands
//
//==============================================================================
class procedure TScriptOverlayCommands.OVR_RegisterCommands;
begin
  TConsoleCommandRoutines.C_AddCmd('overlaydrawtextleft', @TScriptOverlayCommands.CmdOverlayDrawTextLeft);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawtextright', @TScriptOverlayCommands.CmdOverlayDrawTextRight);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawtextcenter', @TScriptOverlayCommands.CmdOverlayDrawTextCenter);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawpixel, overlayputpixel', @TScriptOverlayCommands.CmdOverlayPutPixel);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawrect', @TScriptOverlayCommands.CmdOverlayDrawRect);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawline', @TScriptOverlayCommands.CmdOverlayDrawLine);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawpatch', @TScriptOverlayCommands.CmdOverlayDrawPatch);
  TConsoleCommandRoutines.C_AddCmd('overlaydrawpatchstretched', @TScriptOverlayCommands.CmdOverlayDrawPatchStretched);
end;

end.