{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the shaders of a LightWave   }
{  surface                                                                     }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetShader). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media     }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.ShaderReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>Reads a shader block (SURF.BLOK SHDR of an LWO2 file) from the cursor of the surface chunk</summary>
  TLwoShaderReader = class
  public
    /// <summary>lwGetShader: ABlockSize is what is left of the block after the four letters SHDR</summary>
    class function Read(const AReader: TLwoChunkReader; ABlockSize: Integer): TLwoPlugin; static;
  end;

implementation

const
  ID_ENAB = $454E4142;
  ID_FUNC = $46554E43;

{ TLwoShaderReader }

class function TLwoShaderReader.Read(const AReader: TLwoChunkReader; ABlockSize: Integer): TLwoPlugin;
var
  LStart, LHeaderSize, LSize: Integer;
  LId: Cardinal;
  LSubChunk: TLwoSubChunk;
begin
  Result := System.Default(TLwoPlugin);
  LStart := AReader.Position;
  LHeaderSize := AReader.ReadU2;
  Result.Ord := AReader.ReadName;
  LId := AReader.ReadU4;
  LSize := AReader.ReadU2;
  // the search of ENAB does not count the six bytes of the sub chunk headers, as the original
  while LHeaderSize > 0 do
  begin
    LSize := LSize + (LSize and 1);
    Dec(LHeaderSize, LSize);
    if LId = ID_ENAB then
    begin
      Result.Flags := AReader.ReadU2;
      Break;
    end;
    AReader.Skip(LSize);
    LId := AReader.ReadU4;
    LSize := AReader.ReadU2;
  end;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    if LSubChunk.Id = ID_FUNC then
    begin
      Result.Name := AReader.ReadName;
      Result.Data := AReader.ReadRest(LSubChunk);
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ABlockSize <= AReader.Position - LStart;
end;

end.
