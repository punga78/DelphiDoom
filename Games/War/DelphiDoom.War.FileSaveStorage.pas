{******************************************************************************}
{                                                                              }
{  Warcraft32: the quick slot of the saved game, a file next to the program    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.FileSaveStorage;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.App.Intf, DelphiDoom.War.SaveStorage.Intf;

type
  /// <summary>IWarSaveStorage on a file: the folder is made when the game is saved</summary>
  TWarFileSaveStorage = class(TInterfacedObject, IWarSaveStorage)
  strict private
    FPath: string;
  public
    /// <summary>Creates storage that saves to the given file path.</summary>
    constructor Create(const APath: string);
    /// <summary>Writes the bytes to the save file.</summary>
    procedure Write(const ABytes: TBytes);
    /// <summary>Reads the save file and returns whether it could be read.</summary>
    function TryRead(out ABytes: TBytes): Boolean;
    /// <summary>Path of the save file.</summary>
    property Path: string read FPath;
  end;

implementation

uses
  System.IOUtils;

{ TWarFileSaveStorage }

constructor TWarFileSaveStorage.Create(const APath: string);
begin
  inherited Create;
  FPath := APath;
end;

procedure TWarFileSaveStorage.Write(const ABytes: TBytes);
var
  LTemporary: string;
begin
  ForceDirectories(ExtractFilePath(ExpandFileName(FPath)));
  // written beside and renamed, so that a game that is saved over the old one is never half of each
  LTemporary := FPath + '.tmp';
  TFile.WriteAllBytes(LTemporary, ABytes);
  if TFile.Exists(FPath) then
    TFile.Delete(FPath);
  TFile.Move(LTemporary, FPath);
end;

function TWarFileSaveStorage.TryRead(out ABytes: TBytes): Boolean;
begin
  Result := TFile.Exists(FPath);
  if Result then
    ABytes := TFile.ReadAllBytes(FPath)
  else
    ABytes := nil;
end;

end.
