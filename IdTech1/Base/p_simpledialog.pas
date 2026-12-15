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
//   Simple dialogs
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_simpledialog;
{$I Doom32.inc}

interface

uses
  p_mobj_h;

//==============================================================================
//
// A_SimpleDialog
//
//==============================================================================
procedure A_SimpleDialog(AActor: Pmobj_t);

type
  /// <summary>
  ///   The simple dialogs of A_SimpleDialog as static methods with the names of the old free routines (issue #266): no
  ///   virtual call and no interface. The old names stay in the interface as delegates
  /// </summary>
  TSimpleDialogRoutines = class sealed
  strict private
    /// <summary>The text of a dialog, from a lump or from a file of the DIALOGS folder</summary>
    class function P_SimpleDialogLoadText(const ALumpName: string): string; static;
    /// <summary>Wraps a text to the width of the dialog</summary>
    class function M_SimpleDialogDimMsg(AX, AY: integer; const AMessage: string): string; static;
    /// <summary>Menu callback: shows the next dialog or closes the menu</summary>
    class procedure M_SimpleDialogChoice(AChoice: Integer); static;
    /// <summary>Menu callback: draws the current dialog</summary>
    class procedure M_SimpleDialogDrawer; static;
  public
    /// <summary>Action function that opens the sequence of dialogs of the state parameters</summary>
    class procedure A_SimpleDialog(AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  g_game,
{$IFDEF  HEXEN}
  g_demo,
{$ENDIF}
  hu_stuff,
  m_menu,
  p_common,
  r_defs,
  s_sound,
  sounddata,
  v_data,
  v_video,
  w_pak,
  w_wad,
  z_zone;

const
  FOLDER_DIALOGS = 'DIALOGS';

//==============================================================================
//
// P_SimpleDialogLoadText
//
//==============================================================================
class function TSimpleDialogRoutines.P_SimpleDialogLoadText(const ALumpName: string): string;
var
  LLump: integer;
  LStream: TPakStream;
  LStrings: TDStringList;
begin
  if Length(ALumpName) <= 8 then
  begin
    LLump := TWadRoutines.W_CheckNumForName(ALumpName);
    if LLump >= 0 then
    begin
      Result := TWadRoutines.W_TextLumpNum(LLump);
      Exit;
    end;
  end;

  LStream := TPakStream.Create(ALumpName, pm_short, '', FOLDER_DIALOGS);
  if LStream.IOResult <> 0 then
  begin
    LStream.Free;
    LStream := TPakStream.Create(ALumpName, pm_short, '');
    if LStream.IOResult <> 0 then
    begin
      LStream.Free;
      Result := '';
      Exit;
    end;
  end;

  LStrings := TDStringList.Create;
  LStrings.LoadFromStream(LStream);
  Result := LStrings.Text;
  LStrings.Free;
  LStream.Free;
end;

//==============================================================================
//
// M_SimpleDialogDimMsg
//
//==============================================================================
class function TSimpleDialogRoutines.M_SimpleDialogDimMsg(AX, AY: integer; const AMessage: string): string;
var
  LMaxWidth: integer;
  LIndex, LSubIndex: integer;
  LLines, LWords: TDStringList;
  LLine, LRow, LWord, LRest: string;

  function _StringWidth(const AText: string): integer;
  var
    LCharIndex: integer;
    LGlyph: integer;
  begin
    Result := 0;
    for LCharIndex := 1 to Length(AText) do
    begin
      LGlyph := Ord(TDelphiRoutines.toupper(AText[LCharIndex])) - Ord(HU_FONTSTART);
      if (LGlyph < 0) or (LGlyph >= HU_FONTSIZE) then
        Result := Result + 4
      else
        Result := Result + THudRoutines.hu_font[LGlyph].width;
    end;
  end;

begin
  LMaxWidth := 320 - 2 * AX;

  Result := '';

  if AMessage = '' then
    exit;

  LLines := TDStringList.Create;

  LLines.Text := TDelphiRoutines.strupper(AMessage);

  for LIndex := 0 to LLines.Count - 1 do
  begin
    LWords := TDStringList.Create;
    LRow := LLines.Strings[LIndex];
    repeat
      TDelphiRoutines.splitstring_ch(LRow, LWord, LRest);
      LWords.Add(LWord);
      LRow := LRest;
    until LRow = '';

    LLine := '';
    for LSubIndex := 0 to LWords.Count - 1 do
    begin
      if (_StringWidth(LLine + LWords.Strings[LSubIndex]) <= LMaxWidth) or (LLine = '') then
      begin
        if LLine = '' then
          LLine := LWords.Strings[LSubIndex]
        else
          LLine := LLine + ' ' + LWords.Strings[LSubIndex];
      end
      else
      begin
        Result := Result + LLine + #13#10;
        LLine := LWords.Strings[LSubIndex];
      end;
    end;
    LWords.Free;
    if LLine <> '' then
    begin
      Result := Result + LLine;
    end;
      if LIndex <> LLines.Count - 1 then
        Result := Result + #13#10;
  end;
  LLines.Free;
end;

const
  MAXSIMPLEDIALOGMENUITEMS = 32;

var
  simpledialogmenuitems: array[0..MAXSIMPLEDIALOGMENUITEMS - 1] of menuitem_t;
  simpledialogmenus: array[0..MAXSIMPLEDIALOGMENUITEMS - 1] of menu_t;
  simpledialoglumps: array[0..MAXSIMPLEDIALOGMENUITEMS - 1] of string;
type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSimpleDialogData = class sealed
  public
    class var
      numsimpledialogs: Integer;
      currentsimpledialog: Integer;
  end;

//==============================================================================
//
// M_SimpleDialogChoice
//
//==============================================================================
class procedure TSimpleDialogRoutines.M_SimpleDialogChoice(AChoice: Integer);
begin
  Inc(TSimpleDialogData.currentsimpledialog);
  if TSimpleDialogData.currentsimpledialog = TSimpleDialogData.numsimpledialogs then
    TMenuRoutines.menuactive := False
  else
    TMenuRoutines.M_SetupNextMenu(@simpledialogmenus[TSimpleDialogData.currentsimpledialog]);
end;

//==============================================================================
//
// M_SimpleDialogDrawer
//
//==============================================================================
class procedure TSimpleDialogRoutines.M_SimpleDialogDrawer;
var
  LMessage: string;
begin
  TVideoRoutines.V_DrawPatchTransparent(20, 10, SCN_FG, TWadRoutines.W_CacheLumpName('M_DIALOG', PU_STATIC), true);
  LMessage := M_SimpleDialogDimMsg(39, 17, P_SimpleDialogLoadText(simpledialoglumps[TSimpleDialogData.currentsimpledialog]));
  TMenuRoutines.M_WriteText(39, 17, LMessage);
end;

//==============================================================================
//
// A_SimpleDialog
//
//==============================================================================
class procedure TSimpleDialogRoutines.A_SimpleDialog(AActor: Pmobj_t);
var
  LIndex, LCount: integer;
  LMenuItem: Pmenuitem_t;
  LSoundId: integer;
begin
  if TMenuRoutines.menuactive or TGameSession.NetGame then
    exit;

  if TGameSession.DemoPlayback or TGameSession.DemoRecording then
    exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LCount := AActor.state.params.Count;
  if LCount > MAXSIMPLEDIALOGMENUITEMS then
    LCount := MAXSIMPLEDIALOGMENUITEMS;

  TSimpleDialogData.numsimpledialogs := LCount;
  TSimpleDialogData.currentsimpledialog := 0;

  // Generate the menu sequence
  LMenuItem := @simpledialogmenuitems[0];
  for LIndex := 0 to LCount - 1 do
  begin
    LMenuItem.status := 1;
    LMenuItem.name := '';
    LMenuItem.cmd := '';
    LMenuItem.routine := @M_SimpleDialogChoice;
    LMenuItem.pBoolVal := nil;
    LMenuItem.alphaKey := ' ';
    Inc(LMenuItem);

    simpledialoglumps[LIndex] := AActor.state.params.StrVal[LIndex];

    simpledialogmenus[LIndex].numitems := 1;
    simpledialogmenus[LIndex].prevMenu := nil;
    simpledialogmenus[LIndex].leftMenu := nil;
    simpledialogmenus[LIndex].rightMenu := nil;
    simpledialogmenus[LIndex].menuitems := Pmenuitem_tArray(@simpledialogmenuitems[LIndex]);
    simpledialogmenus[LIndex].drawproc := @M_SimpleDialogDrawer;  // draw routine
    simpledialogmenus[LIndex].x := 0;
    simpledialogmenus[LIndex].y := 0;
    simpledialogmenus[LIndex].lastOn := 0;
    simpledialogmenus[LIndex].itemheight := 10;
    simpledialogmenus[LIndex].runonselect := true;
  end;

  TMenuRoutines.M_StartControlPanel;
{$IFDEF DOOM_OR_STRIFE}
  LSoundId := Ord(sfx_swtchn);
{$ENDIF}
{$IFDEF HERETIC}
  LSoundId := Ord(sfx_dorcls);
{$ENDIF}
{$IFDEF HEXEN}
  LSoundId := Ord(SFX_DOOR_LIGHT_CLOSE);
{$ENDIF}
  TSoundRoutines.S_StartSound(nil, LSoundId);
  TMenuRoutines.currentMenu := @simpledialogmenus[0];
end;

procedure A_SimpleDialog(AActor: Pmobj_t);
begin
  TSimpleDialogRoutines.A_SimpleDialog(AActor);
end;

end.

