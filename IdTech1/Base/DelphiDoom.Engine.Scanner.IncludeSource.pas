{******************************************************************************}
{                                                                              }
{  DelphiDoom: where the #include of the scripts finds its text                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Scanner.IncludeSource;

interface

uses
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptIncludeSource.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>Files of the disk and of the PAK files, and the lumps of the WAD files</summary>
  TEngineIncludeSource = class(TInterfacedObject, IScriptIncludeSource)
  strict private
    FLumps: IEngineLumps;
  public
    /// <summary>
    ///   ALumps is the engine lump directory used by ReadLump; it is kept. Raises EArgumentNilException if it is nil.
    /// </summary>
    constructor Create(const ALumps: IEngineLumps);
    /// <summary>
    ///   Returns the text of the file AName from the PAK file system or the disk, via PAK_ReadFileAsString, for the
    ///   script include directive.
    /// </summary>
    function ReadFile(const AName: string): string;
    /// <summary>
    ///   Returns the concatenated text of every PAK or disk file called AName (PAK_ReadAllFilesAsString), used when
    ///   scripts of several resource files are merged.
    /// </summary>
    function ReadAllFiles(const AName: string): string;
    /// <summary>
    ///   Returns the text of the WAD lump called AName, or an empty string if no such lump exists.
    /// </summary>
    function ReadLump(const AName: string): string;
  end;

implementation

uses
  System.SysUtils,
  w_pak;

{ TEngineIncludeSource }

constructor TEngineIncludeSource.Create(const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FLumps := ALumps;
end;

function TEngineIncludeSource.ReadFile(const AName: string): string;
begin
  Result := TPakRoutines.PAK_ReadFileAsString(AName);
end;

function TEngineIncludeSource.ReadAllFiles(const AName: string): string;
begin
  Result := TPakRoutines.PAK_ReadAllFilesAsString(AName);
end;

function TEngineIncludeSource.ReadLump(const AName: string): string;
var
  LLump: Integer;
begin
  LLump := FLumps.CheckNumForName(AName);
  if LLump >= 0 then
    Result := FLumps.TextOf(LLump)
  else
    Result := '';
end;

end.
