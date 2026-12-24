{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - synthetic mega texture files      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeMegaTextureFiles;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureFiles.Intf;

type
  /// <summary>
  ///   ID3MegaTextureFiles on files made in memory; the paths it was asked for are kept. MakeFile is the file of the
  ///   scenarios, the same as harness_megatexture.cpp writes
  /// </summary>
  TTestD3FakeMegaTextureFiles = class(TInterfacedObject, ID3MegaTextureFiles)
  strict private
    FFiles: TDictionary<AnsiString, TBytes>;
    FAsked: TList<AnsiString>;
  public
    /// <summary>No file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   A .mega file: the header (ATileSize, ATilesWide, ATilesHigh), then, if ATiles &gt; 0, zeros up to the end of
    ///   slot 0 and ATiles slots of 128 x 128 x 4 bytes; the byte at the position p of the file is the high byte of
    ///   p * 2654435761 + ASeed * 40503 (32 bit). Without tiles the file is the 12 bytes of the header
    /// </summary>
    class function MakeFile(const ATileSize, ATilesWide, ATilesHigh, ATiles, ASeed: Integer): TBytes; static;
    /// <summary>Adds (or replaces) the file of a path</summary>
    procedure Add(const APath: AnsiString; const AData: TBytes);
    /// <summary>The file of the path, nil if there is none</summary>
    function OpenRead(const APath: AnsiString): ID3MegaTextureFile;
    /// <summary>The paths of OpenRead, in order</summary>
    property Asked: TList<AnsiString> read FAsked;
  end;

implementation

uses
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureMemoryFile;

const
  PATTERN_MULTIPLIER = 2654435761;
  SEED_MULTIPLIER = 40503;

{ TTestD3FakeMegaTextureFiles }

constructor TTestD3FakeMegaTextureFiles.Create;
begin
  inherited Create;
  FFiles := TDictionary<AnsiString, TBytes>.Create;
  FAsked := TList<AnsiString>.Create;
end;

destructor TTestD3FakeMegaTextureFiles.Destroy;
begin
  FAsked.Free;
  FFiles.Free;
  inherited Destroy;
end;

class function TTestD3FakeMegaTextureFiles.MakeFile(const ATileSize, ATilesWide, ATilesHigh, ATiles,
  ASeed: Integer): TBytes;
var
  LHeader: TD3MegaTextureHeader;
  LPosition: Integer;
begin
  if ATiles > 0 then
    SetLength(Result, D3_MEGA_TILE_BYTES * (1 + ATiles))
  else
    SetLength(Result, D3_MEGA_HEADER_BYTES);
  FillChar(Result[0], Length(Result), 0);
  LHeader.TileSize := ATileSize;
  LHeader.TilesWide := ATilesWide;
  LHeader.TilesHigh := ATilesHigh;
  Move(LHeader, Result[0], SizeOf(LHeader));
  for LPosition := D3_MEGA_TILE_BYTES to High(Result) do
    Result[LPosition] := Byte(((UInt64(LPosition) * PATTERN_MULTIPLIER + UInt64(Cardinal(ASeed)) * SEED_MULTIPLIER) and
      $FFFFFFFF) shr 24);
end;

procedure TTestD3FakeMegaTextureFiles.Add(const APath: AnsiString; const AData: TBytes);
begin
  FFiles.AddOrSetValue(APath, AData);
end;

function TTestD3FakeMegaTextureFiles.OpenRead(const APath: AnsiString): ID3MegaTextureFile;
var
  LData: TBytes;
begin
  FAsked.Add(APath);
  if FFiles.TryGetValue(APath, LData) then
    Result := TD3MegaTextureMemoryFile.Create(LData)
  else
    Result := nil;
end;

end.
