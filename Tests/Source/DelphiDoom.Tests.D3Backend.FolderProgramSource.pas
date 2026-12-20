{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the programs in a folder          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FolderProgramSource;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Backend.ProgramSource.Intf;

type
  /// <summary>
  ///   ID3ProgramSource on a folder of the disk, as the file system of the harness of the programs reads it: the path
  ///   with '\' under the folder, the bytes as they are
  /// </summary>
  TTestD3FolderProgramSource = class(TInterfacedObject, ID3ProgramSource)
  strict private
    FFolder: string;
  public
    /// <summary>The files are under AFolder</summary>
    constructor Create(const AFolder: string);
    /// <summary>The bytes of AFolder\APath; False if there is no such file</summary>
    function ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
  end;

implementation

uses
  System.IOUtils;

{ TTestD3FolderProgramSource }

constructor TTestD3FolderProgramSource.Create(const AFolder: string);
begin
  inherited Create;
  FFolder := AFolder;
end;

function TTestD3FolderProgramSource.ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
var
  LFileName: string;
begin
  LFileName := TPath.Combine(FFolder, string(APath).Replace('/', '\'));
  Result := TFile.Exists(LFileName);
  if Result then
    AData := TFile.ReadAllBytes(LFileName)
  else
    AData := nil;
end;

end.
