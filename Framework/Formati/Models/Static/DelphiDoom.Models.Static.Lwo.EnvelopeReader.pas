{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the envelopes of a           }
{  LightWave object                                                            }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetEnvelope). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.EnvelopeReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>Reads an ENVL chunk of an LWO2 file (lwGetEnvelope)</summary>
  TLwoEnvelopeReader = class
  strict private
    class function InsertKey(var AEnvelope: TLwoEnvelope; const AKey: TLwoKey): Integer; static;
    class procedure ReadSpan(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
      var AKey: TLwoKey); static;
  public
    /// <summary>Raises EStaticModelException if the chunk is not valid</summary>
    class function Read(const AChunk: TBytes; AOffset: Integer): TLwoEnvelope; static;
  end;

implementation

{ TLwoEnvelopeReader }

/// <summary>lwListInsert with compare_keys: before the first key with a later time</summary>
class function TLwoEnvelopeReader.InsertKey(var AEnvelope: TLwoEnvelope; const AKey: TLwoKey): Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  while (Result < Length(AEnvelope.Keys)) and not (AEnvelope.Keys[Result].Time > AKey.Time) do
    Inc(Result);
  SetLength(AEnvelope.Keys, Length(AEnvelope.Keys) + 1);
  for LIndex := High(AEnvelope.Keys) downto Result + 1 do
    AEnvelope.Keys[LIndex] := AEnvelope.Keys[LIndex - 1];
  AEnvelope.Keys[Result] := AKey;
end;

class procedure TLwoEnvelopeReader.ReadSpan(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
  var AKey: TLwoKey);
var
  LValues: array[0..3] of Single;
  LCount, LIndex: Integer;
begin
  AKey.Shape := AReader.ReadU4;
  LCount := (ASubChunk.Size - 4) div 4;
  if LCount > 4 then
    LCount := 4;
  // the original leaves the values that are not in the file uninitialized
  FillChar(LValues, SizeOf(LValues), 0);
  for LIndex := 0 to LCount - 1 do
    LValues[LIndex] := AReader.ReadF4;
  case AKey.Shape of
    $54434220: // TCB
      begin
        AKey.Tension := LValues[0];
        AKey.Continuity := LValues[1];
        AKey.Bias := LValues[2];
      end;
    $42455A49, $4845524D, $42455A32: // BEZI, HERM, BEZ2
      for LIndex := 0 to LCount - 1 do
        AKey.Param[LIndex] := LValues[LIndex];
  end;
end;

class function TLwoEnvelopeReader.Read(const AChunk: TBytes; AOffset: Integer): TLwoEnvelope;
var
  LReader: TLwoChunkReader;
  LSubChunk: TLwoSubChunk;
  LKey: TLwoKey;
  LFilter: TLwoPlugin;
  LLast: Integer;
begin
  Result := System.Default(TLwoEnvelope);
  LLast := -1;
  LReader := TLwoChunkReader.Create(AChunk, 'ENVL', AOffset);
  try
    Result.Index := LReader.ReadIndex;
    repeat
      LSubChunk := LReader.OpenSubChunk;
      case LSubChunk.Id of
        $54595045: // TYPE
          Result.Kind := LReader.ReadU2;
        $4E414D45: // NAME
          Result.Name := LReader.ReadName;
        $50524520: // PRE
          Result.Behavior[0] := LReader.ReadU2;
        $504F5354: // POST
          Result.Behavior[1] := LReader.ReadU2;
        $4B455920: // KEY
          begin
            LKey := System.Default(TLwoKey);
            LKey.Time := LReader.ReadF4;
            LKey.Value := LReader.ReadF4;
            LLast := InsertKey(Result, LKey);
          end;
        $5350414E: // SPAN
          begin
            // a span belongs to the key read last, wherever the sort has put it
            if LLast < 0 then
              LReader.Fail('a span without a key');
            ReadSpan(LReader, LSubChunk, Result.Keys[LLast]);
          end;
        $4348414E: // CHAN
          begin
            LFilter := System.Default(TLwoPlugin);
            LFilter.Name := LReader.ReadName;
            LFilter.Flags := LReader.ReadU2;
            LFilter.Data := LReader.ReadRest(LSubChunk);
            Result.Filters := Result.Filters + [LFilter];
          end;
      end;
      LReader.CloseSubChunk(LSubChunk);
    until LReader.Position >= Length(AChunk);
  finally
    LReader.Free;
  end;
end;

end.
