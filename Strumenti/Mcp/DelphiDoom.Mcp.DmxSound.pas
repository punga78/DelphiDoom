{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the DMX digital sound lump                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DmxSound;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The sound lumps of Doom, Heretic, Hexen and Strife (DS*, the DMX format 3): a 16 bit format
  ///   (3), a 16 bit sample rate, a 32 bit number of samples, then 8 bit unsigned mono samples.
  ///   The number counts 16 copies of the first sample before the sound and 16 of the last one
  ///   after it, as the lumps of the IWADs have them
  /// </summary>
  TMcpDmxSound = class sealed
  public
    /// <summary>
    ///   The lump of ASamples (8 bit unsigned, mono) at ARate. EMcpToolException when there are
    ///   no samples or the rate is not from 1 to 65535
    /// </summary>
    class function Encode(const ASamples: TBytes; ARate: Integer): TBytes; static;
    /// <summary>
    ///   The samples (without the padding) and the rate of a DMX lump; false when ALump is not one.
    ///   A number of samples of 32 or less is read as a sound without padding
    /// </summary>
    class function TryDecode(const ALump: TBytes; out ASamples: TBytes; out ARate: Integer): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types;

resourcestring
  SNoSamples = 'The sound has no samples';
  SBadRate = 'A DMX sound has a sample rate from 1 to %d Hz, not %d';
  STooLong = 'The sound has %d samples: a lump holds at most %d';

{ TMcpDmxSound }

class function TMcpDmxSound.Encode(const ASamples: TBytes; ARate: Integer): TBytes;
var
  LCount: Integer;
  LIndex: Integer;
  LLast: Byte;
begin
  if Length(ASamples) = 0 then
    raise EMcpToolException.Create(SNoSamples);
  if (ARate < 1) or (ARate > MCP_MAX_DMX_RATE) then
    raise EMcpToolException.CreateFmt(SBadRate, [MCP_MAX_DMX_RATE, ARate]);
  if Length(ASamples) > MCP_MAX_WRITE_BYTES then
    raise EMcpToolException.CreateFmt(STooLong, [Length(ASamples), MCP_MAX_WRITE_BYTES]);

  LCount := Length(ASamples) + 2 * MCP_DMX_PADDING;
  SetLength(Result, MCP_DMX_HEADER_BYTES + LCount);
  Result[0] := MCP_DMX_FORMAT;
  Result[1] := 0;
  Result[2] := Byte(ARate and $FF);
  Result[3] := Byte(ARate shr 8);
  Result[4] := Byte(LCount and $FF);
  Result[5] := Byte((LCount shr 8) and $FF);
  Result[6] := Byte((LCount shr 16) and $FF);
  Result[7] := Byte((LCount shr 24) and $FF);
  LLast := ASamples[High(ASamples)];
  for LIndex := 0 to MCP_DMX_PADDING - 1 do
  begin
    Result[MCP_DMX_HEADER_BYTES + LIndex] := ASamples[0];
    Result[Length(Result) - 1 - LIndex] := LLast;
  end;
  Move(ASamples[0], Result[MCP_DMX_HEADER_BYTES + MCP_DMX_PADDING], Length(ASamples));
end;

class function TMcpDmxSound.TryDecode(const ALump: TBytes; out ASamples: TBytes; out ARate: Integer): Boolean;
var
  LFormat: Integer;
  LCount: Int64;
begin
  ASamples := nil;
  ARate := 0;
  Result := False;
  if Length(ALump) < MCP_DMX_HEADER_BYTES then
    Exit;
  LFormat := ALump[0] or (ALump[1] shl 8);
  ARate := ALump[2] or (ALump[3] shl 8);
  LCount := Int64(ALump[4]) or (Int64(ALump[5]) shl 8) or (Int64(ALump[6]) shl 16) or (Int64(ALump[7]) shl 24);
  if (LFormat <> MCP_DMX_FORMAT) or (ARate = 0) or (LCount = 0) or
    (LCount > Length(ALump) - MCP_DMX_HEADER_BYTES) then
    Exit;
  if LCount > 2 * MCP_DMX_PADDING then
    ASamples := Copy(ALump, MCP_DMX_HEADER_BYTES + MCP_DMX_PADDING, LCount - 2 * MCP_DMX_PADDING)
  else
    ASamples := Copy(ALump, MCP_DMX_HEADER_BYTES, LCount);
  Result := True;
end;

end.
