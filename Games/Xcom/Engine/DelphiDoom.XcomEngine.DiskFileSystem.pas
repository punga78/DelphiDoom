{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the files of the disk Derived from        }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.DiskFileSystem;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Generics.Defaults,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.AtomicFiles.Intf;

type
  /// <summary>IXcomFileSystem on the disk (the file functions of CrossPlatform)</summary>
  TXcomDiskFileSystem = class(TInterfacedObject, IXcomFileSystem, IXcomAtomicFiles)
  public
    /// <summary>Tells whether a file exists on disk.</summary>
    function FileExists(const APath: string): Boolean;
    /// <summary>Tells whether a folder exists on disk.</summary>
    function FolderExists(const APath: string): Boolean;
    /// <summary>Reads the whole file into a byte array.</summary>
    function ReadAll(const APath: string): TBytes;
    /// <summary>Writes the byte array to a file, replacing its content.</summary>
    procedure WriteAll(const APath: string; const ABytes: TBytes);
    /// <summary>Lists the entries of a folder that have the given extension.</summary>
    function FolderContents(const AFolder, AExtension: string): TArray<string>;
    /// <summary>MoveFileEx with MOVEFILE_REPLACE_EXISTING: on the same volume the file is replaced in one step</summary>
    procedure ReplaceFile(const ASource, ADestination: string);
    /// <summary>Copies a file to another path.</summary>
    procedure CopyFile(const ASource, ADestination: string);
    /// <summary>Deletes a file.</summary>
    procedure DeleteFile(const APath: string);
  end;

implementation

uses
  Winapi.Windows;

const
  SCannotReplace = 'Cannot replace %s: %s';
  SFileNotInFolder = 'File not found: %s';

procedure TXcomDiskFileSystem.ReplaceFile(const ASource, ADestination: string);
begin
  if not MoveFileEx(PChar(ASource), PChar(ADestination), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
    raise EXcomEngineException.CreateFmt(SCannotReplace, [ADestination, SysErrorMessage(GetLastError)]);
end;

procedure TXcomDiskFileSystem.CopyFile(const ASource, ADestination: string);
begin
  TFile.Copy(ASource, ADestination, True);
end;

procedure TXcomDiskFileSystem.DeleteFile(const APath: string);
begin
  if TFile.Exists(APath) then
    TFile.Delete(APath);
end;

function TXcomDiskFileSystem.FileExists(const APath: string): Boolean;
begin
  Result := TFile.Exists(APath);
end;

function TXcomDiskFileSystem.FolderExists(const APath: string): Boolean;
begin
  Result := TDirectory.Exists(APath);
end;

function TXcomDiskFileSystem.ReadAll(const APath: string): TBytes;
begin
  if not TFile.Exists(APath) then
    raise EXcomEngineException.CreateFmt(SFileNotInFolder, [APath]);
  Result := TFile.ReadAllBytes(APath);
end;

procedure TXcomDiskFileSystem.WriteAll(const APath: string; const ABytes: TBytes);
begin
  TDirectory.CreateDirectory(ExtractFilePath(ExpandFileName(APath)));
  TFile.WriteAllBytes(APath, ABytes);
end;

function TXcomDiskFileSystem.FolderContents(const AFolder, AExtension: string): TArray<string>;
var
  LList: TList<string>;
  LFile: string;
  LExtension: string;
begin
  LList := TList<string>.Create;
  try
    if TDirectory.Exists(AFolder) then
    begin
      LExtension := '.' + AExtension;
      for LFile in TDirectory.GetFiles(AFolder) do
        if SameText(ExtractFileExt(LFile), LExtension) then
          LList.Add(ChangeFileExt(ExtractFileName(LFile), ''));
    end;
    LList.Sort(TComparer<string>.Default);
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

end.
