{******************************************************************************}
{                                                                              }
{  DelphiDoom: ide library - the contracts with the system                     }
{  Copyright (C) 2016-2022 by Jim Valavanis (original DD_IDE)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ide.Intf;

interface

uses
  System.SysUtils,
  DelphiDoom.Ide.Types;

type
  /// <summary>
  ///   The files and folders the ide touches. Nothing here raises: a call that fails gives false,
  ///   and the caller writes the message (as the old code did)
  /// </summary>
  IIdeFileSystem = interface
    /// <summary>Tells whether a file exists</summary>
    ['{5B2E6C1A-7D34-4F6B-9A0E-3C41D8E2F701}']
    function FileExists(const APath: string): Boolean;
    /// <summary>Tells whether a folder exists</summary>
    function DirectoryExists(const APath: string): Boolean;
    /// <summary>Gives the full path, relative to the current folder of the ide</summary>
    function ExpandFileName(const APath: string): string;
    /// <summary>Creates an empty file (or empties it)</summary>
    function TryCreateEmptyFile(const APath: string): Boolean;
    /// <summary>Reads every byte of a file</summary>
    function TryReadAllText(const APath: string; out AText: AnsiString): Boolean;
    /// <summary>Writes every byte, replacing the file</summary>
    function TryWriteAllText(const APath: string; const AText: AnsiString): Boolean;
    /// <summary>Copies a file; a missing source gives an empty target</summary>
    function TryCopyFile(const ASource, ATarget: string): Boolean;
    /// <summary>Changes the current folder, on which the relative paths of the project rest</summary>
    function TrySetCurrentDirectory(const APath: string): Boolean;
    /// <summary>Creates a folder</summary>
    function TryCreateDirectory(const APath: string): Boolean;
    /// <summary>Loads a text file the way a string list does (line breaks become CR LF)</summary>
    function TryLoadTextFile(const APath: string; out AText: string): Boolean;
    /// <summary>Saves a text file the way a string list does</summary>
    function TrySaveTextFile(const APath: string; const AText: string): Boolean;
    /// <summary>The folder of the program, with the trailing separator</summary>
    function ProgramFolder: string;
  end;

  /// <summary>The message list of the ide</summary>
  IIdeLog = interface
    /// <summary>Adds a message of the given kind</summary>
    ['{0F8A3D52-91C6-4E07-B4A8-62D5E9C13B04}']
    procedure Write(const AKind: TIdeMessageKind; const AText: string);
    /// <summary>Adds a message made from a format string and its arguments</summary>
    procedure WriteFormat(const AKind: TIdeMessageKind; const AFormat: string;
      const AArguments: array of const);
  end;

  /// <summary>The time of the day (the backup of a file carries the date)</summary>
  IIdeClock = interface
    /// <summary>Gives the current time</summary>
    ['{A4C7E190-3B5D-42F8-8E6A-71D0B3F9C205}']
    function Now: TDateTime;
  end;

  /// <summary>The "please wait" cursor</summary>
  IIdeBusy = interface
    /// <summary>Shows the wait cursor</summary>
    ['{D3916B7E-5A02-4C48-B1F3-8E7A2C0D6406}']
    procedure Enter;
    /// <summary>Restores the normal cursor</summary>
    procedure Leave;
  end;

  /// <summary>The questions and the notices the ide puts to the user</summary>
  IIdeMessageDialogs = interface
    /// <summary>Asks whether to save the changes and gives the answer of the user</summary>
    ['{7E01B5A3-C842-4D69-9F17-A3D6850E2B07}']
    function AskSaveChanges(const AQuestion: string): TIdeConfirmation;
    /// <summary>Shows the about box with the text</summary>
    procedure ShowAbout(const AText: string);
  end;

  /// <summary>The file pickers; each gives false if the user cancels</summary>
  IIdeFileDialogs = interface
    /// <summary>Asks for a project file to open</summary>
    ['{19B8F4D6-2E73-4A51-8C0D-5F9E7A1B3808}']
    function PickProjectToOpen(out AFileName: string): Boolean;
    /// <summary>Asks for a project file to save to</summary>
    function PickProjectToSave(out AFileName: string): Boolean;
    /// <summary>Asks for the files to add to the project, of the given kind</summary>
    function PickItemsToAdd(const AKind: TIdeItemKind; out AFileNames: TArray<string>): Boolean;
    /// <summary>Asks for the pk3 file to write</summary>
    function PickPk3ToSave(out AFileName: string): Boolean;
    /// <summary>Asks for the file to write the messages to</summary>
    function PickMessagesFileToSave(out AFileName: string): Boolean;
  end;

  /// <summary>The file picker of the compiled code of a script (each editor has its own)</summary>
  IIdePCodeDialog = interface
    /// <summary>Asks for the file to write the compiled code to, proposing a default name</summary>
    ['{F1A47C8E-2D95-4B03-86E7-0C5B3D9A1E0F}']
    function PickPCodeFileToSave(const ADefaultName: string; out AFileName: string): Boolean;
  end;

  /// <summary>The clipboard</summary>
  IIdeClipboard = interface
    /// <summary>Puts the text on the clipboard</summary>
    ['{6C3D9A02-F5B1-4E84-A7D3-0B28E1C94909}']
    procedure SetText(const AText: string);
  end;

  /// <summary>A zip (pk3) file that is being built</summary>
  IIdeArchive = interface
    /// <summary>Adds a file to the archive with the given name, content and date</summary>
    ['{B2F7A0E4-8D19-4C36-95A2-E4C3D6107A0A}']
    procedure AddFile(const AName: string; const AData: AnsiString; const ADate: TDateTime);
    /// <summary>Writes the archive to a file</summary>
    procedure SaveToFile(const AFileName: string);
  end;

  /// <summary>Makes an empty archive</summary>
  TIdeArchiveFactory = reference to function: IIdeArchive;

  /// <summary>The script compiler (the ddc_*.dll of the game)</summary>
  IIdeScriptCompiler = interface
    ['{E8A5C13F-4B72-4D90-A6E1-93F0B2D58C0B}']
    /// <summary>Compiles a script. The messages hold the warnings or the errors, one per line</summary>
    function Compile(const AGame, ASource: string; out APCode, AMessages: string): Boolean;
    /// <summary>Turns the compiled code back into text</summary>
    function Disassemble(const AGame, APCode: string): string;
  end;

  /// <summary>
  ///   What the compiler library of a game knows: its functions, constants, classes, actors
  ///   and sprites. A game that is not available gives false
  /// </summary>
  IIdeGameLibrary = interface
    ['{3A9E7D05-B1C8-4F2A-8D64-C07E5B93F10C}']
    /// <summary>Keeps the library of a game loaded until Close, for the calls that follow</summary>
    procedure Open(const AGame: string);
    /// <summary>Releases the library kept loaded by Open</summary>
    procedure Close;
    /// <summary>Gives the lines of a kind of library data of a game</summary>
    function TryGetLines(const AData: TIdeLibraryData; const AGame: string;
      out ALines: TArray<string>): Boolean;
    /// <summary>Gives the declarations of the functions of the units of a game</summary>
    function TryGetUnitFunctions(const AGame: string;
      out AUnits: TArray<TIdeUnitDeclarations>): Boolean;
  end;

  /// <summary>Who shows a document: it is told when the text changes</summary>
  IIdeDocumentObserver = interface
    /// <summary>Called with the new text when the document changes</summary>
    ['{C5B09E27-6A3F-4D18-BE72-1F84D0A6350D}']
    procedure DocumentChanged(const AData: AnsiString);
  end;

  /// <summary>What an item of a project asks of the project that holds it</summary>
  IIdeProjectContext = interface
    /// <summary>Gives the name of the project file</summary>
    ['{84D1E6B9-0C57-4A23-9E8F-5D2B7A63C10E}']
    function GetFileName: string;
    /// <summary>Gives the game of the project</summary>
    function GetGame: string;
    /// <summary>The name of the project file</summary>
    property FileName: string read GetFileName;
    /// <summary>The game of the project</summary>
    property Game: string read GetGame;
  end;

implementation

end.
