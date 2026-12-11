{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - an open file of the engine            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineFile;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.D3Host.Intf;

type
  /// <summary>
  ///   The <c>idFile</c> of the host library: either the bytes of a file that was read, or a file of the writer. A
  ///   file opened for reading cannot be written (-1) and one opened for writing has nothing to read (0).
  /// </summary>
  TD3EngineFile = class(TInterfacedObject, ID3CommonFile)
  strict private
    FData: TBytes;
    FPosition: Integer;
    FWriteFile: IGameWriteFile;
  public
    /// <summary>A file to read the given bytes</summary>
    constructor CreateForReading(const AData: TBytes);
    /// <summary>A file that writes to the given one</summary>
    constructor CreateForWriting(const AFile: IGameWriteFile);
    /// <summary><c>idFile::Write</c></summary>
    function Write(const ABuffer; ACount: Integer): Integer;
    /// <summary><c>idFile::Read</c></summary>
    function Read(var ABuffer; ACount: Integer): Integer;
    /// <summary><c>idFile::Flush</c></summary>
    procedure Flush;
    /// <summary><c>idFile::ForceFlush</c></summary>
    procedure ForceFlush;
  end;

implementation

constructor TD3EngineFile.CreateForReading(const AData: TBytes);
begin
  inherited Create;
  FData := AData;
end;

constructor TD3EngineFile.CreateForWriting(const AFile: IGameWriteFile);
begin
  inherited Create;
  FWriteFile := AFile;
end;

function TD3EngineFile.Write(const ABuffer; ACount: Integer): Integer;
var
  LBytes: TBytes;
begin
  if not Assigned(FWriteFile) then
    Exit(-1);
  SetLength(LBytes, ACount);
  if ACount > 0 then
    Move(ABuffer, LBytes[0], ACount);
  Result := FWriteFile.Write(LBytes);
end;

function TD3EngineFile.Read(var ABuffer; ACount: Integer): Integer;
begin
  Result := Length(FData) - FPosition;
  if Result > ACount then
    Result := ACount;
  if Result <= 0 then
    Exit(0);
  Move(FData[FPosition], ABuffer, Result);
  Inc(FPosition, Result);
end;

procedure TD3EngineFile.Flush;
begin
  if Assigned(FWriteFile) then
    FWriteFile.Flush;
end;

procedure TD3EngineFile.ForceFlush;
begin
  Flush;
end;

end.
