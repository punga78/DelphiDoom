{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - IProgramEnvironment                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.ProgramEnvironment.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

type
  /// <summary>Collects the arguments and makes the ICommandLine</summary>
  /// <summary>
  ///   What the start of the program reads to build its command line (M_InitArgv of m_argv):
  ///   the arguments of the process, the files and the drive. The engine gives one over
  ///   ParamStr, the files of d_delphi and I_IsCDRomDrive; the tests give a fake
  /// </summary>
  IProgramEnvironment = interface
    ['{5B8E2D41-7C03-4F96-A1E8-0D3B92C46F57}']
    /// <summary>ParamCount: the argument 0 is the program</summary>
    function ArgumentCount: Integer;
    /// <summary>
    /// The process argument at the given index as ParamStr returns it; index 0 is the program path.
    /// </summary>
    function Argument(AIndex: Integer): string;
    /// <summary>
    /// True if a file with this name exists; the engine asks the file routines of d_delphi.
    /// </summary>
    function FileExists(const AFileName: string): Boolean;
    /// <summary>
    /// The full path of the name, resolved against the current folder, as the engine does for existing
    /// file arguments.
    /// </summary>
    function ExpandFileName(const AFileName: string): string;
    /// <summary>The name of the file without its folder</summary>
    function FileNameOf(const APath: string): string;
    /// <summary>True when the program runs from a CD-ROM</summary>
    function IsProgramOnCdRom: Boolean;
    /// <summary>True when the drive with that letter is a CD-ROM</summary>
    function IsCdRomDrive(ADrive: Char): Boolean;
    /// <summary>The text of a file of default arguments, False when there is none</summary>
    function TryReadDefaultFile(const AFileName: string; out AText: string): Boolean;
    /// <summary>Writes a new file of default arguments</summary>
    procedure WriteDefaultFile(const AFileName, AText: string);
  end;

implementation

end.
