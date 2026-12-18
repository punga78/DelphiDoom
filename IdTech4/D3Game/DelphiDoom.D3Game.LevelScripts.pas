{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the scripts of the levels                 }
{                                                                              }
{  Written for this repository (the original asks fileSystem and               }
{  gameLocal.program, two globals).                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.LevelScripts;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.DoomScript.ScriptProgram, DelphiDoom.D3Game.Intf;

type
  /// <summary>
  ///   <c>ID3LevelScripts</c> over the file system of the game and the program of a script machine. Neither is owned:
  ///   the caller keeps them alive while the game spawns maps.
  /// </summary>
  TD3LevelScripts = class(TInterfacedObject, ID3LevelScripts)
  strict private
    FFiles: IIdLibFileSystem;
    FProgram: TDoomScriptProgram;
  public
    /// <summary>Over a file system and the program of a script machine</summary>
    constructor Create(const AFiles: IIdLibFileSystem; const AProgram: TDoomScriptProgram);
    /// <summary>
    ///   Compiles the file if it exists and is not empty (<c>ReadFile( name ) > 0</c>); an error of the compilation
    ///   is raised by the program
    /// </summary>
    function CompileLevelScript(const AFileName: AnsiString): Boolean;
  end;

implementation

constructor TD3LevelScripts.Create(const AFiles: IIdLibFileSystem; const AProgram: TDoomScriptProgram);
begin
  inherited Create;
  FFiles := AFiles;
  FProgram := AProgram;
end;

function TD3LevelScripts.CompileLevelScript(const AFileName: AnsiString): Boolean;
var
  LFile: TIdLibFileData;
begin
  Result := FFiles.TryReadFile(AFileName, False, LFile) and (Length(LFile.Data) > 0);
  if Result then
    FProgram.CompileFile(AFileName);
end;

end.
