{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the start of the program reads for its command    }
{  line                                                                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.CommandLine.Environment;

{$I Doom32.inc}

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.ProgramEnvironment.Intf;

type
  /// <summary>
  ///   The process and the files as M_InitArgv read them: ParamStr, fexists, fexpand and fname
  ///   of d_delphi, I_IsCDRomDrive of i_system, the default file through a TDStringList (its
  ///   text, and the template written without the last empty line)
  /// </summary>
  TEngineProgramEnvironment = class sealed(TInterfacedObject, IProgramEnvironment)
  public
    /// <summary>
    ///   Returns the number of command line arguments of the process, using ParamCount.
    /// </summary>
    function ArgumentCount: Integer;
    /// <summary>
    ///   Returns the command line argument at AIndex (0 is the program itself) using ParamStr, as M_InitArgv read it.
    /// </summary>
    function Argument(AIndex: Integer): string;
    /// <summary>
    ///   Tells whether AFileName exists on disk, forwarding to the engine routine fexists of d_delphi.
    /// </summary>
    function FileExists(const AFileName: string): Boolean;
    /// <summary>
    ///   Expands AFileName to a full path using fexpand of d_delphi, the same call the old command line code made.
    /// </summary>
    function ExpandFileName(const AFileName: string): string;
    /// <summary>
    ///   Returns the file name part of APath using fname of d_delphi.
    /// </summary>
    function FileNameOf(const APath: string): string;
    /// <summary>
    ///   Tells whether the drive the program runs from is a CD-ROM drive, by calling I_IsCDRomDrive of i_system
    ///   without a drive argument.
    /// </summary>
    function IsProgramOnCdRom: Boolean;
    /// <summary>
    ///   Tells whether the drive letter ADrive is a CD-ROM drive, by calling I_IsCDRomDrive of i_system with that
    ///   letter.
    /// </summary>
    function IsCdRomDrive(ADrive: Char): Boolean;
    /// <summary>
    ///   Reads the default arguments file AFileName into AText through a TDStringList. Returns False without touching
    ///   AText when the file does not exist.
    /// </summary>
    function TryReadDefaultFile(const AFileName: string; out AText: string): Boolean;
    /// <summary>
    ///   Writes AText to the default arguments file AFileName line by line through a TDStringList, dropping a last
    ///   empty line so the template is saved without a trailing blank line.
    /// </summary>
    procedure WriteDefaultFile(const AFileName, AText: string);
  end;

implementation

uses
  d_delphi,
  i_system;

{ TEngineProgramEnvironment }

function TEngineProgramEnvironment.ArgumentCount: Integer;
begin
  Result := ParamCount;
end;

function TEngineProgramEnvironment.Argument(AIndex: Integer): string;
begin
  Result := ParamStr(AIndex);
end;

function TEngineProgramEnvironment.FileExists(const AFileName: string): Boolean;
begin
  Result := TDelphiRoutines.fexists(AFileName);
end;

function TEngineProgramEnvironment.ExpandFileName(const AFileName: string): string;
begin
  Result := TDelphiRoutines.fexpand(AFileName);
end;

function TEngineProgramEnvironment.FileNameOf(const APath: string): string;
begin
  Result := TDelphiRoutines.fname(APath);
end;

function TEngineProgramEnvironment.IsProgramOnCdRom: Boolean;
begin
  Result := TSystemRoutines.I_IsCDRomDrive;
end;

function TEngineProgramEnvironment.IsCdRomDrive(ADrive: Char): Boolean;
begin
  Result := TSystemRoutines.I_IsCDRomDrive(ADrive);
end;

function TEngineProgramEnvironment.TryReadDefaultFile(const AFileName: string;
  out AText: string): Boolean;
var
  LList: TDStringList;
begin
  Result := TDelphiRoutines.fexists(AFileName);
  if not Result then
    Exit;
  LList := TDStringList.Create;
  try
    LList.LoadFromFile(AFileName);
    AText := LList.Text;
  finally
    LList.Free;
  end;
end;

procedure TEngineProgramEnvironment.WriteDefaultFile(const AFileName, AText: string);
var
  LList: TDStringList;
begin
  LList := TDStringList.Create;
  try
    LList.Text := AText;
    if (LList.Count > 0) and (LList[LList.Count - 1] = '') then
      LList.Delete(LList.Count - 1);
    LList.SaveToFile(AFileName);
  finally
    LList.Free;
  end;
end;

end.
