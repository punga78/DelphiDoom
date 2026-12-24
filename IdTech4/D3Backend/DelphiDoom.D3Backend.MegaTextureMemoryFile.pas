{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a mega texture file in memory                  }
{                                                                              }
{  ID3MegaTextureFile over the bytes of a whole file. Written for the          }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureMemoryFile;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Backend.MegaTextureFile.Intf;

type
  /// <summary>
  ///   A .mega file whose bytes are all in memory: a read past the end gives fewer bytes, as idFile::Read at the end
  ///   of a file
  /// </summary>
  TD3MegaTextureMemoryFile = class(TInterfacedObject, ID3MegaTextureFile)
  strict private
    FData: TBytes;
  public
    /// <summary>The file of these bytes (kept, not copied)</summary>
    constructor Create(const AData: TBytes);
    /// <summary>The bytes from AOffset, at most ACount; 0 before the start or past the end</summary>
    function ReadAt(const AOffset: Int64; var ABuffer; const ACount: Integer): Integer;
    /// <summary>The length of the file</summary>
    function Size: Int64;
  end;

implementation

{ TD3MegaTextureMemoryFile }

constructor TD3MegaTextureMemoryFile.Create(const AData: TBytes);
begin
  inherited Create;
  FData := AData;
end;

function TD3MegaTextureMemoryFile.ReadAt(const AOffset: Int64; var ABuffer; const ACount: Integer): Integer;
var
  LAvailable: Int64;
begin
  Result := 0;
  if (ACount <= 0) or (AOffset < 0) then
    Exit;
  LAvailable := Int64(Length(FData)) - AOffset;
  if LAvailable <= 0 then
    Exit;
  if LAvailable < ACount then
    Result := Integer(LAvailable)
  else
    Result := ACount;
  Move(FData[AOffset], ABuffer, Result);
end;

function TD3MegaTextureMemoryFile.Size: Int64;
begin
  Result := Length(FData);
end;

end.
