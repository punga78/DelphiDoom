{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the printed text of the client console      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_ConsolePrint, Con_Linefeed, Con_ClearNotify, Con_CheckResize, Con_PageUp,}
{  Con_PageDown, Con_Top, Con_Bottom, Con_Clear_f and the lines picked by      }
{  Con_DrawSolidConsole and Con_DrawNotify (cl_console.c).                     }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.ScrollBuffer;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   con.text: a ring of 420 lines of 78 cells (color in the high byte, character in the low one) with the time of
  ///   the last 4 lines for the notify ones. A screen of 640x480 never resizes it. The view stays where the player
  ///   scrolled it while new lines are printed, also after the console is closed and opened again.
  ///   As in the C compiled with a signed char, a character from 128 to 255 breaks a word and is always white
  /// </summary>
  TQ3ConsoleScrollBuffer = class(TInterfacedObject, IQ3ConsoleTranscript, IQ3ConsoleNotify, IQ3ConsoleLines,
    IQ3ConsoleScrolling)
  strict private
    const
      // SCREEN_WIDTH / SMALLCHAR_WIDTH - 2 and CON_TEXTSIZE / linewidth
      LINE_WIDTH = 78;
      TOTAL_LINES = 32768 div LINE_WIDTH;
      NOTIFY_LINES = 4;
      SCROLL_LINES = 2;
      WHITE = 7;
      BLANK = (WHITE shl 8) or Ord(' ');
      SKIP_NOTIFY: AnsiString = '[skipnotify]';
    var
      FMilliseconds: TFunc<Integer>;
      FCells: TArray<Word>;
      FCurrent: Integer;
      FColumn: Integer;
      // con.display: the line at the bottom of the view
      FDisplay: Integer;
      // cls.realtime of the line; 0: not a notify line
      FTimes: array[0..NOTIFY_LINES - 1] of Integer;
    procedure ClearLine(ALine: Integer);
    procedure LimitBackScroll;
    function CopyLine(ALine: Integer): TQ3ConsoleCells;
    procedure Linefeed(ASkipNotify: Boolean);
    procedure PutChar(AChar: Byte; AColor: Integer; ASkipNotify: Boolean);
    procedure MarkEnd(ASkipNotify: Boolean);
    class function IsColorString(const AText: AnsiString; AIndex: Integer): Boolean; static;
    class function WordLength(const AText: AnsiString; AIndex: Integer): Integer; static;
  public
    /// <summary>AMilliseconds is cls.realtime. EArgumentNilException if it is missing</summary>
    constructor Create(const AMilliseconds: TFunc<Integer>);
    /// <inheritdoc/>
    procedure Print(const AText: AnsiString);
    /// <inheritdoc/>
    procedure ClearNotify;
    /// <inheritdoc/>
    function LineFromBottom(ARow: Integer; out ACells: TQ3ConsoleCells): Boolean;
    /// <inheritdoc/>
    function NotifyLines(ADurationMilliseconds: Single): TArray<TQ3ConsoleCells>;
    /// <inheritdoc/>
    function IsScrolledBack: Boolean;
    /// <inheritdoc/>
    procedure PageUp;
    /// <inheritdoc/>
    procedure PageDown;
    /// <inheritdoc/>
    procedure ScrollTop;
    /// <inheritdoc/>
    procedure ScrollBottom;
    /// <summary>
    ///   The command "clear" (Con_Clear_f): every line of the ring becomes blank and the view goes to the last one.
    ///   The place where the next character goes and the times of the notify lines stay
    /// </summary>
    procedure Clear;
  end;

implementation

{ TQ3ConsoleScrollBuffer }

constructor TQ3ConsoleScrollBuffer.Create(const AMilliseconds: TFunc<Integer>);
var
  LIndex: Integer;
begin
  inherited Create;
  if not Assigned(AMilliseconds) then
    raise EArgumentNilException.Create('AMilliseconds');
  FMilliseconds := AMilliseconds;
  SetLength(FCells, TOTAL_LINES * LINE_WIDTH);
  for LIndex := 0 to High(FCells) do
    FCells[LIndex] := BLANK;
  // Con_CheckResize: the first line printed is the last of the ring
  FCurrent := TOTAL_LINES - 1;
  FDisplay := FCurrent;
end;

