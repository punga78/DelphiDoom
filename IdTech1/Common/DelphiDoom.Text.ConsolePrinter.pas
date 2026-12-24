{******************************************************************************}
{                                                                              }
{  DelphiDoom: text - printf, the text of the engine to the output procedure    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  Port of printf of d_delphi.pas (Jim Valavanis, GPL v2 or later)              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Text.ConsolePrinter;

{$I DelphiDoom.Text.inc}

interface

type
  /// <summary>A procedure that receives the text that Printf writes (the startup window, the console of the game...)</summary>
  TPrintOutputProc = procedure (const AText: string);

  /// <summary>
  ///   The printf of the engine: the text goes to the output procedure when one is installed (the chain of the
  ///   startup window, the console of the game and the file stdout), otherwise to the console of the program when
  ///   it has one, otherwise nowhere. The output procedure is the one that d_delphi shows as
  ///   TDelphiRoutines.outproc: there is one, for the whole program (it is the old global, now in this class)
  /// </summary>
  TConsolePrinter = class sealed
  strict private
    class var FOutputProc: TPrintOutputProc;
  public
    /// <summary>Writes a text to the output procedure, or to the console when none is installed</summary>
    class procedure Printf(const AText: string); overload; static;
    /// <summary>Writes the text of a format and its arguments (see TTextFormatter.Sprintf; it raises the same)</summary>
    class procedure Printf(const AFormat: string; const AArguments: array of const); overload; static;
    /// <summary>The procedure that receives the text; nil sends it to the console of the program (when it has one)</summary>
    class property OutputProc: TPrintOutputProc read FOutputProc write FOutputProc;
  end;

implementation

uses
  DelphiDoom.Text.Formatter;

class procedure TConsolePrinter.Printf(const AText: string);
begin
  if Assigned(FOutputProc) then
    FOutputProc(AText)
  else if IsConsole then
    Write(AText);
end;

class procedure TConsolePrinter.Printf(const AFormat: string; const AArguments: array of const);
var
  LText: string;
begin
  TTextFormatter.Sprintf(LText, AFormat, AArguments);
  Printf(LText);
end;

end.
