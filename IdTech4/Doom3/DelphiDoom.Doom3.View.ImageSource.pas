{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the image files                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.ImageSource;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Texture.IdImage.Intf;

type
  /// <summary>The images of the file system of the game (folders and PK4)</summary>
  TD3ViewImageSource = class(TInterfacedObject, IIdImageSource)
  strict private
    FFileSystem: IGameFileSystem;
  public
    /// <summary>Over a started file system; EArgumentNilException when nil</summary>
    constructor Create(const AFileSystem: IGameFileSystem);
    /// <inheritdoc/>
    function ReadFile(const AName: string; out ABytes: TBytes; out ATimestamp: Int64): Boolean;
  end;

implementation

constructor TD3ViewImageSource.Create(const AFileSystem: IGameFileSystem);
begin
  inherited Create;
  if not Assigned(AFileSystem) then
    raise EArgumentNilException.Create('AFileSystem');
  FFileSystem := AFileSystem;
end;

function TD3ViewImageSource.ReadFile(const AName: string; out ABytes: TBytes; out ATimestamp: Int64): Boolean;
var
  LFile: IGameFile;
begin
  ABytes := nil;
  ATimestamp := ID_IMAGE_NO_TIMESTAMP;
  LFile := FFileSystem.OpenFileRead(AName);
  Result := Assigned(LFile);
  if Result then
  begin
    ABytes := LFile.ReadAll;
    ATimestamp := LFile.Timestamp;
  end;
end;

end.
