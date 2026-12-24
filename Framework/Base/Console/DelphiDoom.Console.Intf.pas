{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - contracts                                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.Intf;

interface

uses
  System.SysUtils, DelphiDoom.Console.Types;

type
  /// <summary>Where the text of the console goes: the engine writes it on the screen (printf)</summary>
  IConsoleOutput = interface
    ['{5E2B71C4-8D03-4A96-B1F7-3C94A06D2E58}']
    /// <summary>AText is written as it is: the line breaks (CR LF) are the caller's</summary>
    procedure Write(const AText: string);
  end;

  /// <summary>
  ///   One variable of the game (an entry of the table "defaults" of the engine). The engine
  ///   implements it on the pointer to the global
  /// </summary>
  IConsoleVariable = interface
    ['{A91D3E60-47B5-4C28-9F0E-D1827B5C6A34}']
    /// <summary>The name in lower case</summary>
    function Name: string;
    /// <summary>
    ///   Type of the value: integer, boolean or string. It decides which pair of accessors is valid.
    /// </summary>
    function Kind: TConsoleVariableKind;
    /// <summary>
    ///   The kinds of game, single player and network, in which the console may change the variable.
    /// </summary>
    function Access: TConsoleAccess;
    /// <summary>
    ///   Current value of an integer variable.
    /// </summary>
    function GetInteger: Integer;
    /// <summary>
    ///   Changes the value of an integer variable. It does not check Access.
    /// </summary>
    procedure SetInteger(AValue: Integer);
    /// <summary>
    ///   Current value of a boolean variable.
    /// </summary>
    function GetBoolean: Boolean;
    /// <summary>
    ///   Changes the value of a boolean variable. It does not check Access.
    /// </summary>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>
    ///   Current value of a string variable.
    /// </summary>
    function GetString: string;
    /// <summary>
    ///   Changes the value of a string variable. It does not check Access.
    /// </summary>
    procedure SetString(const AValue: string);
  end;

  /// <summary>The variables that the console can read and write (without the groups of the table)</summary>
  IConsoleVariableSource = interface
    ['{0C6F8A52-1E37-4D9B-A850-92B4E7D13F06}']
    /// <summary>
    ///   Number of variables.
    /// </summary>
    function Count: Integer;
    /// <summary>
    ///   The variable at a zero-based index, in the order of the table.
    /// </summary>
    function Item(AIndex: Integer): IConsoleVariable;
    /// <summary>AName is in lower case. Nil if there is no such variable</summary>
    function Find(const AName: string): IConsoleVariable;
  end;

  /// <summary>The commands of the console, by name (aliases included)</summary>
  ICommandRegistry = interface
    ['{7D40B2E9-6A18-4F53-8C3D-E5016F9A2B74}']
    /// <summary>
    ///   Registers a command. AName may be a list of names separated by commas ("dir, ls"): the
    ///   handler is registered for each of them. Names are not case sensitive. An empty name is
    ///   ignored; a name already registered gets the new handler
    /// </summary>
    procedure Add(const AName: string; const AHandler: TConsoleCommandHandler);
    /// <summary>
    ///   Looks a command up ignoring case. Returns False if there is none; AHandler is then not assigned.
    /// </summary>
    function Find(const AName: string; out AHandler: TConsoleCommandHandler): Boolean;
    /// <summary>
    ///   True if a command or alias has that name, ignoring case.
    /// </summary>
    function Contains(const AName: string): Boolean;
    /// <summary>The names in upper case, sorted</summary>
    function Names: TArray<string>;
  end;

  /// <summary>Runs the lines that the user types</summary>
  IConsoleInterpreter = interface
    ['{E3B59D17-0A82-4C6F-95D4-7F1280CB3E69}']
    /// <summary>
    ///   A whole line: the first word is the name, then up to two parameters. Gives false if
    ///   there is nothing to run (the engine prints "Unknown command")
    /// </summary>
    function Execute(const ALine: string): Boolean; overload;
    /// <summary>
    ///   Runs the command AName with AParameters, split at the first space into the two parameters.
    /// </summary>
    function Execute(const AName, AParameters: string): Boolean; overload;
    /// <summary>
    ///   Runs the command AName with the two parameters. A name that is not a command is taken as a variable (GET without
    ///   parameters, SET with one); False if there is nothing to run.
    /// </summary>
    function Execute(const AName, AParam1, AParam2: string): Boolean; overload;
  end;

  /// <summary>Runs the commands of a file or of a text (exec, autoexec, the lumps AUTOEXEC)</summary>
  IConsoleScriptRunner = interface
    ['{91A7C0E4-3D58-4B16-A2F9-6E0D5B84C173}']
    /// <summary>
    ///   Runs the lines of a command file, adding .CON if the name as given is not found. An empty name, a missing file
    ///   and a recursive call only print or log a message.
    /// </summary>
    procedure RunFile(const AFileName: string);
    /// <summary>
    ///   Runs each line of AText; empty lines and lines starting with // are skipped.
    /// </summary>
    procedure RunText(const AText: string);
  end;

  /// <summary>The files, as the engine sees them</summary>
  IConsoleFileSystem = interface
    ['{4F83D26B-90E1-47A5-B6C8-1A25E7093D4F}']
    /// <summary>
    ///   The full path of a file name.
    /// </summary>
    function ExpandFileName(const AFileName: string): string;
    /// <summary>
    ///   True if the file is there.
    /// </summary>
    function FileExists(const AFileName: string): Boolean;
    /// <summary>The lines of a text file. Gives an empty array if it can not be read</summary>
    function ReadLines(const AFileName: string): TArray<string>;
  end;

  /// <summary>The files that the utility commands (dir, cd, cat) list and show</summary>
  IConsoleFileLister = interface
    ['{2C6A19E7-D5B3-4F80-A1C4-7B93E5F06D18}']
    /// <summary>The names that match AMask (wildcards allowed), in the order of the disk</summary>
    function FindFiles(const AMask: string): TArray<string>;
    /// <summary>The lines of a text file (the way the engine reads a text file)</summary>
    function ReadTextLines(const AFileName: string): TArray<string>;
    /// <summary>The current directory</summary>
    function CurrentDirectory: string;
  end;

  /// <summary>Opens a web page; the engine leaves the exclusive full screen first</summary>
  IConsoleBrowser = interface
    ['{8E40B7D2-3A1C-49F6-B5E9-0D2C71A84F63}']
    /// <summary>
    ///   Shows the page in the web browser of the system.
    /// </summary>
    procedure OpenWebPage(const AAddress: string);
  end;

  /// <summary>The lumps of the directory, as the lump commands (lumpsize, lumpnum...) see them</summary>
  IConsoleLumpSource = interface
    ['{6B1D94A3-2E7F-4C08-B5A6-3F9C0D81E274}']
    /// <summary>The number of lumps of the directory</summary>
    function Count: Integer;
    /// <summary>The last lump with the name, -1 if there is none</summary>
    function CheckNumForName(const AName: string): Integer;
    /// <summary>The length in bytes of the lump</summary>
    function LengthOf(ALump: Integer): Integer;
    /// <summary>The bytes of the lump</summary>
    function ReadBytes(ALump: Integer): TBytes;
  end;

  /// <summary>Where "savelumptodisk" writes: the folder of the saves and the disk</summary>
  IConsoleLumpFiles = interface
    ['{D40E7C15-9A62-4B3D-8F21-A7B6C95E0318}']
    /// <summary>The name in the folder where the engine keeps its saves</summary>
    function SaveFileName(const AFileName: string): string;
    /// <summary>Writes the bytes to the file; false if it fails</summary>
    function WriteFile(const AFileName: string; const AData: TBytes): Boolean;
  end;

  /// <summary>A group of commands that register themselves in the registry they were made with</summary>
  IConsoleCommandGroup = interface
    ['{F15D82A9-6B03-4E7C-9A24-C8E3B0517D96}']
    /// <summary>
    ///   Adds the commands of the group to its registry.
    /// </summary>
    procedure Register;
  end;

  /// <summary>What the start of the console needs from the engine</summary>
  IConsoleStartupSource = interface
    ['{B2E64F19-7C03-48DA-91B5-D80A3F5E6C27}']
    /// <summary>The file given with "autoexecfile" (it can be empty)</summary>
    function AutoExecFileName: string;
    /// <summary>Whether the default file (Doom32.con ...) is already where the engine keeps its files</summary>
    function DefaultAutoExecExists: Boolean;
    /// <summary>Writes the default file where the engine keeps its files</summary>
    procedure CreateDefaultAutoExec(const ALines: TArray<string>);
    /// <summary>The texts of the lumps called AUTOEXEC, in the order of the directory</summary>
    function AutoExecLumpTexts: TArray<string>;
    /// <summary>The file after "-con" in the command line, empty if there is not</summary>
    function CommandLineFileName: string;
  end;

implementation

end.
