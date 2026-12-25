{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the sub chunks of a chunk    }
{  of a LightWave object                                                       }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (the loops over the sub chunks and the flen counter). Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.ChunkReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.ByteReader,
  DelphiDoom.Models.Static.Lwo.Channel.Types;

type
  /// <summary>
  ///   The cursor on the bytes of one chunk, with the reads that the readers of the channels share.
  ///   The errors name the chunk and carry its offset in the file
  /// </summary>
  TLwoChunkReader = class(TStaticByteReader)
  strict private
    FName: string;
    FOffset: Integer;
  public
    /// <summary>A cursor at the start of AChunk; AName and AOffset are for the error messages</summary>
    constructor Create(const AChunk: TBytes; const AName: string; AOffset: Integer); reintroduce;
    /// <summary>getI2: a signed 2 byte number</summary>
    function ReadI2: SmallInt;
    /// <summary>getI4: a signed 4 byte number</summary>
    function ReadI4: Integer;
    /// <summary>getS0 without the size</summary>
    function ReadName: AnsiString;
    /// <summary>getVX without the size</summary>
    function ReadIndex: Integer;
    /// <summary>The header of the next sub chunk: id and 2 byte size, padded to an even number</summary>
    function OpenSubChunk: TLwoSubChunk;
    /// <summary>
    ///   Raises if more than the sub chunk was read, or if it ends out of the chunk; then moves
    ///   to its end
    /// </summary>
    procedure CloseSubChunk(const ASubChunk: TLwoSubChunk);
    /// <summary>getbytes of what is left of a sub chunk; raises if more than the sub chunk was read</summary>
    function ReadRest(const ASubChunk: TLwoSubChunk): TBytes;
    /// <summary>Raises EStaticModelException for this chunk</summary>
    procedure Fail(const AWhat: string);
  end;

implementation

uses
  DelphiDoom.Models.Static.Types;

{ TLwoChunkReader }

constructor TLwoChunkReader.Create(const AChunk: TBytes; const AName: string; AOffset: Integer);
begin
  inherited Create(AChunk);
  FName := AName;
  FOffset := AOffset;
end;

procedure TLwoChunkReader.Fail(const AWhat: string);
begin
  raise EStaticModelException.CreateAtOffset(Format(SStaticLwoBadChunk, [FName, AWhat]), FOffset);
end;

function TLwoChunkReader.ReadI2: SmallInt;
begin
  Result := SmallInt(ReadU2);
end;

function TLwoChunkReader.ReadI4: Integer;
begin
  Result := Integer(ReadU4);
end;

function TLwoChunkReader.ReadName: AnsiString;
var
  LSize: Integer;
begin
  Result := ReadS0(LSize);
end;

function TLwoChunkReader.ReadIndex: Integer;
var
  LSize: Integer;
begin
  Result := ReadVX(LSize);
end;

function TLwoChunkReader.OpenSubChunk: TLwoSubChunk;
begin
  Result.Id := ReadU4;
  Result.Size := ReadU2;
  Result.Size := Result.Size + (Result.Size and 1);
  Result.Start := Position;
end;

procedure TLwoChunkReader.CloseSubChunk(const ASubChunk: TLwoSubChunk);
begin
  if Position - ASubChunk.Start > ASubChunk.Size then
    Fail('a sub chunk is too short');
  if ASubChunk.Start + ASubChunk.Size > Size then
    Fail('a sub chunk is out of the chunk');
  Position := ASubChunk.Start + ASubChunk.Size;
end;

function TLwoChunkReader.ReadRest(const ASubChunk: TLwoSubChunk): TBytes;
var
  LCount: Integer;
begin
  LCount := ASubChunk.Size - (Position - ASubChunk.Start);
  if LCount < 0 then
    Fail('a sub chunk is too short');
  Result := ReadBytes(LCount);
end;

end.
