{******************************************************************************}
{                                                                              }
{  DelphiDoom: compression library - TCompressorFactory (idCompressor::Alloc*) }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): framework\Compressor.cpp }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Compression.Factory;

{$I DelphiDoom.Compression.inc}

interface

uses
  DelphiDoom.Compression.Intf;

type
  /// <summary>
  ///   The composition point of the library: the only unit that knows the concrete compressors. Every
  ///   function is the <c>idCompressor::Alloc...</c> of the same name; the result is reference counted and
  ///   still needs <c>Init</c> with a stream.
  /// </summary>
  TCompressorFactory = class
  public
    /// <summary>
    /// A compressor that copies bytes to and from the stream unchanged
    /// (idCompressor::AllocNoCompression).
    /// </summary>
    class function CreateNoCompression: ICompressor; static;
    /// <summary>
    /// The bit-stream layer on its own: it copies bytes through the bit cursors, mainly to exercise
    /// them.
    /// </summary>
    class function CreateBitStream: ICompressor; static;
    /// <summary>
    /// Run length coding of any word size: runs of more than three equal words use an all-ones escape
    /// word.
    /// </summary>
    class function CreateRunLength: ICompressor; static;
    /// <summary>
    /// Run length coding of zero words only, for data with many zero bits.
    /// </summary>
    class function CreateRunLengthZeroBased: ICompressor; static;
    /// <summary>
    /// Adaptive Huffman coding of bytes; the code tree is rebuilt by both sides and not stored.
    /// </summary>
    class function CreateHuffman: ICompressor; static;
    /// <summary>
    /// Adaptive arithmetic coding of bytes, with a resynchronization marker every 16 KiB.
    /// </summary>
    class function CreateArithmetic: ICompressor; static;
    /// <summary>
    /// LZSS with a flag bit per item, on words of the length given at Init, in blocks of 65535 bytes.
    /// </summary>
    class function CreateLzss: ICompressor; static;
    /// <summary>
    /// LZSS whose items are whole words (length word, then offset or literal), without flag bits.
    /// </summary>
    class function CreateLzssWordAligned: ICompressor; static;
    /// <summary>
    /// GIF-style LZW with codes of 9 to 12 bits, restarting when the 4096-entry dictionary is full.
    /// </summary>
    class function CreateLzw: ICompressor; static;
  end;

implementation

uses
  DelphiDoom.Compression.None, DelphiDoom.Compression.BitStream, DelphiDoom.Compression.RunLength,
  DelphiDoom.Compression.RunLengthZeroBased, DelphiDoom.Compression.Huffman,
  DelphiDoom.Compression.Arithmetic, DelphiDoom.Compression.Lzss,
  DelphiDoom.Compression.LzssWordAligned, DelphiDoom.Compression.Lzw;

{ TCompressorFactory }

class function TCompressorFactory.CreateNoCompression: ICompressor;
begin
  Result := TCompressorNone.Create;
end;

class function TCompressorFactory.CreateBitStream: ICompressor;
begin
  Result := TCompressorBitStream.Create;
end;

class function TCompressorFactory.CreateRunLength: ICompressor;
begin
  Result := TCompressorRunLength.Create;
end;

class function TCompressorFactory.CreateRunLengthZeroBased: ICompressor;
begin
  Result := TCompressorRunLengthZeroBased.Create;
end;

class function TCompressorFactory.CreateHuffman: ICompressor;
begin
  Result := TCompressorHuffman.Create;
end;

class function TCompressorFactory.CreateArithmetic: ICompressor;
begin
  Result := TCompressorArithmetic.Create;
end;

class function TCompressorFactory.CreateLzss: ICompressor;
begin
  Result := TCompressorLzss.Create;
end;

class function TCompressorFactory.CreateLzssWordAligned: ICompressor;
begin
  Result := TCompressorLzssWordAligned.Create;
end;

class function TCompressorFactory.CreateLzw: ICompressor;
begin
  Result := TCompressorLzw.Create;
end;

end.
