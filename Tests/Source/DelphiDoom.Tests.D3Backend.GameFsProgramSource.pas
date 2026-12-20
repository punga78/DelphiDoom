{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the programs in the packs         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GameFsProgramSource;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.D3Backend.ProgramSource.Intf;

type
  /// <summary>
  ///   ID3ProgramSource on the file system of id Tech 4 (Framework\Formati\Wad: the folders and the pk4 of the
  ///   game), as the composition root of the program will give it to the programs (slice 9)
  /// </summary>
  TTestD3GameFsProgramSource = class(TInterfacedObject, ID3ProgramSource)
  strict private
    FFileSystem: IGameFileSystem;
  public
    /// <summary>The files of the started file system; EArgumentNilException if it is nil</summary>
    constructor Create(const AFileSystem: IGameFileSystem);
    /// <summary>IGameFileSystem.ReadFile of the relative path</summary>
    function ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
  end;

implementation

{ TTestD3GameFsProgramSource }

constructor TTestD3GameFsProgramSource.Create(const AFileSystem: IGameFileSystem);
begin
  inherited Create;
  if not Assigned(AFileSystem) then
    raise EArgumentNilException.Create('AFileSystem');
  FFileSystem := AFileSystem;
end;

function TTestD3GameFsProgramSource.ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
begin
  Result := FFileSystem.ReadFile(string(APath), AData);
end;

end.
