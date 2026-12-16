{******************************************************************************}
{                                                                              }
{  DelphiDoom: ide_zipfile                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit ide_zipfile;

interface

uses SysUtils, Classes, Types, zlib, Windows;

type
  TCommonFileHeader = packed record
    VersionNeededToExtract: word;
    GeneralPurposeBitFlag: word;
    CompressionMethod: word;
    LastModFileTimeDate: LongWord;
    Crc32: LongWord;
    CompressedSize: LongWord;
    UncompressedSize: LongWord;
    FilenameLength: word;
    ExtraFieldLength: word;
  end;

  TLocalFile = packed record
    LocalFileHeaderSignature: LongWord;
    CommonFileHeader: TCommonFileHeader;
    filename: AnsiString;
    extrafield: AnsiString;
    CompressedData: AnsiString;
  end;

  TFileHeader = packed record
    CentralFileHeaderSignature: LongWord; // $02014b50
    VersionMadeBy: word;
    CommonFileHeader: TCommonFileHeader;
    FileCommentLength: word;
    DiskNumberStart: word;
    InternalFileAttributes: word;
    ExternalFileAttributes: LongWord;
    RelativeOffsetOfLocalHeader: LongWord;
    filename: AnsiString;
    extrafield: AnsiString;
    fileComment: AnsiString;
  end;

  TEndOfCentralDir = packed record
    EndOfCentralDirSignature: LongWord; // $06054b50
    NumberOfThisDisk: word;
    NumberOfTheDiskWithTheStart: word;
    TotalNumberOfEntriesOnThisDisk: word;
    TotalNumberOfEntries: word;
    SizeOfTheCentralDirectory: LongWord;
    OffsetOfStartOfCentralDirectory: LongWord;
    ZipfileCommentLength: word;
  end;

  TZipFile = class(TObject)
    Files: array of TLocalFile;
    CentralDirectory: array of TFileHeader;
    EndOfCentralDirectory: TEndOfCentralDir;
    ZipFileComment: string;
  private
    function GetUncompressed(AI: integer): string;
    procedure SetUncompressed(AI: integer; const AValue: string);
    function GetDateTime(AI: integer): TDateTime;
    procedure SetDateTime(AI: integer; const AValue: TDateTime);
    function GetCount: integer;
    function GetName(AI: integer): string;
    procedure SetName(AI: integer; const AValue: string);
    class function ZipCRC32(const AData: string): LongWord; static;
  public
    /// <summary>The number of files in the archive</summary>
    property Count: integer read GetCount;
    /// <summary>Adds an empty file with the name and returns its index</summary>
    function AddFile(const AName: string; AAttribute: LongWord = 0): integer;
    /// <summary>Writes the archive to a file</summary>
    procedure SaveToFile(const AFilename: string);
    /// <summary>Writes the archive to a stream</summary>
    procedure SaveToStream(AZipFileStream: TStream);
    /// <summary>Reads the archive from a file</summary>
    procedure LoadFromFile(const AFilename: string);
    /// <summary>Reads the archive from a stream</summary>
    procedure LoadFromStream(const AZipFileStream: TStream);
    /// <summary>The uncompressed content of a file</summary>
    property Uncompressed[i: integer]: string read GetUncompressed write SetUncompressed;
    /// <summary>The content of a file</summary>
    property Data[i: integer]: string read GetUncompressed write SetUncompressed;
    /// <summary>The date and time of a file</summary>
    property DateTime[i: integer]: TDateTime read GetDateTime write SetDateTime;
    /// <summary>The name of a file</summary>
    property Name[i: integer]: string read GetName write SetName;
  end;

  EZipFileCRCError = class(Exception);

implementation

const
  SZipGetUncompressedRange = 'TZipFile.GetUncompressed(): Index out of range.';
  SZipCrcError = 'TZipFile.GetUncompressed(): CRC Error in "%s".';
  SZipSetUncompressedRange = 'TZipFile.SetUncompressed(): Index out of range.';
  SZipGetDateTimeRange = 'TZipFile.GetDateTime(): Index out of range.';
  SZipSetDateTimeRange = 'TZipFile.SetDateTime(): Index out of range.';

{ TZipFile }

//==============================================================================
//
// TZipFile.SaveToFile
//
//==============================================================================
procedure TZipFile.SaveToFile(const AFilename: string);
var
  LZipFileStream: TFileStream;
begin
  LZipFileStream := TFileStream.Create(AFilename, fmCreate);
  try
    SaveToStream(LZipFileStream);
  finally
    LZipFileStream.Free;
  end;
end;

//==============================================================================
//
// TZipFile.SaveToStream
//
//==============================================================================
procedure TZipFile.SaveToStream(AZipFileStream: TStream);
var
  LI: integer;
begin
    for LI := 0 to High(Files) do
      with Files[LI] do
      begin
        CentralDirectory[LI].RelativeOffsetOfLocalHeader :=
          AZipFileStream.Position;
        AZipFileStream.Write(LocalFileHeaderSignature, 4);
        if LocalFileHeaderSignature = $04034B50 then
        begin
          AZipFileStream.Write(CommonFileHeader, SizeOf(CommonFileHeader));
          AZipFileStream.Write(PChar(filename)^,
            CommonFileHeader.FilenameLength);
          AZipFileStream.Write(PChar(extrafield)^,
            CommonFileHeader.ExtraFieldLength);
          AZipFileStream.Write(PChar(CompressedData)^,
            CommonFileHeader.CompressedSize);
        end;
      end;

    EndOfCentralDirectory.OffsetOfStartOfCentralDirectory :=
      AZipFileStream.Position;

    for LI := 0 to High(CentralDirectory) do
      with CentralDirectory[LI] do
      begin
        AZipFileStream.Write(CentralFileHeaderSignature, 4);
        AZipFileStream.Write(VersionMadeBy, 2);
        AZipFileStream.Write(CommonFileHeader, SizeOf(CommonFileHeader));
        AZipFileStream.Write(FileCommentLength, 2);
        AZipFileStream.Write(DiskNumberStart, 2);
        AZipFileStream.Write(InternalFileAttributes, 2);
        AZipFileStream.Write(ExternalFileAttributes, 4);
        AZipFileStream.Write(RelativeOffsetOfLocalHeader, 4);
        AZipFileStream.Write(PChar(filename)^, Length(filename));
        AZipFileStream.Write(PChar(extrafield)^, Length(extrafield));
        AZipFileStream.Write(PChar(fileComment)^, Length(fileComment));
      end;

    with EndOfCentralDirectory do
    begin
      EndOfCentralDirSignature := $06054B50;
      NumberOfThisDisk := 0;
      NumberOfTheDiskWithTheStart := 0;
      TotalNumberOfEntriesOnThisDisk := High(Files) + 1;
      TotalNumberOfEntries := High(Files) + 1;
      SizeOfTheCentralDirectory :=
        AZipFileStream.Position - OffsetOfStartOfCentralDirectory;
      ZipfileCommentLength := Length(ZipFileComment);
    end;

  AZipFileStream.Write(EndOfCentralDirectory, SizeOf(EndOfCentralDirectory));
  AZipFileStream.Write(PChar(ZipFileComment)^, Length(ZipFileComment));
end;

//==============================================================================
//
// TZipFile.LoadFromStream
//
//==============================================================================
procedure TZipFile.LoadFromStream(const AZipFileStream: TStream);
var
  LN: integer;
  LSignature: LongWord;
begin
  LN := 0;
  repeat
    LSignature := 0;
    AZipFileStream.Read(LSignature, 4);
    if AZipFileStream.Position =  AZipFileStream.Size then
      Exit;
  until LSignature = $04034B50;

  repeat
    begin
      if LSignature = $04034B50 then
      begin
        inc(LN);
        SetLength(Files, LN);
        SetLength(CentralDirectory, LN);
        with Files[LN - 1] do
        begin
          LocalFileHeaderSignature := LSignature;
          AZipFileStream.Read(CommonFileHeader, SizeOf(CommonFileHeader));
          SetLength(filename, CommonFileHeader.FilenameLength);
          AZipFileStream.Read(PChar(filename)^,
            CommonFileHeader.FilenameLength);
          SetLength(extrafield, CommonFileHeader.ExtraFieldLength);
          AZipFileStream.Read(PChar(extrafield)^,
            CommonFileHeader.ExtraFieldLength);
          SetLength(CompressedData, CommonFileHeader.CompressedSize);
          AZipFileStream.Read(PChar(CompressedData)^,
            CommonFileHeader.CompressedSize);
        end;
      end;
    end;
    LSignature := 0;
    AZipFileStream.Read(LSignature, 4);
  until LSignature <> $04034B50;

  LN := 0;
  repeat
    begin
      if LSignature = $02014B50 then
      begin
        inc(LN);
        with CentralDirectory[LN - 1] do
        begin
          CentralFileHeaderSignature := LSignature;
          AZipFileStream.Read(VersionMadeBy, 2);
          AZipFileStream.Read(CommonFileHeader, SizeOf(CommonFileHeader));
          AZipFileStream.Read(FileCommentLength, 2);
          AZipFileStream.Read(DiskNumberStart, 2);
          AZipFileStream.Read(InternalFileAttributes, 2);
          AZipFileStream.Read(ExternalFileAttributes, 4);
          AZipFileStream.Read(RelativeOffsetOfLocalHeader, 4);
          SetLength(filename, CommonFileHeader.FilenameLength);
          AZipFileStream.Read(PChar(filename)^,
            CommonFileHeader.FilenameLength);
          SetLength(extrafield, CommonFileHeader.ExtraFieldLength);
          AZipFileStream.Read(PChar(extrafield)^,
            CommonFileHeader.ExtraFieldLength);
          SetLength(fileComment, FileCommentLength);
          AZipFileStream.Read(PChar(fileComment)^, FileCommentLength);
        end;
      end;
    end;
    LSignature := 0;
    AZipFileStream.Read(LSignature, 4);
  until LSignature <> $02014B50;

  if LSignature = $06054B50 then
  begin
    EndOfCentralDirectory.EndOfCentralDirSignature := LSignature;
    AZipFileStream.Read(EndOfCentralDirectory.NumberOfThisDisk,
      SizeOf(EndOfCentralDirectory) - 4);
    SetLength(ZipFileComment, EndOfCentralDirectory.ZipfileCommentLength);
    AZipFileStream.Read(PChar(ZipFileComment)^,
      EndOfCentralDirectory.ZipfileCommentLength);
  end;
end;

//==============================================================================
//
// TZipFile.LoadFromFile
//
//==============================================================================
procedure TZipFile.LoadFromFile(const AFilename: string);
var
  LZipFileStream: TFileStream;
begin
  LZipFileStream := TFileStream.Create(AFilename, fmOpenRead or fmShareDenyWrite);
  try
    LoadFromStream(LZipFileStream);
  finally
    LZipFileStream.Free;
  end;
end;

//==============================================================================
//
// TZipFile.GetUncompressed
//
//==============================================================================
function TZipFile.GetUncompressed(AI: integer): string;
var
  LDecompressor: TDecompressionStream;
  LUncompressedStream: TStringStream;
  LAheader: string;
  LReadBytes: integer;
  LLoadedCrc32: LongWord;
begin
  if (AI < 0) or (AI > High(Files)) then
    raise Exception.Create(SZipGetUncompressedRange);

  LAheader := Chr(120) + Chr(156);
  //manufacture a 2 byte header for zlib; 4 byte footer is not required.
  LUncompressedStream := TStringStream.Create(LAheader + Files[AI].CompressedData);
  try {+}
    LDecompressor := TDecompressionStream.Create(LUncompressedStream);
    try {+}
      SetLength(Result, Files[AI].CommonFileHeader.UncompressedSize);
      LReadBytes := LDecompressor.Read(PChar(Result)^,
        Files[AI].CommonFileHeader.UncompressedSize);
      if LReadBytes <> integer(Files[AI].CommonFileHeader.UncompressedSize) then
        Result := '';
    finally
      LDecompressor.Free;
    end;
  finally
    LUncompressedStream.Free;
  end;

  LLoadedCrc32 := ZipCRC32(Result);
  if LLoadedCrc32 <> Files[AI].CommonFileHeader.Crc32 then
    raise EZipFileCRCError.CreateFmt(SZipCrcError, [Files[AI].filename]);
end;

//==============================================================================
//
// TZipFile.SetUncompressed
//
//==============================================================================
procedure TZipFile.SetUncompressed(AI: integer; const AValue: string);
var
  LCompressor: TCompressionStream;
  LCompressedStream: TStringStream;
begin
  if AI > High(Files) then
    raise Exception.Create(SZipSetUncompressedRange);

  LCompressedStream := TStringStream.Create('');
  try {+}
    LCompressor := TcompressionStream.Create(clDefault, LCompressedStream);
    try {+}
      LCompressor.Write(PChar(AValue)^, Length(AValue));
    finally
      LCompressor.Free;
    end;
    Files[AI].CompressedData := Copy(LCompressedStream.DataString, 3,
      Length(LCompressedStream.DataString) - 6);
    //strip the 2 byte headers and 4 byte footers
    Files[AI].LocalFileHeaderSignature := $04034B50;
    with Files[AI].CommonFileHeader do
    begin
      VersionNeededToExtract := 20;
      GeneralPurposeBitFlag := 0;
      CompressionMethod := 8;
      LastModFileTimeDate := DateTimeToFileDate(Now);
      Crc32 := ZipCRC32(AValue);
      CompressedSize := Length(Files[AI].CompressedData);
      UncompressedSize := Length(AValue);
      FilenameLength := Length(Files[AI].filename);
      ExtraFieldLength := Length(Files[AI].extrafield);
    end;

    with CentralDirectory[AI] do
    begin
      CentralFileHeaderSignature := $02014B50;
      VersionMadeBy := 20;
      CommonFileHeader := Files[AI].CommonFileHeader;
      FileCommentLength := 0;
      DiskNumberStart := 0;
      InternalFileAttributes := 0;
      //      ExternalFileAttributes := 0;
      RelativeOffsetOfLocalHeader := 0;
      filename := Files[AI].filename;
      extrafield := Files[AI].extrafield;
      fileComment := '';
    end;
  finally
    LCompressedStream.Free;
  end;
end;

//==============================================================================
//
// TZipFile.AddFile
//
//==============================================================================
function TZipFile.AddFile(const AName: string; AAttribute: LongWord = 0): integer;
begin
  SetLength(Files, High(Files) + 2);
  SetLength(CentralDirectory, Length(Files));
  Result := High(Files);
  Files[High(Files)].filename := AName;
  Files[High(Files)].CompressedData := ''; //start with an empty file
  Files[High(Files)].extrafield := '';
  Files[High(Files)].LocalFileHeaderSignature := $04034B50;
  with Files[High(Files)].CommonFileHeader do
  begin
    VersionNeededToExtract := 20;
    GeneralPurposeBitFlag := 0;
    CompressionMethod := 8;
    LastModFileTimeDate := DateTimeToFileDate(Now);
    Crc32 := 0;
    CompressedSize := 0;
    UncompressedSize := 0;
    FilenameLength := Length(Files[High(Files)].filename);
    ExtraFieldLength := Length(Files[High(Files)].extrafield);
  end;

  with CentralDirectory[High(Files)] do
  begin
    CentralFileHeaderSignature := $02014B50;
    VersionMadeBy := 20;
    CommonFileHeader := Files[High(Files)].CommonFileHeader;
    FileCommentLength := 0;
    DiskNumberStart := 0;
    InternalFileAttributes := 0;
    ExternalFileAttributes := AAttribute;
    RelativeOffsetOfLocalHeader := 0;
    filename := Files[High(Files)].filename;
    extrafield := Files[High(Files)].extrafield;
    fileComment := '';
  end;
end;

//==============================================================================
//
// TZipFile.GetDateTime
//
//==============================================================================
function TZipFile.GetDateTime(AI: integer): TDateTime;
begin
  if AI > High(Files) then
    raise Exception.Create(SZipGetDateTimeRange);
  Result := FileDateToDateTime(Files[AI].CommonFileHeader.LastModFileTimeDate);
end;

//==============================================================================
//
// TZipFile.SetDateTime
//
//==============================================================================
procedure TZipFile.SetDateTime(AI: integer; const AValue: TDateTime);
begin
  if AI > High(Files) then
    raise Exception.Create(SZipSetDateTimeRange);
  Files[AI].CommonFileHeader.LastModFileTimeDate := DateTimeToFileDate(AValue);
end;

//==============================================================================
//
// TZipFile.GetCount
//
//==============================================================================
function TZipFile.GetCount: integer;
begin
  Result := High(Files) + 1;
end;

//==============================================================================
//
// TZipFile.GetName
//
//==============================================================================
function TZipFile.GetName(AI: integer): string;
begin
  Result := Files[AI].filename;
end;

//==============================================================================
//
// TZipFile.SetName
//
//==============================================================================
procedure TZipFile.SetName(AI: integer; const AValue: string);
begin
  Files[AI].filename := AValue;
end;

{ ZipCRC32 }

//calculates the zipfile CRC32 value from a string

const
  CRCtable: array[0..255] of LongWord = (
    $00000000, $77073096, $EE0E612C, $990951BA, $076DC419,
    $706AF48F, $E963A535, $9E6495A3, $0EDB8832, $79DCB8A4,
    $E0D5E91E, $97D2D988, $09B64C2B, $7EB17CBD, $E7B82D07,
    $90BF1D91, $1DB71064, $6AB020F2, $F3B97148, $84BE41DE,
    $1ADAD47D, $6DDDE4EB, $F4D4B551, $83D385C7, $136C9856,
    $646BA8C0, $FD62F97A, $8A65C9EC, $14015C4F, $63066CD9,
    $FA0F3D63, $8D080DF5, $3B6E20C8, $4C69105E, $D56041E4,
    $A2677172, $3C03E4D1, $4B04D447, $D20D85FD, $A50AB56B,
    $35B5A8FA, $42B2986C, $DBBBC9D6, $ACBCF940, $32D86CE3,
    $45DF5C75, $DCD60DCF, $ABD13D59, $26D930AC, $51DE003A,
    $C8D75180, $BFD06116, $21B4F4B5, $56B3C423, $CFBA9599,
    $B8BDA50F, $2802B89E, $5F058808, $C60CD9B2, $B10BE924,
    $2F6F7C87, $58684C11, $C1611DAB, $B6662D3D, $76DC4190,
    $01DB7106, $98D220BC, $EFD5102A, $71B18589, $06B6B51F,
    $9FBFE4A5, $E8B8D433, $7807C9A2, $0F00F934, $9609A88E,
    $E10E9818, $7F6A0DBB, $086D3D2D, $91646C97, $E6635C01,
    $6B6B51F4, $1C6C6162, $856530D8, $F262004E, $6C0695ED,
    $1B01A57B, $8208F4C1, $F50FC457, $65B0D9C6, $12B7E950,
    $8BBEB8EA, $FCB9887C, $62DD1DDF, $15DA2D49, $8CD37CF3,
    $FBD44C65, $4DB26158, $3AB551CE, $A3BC0074, $D4BB30E2,
    $4ADFA541, $3DD895D7, $A4D1C46D, $D3D6F4FB, $4369E96A,
    $346ED9FC, $AD678846, $DA60B8D0, $44042D73, $33031DE5,
    $AA0A4C5F, $DD0D7CC9, $5005713C, $270241AA, $BE0B1010,
    $C90C2086, $5768B525, $206F85B3, $B966D409, $CE61E49F,
    $5EDEF90E, $29D9C998, $B0D09822, $C7D7A8B4, $59B33D17,
    $2EB40D81, $B7BD5C3B, $C0BA6CAD, $EDB88320, $9ABFB3B6,
    $03B6E20C, $74B1D29A, $EAD54739, $9DD277AF, $04DB2615,
    $73DC1683, $E3630B12, $94643B84, $0D6D6A3E, $7A6A5AA8,
    $E40ECF0B, $9309FF9D, $0A00AE27, $7D079EB1, $F00F9344,
    $8708A3D2, $1E01F268, $6906C2FE, $F762575D, $806567CB,
    $196C3671, $6E6B06E7, $FED41B76, $89D32BE0, $10DA7A5A,
    $67DD4ACC, $F9B9DF6F, $8EBEEFF9, $17B7BE43, $60B08ED5,
    $D6D6A3E8, $A1D1937E, $38D8C2C4, $4FDFF252, $D1BB67F1,
    $A6BC5767, $3FB506DD, $48B2364B, $D80D2BDA, $AF0A1B4C,
    $36034AF6, $41047A60, $DF60EFC3, $A867DF55, $316E8EEF,
    $4669BE79, $CB61B38C, $BC66831A, $256FD2A0, $5268E236,
    $CC0C7795, $BB0B4703, $220216B9, $5505262F, $C5BA3BBE,
    $B2BD0B28, $2BB45A92, $5CB36A04, $C2D7FFA7, $B5D0CF31,
    $2CD99E8B, $5BDEAE1D, $9B64C2B0, $EC63F226, $756AA39C,
    $026D930A, $9C0906A9, $EB0E363F, $72076785, $05005713,
    $95BF4A82, $E2B87A14, $7BB12BAE, $0CB61B38, $92D28E9B,
    $E5D5BE0D, $7CDCEFB7, $0BDBDF21, $86D3D2D4, $F1D4E242,
    $68DDB3F8, $1FDA836E, $81BE16CD, $F6B9265B, $6FB077E1,
    $18B74777, $88085AE6, $FF0F6A70, $66063BCA, $11010B5C,
    $8F659EFF, $F862AE69, $616BFFD3, $166CCF45, $A00AE278,
    $D70DD2EE, $4E048354, $3903B3C2, $A7672661, $D06016F7,
    $4969474D, $3E6E77DB, $AED16A4A, $D9D65ADC, $40DF0B66,
    $37D83BF0, $A9BCAE53, $DEBB9EC5, $47B2CF7F, $30B5FFE9,
    $BDBDF21C, $CABAC28A, $53B39330, $24B4A3A6, $BAD03605,
    $CDD70693, $54DE5729, $23D967BF, $B3667A2E, $C4614AB8,
    $5D681B02, $2A6F2B94, $B40BBE37, $C30C8EA1, $5A05DF1B,
    $2D02EF8D
  );

//==============================================================================
//
// ZipCRC32
//
//==============================================================================
class function TZipFile.ZipCRC32(const AData: string): LongWord;
var
  LI: integer;
begin
  Result := $FFFFFFFF;
  for LI := 0 to Length(AData) - 1 do
    Result := (Result shr 8) xor (CRCtable[byte(Result) xor Ord(AData[LI + 1])]);
  Result := Result xor $FFFFFFFF;
end;

end.

