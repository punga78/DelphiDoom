{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - where the DLLs of the PAK files come from              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Script.DllSource;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Pak.Intf,
  DelphiDoom.Platform.Intf,
  DelphiDoom.ScriptHost.Dll.Intf;

type
  /// <summary>
  ///   Finds a DLL in the PAK file system (or on disk) and copies it to a temporary file. It was
  ///   in ps_dll.pas
  /// </summary>
  TEngineScriptDllSource = class(TInterfacedObject, IScriptDllSource)
  strict private
    FPakFiles: IPakFileSystem;
    FTempFiles: ITempFiles;
    class function GameFolders: TArray<string>; static;
  public
    /// <summary>
    ///   APakFiles finds the DLL in the PAK file system and ATempFiles names the temporary copy; both are kept.
    ///   Raises EArgumentNilException if either is nil.
    /// </summary>
    /// <exception cref="EArgumentNilException">If a dependency is nil</exception>
    constructor Create(const APakFiles: IPakFileSystem; const ATempFiles: ITempFiles);
    /// <summary>
    ///   Returns the upper case short file name (no folders) of AName, used as the key that identifies a script DLL.
    /// </summary>
    function KeyOf(const AName: string): string;
    /// <summary>
    ///   Looks for AName in the PAK system with the game folders as preferred places, then by short name in the DLL
    ///   folder. If found, copies the stream to a temporary file and returns True with its path in APath; otherwise
    ///   returns False with APath empty.
    /// </summary>
    function Extract(const AName: string; out APath: string): Boolean;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  w_folders,
  DelphiDoom.Wad.Pak.Types;

{ TEngineScriptDllSource }

constructor TEngineScriptDllSource.Create(const APakFiles: IPakFileSystem;
  const ATempFiles: ITempFiles);
begin
  inherited Create;
  if not Assigned(APakFiles) then
    raise EArgumentNilException.Create('APakFiles');
  if not Assigned(ATempFiles) then
    raise EArgumentNilException.Create('ATempFiles');
  FPakFiles := APakFiles;
  FTempFiles := ATempFiles;
end;

class function TEngineScriptDllSource.GameFolders: TArray<string>;
var
  LIndex: Integer;
begin
  // read at each call: d_main sets the folders after the start
  Result := nil;
  if not Assigned(TGameDefState.gamedirectories) then
    Exit;
  SetLength(Result, TGameDefState.gamedirectories.Count);
  for LIndex := 0 to TGameDefState.gamedirectories.Count - 1 do
    Result[LIndex] := TGameDefState.gamedirectories[LIndex];
end;

function TEngineScriptDllSource.KeyOf(const AName: string): string;
begin
  Result := TDelphiRoutines.strupper(TDelphiRoutines.fshortname(AName));
end;

function TEngineScriptDllSource.Extract(const AName: string; out APath: string): Boolean;
var
  LStream: TDStream;
  LShortName: string;
begin
  APath := '';
  LShortName := TDelphiRoutines.fshortname(AName);
  LStream := FPakFiles.Open(AName, TPakLookupMode.Preferred, GameFolders, '');
  if LStream.IOResult <> 0 then
  begin
    LStream.Free;
    LStream := FPakFiles.Open(LShortName, TPakLookupMode.Short, nil, FOLDER_DLL);
    if LStream.IOResult <> 0 then
    begin
      LStream.Free;
      Result := False;
      Exit;
    end;
  end;

  try
    APath := FTempFiles.NewTempFile(LShortName);
    TDelphiRoutines.SaveStreamToFile(LStream, APath);
  finally
    LStream.Free;
  end;
  Result := True;
end;

end.
