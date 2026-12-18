{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - what the expressions and registers ask of a window}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Regs.Intf;

interface

uses
  DelphiDoom.Scanner.IdParser, DelphiDoom.Gui.WinVar.Base;

type
  /// <summary>The tables of the declarations (<c>declManager->FindType(DECL_TABLE)</c>, <c>TableLookup</c>)</summary>
  IGuiTables = interface
    ['{4D1F6A30-8B7C-4E52-9A13-6C0E5B2D7F01}']
    /// <summary>The index of the table, False if there is none with that name</summary>
    function FindTable(const AName: AnsiString; out AIndex: Integer): Boolean;
    /// <summary>
    ///   The value of the table <c>AIndex</c> (from <c>FindTable</c>) at <c>AValue</c>, as
    ///   <c>idDeclTable::TableLookup</c> does.
    /// </summary>
    function Lookup(const AIndex: Integer; const AValue: Single): Single;
  end;

  /// <summary>The language dictionary (<c>common->GetLanguageDict()->GetString</c>)</summary>
  IGuiLanguage = interface
    ['{4D1F6A30-8B7C-4E52-9A13-6C0E5B2D7F02}']
    /// <summary>
    ///   Translates a text through the language dictionary (<c>idLangDict::GetString</c>): a key such as
    ///   <c>#str_01234</c> becomes the string of the current language.
    /// </summary>
    function GetString(const AText: AnsiString): AnsiString;
  end;

  /// <summary>How the parser of expressions finds and initializes the variables a name refers to</summary>
  IGuiExpressionHost = interface
    ['{4D1F6A30-8B7C-4E52-9A13-6C0E5B2D7F03}']
    /// <summary>
    ///   Finds the variable a name refers to: a built-in one (<c>rect</c>, <c>visible</c>, <c>text</c>, ...)
    ///   or one the window defined; a <c>gui::</c> name always gives a string variable, created if it is new.
    ///   With <c>AFixup</c>, a name of the form <c>window::var</c> is looked up in another window of the
    ///   desktop. nil if nothing matches.
    /// </summary>
    function GetWinVarByName(const AName: AnsiString; const AFixup: Boolean): TGuiWinVar;
    /// <summary><c>var->Init(name, window)</c>: binds the variable to the state and registers it to update</summary>
    procedure InitVar(const AVar: TGuiWinVar; const AName: AnsiString);
  end;

  /// <summary>What a register list needs of the window it belongs to</summary>
  IGuiRegisterOwner = interface
    ['{4D1F6A30-8B7C-4E52-9A13-6C0E5B2D7F04}']
    /// <summary>
    ///   Reads an expression from the parser, emits its operations and returns the register that holds the
    ///   result.
    /// </summary>
    function ParseExpression(const ASource: TIdParser): Integer;
    /// <summary>
    ///   Returns the register that holds the constant, reusing a register with the same value; 0 (with a
    ///   warning) if the registers are full.
    /// </summary>
    function ExpressionConstant(const AValue: Single): Integer;
    /// <summary>
    ///   Binds the variable to the state of the window under that name and registers it to be updated.
    /// </summary>
    procedure InitVar(const AVar: TGuiWinVar; const AName: AnsiString);
    /// <summary>
    ///   Translates a text through the language dictionary of the gui context; without one the text is
    ///   returned as it is.
    /// </summary>
    function TranslateString(const AText: AnsiString): AnsiString;
  end;

implementation

end.
