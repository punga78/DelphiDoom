{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - contracts                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

type
  /// <summary>
  ///   The arguments the program was started with (and those of its default file), as the
  ///   engine reads them: upper case, the name of the program at position 0
  /// </summary>
  ICommandLine = interface
    /// <summary>
    /// Reads the number of arguments; the standard implementation counts the program name at position
    /// 0.
    /// </summary>
    ['{B7C25E91-3D08-4A6F-9E14-0F8A6D2C73B5}']
    function GetCount: Integer;
    /// <summary>
    /// Reads one argument by position; the standard implementations raise ECommandLineException for an
    /// invalid index.
    /// </summary>
    function GetItem(AIndex: Integer): string;
    /// <summary>
    ///   The position of a parameter (case insensitive) after the name of the program, or 0 when
    ///   it is not there: what M_CheckParm answers
    /// </summary>
    function IndexOf(const AName: string): Integer;
    /// <summary>
    /// True when IndexOf finds the parameter, that is, it appears after the program name.
    /// </summary>
    function Has(const AName: string): Boolean;
    /// <summary>
    ///   The arguments after a parameter, up to the end or to the next one that starts with '-'
    ///   (the files after -file); empty when the parameter is not there
    /// </summary>
    function ValuesAfter(const AName: string): TArray<string>;
    /// <summary>The arguments after the name of the program, joined with a space</summary>
    function Text: string;
    /// <summary>The number of arguments, the name of the program included</summary>
    property Count: Integer read GetCount;
    /// <summary>
    /// Default array property that gives the argument at a position; the case is upper in TCommandLine,
    /// as typed in the verbatim one.
    /// </summary>
    property Items[AIndex: Integer]: string read GetItem; default;
  end;

implementation

end.
