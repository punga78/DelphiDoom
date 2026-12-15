{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the command line                            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): the "+" lines   }
{  of common.c (Com_ParseCommandLine, Com_AddStartupCommands). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.CommandLine;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Types;

type
  /// <summary>
  ///   The command line as Quake III reads it: every word that starts with "+" begins a console command and the
  ///   words after it, up to the next "+", are its arguments ("+set fs_game baseoa +map oa_dm1 +addbot Sarge 3").
  ///   Added here: -frames N, -noclient, -cgame, -glwindow, -listen, -help and the shortcuts -fs_basepath,
  ///   -fs_homepath and -fs_game that stand for "+set name value"
  /// </summary>
  TQ3CommandLine = class sealed
  strict private
    class function Quote(const AWord: string): string; static;
    class function IsShortcut(const AWord: string): Boolean; static;
  public
    /// <summary>
    ///   False (and the reason in AError) when a word is not understood; AOptions is complete when it is True
    /// </summary>
    class function Parse(const AArguments: array of string; out AOptions: TQ3ProgramOptions;
      out AError: string): Boolean; static;
    /// <summary>
    ///   True for the lines of the set family: they are executed before the server exists
    ///   (Com_StartupVariable), so that the latched variables take the value from the start
    /// </summary>
    class function IsSetCommand(const ALine: AnsiString): Boolean; static;
    /// <summary>True for "safe" and "cvar_restart" (Com_SafeMode): q3config.cfg is not run</summary>
    class function IsSafeCommand(const ALine: AnsiString): Boolean; static;
    /// <summary>True for "connect server": the server is AServerName</summary>
    class function IsConnectCommand(const ALine: AnsiString; out AServerName: string): Boolean; static;
    /// <summary>True for "demo name": the demo is AName</summary>
    class function IsDemoCommand(const ALine: AnsiString; out AName: string): Boolean; static;
    /// <summary>The usage text, one line per entry</summary>
    class function Usage: TArray<string>; static;
    /// <summary>
    ///   The lines of a new start of the program on another game folder (vid_restart after a change of fs_game):
    ///   the "set" and "safe" lines of ACommands, in their order, then "set fs_game" with AGame; the others (map,
    ///   connect, demo, exec ...) are left out
    /// </summary>
    class function RestartCommands(const ACommands: TArray<AnsiString>; const AGame: string): TArray<AnsiString>;
      static;
  end;

implementation

resourcestring
  SMissingValue = 'The option %s needs a value';
  SBadFrames = 'The number of frames "%s" is not a number of zero or more';
  SUnknownWord = 'Unknown argument "%s" (the commands start with +)';
  SCgameNeedsClient = 'The option -cgame needs the client that -noclient takes away';
  SGlWindowNeedsCgame = 'The option -glwindow draws cgame: it needs -cgame';

const
  SHORTCUTS: array[0..2] of string = ('fs_basepath', 'fs_homepath', 'fs_game');

{ TQ3CommandLine }

class function TQ3CommandLine.Quote(const AWord: string): string;
begin
  // the tokenizer of the console reads "text" as one token
  if (AWord = '') or (AWord.IndexOfAny([' ', #9, ';']) >= 0) then
    Result := '"' + AWord + '"'
  else
    Result := AWord;
end;

class function TQ3CommandLine.IsShortcut(const AWord: string): Boolean;
var
  LName: string;
begin
  for LName in SHORTCUTS do
    if SameText(AWord, '-' + LName) then
      Exit(True);
  Result := False;
end;

class function TQ3CommandLine.RestartCommands(const ACommands: TArray<AnsiString>;
  const AGame: string): TArray<AnsiString>;
var
  LLine: AnsiString;
begin
  Result := nil;
  for LLine in ACommands do
    if IsSetCommand(LLine) or IsSafeCommand(LLine) then
      Result := Result + [LLine];
  Result := Result + [AnsiString('set fs_game ' + Quote(AGame))];
end;

class function TQ3CommandLine.IsSafeCommand(const ALine: AnsiString): Boolean;
var
  LName: string;
  LSpace: Integer;
begin
  LSpace := Pos(' ', string(ALine));
  if LSpace = 0 then
    LName := string(ALine)
  else
    LName := Copy(string(ALine), 1, LSpace - 1);
  Result := SameText(LName, 'safe') or SameText(LName, 'cvar_restart');
end;

class function TQ3CommandLine.IsConnectCommand(const ALine: AnsiString; out AServerName: string): Boolean;
const
  PREFIX = 'connect ';
var
  LLine: string;
begin
  LLine := string(ALine);
  Result := SameText(Copy(LLine, 1, Length(PREFIX)), PREFIX);
  AServerName := '';
  if Result then
    AServerName := Trim(Copy(LLine, Length(PREFIX) + 1, MaxInt)).DeQuotedString('"');
  Result := Result and (AServerName <> '');
end;

class function TQ3CommandLine.IsDemoCommand(const ALine: AnsiString; out AName: string): Boolean;
const
  PREFIX = 'demo ';
var
  LLine: string;
begin
  LLine := string(ALine);
  Result := SameText(Copy(LLine, 1, Length(PREFIX)), PREFIX);
  AName := '';
  if Result then
    AName := Trim(Copy(LLine, Length(PREFIX) + 1, MaxInt)).DeQuotedString('"');
  Result := Result and (AName <> '');
end;

class function TQ3CommandLine.IsSetCommand(const ALine: AnsiString): Boolean;
var
  LName: string;
  LSpace: Integer;
begin
  LSpace := Pos(' ', string(ALine));
  if LSpace = 0 then
    LName := string(ALine)
  else
    LName := Copy(string(ALine), 1, LSpace - 1);
  Result := SameText(LName, 'set') or SameText(LName, 'seta') or SameText(LName, 'sets') or
    SameText(LName, 'setu');
end;

class function TQ3CommandLine.Parse(const AArguments: array of string; out AOptions: TQ3ProgramOptions;
  out AError: string): Boolean;
var
  LLines: TArray<AnsiString>;
  LCurrent: string;
  LHasCurrent: Boolean;
  LIndex, LFrames: Integer;
  LWord: string;

  procedure Flush;
  begin
    if LHasCurrent then
    begin
      SetLength(LLines, Length(LLines) + 1);
      LLines[High(LLines)] := AnsiString(LCurrent);
      LHasCurrent := False;
    end;
  end;

begin
  AOptions := Default(TQ3ProgramOptions);
  AOptions.Frames := Q3_FRAMES_UNLIMITED;
  AError := '';
  LHasCurrent := False;
  LCurrent := '';
  LIndex := 0;
  while LIndex <= High(AArguments) do
  begin
    LWord := AArguments[LIndex];
    if (Length(LWord) > 1) and (LWord[1] = '+') then
    begin
      Flush;
      LCurrent := Copy(LWord, 2, MaxInt);
      LHasCurrent := True;
    end
    else if SameText(LWord, '-noclient') then
      AOptions.NoClient := True
    else if SameText(LWord, '-cgame') then
      AOptions.Cgame := True
    else if SameText(LWord, '-glwindow') then
      AOptions.GlWindow := True
    else if SameText(LWord, '-listen') then
      AOptions.Listen := True
    else if SameText(LWord, '-help') or SameText(LWord, '-?') then
      AOptions.Help := True
    else if SameText(LWord, '-frames') or IsShortcut(LWord) then
    begin
      if LIndex = High(AArguments) then
      begin
        AError := Format(SMissingValue, [LWord]);
        Exit(False);
      end;
      Inc(LIndex);
      if SameText(LWord, '-frames') then
      begin
        if not TryStrToInt(AArguments[LIndex], LFrames) or (LFrames < 0) then
        begin
          AError := Format(SBadFrames, [AArguments[LIndex]]);
          Exit(False);
        end;
        AOptions.Frames := LFrames;
      end
      else
      begin
        Flush;
        SetLength(LLines, Length(LLines) + 1);
        LLines[High(LLines)] := AnsiString('set ' + Copy(LWord, 2, MaxInt) + ' ' + Quote(AArguments[LIndex]));
      end;
    end
    else if LHasCurrent then
      LCurrent := LCurrent + ' ' + Quote(LWord)
    else
    begin
      AError := Format(SUnknownWord, [LWord]);
      Exit(False);
    end;
    Inc(LIndex);
  end;
  Flush;
  AOptions.Commands := LLines;
  if AOptions.Cgame and AOptions.NoClient then
  begin
    AError := SCgameNeedsClient;
    Exit(False);
  end;
  if AOptions.GlWindow and not AOptions.Cgame then
  begin
    AError := SGlWindowNeedsCgame;
    Exit(False);
  end;
  Result := True;
end;

class function TQ3CommandLine.Usage: TArray<string>;
begin
  Result := [
    'Quake3Server - dedicated server of Quake III Arena / OpenArena',
    '',
    'Quake3Server.exe +set fs_basepath <folder> +set fs_game baseoa +map oa_dm1 +addbot Sarge 3 -frames 300',
    '',
    '  +<command> [arguments]   a console command (set, map, addbot, map_restart, status, quit ...)',
    '  -fs_basepath <folder>    the folder that holds baseoa (same as +set fs_basepath <folder>)',
    '  -fs_homepath <folder>    where the program may write (default: the temporary folder)',
    '  -fs_game <folder>        the game folder on top of baseoa (default baseoa)',
    '  -frames <n>              stop after n frames of the main loop (default: run until quit)',
    '  -noclient                no client in the process (without it a client joins and sends commands)',
    '  -cgame                   the client runs cgame.qvm on the snapshots (renderer that records, no sound)',
    '  -glwindow                with -cgame: draw with OpenGL in a 640x480 window and play the sound effects',
    '                           (+set s_initsound 0: none); closing the window ends the program',
    '  -listen                  the server is reached over UDP too: port net_port (27960), address net_ip',
    '  +connect <server[:port]> join a server across the network (needs the client)',
    '  -help                    this text',
    '',
    'Exit code: 0 ok, 1 Com_Error of a module, 2 system call not served, 3 other failure, 4 bad command line'];
end;

end.
