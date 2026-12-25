{******************************************************************************}
{                                                                              }
{  DelphiDoom: builder of ANM files in memory for the tests (issue #291)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Anm.Builder;

{$I DelphiDoom.Anm.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Anm.Types;

type
  TAnmFileBuilder = class
  public type
    /// <summary>One large page: the records (the run, skip, dump codes) with their optional extra bytes</summary>
    TPage = record
      Records: TArray<TBytes>;
      Extra: TArray<Integer>;
    end;
  public
    class function Page(const ARecords: TArray<TBytes>): TPage; static;
    class function Build(const APages: TArray<TPage>): TBytes; static;
  end;

implementation

const
  PALETTE_OFFSET = 256;
  PAGE_TABLE_OFFSET = 1280;
  FIRST_PAGE_OFFSET = $0B00;
  PAGE_SIZE = $10000;

class function TAnmFileBuilder.Page(const ARecords: TArray<TBytes>): TPage;
begin
  Result.Records := ARecords;
  // the caller may hand over the result of the call before
  Result.Extra := nil;
  SetLength(Result.Extra, Length(ARecords));
end;

class function TAnmFileBuilder.Build(const APages: TArray<TPage>): TBytes;
var
  LHeader: TAnmFileHeader;
  LDescriptor: TAnmPageDescriptor;
  LPage, LIndex, LPosition, LSizes, LBase, LExtra, LLength: Integer;
begin
  // a reused result would keep the bytes of the file built before
  Result := nil;
  SetLength(Result, FIRST_PAGE_OFFSET + Length(APages) * PAGE_SIZE);
  for LIndex := 0 to 256 * 4 - 1 do
    Result[PALETTE_OFFSET + LIndex] := Byte((LIndex * 7 + 3) and $FF);
  LBase := 0;
  for LPage := 0 to High(APages) do
  begin
    LSizes := FIRST_PAGE_OFFSET + LPage * PAGE_SIZE + 8;
    LPosition := LSizes + Length(APages[LPage].Records) * 2;
    for LIndex := 0 to High(APages[LPage].Records) do
    begin
      LExtra := APages[LPage].Extra[LIndex];
      if LExtra > 0 then
      begin
        Result[LPosition + 1] := 1;
        PWord(@Result[LPosition + 2])^ := Word(LExtra);
      end;
      LLength := 4 + LExtra + (LExtra and 1);
      Move(APages[LPage].Records[LIndex][0], Result[LPosition + LLength], Length(APages[LPage].Records[LIndex]));
      Inc(LLength, Length(APages[LPage].Records[LIndex]));
      PWord(@Result[LSizes + LIndex * 2])^ := Word(LLength);
      Inc(LPosition, LLength);
    end;
    LDescriptor.BaseRecord := Word(LBase);
    LDescriptor.Records := Word(Length(APages[LPage].Records));
    LDescriptor.Bytes := Word(LPosition - LSizes - Length(APages[LPage].Records) * 2);
    Move(LDescriptor, Result[PAGE_TABLE_OFFSET + LPage * SizeOf(LDescriptor)], SizeOf(LDescriptor));
    Move(LDescriptor, Result[FIRST_PAGE_OFFSET + LPage * PAGE_SIZE], SizeOf(LDescriptor));
    Inc(LBase, Length(APages[LPage].Records));
  end;

  FillChar(LHeader, SizeOf(LHeader), 0);
  LHeader.Id := 'LPF ';
  LHeader.ContentType := 'ANIM';
  LHeader.LargePages := Word(Length(APages));
  LHeader.Records := Cardinal(LBase);
  LHeader.Width := ANM_SCREEN_WIDTH;
  LHeader.Height := ANM_SCREEN_HEIGHT;
  Move(LHeader, Result[0], SizeOf(LHeader));
end;

end.