// Q_IsColorString
class function TQ3ConsoleScrollBuffer.IsColorString(const AText: AnsiString; AIndex: Integer): Boolean;
begin
  Result := (AText[AIndex] = '^') and (AIndex < Length(AText)) and (AText[AIndex + 1] <> #0) and
    (AText[AIndex + 1] <> '^');
end;

// the characters before a blank, a control character or (signed char) a high one; the color codes count
class function TQ3ConsoleScrollBuffer.WordLength(const AText: AnsiString; AIndex: Integer): Integer;
begin
  Result := 0;
  while (Result < LINE_WIDTH) and (AIndex + Result <= Length(AText)) and
    (Ord(AText[AIndex + Result]) > Ord(' ')) and (Ord(AText[AIndex + Result]) < 128) do
    Inc(Result);
end;

procedure TQ3ConsoleScrollBuffer.ClearLine(ALine: Integer);
var
  LStart: Integer;
  LIndex: Integer;
begin
  LStart := (ALine mod TOTAL_LINES) * LINE_WIDTH;
  for LIndex := LStart to LStart + LINE_WIDTH - 1 do
    FCells[LIndex] := BLANK;
end;

function TQ3ConsoleScrollBuffer.CopyLine(ALine: Integer): TQ3ConsoleCells;
begin
  Result := Copy(FCells, (ALine mod TOTAL_LINES) * LINE_WIDTH, LINE_WIDTH);
end;

procedure TQ3ConsoleScrollBuffer.Linefeed(ASkipNotify: Boolean);
begin
  if ASkipNotify then
    FTimes[FCurrent mod NOTIFY_LINES] := 0
  else
    FTimes[FCurrent mod NOTIFY_LINES] := FMilliseconds();
  FColumn := 0;
  // a view scrolled back does not move
  if FDisplay = FCurrent then
    Inc(FDisplay);
  Inc(FCurrent);
  ClearLine(FCurrent);
end;

procedure TQ3ConsoleScrollBuffer.PutChar(AChar: Byte; AColor: Integer; ASkipNotify: Boolean);
var
  LCell: Word;
begin
  // (color << 8) | c with a negative c: the sign fills the color
  if AChar >= 128 then
    LCell := $FF00 or AChar
  else
    LCell := (AColor shl 8) or AChar;
  FCells[(FCurrent mod TOTAL_LINES) * LINE_WIDTH + FColumn] := LCell;
  Inc(FColumn);
  if FColumn >= LINE_WIDTH then
    Linefeed(ASkipNotify);
end;

// the line being written has a time too
procedure TQ3ConsoleScrollBuffer.MarkEnd(ASkipNotify: Boolean);
var
  LPrevious: Integer;
begin
  if not ASkipNotify then
  begin
    FTimes[FCurrent mod NOTIFY_LINES] := FMilliseconds();
    Exit;
  end;
  LPrevious := FCurrent mod NOTIFY_LINES - 1;
  if LPrevious < 0 then
    LPrevious := NOTIFY_LINES - 1;
  FTimes[LPrevious] := 0;
end;

procedure TQ3ConsoleScrollBuffer.Print(const AText: AnsiString);
var
  LIndex: Integer;
  LColor: Integer;
  LWord: Integer;
  LChar: Byte;
  LSkipNotify: Boolean;
begin
  LIndex := 1;
  LSkipNotify := Copy(AText, 1, Length(SKIP_NOTIFY)) = SKIP_NOTIFY;
  if LSkipNotify then
    Inc(LIndex, Length(SKIP_NOTIFY));
  LColor := WHITE;
  while (LIndex <= Length(AText)) and (AText[LIndex] <> #0) do
  begin
    if IsColorString(AText, LIndex) then
    begin
      // ColorIndex: the signed char gives the same three bits
      LColor := (Ord(AText[LIndex + 1]) - Ord('0')) and 7;
      Inc(LIndex, 2);
      Continue;
    end;
    LWord := WordLength(AText, LIndex);
    if (LWord <> LINE_WIDTH) and (FColumn + LWord >= LINE_WIDTH) then
      Linefeed(LSkipNotify);
    LChar := Ord(AText[LIndex]);
    Inc(LIndex);
    case LChar of
      10:
        Linefeed(LSkipNotify);
      13:
        FColumn := 0;
    else
      PutChar(LChar, LColor, LSkipNotify);
    end;
  end;
  MarkEnd(LSkipNotify);
end;

procedure TQ3ConsoleScrollBuffer.ClearNotify;
var
  LIndex: Integer;
begin
  for LIndex := 0 to NOTIFY_LINES - 1 do
    FTimes[LIndex] := 0;
end;

function TQ3ConsoleScrollBuffer.LineFromBottom(ARow: Integer; out ACells: TQ3ConsoleCells): Boolean;
var
  LLine: Integer;
begin
  ACells := nil;
  LLine := FDisplay;
  // a line with nothing on it yet is not shown
  if FColumn = 0 then
    Dec(LLine);
  Dec(LLine, ARow);
  Result := (ARow >= 0) and (LLine >= 0) and (FCurrent - LLine < TOTAL_LINES);
  if Result then
    ACells := CopyLine(LLine);
end;

function TQ3ConsoleScrollBuffer.NotifyLines(ADurationMilliseconds: Single): TArray<TQ3ConsoleCells>;
var
  LLine: Integer;
  LTime: Integer;
  LNow: Integer;
  LCount: Integer;
begin
  SetLength(Result, NOTIFY_LINES);
  LCount := 0;
  LNow := FMilliseconds();
  for LLine := FCurrent - NOTIFY_LINES + 1 to FCurrent do
  begin
    LTime := FTimes[LLine mod NOTIFY_LINES];
    if (LTime <> 0) and (LNow - LTime <= ADurationMilliseconds) then
    begin
      Result[LCount] := CopyLine(LLine);
      Inc(LCount);
    end;
  end;
  SetLength(Result, LCount);
end;

function TQ3ConsoleScrollBuffer.IsScrolledBack: Boolean;
begin
  Result := FDisplay <> FCurrent;
end;

procedure TQ3ConsoleScrollBuffer.LimitBackScroll;
begin
  if FCurrent - FDisplay >= TOTAL_LINES then
    FDisplay := FCurrent - TOTAL_LINES + 1;
end;

procedure TQ3ConsoleScrollBuffer.PageUp;
begin
  Dec(FDisplay, SCROLL_LINES);
  LimitBackScroll;
end;

procedure TQ3ConsoleScrollBuffer.PageDown;
begin
  Inc(FDisplay, SCROLL_LINES);
  if FDisplay > FCurrent then
    FDisplay := FCurrent;
end;

// as in the C the top is the line TOTAL_LINES until the ring is full twice: only the first lines printed are seen,
// and with nothing printed yet the view is past the last line
procedure TQ3ConsoleScrollBuffer.ScrollTop;
begin
  FDisplay := TOTAL_LINES;
  LimitBackScroll;
end;

procedure TQ3ConsoleScrollBuffer.ScrollBottom;
begin
  FDisplay := FCurrent;
end;

procedure TQ3ConsoleScrollBuffer.Clear;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FCells) do
    FCells[LIndex] := BLANK;
  ScrollBottom;
end;

end.
