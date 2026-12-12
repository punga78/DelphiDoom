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
  ///   field_t: a line of 8 bit characters with a cursor, of which a window of 78 columns is shown. Always in insert
  ///   mode; no paste, no overstrike
  /// </summary>
  TQ3ConsoleField = class
  strict private
    const
      // MAX_EDIT_LINE less the final zero, and g_console_field_width
      MAXIMUM_LENGTH = 255;
      WIDTH_IN_CHARS = 78;
    var
      FText: AnsiString;
      FCursor: Integer;
      FScroll: Integer;
  public
    /// <summary>Field_Clear</summary>
    procedure Clear;
    /// <summary>A typed character at the cursor; control characters are ignored, and all on a full line</summary>
    procedure Insert(AChar: AnsiChar);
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
  end;

implementation

uses
  System.Math;

{ TQ3ConsoleField }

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
  if FCursor >= WIDTH_IN_CHARS then
    Inc(FScroll);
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
  if (FCursor >= FScroll + WIDTH_IN_CHARS) and (FCursor <= Length(FText)) then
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
  FScroll := Max(0, FCursor - WIDTH_IN_CHARS + 1);
end;

function TQ3ConsoleField.VisibleText(out ACursorColumn: Integer): AnsiString;
var
  LLength: Integer;
  LDrawLength: Integer;
  LPrestep: Integer;
begin
  LDrawLength := WIDTH_IN_CHARS;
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
