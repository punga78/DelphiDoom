{******************************************************************************}
{                                                                              }
{  DelphiDoom: text - fprintf, the text of the engine to an untyped file        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  Port of fprintf of d_delphi.pas (Jim Valavanis, GPL v2 or later)             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Text.FileWriter;

{$I DelphiDoom.Text.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   The fprintf of the engine: a text written to an untyped file (stdout, stderr, the debug file) as 8 bit
  ///   characters, with the code page of the system (a character that is not in it becomes "?"). Kept defects,
  ///   the same as the old routine: the write is made with {$I-}, so a file that is not open (or full) does not
  ///   raise, and the error stays in IOResult for whoever reads it next; an empty text writes nothing
  /// </summary>
  TTextFileWriter = class sealed
  public
    /// <summary>Writes a text to a file as 8 bit characters</summary>
    class procedure Fprintf(var AFile: file; const AText: string); overload; static;
    /// <summary>Writes the text of a format and its arguments (see TTextFormatter.Sprintf; it raises the same)</summary>
    class procedure Fprintf(var AFile: file; const AFormat: string; const AArguments: array of const); overload; static;
    /// <summary>Writes a text to the file of a file stream (stdout, stderr, the debug file); nothing when AFile is nil</summary>
    class procedure Fprintf(const AFile: TFile; const AText: string); overload; static;
    /// <summary>Writes the text of a format and its arguments to a file stream; nothing when AFile is nil (the text is not made)</summary>
    class procedure Fprintf(const AFile: TFile; const AFormat: string; const AArguments: array of const); overload; static;
  end;

implementation

uses
  DelphiDoom.Text.Formatter;

class procedure TTextFileWriter.Fprintf(var AFile: file; const AText: string);
var
  LAnsi: AnsiString;
begin
  LAnsi := AnsiString(AText);
  if Length(LAnsi) > 0 then
  begin
    {$I-}
    BlockWrite(AFile, LAnsi[1], Length(LAnsi));
    {$I+}
  end;
end;

class procedure TTextFileWriter.Fprintf(var AFile: file; const AFormat: string; const AArguments: array of const);
var
  LText: string;
begin
  TTextFormatter.Sprintf(LText, AFormat, AArguments);
  Fprintf(AFile, LText);
end;

class procedure TTextFileWriter.Fprintf(const AFile: TFile; const AText: string);
begin
  if Assigned(AFile) then
    Fprintf(AFile.FileVariable^, AText);
end;

class procedure TTextFileWriter.Fprintf(const AFile: TFile; const AFormat: string; const AArguments: array of const);
begin
  if Assigned(AFile) then
    Fprintf(AFile.FileVariable^, AFormat, AArguments);
end;

end.
