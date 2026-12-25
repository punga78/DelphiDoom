{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - Quake III profile, command line tokenizer     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cmd.c           }
{  (Cmd_TokenizeString, Cmd_Argc, Cmd_Argv, Cmd_Args, Cmd_ArgsFrom, Cmd_Cmd).  }
{  Copyright (C) 1999-2005 id Software, Inc.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.Q3.CommandArguments;

{$I DelphiDoom.Console.inc}

interface

uses
  System.SysUtils,DelphiDoom.Console.Q3.Types, DelphiDoom.Console.Q3.Intf;

type
  /// <summary>
  ///   The tokens of the last command line. Quotes make one token (no escapes), spaces and control
  ///   characters separate, <c>//</c> ends the line, <c>/* */</c> is skipped, at most 1024 tokens are kept.
  ///   Bytes of 128 and above count as separators: the original reads a signed <c>char</c>, so they
  ///   are negative and "below a space". Text ends at the first NUL, as a C string. Unlike the original
  ///   nothing is limited by the sizes of its static buffers (<c>Cmd_Args</c> overflows its 1024
  ///   characters)
  /// </summary>
  TQ3CommandArguments = class(TInterfacedObject, IQ3CommandArguments)
  strict private
    FTokens: TArray<AnsiString>;
    FCount: Integer;
    FCommand: AnsiString;
    class function IsSeparator(AChar: AnsiChar): Boolean; static; inline;
    procedure AddToken(const AToken: AnsiString);
    function Join(AFrom: Integer): AnsiString;
  public
    /// <summary>
    /// Creates the tokenizer with room for the maximum number of tokens (Q3_MAX_STRING_TOKENS).
    /// </summary>
    constructor Create;
    /// <summary>
    /// Cmd_TokenizeString: splits a command line into tokens, replacing the previous ones.
    /// Separators are characters up to the space; a double quoted part is one token; "//" ends the
    /// line and "/* */" is skipped. The text is cut at the first NUL, the full line is kept for
    /// Cmd, and tokenizing stops at the token limit.
    /// </summary>
    procedure Tokenize(const AText: AnsiString);
    /// <summary>
    /// Number of tokens of the last line.
    /// </summary>
    function Count: Integer;
    /// <summary>
    /// The token at the index; an empty string when the index is out of range.
    /// </summary>
    function Argv(AIndex: Integer): AnsiString;
    /// <summary>
    /// All tokens except the first, joined with single spaces (Cmd_Args).
    /// </summary>
    function Args: AnsiString;
    /// <summary>
    /// Tokens from the index to the last, joined with single spaces; a negative index is taken as
    /// 0.
    /// </summary>
    function ArgsFrom(AIndex: Integer): AnsiString;
    /// <summary>
    /// The whole line as it was given to Tokenize, cut to the big info string size.
    /// </summary>
    function Cmd: AnsiString;
    /// <summary>
    /// The token cut to fit a buffer of ABufferLength bytes including the terminator. Raises
    /// EQ3ConsoleException if the buffer length is less than 1.
    /// </summary>
    function ArgvBuffer(AIndex, ABufferLength: Integer): AnsiString;
    /// <summary>
    /// Args cut to fit a buffer of ABufferLength bytes including the terminator. Raises
    /// EQ3ConsoleException if the buffer length is less than 1.
    /// </summary>
    function ArgsBuffer(ABufferLength: Integer): AnsiString;
  end;

implementation

{ TQ3CommandArguments }

constructor TQ3CommandArguments.Create;
begin
  inherited Create;
  SetLength(FTokens, Q3_MAX_STRING_TOKENS);
end;

class function TQ3CommandArguments.IsSeparator(AChar: AnsiChar): Boolean;
begin
  // signed char <= ' '
  Result := ShortInt(Ord(AChar)) <= 32;
end;

procedure TQ3CommandArguments.AddToken(const AToken: AnsiString);
begin
  FTokens[FCount] := AToken;
  Inc(FCount);
end;

procedure TQ3CommandArguments.Tokenize(const AText: AnsiString);
var
  LText: AnsiString;
  LLength: Integer;
  LPosition: Integer;
  LToken: AnsiString;

  function CharAt(AIndex: Integer): AnsiChar;
  begin
    if AIndex <= LLength then
      Result := LText[AIndex]
    else
      Result := #0;
  end;

begin
  FCount := 0;
  LText := AText;
  for LPosition := 1 to Length(LText) do
    if LText[LPosition] = #0 then
    begin
      // a NUL ends the C string
      SetLength(LText, LPosition - 1);
      Break;
    end;
  LLength := Length(LText);
  FCommand := Copy(LText, 1, Q3_BIG_INFO_STRING - 1);
  LPosition := 1;
  while True do
  begin
    if FCount = Q3_MAX_STRING_TOKENS then
      Exit;
    while True do
    begin
      while (CharAt(LPosition) <> #0) and IsSeparator(CharAt(LPosition)) do
        Inc(LPosition);
      if CharAt(LPosition) = #0 then
        Exit;
      if (CharAt(LPosition) = '/') and (CharAt(LPosition + 1) = '/') then
        Exit;
      if (CharAt(LPosition) = '/') and (CharAt(LPosition + 1) = '*') then
      begin
        while (CharAt(LPosition) <> #0) and not ((CharAt(LPosition) = '*') and (CharAt(LPosition + 1) = '/')) do
          Inc(LPosition);
        if CharAt(LPosition) = #0 then
          Exit;
        Inc(LPosition, 2);
      end
      else
        Break;
    end;
    if CharAt(LPosition) = '"' then
    begin
      Inc(LPosition);
      LToken := '';
      while (CharAt(LPosition) <> #0) and (CharAt(LPosition) <> '"') do
      begin
        LToken := LToken + CharAt(LPosition);
        Inc(LPosition);
      end;
      AddToken(LToken);
      if CharAt(LPosition) = #0 then
        Exit;
      Inc(LPosition);
      Continue;
    end;
    LToken := '';
    while (CharAt(LPosition) <> #0) and not IsSeparator(CharAt(LPosition)) do
    begin
      if CharAt(LPosition) = '"' then
        Break;
      if (CharAt(LPosition) = '/') and ((CharAt(LPosition + 1) = '/') or (CharAt(LPosition + 1) = '*')) then
        Break;
      LToken := LToken + CharAt(LPosition);
      Inc(LPosition);
    end;
    AddToken(LToken);
    if CharAt(LPosition) = #0 then
      Exit;
  end;
end;

function TQ3CommandArguments.Count: Integer;
begin
  Result := FCount;
end;

function TQ3CommandArguments.Argv(AIndex: Integer): AnsiString;
begin
  if (AIndex < 0) or (AIndex >= FCount) then
    Result := ''
  else
    Result := FTokens[AIndex];
end;

function TQ3CommandArguments.Join(AFrom: Integer): AnsiString;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := AFrom to FCount - 1 do
  begin
    Result := Result + FTokens[LIndex];
    if LIndex <> FCount - 1 then
      Result := Result + ' ';
  end;
end;

function TQ3CommandArguments.Args: AnsiString;
begin
  Result := Join(1);
end;

function TQ3CommandArguments.ArgsFrom(AIndex: Integer): AnsiString;
begin
  if AIndex < 0 then
    AIndex := 0;
  Result := Join(AIndex);
end;

function TQ3CommandArguments.Cmd: AnsiString;
begin
  Result := FCommand;
end;

function TQ3CommandArguments.ArgvBuffer(AIndex, ABufferLength: Integer): AnsiString;
begin
  if ABufferLength < 1 then
    raise EQ3ConsoleException.Create(SQ3ConsoleBufferTooSmall);
  Result := Copy(Argv(AIndex), 1, ABufferLength - 1);
end;

function TQ3CommandArguments.ArgsBuffer(ABufferLength: Integer): AnsiString;
begin
  if ABufferLength < 1 then
    raise EQ3ConsoleException.Create(SQ3ConsoleBufferTooSmall);
  Result := Copy(Args, 1, ABufferLength - 1);
end;

end.
