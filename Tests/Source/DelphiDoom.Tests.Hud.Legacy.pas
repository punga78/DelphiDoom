{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the heads-up display library - the old code            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// The code of IdTech1\Base\hu_lib.pas and IdTech1\Base\hu_stuff.pas as it was before issue #185 (commit
// 138347fd), copied line by line: the widgets as records, the message and chat logic, the
// frame counter and the keyboard tables. Only the world around it is replaced by the variables
// below (the players, the keys, the strings, the drawing that writes a log), so that the old and
// the new code can be run side by side on the same inputs. The Doom branch is the one compiled.
{$DEFINE DOOM}
unit DelphiDoom.Tests.Hud.Legacy;

interface

uses
  d_delphi;

const
  KEY_ESCAPE = 27;
  KEY_ENTER = 13;
  KEY_BACKSPACE = 127;
  KEY_RSHIFT = $80 + $36;
  KEY_RALT = $80 + $38;
  KEY_LALT = KEY_RALT;
  TICRATE = 35;
  FRACUNIT = 65536;
  MAXPLAYERS = 4;
  SCN_FG = 0;
  HU_FONTSTART = '!';
  HU_FONTEND = '_';
  HU_FONTSIZE = (Ord(HU_FONTEND) - Ord(HU_FONTSTART)) + 1;
  HU_BROADCAST = 5;
  HU_MSGREFRESH = KEY_ENTER;
  HU_MSGX = 0;
  HU_MSGY = 0;
  HU_MSGHEIGHT = 1; // in lines
  HU_MSGTIMEOUT = 4 * TICRATE;
  FPSSIZE = 128;
  FPSSIZE2 = 512;
  HUSTR_TALKTOSELF1 = 'You mumble to yourself';
  HUSTR_TALKTOSELF2 = 'Who''s there?';
  HUSTR_TALKTOSELF3 = 'You scare yourself';
  HUSTR_TALKTOSELF4 = 'You start to rave';
  HUSTR_TALKTOSELF5 = 'You''ve lost it...';
  HUSTR_MSGU = '[Message unsent]';
  ev_keydown = 0;
  ev_keyup = 1;

{ HU_MAXLINES, HU_MAXLINELINESS, HU_MAXLINELENGTH }
  HU_MAXLINES = 4;
  HU_MAXLINELINESS = 4;
  HU_MAXLINELENGTH = HU_MAXLINELINESS * 80;

type
  patch_t = record
    width: smallint;
    height: smallint;
  end;
  Ppatch_t = ^patch_t;
  patch_tPArray = packed array[0..$FFFF] of Ppatch_t;
  Ppatch_tPArray = ^patch_tPArray;

  Tevent_t = record
    _type: integer;
    data1: integer;
  end;
  Pevent_t = ^Tevent_t;

  Tlegacycmd_t = record
    chatchar: byte;
  end;

  Tlegacyplayer_t = record
    _message: string;
    cmd: Tlegacycmd_t;
  end;
  Plegacyplayer_t = ^Tlegacyplayer_t;

  TLegacyByteArray = array[0..255] of byte;
  PByteArray = ^TLegacyByteArray;
  menupos_t = record
    x: integer;
    y: integer;
  end;

  Tlegacylanguage_t = (english, french);
  Tlegacygamemode_t = (shareware, registered, retail, commercial);
  Tlegacysfx_t = (sfx_tink, sfx_radio);

type
  hu_textline_t = record
    // left-justified position of scrolling text window
    x: integer;
    y: integer;

    font: Ppatch_tPArray; // font
    sc: integer; // start character
    line: array[0..(HU_MAXLINELENGTH + 1) - 1] of AnsiChar; // line of text
    len: integer; // current line length

    // whether this line needs to be udpated
    needsupdate: integer;
  end;
  Phu_textline_t = ^hu_textline_t;

// Scrolling Text window widget
//  (child of Text Line widget)

  hu_stext_t = record
    lines: array[0..HU_MAXLINES - 1] of hu_textline_t; // text lines to draw
    height: integer;      // height in lines
    curline: integer;     // current line number
    _on: Pboolean;        // pointer to boolean stating whether to update window
    laston: boolean;      // last value of *._on.
  end;
  Phu_stext_t = ^hu_stext_t;

// Input Text Line widget
//  (child of Text Line widget)
  hu_itext_t = record
    line: hu_textline_t;  // text line to input on
    lm: integer;          // left margin past which I am not to delete characters
    _on: Pboolean;        // pointer to boolean stating whether to update window
    laston: boolean;      // last value of *->on;
  end;
  Phu_itext_t = ^hu_itext_t;

var
  // the world around the old code (the globals of the engine, here under the same names)
  netgame: boolean;
  consoleplayer: integer;
  playeringame: array[0..MAXPLAYERS - 1] of boolean;
  players: array[0..MAXPLAYERS - 1] of Tlegacyplayer_t;
  language: Tlegacylanguage_t;
  gamemode: Tlegacygamemode_t;
  showMessages: integer;
  chat_macros: array[0..9] of string;
  destination_keys: array[0..MAXPLAYERS - 1] of string;
  player_names: array[0..3] of string;
  shiftxform: array[0..127] of Char;
  // the heads-up display of the old code
  hu_font: array[0..HU_FONTSIZE - 1] of Ppatch_t;
  yfont: array[0..HU_FONTSIZE - 1] of Ppatch_t;
  chat_on: boolean;
  message_on: boolean;
  message_dontfuckwithme: boolean;
  message_nottobefuckedwith: boolean;
  plr: Plegacyplayer_t;
  w_title: hu_textline_t;
  w_leveltime: hu_textline_t;
  w_chat: hu_itext_t;
  always_off: boolean = false;
  chat_dest: array[0..MAXPLAYERS - 1] of Char;
  w_inputbuffer: array[0..MAXPLAYERS - 1] of hu_itext_t;
  w_message: hu_stext_t;
  message_counter: integer;
  m_fps: string = '';
  fps_ticker: integer = 0;
  v_translation: PByteArray;
  // what the fake engine saw
  LegacyDrawLog: string;
  LegacyEchoLog: string;
  LegacySounds: string;
  LegacyFracTime: integer;

procedure HUlib_clearTextLine(ATValue: Phu_textline_t);
procedure HUlib_initTextLine(ATValue: Phu_textline_t; AX: integer; AY: integer; AF: Ppatch_tPArray; ASc: integer);
function HUlib_addCharToTextLine(ATValue: Phu_textline_t; ACh: char): boolean;
function HUlib_delCharFromTextLine(ATValue: Phu_textline_t): boolean;
procedure HUlib_drawTextLine(AL: Phu_textline_t; ADrawcursor: boolean);
procedure HUlib_drawYellowText(AX, AY: integer; const ATxt: string; const AScn: integer);
function HUlib_countLineLines(AL: Phu_textline_t): integer;
procedure HUlib_initSText(AText: Phu_stext_t; AX: integer; AY: integer; AH: integer;
  AFont: Ppatch_tPArray; AStartchar: integer; AOn: Pboolean);
procedure HUlib_addLineToSText(AText: Phu_stext_t);
procedure HUlib_removeLineFromSText(AText: Phu_stext_t);
procedure HUlib_addMessageToSText(AText: Phu_stext_t; const APrefix: string; const AMsg: string);
procedure HUlib_addMessageToSText2(AText: Phu_stext_t; const APrefix: string; const AMsg: string);
procedure HUlib_drawSText(AText: Phu_stext_t);
procedure HUlib_initIText(AIt: Phu_itext_t; AX: integer; AY: integer; AFont: Ppatch_tPArray;
  AStartchar: integer; AOn: Pboolean);
procedure HUlib_delCharFromIText(AIt: Phu_itext_t);
procedure HUlib_resetIText(AIt: Phu_itext_t);
function HUlib_keyInIText(AIt: Phu_itext_t; ACh: byte): boolean;
procedure HUlib_drawIText(AIt: Phu_itext_t);
procedure HU_DoFPSStuff;
function HU_FPS: integer;
procedure HU_Ticker;
procedure HU_queueChatChar(AC: char);
function HU_dequeueChatChar: char;
function HU_Responder(AEv: Pevent_t): boolean;
function ForeignTranslation(ACh: char): char;
function HU_WriteText(AX, AY: integer; const AStr: string; const AHighlightnums: boolean): menupos_t;

/// <summary>A font of fake patches: the glyph i is Widths[i] columns wide and has height i</summary>
procedure Legacy_MakeFonts(const AWidths: array of Integer);
/// <summary>The part of HU_Start that makes the widgets (the Doom title and level time positions)</summary>
procedure Legacy_Start(const ATitle: string);
/// <summary>Puts back the globals that the old code kept to itself (queue, shift and alt, tries, frame ring heads)</summary>
procedure Legacy_ResetState;
/// <summary>The part of HU_Init that chooses the keyboard map</summary>
procedure Legacy_Init;
/// <summary>The lines of HU_Drawer that write the time of the level (the automap)</summary>
procedure Legacy_UpdateLevelTime(const ALevelTime: Integer);
/// <summary>The part of HU_DrawCrossHair that chooses the patch: 0 if no target or a friend</summary>
function Legacy_CrosshairIndex(const AHasTarget, AFriend: Boolean; const ALevelTime, ACrossTic: Integer): Integer;
/// <summary>The offset of the crosshair of HU_DrawCrossHair</summary>
function Legacy_CrosshairOffset(const ALookDir, AViewWidth: Integer): Integer;
/// <summary>HU_TITLE of Doom with the names of the table</summary>
function Legacy_Title(const ANames: array of string; const AEpisode, AMap: Integer): string;
function Legacy_Title2(const ANames: array of string; const AMap: Integer): string;

implementation

uses
  System.SysUtils;

procedure printf(const AFmt: string; const AArgs: array of const);
begin
  LegacyEchoLog := LegacyEchoLog + Format(AFmt, AArgs);
end;

var
  LegacyWhiteTable: TLegacyByteArray;

procedure V_DrawPatch(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  LegacyDrawLog := LegacyDrawLog + Format('%d,%d,%d,%d,%d;',
    [AX, AY, APatch.height, Ord(APreserve), Ord(v_translation = @LegacyWhiteTable)]);
end;

const
  PU_STATIC = 1;
  PU_CACHE = 2;

function W_GetNumForName(const AName: string): integer;
begin
  Result := 77;
end;

function W_CacheLumpNum(ALump: integer; ATag: integer): PByteArray;
begin
  Result := @LegacyWhiteTable;
end;

procedure Z_ChangeTag(AP: pointer; ATag: integer);
begin
end;

procedure S_StartSound(AOrigin: pointer; ASfx_id: integer);
begin
  LegacySounds := LegacySounds + IntToStr(ASfx_id) + ';';
end;

function I_GetFracTime: integer;
begin
  Result := LegacyFracTime;
end;

const
  HU_INPUTTOGGLE: char = 't';
  HU_TITLEHEIGHT = 1;

procedure HUlib_clearTextLine(ATValue: Phu_textline_t);
begin
  ATValue.len := 0;
  ATValue.line[0] := Chr(0);
  ATValue.needsupdate := 1; //true;
end;

//==============================================================================
//
// HUlib_initTextLine
//
//==============================================================================
procedure HUlib_initTextLine(ATValue: Phu_textline_t; AX: integer; AY: integer; AF: Ppatch_tPArray; ASc: integer);
begin
  ATValue.x := AX;
  ATValue.y := AY;
  ATValue.font := AF;
  ATValue.sc := ASc;
  HUlib_clearTextLine(ATValue);
end;

//==============================================================================
//
// HUlib_addCharToTextLine
//
//==============================================================================
function HUlib_addCharToTextLine(ATValue: Phu_textline_t; ACh: char): boolean;
begin
  if ATValue.len = HU_MAXLINELENGTH then
    result := false
  else
  begin
    ATValue.line[ATValue.len] := AnsiChar(ACh);
    inc(ATValue.len);
    ATValue.line[ATValue.len] := Chr(0);
    ATValue.needsupdate := 4;
    result := true;
  end;
end;

//==============================================================================
//
// HUlib_delCharFromTextLine
//
//==============================================================================
function HUlib_delCharFromTextLine(ATValue: Phu_textline_t): boolean;
begin
  if ATValue.len = 0 then
    result := false
  else
  begin
    dec(ATValue.len);
    ATValue.line[ATValue.len] := Chr(0);
    ATValue.needsupdate := 4;
    result := true;
  end;
end;
procedure HUlib_drawTextLine(AL: Phu_textline_t; ADrawcursor: boolean);
var
  LI: integer;
  LW: integer;
  LX: integer;
  LY: integer;
  LC: AnsiChar;
begin
  // draw the new stuff
  LX := AL.x;
  LY := AL.y;
  for LI := 0 to AL.len - 1 do
  begin
    LC := TDelphiRoutines.toupper(AL.line[LI]);
    if LC = #10 then
      LX := AL.x
    else if LC = #13 then
      LY := LY + 8
    else if LC = ' ' then
    begin
      LX := LX + 4;
      if LX >=
{$IFDEF OPENGL}V_GetScreenWidth(SCN_FG)
{$ELSE}320
{$ENDIF} then
        break;
    end
    else if (Ord(LC) >= AL.sc) and (LC
{$IFDEF STRIFE}<
{$ELSE}<=
{$ENDIF} '_') then
    begin
      LW := AL.font[Ord(LC) - AL.sc].width;
      if LX + LW >
{$IFDEF OPENGL}V_GetScreenWidth(SCN_FG)
{$ELSE}320
{$ENDIF} then
        break;
      V_DrawPatch(LX, LY, SCN_FG, AL.font[Ord(LC) - AL.sc],
{$IFDEF OPENGL}false
{$ELSE}true
{$ENDIF});
      LX := LX + LW;
    end;
  end;

  // draw the cursor if requested
  if ADrawcursor and (LX + AL.font[Ord('_') - AL.sc].width <=
{$IFDEF OPENGL}V_GetScreenWidth(SCN_FG)
{$ELSE}320
{$ENDIF}) then
    V_DrawPatch(LX, AL.y, SCN_FG, AL.font[Ord('_') - AL.sc], true);
end;
procedure HUlib_drawYellowText(AX, AY: integer; const ATxt: string; const AScn: integer);
var
  LI: integer;
  LW: integer;
  LC: char;
  LLen: integer;
  LStart_x: integer;
  LPatch: Ppatch_t;
  LId: integer;
begin
  LLen := length(ATxt);
  LStart_x := AX;
  for LI := 1 to LLen do
  begin
    LC := TDelphiRoutines.toupper(ATxt[LI]);
    if LC = #10 then
    begin
      AX := LStart_x;
      continue;
    end
    else if LC = #13 then
    begin
      AY := AY + 12;
      continue;
    end
    else if LC = '_' then
      LC := ' '
    else if (LC = ' ') and (AX = LStart_x) then // skip spaces at the start of a line
      continue;

    LId := Ord(LC) - Ord(HU_FONTSTART);
    if (LId < 0) or (LId >= Ord(HU_FONTSIZE)) then
    begin
      AX := AX + 4;
      continue;
    end;

    LPatch := yfont[LId];
    LW := LPatch.width;
    if AX + LW > 320 - 20 then
    begin // word warp
      AX := LStart_x;
      AY := AY + 12;
    end;
    V_DrawPatch(AX, AY, AScn, LPatch, AScn = SCN_FG);
    AX := AX + LW;
  end;
end;
function HUlib_countLineLines(AL: Phu_textline_t): integer;
var
  LI: integer;
begin
  if AL.len = 0 then
    result := 0
  else
  begin
    result := 1;
    for LI := 1 to AL.len - 1 do
      if AL.line[LI] = #10 then
        inc(result);
  end;
end;
procedure HUlib_initSText(AText: Phu_stext_t; AX: integer; AY: integer; AH: integer;
  AFont: Ppatch_tPArray; AStartchar: integer; AOn: Pboolean);
var
  LI: integer;
begin
  AText.height := AH;
  AText._on := AOn;
  AText.laston := true;
  AText.curline := 0;
  for LI := 0 to AH - 1 do
    HUlib_initTextLine(@AText.lines[LI], AX, AY - LI * (AFont[0].height + 1),
      AFont, AStartchar);
end;

//==============================================================================
//
// HUlib_addLineToSText
//
//==============================================================================
procedure HUlib_addLineToSText(AText: Phu_stext_t);
var
  LI: integer;
begin
  // add a clear line
  inc(AText.curline);
  if AText.curline = AText.height then
    AText.curline := 0;
  HUlib_clearTextLine(@AText.lines[AText.curline]);

  // everything needs updating
  for LI := 0 to AText.height - 1 do
    AText.lines[LI].needsupdate := 4;
end;

//==============================================================================
//
// HUlib_removeLineFromSText
//
//==============================================================================
procedure HUlib_removeLineFromSText(AText: Phu_stext_t);
var
  LI: integer;
  LLen: integer;
  LSl: TDStringList;
  LSs: string;
begin
  LLen := AText.lines[AText.curline].len;
  LSs := '';
  for LI := 0 to LLen - 1 do
    LSs := LSs + Char(AText.lines[AText.curline].line[LI]);
  LSl := TDStringList.Create;
  try
    LSl.Text := LSs;
    if LSl.Count > 0 then
      LSl.Delete(0);
    LSs := LSl.Text;
    if Length(LSs) > 1 then
      if Copy(LSs, Length(LSs) - 1, 2) = #13#10 then
        SetLength(LSs, Length(LSs) - 2);
    LLen := Length(LSs);
    for LI := 1 to LLen do
      AText.lines[AText.curline].line[LI - 1] := AnsiChar(LSs[LI]);
    AText.lines[AText.curline].len := LLen;
  finally
    LSl.Free;
  end;

  AText.lines[AText.curline].needsupdate := 4;
end;

//==============================================================================
//
// HUlib_addMessageToSText
//
//==============================================================================
procedure HUlib_addMessageToSText(AText: Phu_stext_t; const APrefix: string; const AMsg: string);
var
  LI: integer;
begin
  HUlib_addLineToSText(AText);

  printf('%s%s'#13#10, [APrefix, AMsg]);

  for LI := 1 to Length(APrefix) do
    HUlib_addCharToTextLine(@AText.lines[AText.curline], APrefix[LI]);

  for LI := 1 to Length(AMsg) do
    HUlib_addCharToTextLine(@AText.lines[AText.curline], AMsg[LI]);
end;

//==============================================================================
//
// HUlib_addMessageToSText2
//
//==============================================================================
procedure HUlib_addMessageToSText2(AText: Phu_stext_t; const APrefix: string; const AMsg: string);
var
  LI: integer;
begin
  while HUlib_countLineLines(@AText.lines[AText.curline]) >= HU_MAXLINELINESS do
  begin
    HUlib_removeLineFromSText(AText);
  end;

  printf('%s%s'#13#10, [APrefix, AMsg]);

  if AText.lines[AText.curline].len > 0 then
  begin
    HUlib_addCharToTextLine(@AText.lines[AText.curline], #13);
    HUlib_addCharToTextLine(@AText.lines[AText.curline], #10);
  end;

  for LI := 1 to Length(APrefix) do
    HUlib_addCharToTextLine(@AText.lines[AText.curline], APrefix[LI]);

  for LI := 1 to Length(AMsg) do
    HUlib_addCharToTextLine(@AText.lines[AText.curline], AMsg[LI]);

  AText.lines[AText.curline].needsupdate := 4;

end;
procedure HUlib_drawSText(AText: Phu_stext_t);
var
  LI, LIdx: integer;
  LL: Phu_textline_t;
begin
  if not AText._on^ then
    exit; // if not on, don't draw

  // draw everything
  for LI := 0 to AText.height - 1 do
  begin
    LIdx := AText.curline - LI;
    if LIdx < 0 then
      LIdx := LIdx + AText.height; // handle queue of lines

    LL := @AText.lines[LIdx];

    // need a decision made here on whether to skip the draw
    HUlib_drawTextLine(LL, false); // no cursor, please
  end;
end;
procedure HUlib_initIText(AIt: Phu_itext_t; AX: integer; AY: integer; AFont: Ppatch_tPArray;
  AStartchar: integer; AOn: Pboolean);
begin
  AIt.lm := 0; // default left margin is start of text
  AIt._on := AOn;
  AIt.laston := true;
  HUlib_initTextLine(@AIt.line, AX, AY, AFont, AStartchar);
end;

//==============================================================================
// HUlib_delCharFromIText
//
// The following deletion routines adhere to the left margin restriction
//
//==============================================================================
procedure HUlib_delCharFromIText(AIt: Phu_itext_t);
begin
  if AIt.line.len <> AIt.lm then
    HUlib_delCharFromTextLine(@AIt.line);
end;

//==============================================================================
// HUlib_resetIText
//
// Resets left margin as well
//
//==============================================================================
procedure HUlib_resetIText(AIt: Phu_itext_t);
begin
  AIt.lm := 0;
  HUlib_clearTextLine(@AIt.line);
end;

//==============================================================================
// HUlib_keyInIText
//
// wrapper function for handling general keyed input.
// returns true if it ate the key
//
//==============================================================================
function HUlib_keyInIText(AIt: Phu_itext_t; ACh: byte): boolean;
begin
  if (ACh >= Ord(' ')) and (ACh <= Ord('_')) then
    HUlib_addCharToTextLine(@AIt.line, Chr(ACh))
  else
  if ACh = KEY_BACKSPACE then
    HUlib_delCharFromIText(AIt)
  else if ACh <> KEY_ENTER then
  begin
    result := false; // did not eat key
    exit;
  end;

  result := true; // ate the key
end;

//==============================================================================
//
// HUlib_drawIText
//
//==============================================================================
procedure HUlib_drawIText(AIt: Phu_itext_t);
begin
  if AIt._on^ then
    HUlib_drawTextLine(@AIt.line, true); // draw the line w/ cursor
end;
var
  FPSHISTORY: array[0..FPSSIZE - 1] of integer;
  FPSHISTORY2: array[0..FPSSIZE2 - 1] of integer;
  fpshead: integer = -1;
  fpshead2: integer = -1;

//==============================================================================
//
// HU_DoFPSStuff
//
//==============================================================================
procedure HU_DoFPSStuff;
var
  LFtime: integer;
begin
  LFtime := I_GetFracTime;
  fpshead := (fpshead + 1) mod FPSSIZE;
  FPSHISTORY[fpshead] := LFtime;
  fpshead2 := (fpshead2 + 1) mod FPSSIZE2;
  FPSHISTORY2[fpshead2] := LFtime;
end;

//==============================================================================
//
// HU_FPS
//
//==============================================================================
function HU_FPS: integer;
var
  LFpsdiff: integer;
begin
  LFpsdiff := FPSHISTORY[fpshead] - FPSHISTORY[(fpshead + 1) mod FPSSIZE] + 1;
  if LFpsdiff > 0 then
  begin
    result :=  TICRATE * FPSSIZE * FRACUNIT div LFpsdiff;
    if result > FPSSIZE then
    begin
      LFpsdiff := FPSHISTORY2[fpshead2] - FPSHISTORY2[(fpshead2 + 1) mod FPSSIZE2] + 1;
      if LFpsdiff > 0 then
        result :=  TICRATE * FPSSIZE2 * FRACUNIT div LFpsdiff;
    end;
  end
  else
    result := TICRATE;
end;
const
  french_shiftxform: array[0..127] of Char = (
    #0,
    #1, #2, #3, #4, #5, #6, #7, #8, #9, #10,
    #11, #12, #13, #14, #15, #16, #17, #18, #19, #20,
    #21, #22, #23, #24, #25, #26, #27, #28, #29, #30,
    #31,
    ' ', '!', '"', '#', '$', '%', '&',
    '"', // shift-'
    '(', ')', '*', '+',
    '?', // shift-,
    '_', // shift--
    '>', // shift-.
    '?', // shift-/
    '0', // shift-0
    '1', // shift-1
    '2', // shift-2
    '3', // shift-3
    '4', // shift-4
    '5', // shift-5
    '6', // shift-6
    '7', // shift-7
    '8', // shift-8
    '9', // shift-9
    '/',
    '.', // shift-;
    '<',
    '+', // shift-=
    '>', '?', '@',
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N',
    'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    '[', // shift-[
    '!', // shift-backslash - OH MY GOD DOES WATCOM SUCK
    ']', // shift-]
    '"', '_',
    '''', // shift-`
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N',
    'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    '{', '|', '}', '~', #127
  );

const
  english_shiftxform: array[0..127] of Char = (
    #0,
    #1, #2, #3, #4, #5, #6, #7, #8, #9, #10,
    #11, #12, #13, #14, #15, #16, #17, #18, #19, #20,
    #21, #22, #23, #24, #25, #26, #27, #28, #29, #30,
    #31,
    ' ', '!', '"', '#', '$', '%', '&',
    '"', // shift-'
    '(', ')', '*', '+',
    '<', // shift-,
    '_', // shift--
    '>', // shift-.
    '?', // shift-/
    ')', // shift-0
    '!', // shift-1
    '@', // shift-2
    '#', // shift-3
    '$', // shift-4
    '%', // shift-5
    '^', // shift-6
    '&', // shift-7
    '*', // shift-8
    '(', // shift-9
    ':',
    ':', // shift-;
    '<',
    '+', // shift-=
    '>', '?', '@',
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N',
    'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    '[', // shift-[
    '!', // shift-backslash - OH MY GOD DOES WATCOM SUCK
    ']', // shift-]
    '"', '_',
    '''', // shift-`
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N',
    'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    '{', '|', '}', '~', #127
  );

const
  frenchKeyMap: array[0..127] of Char = (
    #0,
    #1,#2,#3,#4,#5,#6,#7,#8,#9,#10,
    #11,#12,#13,#14,#15,#16,#17,#18,#19,#20,
    #21,#22,#23,#24,#25,#26,#27,#28,#29,#30,
    #31,
    ' ','!','"','#','$','%','&','%','(',')','*','+',';','-',':','!',
    '0','1','2','3','4','5','6','7','8','9',':','M','<','=','>','?',
    '@','Q','B','C','D','E','F','G','H','I','J','K','L',',','N','O',
    'P','A','R','S','T','U','V','Z','X','Y','W','^','\','$','^','_',
    '@','Q','B','C','D','E','F','G','H','I','J','K','L',',','N','O',
    'P','A','R','S','T','U','V','Z','X','Y','W','^','\','$','^',#127
  );

//==============================================================================
//
// ForeignTranslation
//
//==============================================================================
function ForeignTranslation(ACh: char): char;
begin
  if ACh < #128 then
    result := frenchKeyMap[Ord(ACh)]
  else
    result := ACh;
end;
procedure HU_Ticker;
var
  LI: integer;
  LRc: boolean;
  LC: char;
begin
  dec(fps_ticker);
  if fps_ticker <= 0 then
  begin
    m_fps := TDelphiRoutines.itoa(HU_FPS) + ' fps';
    fps_ticker := TICRATE div 2;
  end;

  // tick down message counter if message is up
  if message_counter <> 0 then
  begin
    dec(message_counter);
    if message_counter = 0 then
    begin
      HUlib_removeLineFromSText(@w_message);
      message_on := w_message.lines[w_message.curline].len > 0;
      if message_on then
        message_counter := HU_MSGTIMEOUT;
      message_nottobefuckedwith := false;
    end;
  end;

  if (showMessages <> 0) or message_dontfuckwithme then
  begin
    // display message if necessary
{$IFDEF DOOM}
    if Assigned(plr) then
      if ((plr._message <> '') and not message_nottobefuckedwith) or
         ((plr._message <> '') and message_dontfuckwithme) then
      begin
        HUlib_addMessageToSText2(@w_message, '', plr._message);
        plr._message := '';
        message_on := true;
        message_counter := HU_MSGTIMEOUT;
        message_nottobefuckedwith := message_dontfuckwithme;
        message_dontfuckwithme := false;
      end;
{$ELSE}
    if ((plr._message <> '') and not message_nottobefuckedwith) or
       ((plr._message <> '') and message_dontfuckwithme) then
    begin
      HUlib_addMessageToSText2(@w_message, '', plr._message);
      plr._message := '';
      message_on := true;
      message_counter := HU_MSGTIMEOUT;
      message_nottobefuckedwith := message_dontfuckwithme;
      message_dontfuckwithme := false;
    end;
{$ENDIF}
  end; // else message_on = false;

  // check for incoming chat characters
  if netgame then
  begin
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not playeringame[LI] then
        continue;
      LC := Chr(players[LI].cmd.chatchar);
      if (LI <> consoleplayer) and (LC <> #0) then
      begin
{$IFDEF STRIFE}
        if LC <= Chr(HU_CHANGENAME) then // [STRIFE]: allow HU_CHANGENAME here
{$ELSE}
        if LC <= Chr(HU_BROADCAST) then
{$ENDIF}
          chat_dest[LI] := LC
        else
        begin
          if (LC >= 'a') and (LC <= 'z') then
            LC := shiftxform[Ord(LC)];
          LRc := HUlib_keyInIText(@w_inputbuffer[LI], Ord(LC));
          if LRc and (Ord(LC) = KEY_ENTER) then
          begin
            if (w_inputbuffer[LI].line.len <> 0) and
               ((Ord(chat_dest[LI]) = consoleplayer + 1) or (Ord(chat_dest[LI]) = HU_BROADCAST)) then
            begin
              HUlib_addMessageToSText(@w_message,
                player_names[LI],
                string(PAnsiChar(@w_inputbuffer[LI].line.line[0])));

              message_nottobefuckedwith := true;
              message_on := true;
              message_counter := HU_MSGTIMEOUT;
{$IF DEFINED(DOOM)}
              if gamemode = commercial then
                S_StartSound(nil, Ord(sfx_radio))
              else
                S_StartSound(nil, Ord(sfx_tink));
{$ELSEIF DEFINED(STRIFE)}
              S_StartSound(nil, Ord(sfx_radio))
{$ENDIF}
            end;
            HUlib_resetIText(@w_inputbuffer[LI]);
          end;
        end;
        players[LI].cmd.chatchar := 0;
      end;
    end;
  end;
end;

const
  QUEUESIZE = 128;

var
  chatchars: array[0..QUEUESIZE - 1] of Char;
  head: integer = 0;
  tail: integer = 0;

//==============================================================================
//
// HU_queueChatChar
//
//==============================================================================
procedure HU_queueChatChar(AC: char);
begin
  if ((head + 1) and (QUEUESIZE - 1)) = tail then
    plr._message := HUSTR_MSGU
  else
  begin
    chatchars[head] := AC;
    head := (head + 1) and (QUEUESIZE - 1);
  end;
end;

//==============================================================================
//
// HU_dequeueChatChar
//
//==============================================================================
function HU_dequeueChatChar: char;
begin
  if head <> tail then
  begin
    result := chatchars[tail];
    tail := (tail + 1) and (QUEUESIZE - 1);
  end
  else
    result := #0;
end;
var
  lastmessage: string;
  shiftdown: boolean = false;
  altdown: boolean = false;
  num_nobrainers: integer = 0;

//==============================================================================
//
// HU_Responder
//
//==============================================================================
function HU_Responder(AEv: Pevent_t): boolean;
var
  LMacromessage: string;
  LC: char;
  LI: integer;
  LNumplayers: integer;
begin
  result := false;

  if AEv.data1 = KEY_RSHIFT then
  begin
    shiftdown := AEv._type = ev_keydown;
    exit;
  end
  else if (AEv.data1 = KEY_RALT) or (AEv.data1 = KEY_LALT) then
  begin
    altdown := AEv._type = ev_keydown;
    exit;
  end;

  if AEv._type <> ev_keydown then
    exit;

  LNumplayers := 0;
  for LI := 0 to MAXPLAYERS - 1 do
    if playeringame[LI] then
      inc(LNumplayers);

  if not chat_on then
  begin
    if AEv.data1 = HU_MSGREFRESH then
    begin
      message_on := true;
      message_counter := HU_MSGTIMEOUT;
      result := true;
    end
    else if netgame and (AEv.data1 = Ord(HU_INPUTTOGGLE)) then
    begin
      result := true;
      chat_on := true;
      HUlib_resetIText(@w_chat);
      HU_queueChatChar(Chr(HU_BROADCAST));
    end
    else if netgame and (LNumplayers > 2) then
    begin
      for LI := 0 to MAXPLAYERS - 1 do
      begin
{$IFDEF STRIFE}
        if key_multi_msgplayer[LI] <> '' then
{$ELSE}
        if destination_keys[LI] <> '' then
{$ENDIF}
        begin
{$IFDEF STRIFE}
          if AEv.data1 = Ord(key_multi_msgplayer[LI][1]) then
{$ELSE}
          if AEv.data1 = Ord(destination_keys[LI][1]) then
{$ENDIF}
          begin
            if playeringame[LI] and (LI <> consoleplayer) then
            begin
              result := true;
              chat_on := true;
              HUlib_resetIText(@w_chat);
              HU_queueChatChar(Chr(LI + 1));
              break;
            end
            else if LI = consoleplayer then
            begin
              inc(num_nobrainers);
              if num_nobrainers < 3 then
                plr._message := HUSTR_TALKTOSELF1
              else if num_nobrainers < 6 then
                plr._message := HUSTR_TALKTOSELF2
              else if num_nobrainers < 9 then
                plr._message := HUSTR_TALKTOSELF3
              else if num_nobrainers < 32 then
                plr._message := HUSTR_TALKTOSELF4
              else
                plr._message := HUSTR_TALKTOSELF5;
            end
          end;
        end;
      end;
    end;
  end
  else
  begin
    LC := Chr(AEv.data1);
    // send a macro
    if altdown then
    begin
      LC := Chr(Ord(LC) - Ord('0'));
      if LC > Chr(9) then
        exit;
      LMacromessage := chat_macros[Ord(LC)];

      // kill last message with a '\n'
      HU_queueChatChar(Chr(KEY_ENTER)); // DEBUG!!!

      // send the macro message
      for LI := 1 to Length(LMacromessage) do
        HU_queueChatChar(LMacromessage[LI]);
      HU_queueChatChar(Chr(KEY_ENTER));

      // leave chat mode and notify that it was sent
      chat_on := false;
      lastmessage := chat_macros[Ord(LC)];
      plr._message := lastmessage;
      result := true;
    end
    else
    begin
      if language = french then
        LC := ForeignTranslation(LC);
      if shiftdown or ((LC >= 'a') and (LC <= 'z')) then
        LC := shiftxform[Ord(LC)];
      result := HUlib_keyInIText(@w_chat, Ord(LC));
      if result then
        HU_queueChatChar(LC);
      if Ord(LC) = KEY_ENTER then
      begin
        chat_on := false;
        if w_chat.line.len <> 0 then
        begin
          lastmessage := string(PAnsiChar(@w_chat.line.line[0]));
          plr._message := lastmessage;
        end
      end
      else if Ord(LC) = KEY_ESCAPE then
        chat_on := false;
    end;
  end;
end;
var
  lump_trn: Integer = -2;

//==============================================================================
//
// HU_WriteText
// Write a string using the hu_font, use white for numeric characters
//
//==============================================================================
function HU_WriteText(AX, AY: integer; const AStr: string; const AHighlightnums: boolean): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCurrchar: char;
  LCx: integer;
  LCy: integer;
  LLen: integer;
  LOldtranslation, LNewtranslation: PByteArray;
  LDowhite: boolean;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  if lump_trn < 0 then
    lump_trn := W_GetNumForName('TRN_MENU');

  LOldtranslation := v_translation;
  LNewtranslation := W_CacheLumpNum(lump_trn, PU_STATIC);

  LDowhite := False;

  while true do
  begin
    if LCh > LLen then
      break;

    LCurrchar := AStr[LCh];
    LC := Ord(LCurrchar);
    inc(LCh);

    if AHighlightnums then
      LDowhite := LDowhite or CharInSet(LCurrchar, ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(TDelphiRoutines.toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;

    if LDowhite then
      v_translation := LNewtranslation
    else
      v_translation := LOldtranslation;

    V_DrawPatch(LCx, LCy, SCN_FG, hu_font[LC], true);

    LCx := LCx + LW;
  end;

  Z_ChangeTag(LNewtranslation, PU_CACHE);
  v_translation := LOldtranslation;

  result.x := LCx;
  result.y := LCy;
end;

var
  LegacyPatches: array[0..HU_FONTSIZE - 1] of patch_t;
  LegacyYellowPatches: array[0..HU_FONTSIZE - 1] of patch_t;

procedure Legacy_MakeFonts(const AWidths: array of Integer);
var
  LI: Integer;
begin
  for LI := 0 to HU_FONTSIZE - 1 do
  begin
    LegacyPatches[LI].width := AWidths[LI mod Length(AWidths)];
    LegacyPatches[LI].height := LI + 1;
    hu_font[LI] := @LegacyPatches[LI];
    LegacyYellowPatches[LI].width := AWidths[(LI + 3) mod Length(AWidths)];
    LegacyYellowPatches[LI].height := 100 + LI;
    yfont[LI] := @LegacyYellowPatches[LI];
  end;
end;

procedure Legacy_Start(const ATitle: string);
var
  LI: integer;
begin
  plr := @players[consoleplayer];
  message_on := false;
  message_dontfuckwithme := false;
  message_nottobefuckedwith := false;
  chat_on := false;

  // create the message widget
  HUlib_initSText(@w_message,
    HU_MSGX, HU_MSGY, HU_MSGHEIGHT,
    @hu_font,
    Ord(HU_FONTSTART), @message_on);

  // create the map title widget
  HUlib_initTextLine(@w_title,
    0, 167 - hu_font[0].height,
    @hu_font,
    Ord(HU_FONTSTART));

  HUlib_initTextLine(@w_leveltime,
    0, 167 - 2 * hu_font[0].height,
    @hu_font,
    Ord(HU_FONTSTART));

  for LI := 1 to Length(ATitle) do
    HUlib_addCharToTextLine(@w_title, ATitle[LI]);

  // create the chat widget
  HUlib_initIText(@w_chat,
    HU_MSGX, HU_MSGY + HU_MSGHEIGHT * (hu_font[0].height + 1),
    @hu_font,
    Ord(HU_FONTSTART), @chat_on);

  // create the inputbuffer widgets
  for LI := 0 to MAXPLAYERS - 1 do
    HUlib_initIText(@w_inputbuffer[LI], 0, 0, nil, 0, @always_off);
end;

procedure Legacy_ResetState;
var
  LI: Integer;
begin
  // what the old code kept in globals of its own between two games
  shiftdown := false;
  altdown := false;
  num_nobrainers := 0;
  lastmessage := '';
  head := 0;
  tail := 0;
  fpshead := -1;
  fpshead2 := -1;
  for LI := 0 to QUEUESIZE - 1 do
    chatchars[LI] := #0;
end;

procedure Legacy_Init;
var
  LI: integer;
begin
  if language = french then
  begin
    for LI := 0 to 127 do
      shiftxform[LI] := french_shiftxform[LI];
  end
  else
  begin
    for LI := 0 to 127 do
      shiftxform[LI] := english_shiftxform[LI];
  end;
  for LI := 0 to FPSSIZE - 1 do
    FPSHISTORY[LI] := 0;
  for LI := 0 to FPSSIZE2 - 1 do
    FPSHISTORY2[LI] := 0;
end;

procedure Legacy_UpdateLevelTime(const ALevelTime: Integer);
var
  LI, LTime: integer;
  LLt: string;
begin
    repeat
    until not HUlib_delCharFromTextLine(@w_leveltime);
    LTime := ALevelTime div TICRATE;
    LLt := TDelphiRoutines.IntToStrZfill(2, LTime mod 60);
    LTime := LTime div 60;
    LLt := TDelphiRoutines.IntToStrZfill(2, LTime mod 60) + ':' + LLt;
    LTime := LTime div 60;
    LLt := 'Time: ' + TDelphiRoutines.IntToStrZfill(2, LTime) + ':' + LLt;

    for LI := 1 to Length(LLt) do
      HUlib_addCharToTextLine(@w_leveltime, LLt[LI]);
end;

function Legacy_CrosshairIndex(const AHasTarget, AFriend: Boolean; const ALevelTime, ACrossTic: Integer): Integer;
begin
  if not AHasTarget then
    Result := 0
  else if AFriend then
    Result := 0
  else
    Result := (((ALevelTime - ACrossTic) div 8) mod 4) + 1;
end;

function Legacy_CrosshairOffset(const ALookDir, AViewWidth: Integer): Integer;
begin
  if ALookDir < 128 then
    Result := ALookDir * AViewWidth div 40
  else
    Result := - (255 - ALookDir) * AViewWidth div 40;
end;

function Legacy_Title(const ANames: array of string; const AEpisode, AMap: Integer): string;
var
  LX: integer;
begin
  LX := (AEpisode - 1) * 9 + AMap - 1;
  if TDelphiRoutines.IsIntegerInRange(LX, 0, High(ANames)) then
    result := ANames[LX]
  else
    TTextFormatter.Sprintf(result, 'Episode %d - Map %d', [AEpisode, AMap]);
end;

function Legacy_Title2(const ANames: array of string; const AMap: Integer): string;
begin
  if TDelphiRoutines.IsIntegerInRange(AMap, 1, Length(ANames)) then
    result := ANames[AMap - 1]
  else
    TTextFormatter.Sprintf(result, 'Map %d', [AMap]);
end;

end.
