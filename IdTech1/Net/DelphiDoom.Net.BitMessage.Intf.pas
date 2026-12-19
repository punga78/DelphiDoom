{******************************************************************************}
{                                                                              }
{  DelphiDoom: net library - the interfaces of the bit messages                }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): idlib\BitMsg.h.          }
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
unit DelphiDoom.Net.BitMessage.Intf;

interface

uses
  DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   The writing side of a bit message, as far as idBitMsgDelta needs it: raw bits, strings, byte
  ///   blocks, dictionaries and the three counters. A negative number of bits writes a signed value.
  /// </summary>
  IBitMessageWriter = interface
    /// <summary>
    /// Writes the low ANumBits of AValue; a negative ANumBits writes a signed value of that width.
    /// </summary>
    ['{5D1A6B0E-3F4C-4A57-9C21-7E0B8D6F2A11}']
    procedure WriteBits(AValue, ANumBits: Integer);
    /// <summary>
    /// Writes AText as a zero-terminated byte string, cut to AMaxLength - 1 characters when AMaxLength is not -1; AMake7Bit replaces bytes above 127 with '.'.
    /// </summary>
    procedure WriteString(const AText: AnsiString; AMaxLength: Integer = -1; AMake7Bit: Boolean = True);
    /// <summary>Appends ALength raw bytes read from AData, after aligning to a byte boundary.</summary>
    procedure WriteData(AData: PByte; ALength: Integer);
    /// <summary>False if nothing differs from the base (the dictionary is written anyway)</summary>
    function WriteDeltaDict(const ADict: TIdDict; const ABase: TIdDict): Boolean;
    /// <summary>
    /// Writes the new byte counter value as a count of low bits that changed plus those bits; writes only the count (0) when equal.
    /// </summary>
    procedure WriteDeltaByteCounter(AOldValue, ANewValue: Integer);
    /// <summary>
    /// Writes the new short counter value as a count of low bits that changed plus those bits; writes only the count (0) when equal.
    /// </summary>
    procedure WriteDeltaShortCounter(AOldValue, ANewValue: Integer);
    /// <summary>
    /// Writes the new long counter value as a count of low bits that changed plus those bits; writes only the count (0) when equal.
    /// </summary>
    procedure WriteDeltaLongCounter(AOldValue, ANewValue: Integer);
  end;

  /// <summary>The reading side of a bit message (see <c>IBitMessageWriter</c>); -1 from ReadBits means "past the end"</summary>
  IBitMessageReader = interface
    /// <summary>
    /// Reads ANumBits (negative for a signed value) and returns it; returns -1 when fewer bits remain in the message.
    /// </summary>
    ['{5D1A6B0E-3F4C-4A57-9C21-7E0B8D6F2A12}']
    function ReadBits(ANumBits: Integer): Integer;
    /// <summary>
    ///   Reads a string: the text is cut at ABufferSize - 1 characters but the whole string is consumed;
    ///   a '%' becomes '.'
    /// </summary>
    function ReadString(ABufferSize: Integer = 1024): AnsiString;
    /// <summary>Copies the data (AData may be nil to skip); returns the number of bytes consumed</summary>
    function ReadData(AData: PByte; ALength: Integer): Integer;
    /// <summary>
    /// Reads a delta dictionary written by WriteDeltaDict: ADict starts as a copy of ABase, gets the changed pairs and loses the removed keys. True if anything was read.
    /// </summary>
    function ReadDeltaDict(const ADict: TIdDict; const ABase: TIdDict): Boolean;
    /// <summary>
    /// Reads a byte counter written by WriteDeltaByteCounter and returns the value rebuilt from AOldValue.
    /// </summary>
    function ReadDeltaByteCounter(AOldValue: Integer): Integer;
    /// <summary>
    /// Reads a short counter written by WriteDeltaShortCounter and returns the value rebuilt from AOldValue.
    /// </summary>
    function ReadDeltaShortCounter(AOldValue: Integer): Integer;
    /// <summary>
    /// Reads a long counter written by WriteDeltaLongCounter and returns the value rebuilt from AOldValue.
    /// </summary>
    function ReadDeltaLongCounter(AOldValue: Integer): Integer;
  end;

implementation

end.
