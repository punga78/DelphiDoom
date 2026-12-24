{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the text of a file of recorded input      }
{  events                                                                      }
{                                                                              }
{  Written for this repository (Doom 3 has no such file: its demos record the  }
{  usercmds). One event per line, in the order of the frames:                  }
{    <frame> key <name> down|up      a key, named as bind names it             }
{    <frame> char <code>             a typed character                         }
{    <frame> mouse <dx> <dy>         a move of the mouse, raw device units     }
{    <frame> button <1..8> down|up   a mouse button                            }
{    <frame> wheel <notches>         the wheel: positive up, negative down     }
{  Empty lines and the text after a '#' are skipped.                           }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.InputEventFile;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.InputFeed.Types;

type
  /// <summary>
  ///   Reads the text of a file of recorded input events. The frame is the frame of the program in which the event
  ///   reaches the devices (1 is the first frame, the one that runs the <c>+</c> commands of the command line); the
  ///   frames of the lines never go back. A line that is wrong raises <c>ED3HostException</c> with its number.
  /// </summary>
  TD3InputEventFile = class
  strict private
    class function SplitWords(const ALine: AnsiString): TArray<AnsiString>; static;
    class function ToNumber(const AWord: AnsiString; out AValue: Integer): Boolean; static;
    class function ToState(const AWord: AnsiString): Integer; static;
    class function ParseLine(const AWords: TArray<AnsiString>; const AFrame: Integer): TD3InputEvent; static;
  public
    /// <summary>The events of the text, in the order of the lines</summary>
    class function Parse(const AText: AnsiString): TArray<TD3InputEvent>; static;
  end;

implementation

uses
  DelphiDoom.D3Host.KeyNames;

const
  SBadLine = 'input events, line %d: %s';
  SBadFrame = 'the frame must be a number from 1 and not below the frame of the line before';
  SBadKind = 'unknown event "%s"';
  SBadKey = 'unknown key "%s"';
  SBadState = 'expected down or up';
  SBadNumber = 'expected a number';
  SBadButton = 'the mouse button must be 1 to 8';
  SBadCount = 'wrong number of values for "%s"';
  SKindKey: AnsiString = 'key';
  SKindChar: AnsiString = 'char';
  SKindMouse: AnsiString = 'mouse';
  SKindButton: AnsiString = 'button';
  SKindWheel: AnsiString = 'wheel';
  SStateDown: AnsiString = 'down';
  SStateUp: AnsiString = 'up';

class function TD3InputEventFile.SplitWords(const ALine: AnsiString): TArray<AnsiString>;
var
  LWords: TList<AnsiString>;
  LIndex: Integer;
  LStart: Integer;
begin
  LWords := TList<AnsiString>.Create;
  try
    LIndex := 1;
    while LIndex <= Length(ALine) do
    begin
      while (LIndex <= Length(ALine)) and (ALine[LIndex] in [' ', #9]) do
        Inc(LIndex);
      // the rest of the line is a comment
      if (LIndex > Length(ALine)) or (ALine[LIndex] = '#') then
        Break;
      LStart := LIndex;
      while (LIndex <= Length(ALine)) and not (ALine[LIndex] in [' ', #9, '#']) do
        Inc(LIndex);
      LWords.Add(Copy(ALine, LStart, LIndex - LStart));
    end;
    Result := LWords.ToArray;
  finally
    LWords.Free;
  end;
end;

class function TD3InputEventFile.ToNumber(const AWord: AnsiString; out AValue: Integer): Boolean;
begin
  Result := TryStrToInt(string(AWord), AValue);
end;

class function TD3InputEventFile.ToState(const AWord: AnsiString): Integer;
begin
  if SameText(string(AWord), string(SStateDown)) then
    Result := 1
  else if SameText(string(AWord), string(SStateUp)) then
    Result := 0
  else
    raise ED3HostException.Create(SBadState);
end;

class function TD3InputEventFile.ParseLine(const AWords: TArray<AnsiString>; const AFrame: Integer): TD3InputEvent;
var
  LKind: AnsiString;
  LValue: Integer;
  LValue2: Integer;
begin
  LKind := AnsiString(LowerCase(string(AWords[1])));
  if ((LKind = SKindKey) or (LKind = SKindMouse) or (LKind = SKindButton)) and (Length(AWords) <> 4) or
    ((LKind = SKindChar) or (LKind = SKindWheel)) and (Length(AWords) <> 3) then
    raise ED3HostException.CreateFmt(SBadCount, [string(LKind)]);
  if LKind = SKindKey then
  begin
    LValue := TD3KeyNames.StringToKeyNum(AWords[2]);
    if (LValue < 0) or (LValue > 255) then
      raise ED3HostException.CreateFmt(SBadKey, [string(AWords[2])]);
    Result := TD3InputEvent.Make(AFrame, iekKey, LValue, ToState(AWords[3]));
  end
  else if LKind = SKindChar then
  begin
    if not ToNumber(AWords[2], LValue) then
      raise ED3HostException.Create(SBadNumber);
    Result := TD3InputEvent.Make(AFrame, iekChar, LValue);
  end
  else if LKind = SKindMouse then
  begin
    if not ToNumber(AWords[2], LValue) or not ToNumber(AWords[3], LValue2) then
      raise ED3HostException.Create(SBadNumber);
    Result := TD3InputEvent.Make(AFrame, iekMouseMove, LValue, LValue2);
  end
  else if LKind = SKindButton then
  begin
    if not ToNumber(AWords[2], LValue) then
      raise ED3HostException.Create(SBadNumber);
    if (LValue < 1) or (LValue > D3_INPUT_MOUSE_BUTTONS) then
      raise ED3HostException.Create(SBadButton);
    Result := TD3InputEvent.Make(AFrame, iekMouseButton, LValue, ToState(AWords[3]));
  end
  else if LKind = SKindWheel then
  begin
    if not ToNumber(AWords[2], LValue) then
      raise ED3HostException.Create(SBadNumber);
    Result := TD3InputEvent.Make(AFrame, iekWheel, LValue);
  end
  else
    raise ED3HostException.CreateFmt(SBadKind, [string(AWords[1])]);
end;

class function TD3InputEventFile.Parse(const AText: AnsiString): TArray<TD3InputEvent>;
var
  LLines: TStringList;
  LEvents: TList<TD3InputEvent>;
  LIndex: Integer;
  LWords: TArray<AnsiString>;
  LFrame: Integer;
  LLastFrame: Integer;
begin
  LLines := TStringList.Create;
  LEvents := TList<TD3InputEvent>.Create;
  try
    LLines.Text := string(AText);
    LLastFrame := 1;
    for LIndex := 0 to LLines.Count - 1 do
    begin
      LWords := SplitWords(AnsiString(LLines[LIndex]));
      if Length(LWords) = 0 then
        Continue;
      try
        if not ToNumber(LWords[0], LFrame) or (LFrame < LLastFrame) then
          raise ED3HostException.Create(SBadFrame);
        if Length(LWords) < 2 then
          raise ED3HostException.CreateFmt(SBadKind, ['']);
        LEvents.Add(ParseLine(LWords, LFrame));
        LLastFrame := LFrame;
      except
        on E: ED3HostException do
          raise ED3HostException.CreateFmt(SBadLine, [LIndex + 1, E.Message]);
      end;
    end;
    Result := LEvents.ToArray;
  finally
    LEvents.Free;
    LLines.Free;
  end;
end;

end.
