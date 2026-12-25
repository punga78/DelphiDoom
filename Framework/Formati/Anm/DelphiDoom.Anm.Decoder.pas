{******************************************************************************}
{                                                                              }
{  DelphiDoom: anm library - the frames of a Deluxe Paint animation            }
{  (issue #291)                                                                }
{  Port of TANMFile, Base\anm_lib.pas of Mars3D (GPL v2 or later, Copyright    }
{  (C) 2004-2022 Jim Valavanis, 2018 Retro Fans of Mars3D)                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Anm.Decoder;

{$I DelphiDoom.Anm.inc}

interface

uses
  System.SysUtils, DelphiDoom.Anm.Types;

type
  /// <summary>
  ///   Decoder of the large page files (.ANM) of Deluxe Paint Animation: 256 colors, 320x200, frames stored as
  ///   "run, skip, dump" deltas over the previous one. It has no screen, clock or file: the caller gives the
  ///   bytes and asks for the frames in order. What the original leaves undefined (a frame outside every page,
  ///   a read past the page buffer, a write past the screen) is EAnmFormatException
  /// </summary>
  TAnmDecoder = class
  strict private
    FBytes: TBytes;
    FHeader: TAnmFileHeader;
    FColors: array[0..255] of Cardinal;
    FPages: array[0..255] of TAnmPageDescriptor;
    FPage: TBytes;
    FPageNumber: Integer;
    FPageDescriptor: TAnmPageDescriptor;
    FScreen: TBytes;
    FSource: Integer;
    FTarget: Integer;
    procedure ReadHeader;
    procedure ReadPalette;
    function FindPage(AFrame: Integer): Integer;
    procedure LoadPage(APageNumber: Integer);
    function PageByte(APosition: Integer): Byte;
    function PageWord(APosition: Integer): Word;
    function NextByte: Byte;
    function NextWord: Word;
    procedure Skip(ACount: Integer);
    procedure CheckWrite(ACount: Integer);
    procedure Dump(ACount: Integer);
    procedure Fill(ACount: Integer; AValue: Byte);
    function LongOperation: Boolean;
    procedure RunSkipDump;
  public
    /// <summary>Keeps the bytes of the file and reads header, palette and page table</summary>
    constructor Create(const ABytes: TBytes);
    /// <summary>
    ///   Applies the delta of one frame to the screen. The screen holds the picture of AFrame only when the
    ///   frames from 0 have been applied in order
    /// </summary>
    procedure ApplyFrame(AFrame: Integer);
    /// <summary>The color of the palette, red in the low byte, then green and blue</summary>
    function Color(AIndex: Integer): Cardinal;
    /// <summary>
    ///   Records of the file as the player counts them: the low word of the header, the last-to-first delta
    ///   included
    /// </summary>
    function FrameCount: Integer;
    /// <summary>The 320x200 pixels, one byte each, changed in place by ApplyFrame</summary>
    property Screen: TBytes read FScreen;
    /// <summary>The header of the file</summary>
    property Header: TAnmFileHeader read FHeader;
  end;

implementation

const
  PALETTE_OFFSET = 256;
  PAGE_TABLE_OFFSET = 1280;
  FIRST_PAGE_OFFSET = $0B00;
  PAGE_SIZE = $10000;
  // the descriptor of the page and an empty word come before what the player keeps of it
  PAGE_PREFIX = 8;
  SShortFile = 'ANM file of %d bytes: header, palette and page table need %d';
  SBadId = 'ANM file without the "LPF " signature';
  SNoFrame = 'ANM frame %d outside the %d of the file';
  SNoPage = 'ANM frame %d is in no large page';
  SShortPage = 'ANM large page %d starts past the end of the file';
  SReadPastPage = 'ANM frame reads past the large page (offset %d)';
  SWritePastScreen = 'ANM frame writes outside the screen (offset %d, %d pixels)';

constructor TAnmDecoder.Create(const ABytes: TBytes);
begin
  inherited Create;
  FBytes := ABytes;
  FPageNumber := -1;
  SetLength(FPage, PAGE_SIZE);
  SetLength(FScreen, ANM_SCREEN_WIDTH * ANM_SCREEN_HEIGHT);
  ReadHeader;
  ReadPalette;
  Move(FBytes[PAGE_TABLE_OFFSET], FPages, SizeOf(FPages));
end;

procedure TAnmDecoder.ReadHeader;
begin
  if Length(FBytes) < FIRST_PAGE_OFFSET then
    raise EAnmFormatException.CreateFmt(SShortFile, [Length(FBytes), FIRST_PAGE_OFFSET]);
  Move(FBytes[0], FHeader, SizeOf(FHeader));
  if FHeader.Id <> 'LPF ' then
    raise EAnmFormatException.Create(SBadId);
end;

procedure TAnmDecoder.ReadPalette;
var
  LIndex, LPosition: Integer;
begin
  for LIndex := 0 to High(FColors) do
  begin
    // the file stores blue, green, red and one byte more
    LPosition := PALETTE_OFFSET + LIndex * SizeOf(Cardinal);
    FColors[LIndex] := FBytes[LPosition + 2] or (Cardinal(FBytes[LPosition + 1]) shl 8) or
      (Cardinal(FBytes[LPosition]) shl 16) or (Cardinal(FBytes[LPosition + 3]) shl 24);
  end;
end;

function TAnmDecoder.Color(AIndex: Integer): Cardinal;
begin
  Result := FColors[AIndex];
end;

function TAnmDecoder.FrameCount: Integer;
begin
  Result := Integer(FHeader.Records and $FFFF);
end;

function TAnmDecoder.FindPage(AFrame: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPages) do
  begin
    if LIndex >= FHeader.LargePages then
      Break;
    if (FPages[LIndex].BaseRecord <= AFrame) and (FPages[LIndex].BaseRecord + FPages[LIndex].Records > AFrame) then
      Exit(LIndex);
  end;
  raise EAnmFormatException.CreateFmt(SNoPage, [AFrame]);
end;

procedure TAnmDecoder.LoadPage(APageNumber: Integer);
var
  LStart, LCount: Integer;
begin
  if APageNumber = FPageNumber then
    Exit;
  LStart := FIRST_PAGE_OFFSET + APageNumber * PAGE_SIZE;
  if LStart + PAGE_PREFIX > Length(FBytes) then
    raise EAnmFormatException.CreateFmt(SShortPage, [APageNumber]);
  Move(FBytes[LStart], FPageDescriptor, SizeOf(FPageDescriptor));

  // As the original, a short page leaves in the buffer the bytes of the page read before
  LCount := FPageDescriptor.Bytes + FPageDescriptor.Records * 2;
  if LCount > PAGE_SIZE then
    LCount := PAGE_SIZE;
  if LCount > Length(FBytes) - LStart - PAGE_PREFIX then
    LCount := Length(FBytes) - LStart - PAGE_PREFIX;
  if LCount > 0 then
    Move(FBytes[LStart + PAGE_PREFIX], FPage[0], LCount);
  FPageNumber := APageNumber;
end;

function TAnmDecoder.PageByte(APosition: Integer): Byte;
begin
  if (APosition < 0) or (APosition >= PAGE_SIZE) then
    raise EAnmFormatException.CreateFmt(SReadPastPage, [APosition]);
  Result := FPage[APosition];
end;

function TAnmDecoder.PageWord(APosition: Integer): Word;
begin
  Result := PageByte(APosition) or (PageByte(APosition + 1) shl 8);
end;

function TAnmDecoder.NextByte: Byte;
begin
  Result := PageByte(FSource);
  Inc(FSource);
end;

function TAnmDecoder.NextWord: Word;
begin
  Result := PageWord(FSource);
  Inc(FSource, 2);
end;

procedure TAnmDecoder.ApplyFrame(AFrame: Integer);
var
  LRecord, LIndex, LOffset, LExtra: Integer;
begin
  if (AFrame < 0) or (AFrame >= FrameCount) then
    raise EAnmFormatException.CreateFmt(SNoFrame, [AFrame, FrameCount]);
  LoadPage(FindPage(AFrame));

  // the sizes of the records come first, then the records one after the other
  LRecord := AFrame - FPageDescriptor.BaseRecord;
  LOffset := FPageDescriptor.Records * 2;
  for LIndex := 0 to LRecord - 1 do
    Inc(LOffset, PageWord(LIndex * 2));

  // a record starts with 4 bytes, plus an even number of extra ones when the second byte says so
  if PageByte(LOffset + 1) <> 0 then
  begin
    LExtra := PageWord(LOffset + 2);
    Inc(LOffset, 4 + LExtra + (LExtra and 1));
  end
  else
    Inc(LOffset, 4);

  FSource := LOffset;
  FTarget := 0;
  RunSkipDump;
end;

procedure TAnmDecoder.Skip(ACount: Integer);
begin
  // a skip may leave the screen as long as nothing is written there
  Inc(FTarget, ACount);
  if FTarget > Length(FScreen) then
    FTarget := Length(FScreen) + 1;
end;

procedure TAnmDecoder.CheckWrite(ACount: Integer);
begin
  // a count of zero goes round 65536 times in the original
  if (ACount = 0) or (FTarget + ACount > Length(FScreen)) then
    raise EAnmFormatException.CreateFmt(SWritePastScreen, [FTarget, ACount]);
end;

procedure TAnmDecoder.Dump(ACount: Integer);
var
  LIndex: Integer;
begin
  CheckWrite(ACount);
  for LIndex := 1 to ACount do
  begin
    FScreen[FTarget] := NextByte;
    Inc(FTarget);
  end;
end;

procedure TAnmDecoder.Fill(ACount: Integer; AValue: Byte);
begin
  CheckWrite(ACount);
  FillChar(FScreen[FTarget], ACount, AValue);
  Inc(FTarget, ACount);
end;

function TAnmDecoder.LongOperation: Boolean;
var
  LWord: Integer;
begin
  LWord := NextWord;
  Result := LWord <> 0;
  if not Result then
    Exit;
  if LWord < $8000 then
    Skip(LWord)
  else if LWord >= $C000 then
    Fill(LWord - $C000, NextByte)
  else
    Dump(LWord - $8000);
end;

procedure TAnmDecoder.RunSkipDump;
var
  LCode, LCount: Integer;
begin
  repeat
    LCode := NextByte;
    if LCode = 0 then
    begin
      LCount := NextByte;
      Fill(LCount, NextByte);
    end
    else if LCode < $80 then
      Dump(LCode)
    else if LCode > $80 then
      Skip(LCode - $80)
    else if not LongOperation then
      Exit;
  until False;
end;

end.
