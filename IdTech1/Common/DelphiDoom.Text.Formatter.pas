{******************************************************************************}
{                                                                              }
{  DelphiDoom: text - sprintf, the formatted text of the engine                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  Port of sprintf of d_delphi.pas (Jim Valavanis, GPL v2 or later)             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Text.Formatter;

{$I DelphiDoom.Text.inc}

interface

type
  /// <summary>
  ///   The sprintf of the engine: the text of a format and its arguments, made by FmtStr of the RTL. It is NOT the
  ///   sprintf of C: the specifiers are the ones of Delphi (d, u, x, e, f, g, n, m, p, s, with index and "*").
  ///   Kept defects, the same as the old routine: %x gives upper case digits; %i, %c and %lu are not known and
  ///   raise EConvertError, like a missing argument; the decimal separator is the one of the global
  ///   FormatSettings (ftoa of d_delphi changes it for the whole program); an AnsiString argument becomes
  ///   characters with the code page of the system
  /// </summary>
  TTextFormatter = class sealed
  public
    /// <summary>Formats AArguments with AFormat into AText (sprintf); raises what FmtStr raises</summary>
    class procedure Sprintf(var AText: string; const AFormat: string; const AArguments: array of const); static;
    /// <summary>Returns AArguments formatted with AFormat (the same as Sprintf)</summary>
    class function Format(const AFormat: string; const AArguments: array of const): string; static;
  end;

implementation

uses
  System.SysUtils;

class procedure TTextFormatter.Sprintf(var AText: string; const AFormat: string; const AArguments: array of const);
begin
  FmtStr(AText, AFormat, AArguments);
end;

class function TTextFormatter.Format(const AFormat: string; const AArguments: array of const): string;
begin
  FmtStr(Result, AFormat, AArguments);
end;

end.
