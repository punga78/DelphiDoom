{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the files of the models                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ModelFileSource;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Models.Source.Intf;

type
  /// <summary><c>IModelFileSource</c> over the files of the game (<c>IIdLibFileSystem</c>)</summary>
  TD3ModelFileSource = class(TInterfacedObject, IModelFileSource)
  strict private
    FFiles: IIdLibFileSystem;
  public
    /// <summary>Over the files of the game</summary>
    constructor Create(const AFiles: IIdLibFileSystem);
    /// <summary>The bytes of the file as an 8 bit string; false if it does not exist</summary>
    function ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
  end;

implementation

constructor TD3ModelFileSource.Create(const AFiles: IIdLibFileSystem);
begin
  inherited Create;
  FFiles := AFiles;
end;

function TD3ModelFileSource.ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
var
  LFile: TIdLibFileData;
begin
  AData := '';
  ATimeStamp := 0;
  Result := FFiles.TryReadFile(AName, False, LFile);
  if not Result then
    Exit;
  if Length(LFile.Data) > 0 then
    SetString(AData, PAnsiChar(@LFile.Data[0]), Length(LFile.Data));
  ATimeStamp := LFile.Timestamp;
end;

end.
