{******************************************************************************}
{                                                                              }
{  DelphiDoom: copy of the decoder of Mars3D for the parity tests (#291)       }
{  Base\anm_lib.pas of Mars3D (GPL v2 or later, Jim Valavanis): the stream is  }
{  a byte array and the buffers are fields; the decoding is the original one,  }
{  labels, pointers and missing checks included. Give it valid files only.     }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Anm.Reference;

{$I DelphiDoom.Anm.inc}

// the 8 bit arithmetic of the original wraps around on purpose
{$Q-}
{$R-}
{$POINTERMATH ON}

interface

uses
  System.SysUtils,
  DelphiDoom.Anm.Types;

type
  TAnmReferenceDecoder = class
  strict private
    FBytes: TBytes;
    FScreen: TBytes;
    FPage: TBytes;
    FPageNumber: Integer;
    FDescriptor: TAnmPageDescriptor;
    FPages: array[0..255] of TAnmPageDescriptor;
    procedure CPlayRunSkipDump(ASource, ATarget: PByte);
  public
    constructor Create(const ABytes: TBytes);
    procedure DrawFrame(AFrame: Integer);
    property Screen: TBytes read FScreen;
  end;

implementation

constructor TAnmReferenceDecoder.Create(const ABytes: TBytes);
begin
  inherited Create;
  FBytes := ABytes;
  FPageNumber := -1;
  SetLength(FPage, $10000);
  SetLength(FScreen, ANM_SCREEN_WIDTH * ANM_SCREEN_HEIGHT);
  Move(FBytes[1280], FPages, SizeOf(FPages));
end;

procedure TAnmReferenceDecoder.DrawFrame(AFrame: Integer);
var
  LPage, LIndex, LStart, LCount: Integer;
  LOffset: Word;
  LPointer: PByte;
begin
  LPage := 0;
  while not ((FPages[LPage].BaseRecord <= AFrame) and (FPages[LPage].BaseRecord + FPages[LPage].Records > AFrame)) do
    Inc(LPage);
  if FPageNumber <> LPage then
  begin
    FPageNumber := LPage;
    LStart := $0B00 + LPage * $10000;
    Move(FBytes[LStart], FDescriptor, SizeOf(FDescriptor));
    LCount := FDescriptor.Bytes + FDescriptor.Records * 2;
    Move(FBytes[LStart + 8], FPage[0], LCount);
  end;

  LOffset := 0;
  for LIndex := 0 to AFrame - FDescriptor.BaseRecord - 1 do
    LOffset := LOffset + PWord(@FPage[LIndex * 2])^;
  LPointer := PByte(FPage);
  Inc(LPointer, FDescriptor.Records * 2 + LOffset);
  if LPointer[1] <> 0 then
    Inc(LPointer, 4 + PWord(LPointer + 2)^ + (PWord(LPointer + 2)^ and 1))
  else
    Inc(LPointer, 4);
  CPlayRunSkipDump(LPointer, PByte(FScreen));
end;

procedure TAnmReferenceDecoder.CPlayRunSkipDump(ASource, ATarget: PByte);
var
  LCount: ShortInt;
  LWords: Word;
  LPixel: Byte;
label
  NextOp, DoDump, DoRun, LongOp, NotLongSkip, LongRun;
begin
NextOp:
  LCount := ShortInt(ASource^);
  Inc(ASource);
  if LCount > 0 then
    goto DoDump;
  if LCount = 0 then
    goto DoRun;
  LCount := LCount - $80;
  if LCount = 0 then
    goto LongOp;
  Inc(ATarget, LCount);
  goto NextOp;
DoDump:
  repeat
    ATarget^ := ASource^;
    Inc(ATarget);
    Inc(ASource);
    Dec(LCount);
  until LCount = 0;
  goto NextOp;
DoRun:
  LWords := ASource^;
  Inc(ASource);
  LPixel := ASource^;
  Inc(ASource);
  repeat
    ATarget^ := LPixel;
    Inc(ATarget);
    Dec(LWords);
  until LWords = 0;
  goto NextOp;
LongOp:
  LWords := PWord(ASource)^;
  Inc(ASource, SizeOf(LWords));
  if SmallInt(LWords) <= 0 then
    goto NotLongSkip;
  Inc(ATarget, LWords);
  goto NextOp;
NotLongSkip:
  if LWords = 0 then
    Exit;
  LWords := LWords - $8000;
  if LWords >= $4000 then
    goto LongRun;
  repeat
    ATarget^ := ASource^;
    Inc(ATarget);
    Inc(ASource);
    Dec(LWords);
  until LWords = 0;
  goto NextOp;
LongRun:
  LWords := LWords - $4000;
  LPixel := ASource^;
  Inc(ASource);
  repeat
    ATarget^ := LPixel;
    Inc(ATarget);
    Dec(LWords);
  until LWords = 0;
  goto NextOp;
end;

end.
