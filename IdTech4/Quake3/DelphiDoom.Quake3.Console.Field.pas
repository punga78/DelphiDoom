{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the edit line of the console               }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Field_CharEvent, Field_KeyDownEvent, Field_VariableSizeDraw (cl_keys.c).   }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Field;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   field_t: a line of 8 bit characters with a cursor, of which a window of WidthInChars columns is shown.
  ///   Always in insert mode; no overstrike
  /// </summary>
  TQ3ConsoleField = class
  strict private
    const
      // MAX_EDIT_LINE less the final zero
      MAXIMUM_LENGTH = 255;
      // g_console_field_width
      CONSOLE_WIDTH = 78;
    var
      FText: AnsiString;
      FCursor: Integer;
      FScroll: Integer;
      FWidthInChars: Integer;
    procedure CharacterEvent(AChar: AnsiChar);
  public
    /// <summary>An empty line as wide as the one of the console</summary>
    constructor Create;
    /// <summary>Field_Clear</summary>
    procedure Clear;
    /// <summary>A typed character at the cursor; control characters are ignored, and all on a full line</summary>
    procedure Insert(AChar: AnsiChar);
    /// <summary>
    ///   Field_Paste: the text of the clipboard typed character by character. It ends at the first line end or
    ///   backspace after the first word; Ctrl+A, C, E and H in it do what they do when typed, the other control
    ///   characters and the bytes from 128 on (negative in the C) are dropped
    /// </summary>
    procedure Paste(const AText: AnsiString);
    /// <summary>Removes the character before the cursor</summary>
    procedure Backspace;
    /// <summary>Removes the character under the cursor</summary>
    procedure Delete;
    /// <summary>The cursor one character back</summary>
    procedure MoveLeft;
    /// <summary>The cursor one character on</summary>
    procedure MoveRight;
    /// <summary>The cursor at the start</summary>
    procedure MoveHome;
    /// <summary>The cursor at the end</summary>
    procedure MoveEnd;
    /// <summary>The characters that are shown and the column of the cursor among them</summary>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
    /// <summary>The line with its cursor, to be kept in the history</summary>
    function State: TQ3ConsoleFieldState;
    /// <summary>
    ///   A line of the history, or a completed one, becomes the one being typed. The cursor and the first column
    ///   stay inside the text; the first column can be past the cursor, as after a completion in the C
    /// </summary>
    procedure Restore(const AState: TQ3ConsoleFieldState);
    /// <summary>The whole line</summary>
    property Text: AnsiString read FText;
    /// <summary>field_t.widthInChars: the columns that are shown. Field_Clear leaves it</summary>
    property WidthInChars: Integer read FWidthInChars write FWidthInChars;
  end;

implementation

uses
  System.Math, System.SysUtils;

{ TQ3ConsoleField }

constructor TQ3ConsoleField.Create;
begin
  inherited Create;
  FWidthInChars := CONSOLE_WIDTH;
end;

procedure TQ3ConsoleField.Clear;
begin
  FText := '';
  FCursor := 0;
  FScroll := 0;
end;

function TQ3ConsoleField.State: TQ3ConsoleFieldState;
begin
  Result.Text := FText;
  Result.Cursor := FCursor;
  Result.Scroll := FScroll;
end;

procedure TQ3ConsoleField.Restore(const AState: TQ3ConsoleFieldState);
begin
  FText := Copy(AState.Text, 1, MAXIMUM_LENGTH);
  FCursor := EnsureRange(AState.Cursor, 0, Length(FText));
  FScroll := EnsureRange(AState.Scroll, 0, Length(FText));
end;

procedure TQ3ConsoleField.Insert(AChar: AnsiChar);
begin
  if (AChar < ' ') or (Length(FText) >= MAXIMUM_LENGTH) then
    Exit;
  System.Insert(AChar, FText, FCursor + 1);
  Inc(FCursor);
  if FCursor >= FWidthInChars then
    Inc(FScroll);
end;

// Field_CharEvent as the paste calls it. A Ctrl+V of the text would paste again for ever in the C: dropped here
procedure TQ3ConsoleField.CharacterEvent(AChar: AnsiChar);
begin
  case AChar of
    #1:
      MoveHome;
    #3:
      Clear;
    #5:
      MoveEnd;
    #8:
      Backspace;
    #32..#127:
      Insert(AChar);
  end;
end;

procedure TQ3ConsoleField.Paste(const AText: AnsiString);
const
  // the delimiters of the strtok of Sys_GetClipboardData
  DELIMITERS = [#8, #10, #13];
var
  LEnd: Integer;
  LIndex: Integer;
begin
  // strtok skips the delimiters before the first word and leaves them where they are
  LEnd := 1;
  while (LEnd <= Length(AText)) and CharInSet(AText[LEnd], DELIMITERS) do
    Inc(LEnd);
  while (LEnd <= Length(AText)) and not CharInSet(AText[LEnd], DELIMITERS) do
    Inc(LEnd);
  for LIndex := 1 to LEnd - 1 do
    CharacterEvent(AText[LIndex]);
end;

procedure TQ3ConsoleField.Backspace;
begin
  if FCursor = 0 then
    Exit;
  System.Delete(FText, FCursor, 1);
  Dec(FCursor);
  if FCursor < FScroll then
    Dec(FScroll);
end;

procedure TQ3ConsoleField.Delete;
begin
  if FCursor < Length(FText) then
    System.Delete(FText, FCursor + 1, 1);
end;

procedure TQ3ConsoleField.MoveLeft;
begin
  if FCursor > 0 then
    Dec(FCursor);
  if FCursor < FScroll then
    Dec(FScroll);
end;

procedure TQ3ConsoleField.MoveRight;
begin
  if FCursor < Length(FText) then
    Inc(FCursor);
  if (FCursor >= FScroll + FWidthInChars) and (FCursor <= Length(FText)) then
    Inc(FScroll);
end;

procedure TQ3ConsoleField.MoveHome;
begin
  FCursor := 0;
  // the C leaves the scroll (only its ctrl-a resets it) and the cursor of a long line goes out of the console
  FScroll := 0;
end;

procedure TQ3ConsoleField.MoveEnd;
begin
  FCursor := Length(FText);
  FScroll := Max(0, FCursor - FWidthInChars + 1);
end;

function TQ3ConsoleField.VisibleText(out ACursorColumn: Integer): AnsiString;
var
  LLength: Integer;
  LDrawLength: Integer;
  LPrestep: Integer;
begin
  LDrawLength := FWidthInChars;
  // the final zero counts: the cursor can stand on it
  LLength := Length(FText) + 1;
  LPrestep := 0;
  if LLength > LDrawLength then
  begin
    if FScroll + LDrawLength > LLength then
      FScroll := Max(0, LLength - LDrawLength);
    LPrestep := FScroll;
  end;
  LDrawLength := Min(LDrawLength, LLength - LPrestep);
  Result := Copy(FText, LPrestep + 1, LDrawLength);
  ACursorColumn := FCursor - LPrestep - (LDrawLength - (Length(Result) + 1));
end;

end.
