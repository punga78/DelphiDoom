{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - contract shared by the DLL and its clients        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Dll.Intf;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils;

const
  // Result codes
  WADDLL_OK = 0;
  WADDLL_ERR_INVALID_ARGUMENT = -1;
  /// <summary>The file or folder does not exist</summary>
  WADDLL_ERR_NOT_FOUND = -2;
  /// <summary>The data is not what it should be (damaged file, bad name, lump outside the file)</summary>
  WADDLL_ERR_MALFORMED = -3;
  /// <summary>A lump, entry or source number that does not exist</summary>
  WADDLL_ERR_RANGE = -4;
  /// <summary>The buffer of the caller is too small; the needed size is given back</summary>
  WADDLL_ERR_BUFFER_TOO_SMALL = -5;
  WADDLL_ERR_OUT_OF_MEMORY = -6;
  /// <summary>A source that was not made by this DLL cannot be added to its directory</summary>
  WADDLL_ERR_FOREIGN_OBJECT = -7;
  WADDLL_ERR_UNEXPECTED = -8;

  // Kinds of sources (TWadSourceKind)
  WADDLL_SOURCE_WAD = 0;
  WADDLL_SOURCE_PAK = 1;
  WADDLL_SOURCE_ZIP = 2;
  WADDLL_SOURCE_FOLDER = 3;
  WADDLL_SOURCE_SINGLE_FILE = 4;

  // Kinds of WADs (TWadKind)
  WADDLL_KIND_IWAD = 0;
  WADDLL_KIND_PWAD = 1;
  WADDLL_KIND_DWAD = 2;

  // Name of the DLL and of its only export
  // the 64-bit library has the suffix 64 (DDWad64.dll): the two never share a name
{$IFDEF CPUX64}
  DDWAD_LIBRARY_NAME = 'DDWad64.dll';
{$ELSE}
  DDWAD_LIBRARY_NAME = 'DDWad.dll';
{$ENDIF}
  DDWAD_CREATE_EXPORT = 'DDWadCreate';

type
  EWadDllException = class(Exception)
  private
    FCode: Integer;
  public
    /// <summary>
    /// Creates the exception with a WADDLL_* code; without a message the text is "WAD DLL error"
    /// followed by the code.
    /// </summary>
    constructor CreateCode(ACode: Integer; const AMessage: string = '');
    /// <summary>
    /// The WADDLL_* code that caused the exception.
    /// </summary>
    property Code: Integer read FCode;
  end;

  /// <summary>
  ///   A source of lumps (WAD, PAK, ZIP, folder, single file) made by the DLL
  /// </summary>
  /// <remarks>
  ///   Like every interface of this unit: only buffers and integers cross the DLL boundary,
  ///   the caller owns every buffer, methods are stdcall. Text is UTF-8 and zero terminated; to
  ///   get a text pass the buffer (nil to only ask the length): ALength is the length in bytes
  ///   without the terminator, and WADDLL_ERR_BUFFER_TOO_SMALL tells the buffer is short
  /// </remarks>
  IWadDllSource = interface
    /// <summary>
    /// Source kind as one of the WADDLL_SOURCE_* values, which follow the order of TWadSourceKind.
    /// </summary>
    ['{A3F1C0E2-5B7D-4E29-8C64-9D0B2F7A1E53}']
    function GetKind: Integer; stdcall;
    /// <summary>
    /// Number of lumps in the source.
    /// </summary>
    function GetCount: Integer; stdcall;
    /// <summary>
    /// Copies the name of the source (the path it was opened from) as zero-terminated UTF-8 into
    /// the caller's buffer.
    /// </summary>
    /// <param name="ABuffer">Destination, or nil to only learn the length.</param>
    /// <param name="ALength">Length in bytes without the terminator.</param>
    /// <returns>WADDLL_OK, or WADDLL_ERR_BUFFER_TOO_SMALL when ABufferSize is below ALength + 1.</returns>
    function GetName(ABuffer: PAnsiChar; ABufferSize: Cardinal; out ALength: Cardinal): Integer; stdcall;
    /// <summary>
    /// Copies the upper-case name of an entry as zero-terminated UTF-8, with the same buffer
    /// protocol as GetName.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the index does not exist.</returns>
    function GetEntryName(AIndex: Integer; ABuffer: PAnsiChar; ABufferSize: Cardinal;
      out ALength: Cardinal): Integer; stdcall;
    /// <summary>
    /// Gives the offset of an entry in its file and its size in bytes; both are 0 when the call
    /// fails.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the index does not exist.</returns>
    function GetEntryInfo(AIndex: Integer; out AOffset, ASize: Integer): Integer; stdcall;
    /// <summary>ADestination must hold at least the size of the entry</summary>
    function ReadEntry(AIndex: Integer; ADestination: Pointer; ADestinationSize: Cardinal): Integer; stdcall;
  end;

  /// <summary>The lumps of several sources one after the other, with the search by name</summary>
  IWadDllDirectory = interface
    /// <summary>
    /// Total number of lumps over all the sources added.
    /// </summary>
    ['{7E94D5B8-0C3A-4F61-A2D7-1B86E4C9F035}']
    function GetCount: Integer; stdcall;
    /// <summary>
    /// Number of sources added.
    /// </summary>
    function GetSourceCount: Integer; stdcall;
    /// <summary>ASource must come from this DLL</summary>
    function AddSource(const ASource: IWadDllSource): Integer; stdcall;
    /// <summary>
    /// Drops the sources after the first ASourceCount, with their lumps.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if ASourceCount is negative or above the number of sources.</returns>
    function Truncate(ASourceCount: Integer): Integer; stdcall;
    /// <summary>
    /// Replaces the source at AIndex with another one that has the same number of lumps.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE for a bad index, WADDLL_ERR_FOREIGN_OBJECT for a source not made by the DLL, WADDLL_ERR_MALFORMED if the lump counts differ.</returns>
    function ReplaceSource(AIndex: Integer; const ASource: IWadDllSource): Integer; stdcall;
    /// <summary>
    /// Returns the same source object that was added at AIndex; ASource is nil on failure.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the index does not exist.</returns>
    function GetSource(AIndex: Integer; out ASource: IWadDllSource): Integer; stdcall;
    /// <summary>
    /// Copies the name of a lump of the whole directory as zero-terminated UTF-8, with the buffer
    /// protocol of the sources.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the lump does not exist.</returns>
    function GetLumpName(ALump: Integer; ABuffer: PAnsiChar; ABufferSize: Cardinal;
      out ALength: Cardinal): Integer; stdcall;
    /// <summary>
    /// Gives offset, size, TYPE_* marker flags and source index of a lump; they are 0, 0, 0 and -1
    /// when the call fails.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the lump does not exist.</returns>
    function GetLumpInfo(ALump: Integer; out AOffset, ASize: Integer; out AFlags: Cardinal;
      out ASourceIndex: Integer): Integer; stdcall;
    /// <summary>ALump is -1 when there is none (the result is still WADDLL_OK)</summary>
    function CheckNumForName(AName: PAnsiChar; AFlags: Cardinal; out ALump: Integer): Integer; stdcall;
    /// <summary>
    /// Finds the first lump with the name, ignoring case; ALump is -1 when none, with a WADDLL_OK
    /// result.
    /// </summary>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT if AName is nil.</returns>
    function CheckFirstNumForName(AName: PAnsiChar; out ALump: Integer): Integer; stdcall;
    /// <summary>
    /// Finds the last lump with the name whose number is between AFirst and ALast; ALump is -1 when
    /// none.
    /// </summary>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT if AName is nil.</returns>
    function CheckNumForNameInRange(AName: PAnsiChar; AFirst, ALast: Integer;
      out ALump: Integer): Integer; stdcall;
    /// <summary>ADestination must hold at least the size of the lump</summary>
    function ReadLump(ALump: Integer; ADestination: Pointer; ADestinationSize: Cardinal): Integer; stdcall;
  end;

  /// <summary>Makes a new WAD, or changes one read from a source</summary>
  IWadDllBuilder = interface
    /// <summary>
    /// WAD identification as WADDLL_KIND_IWAD, PWAD or DWAD.
    /// </summary>
    ['{C58A2F17-9D40-4B3E-86E1-3A7F0D5C2B94}']
    function GetKind: Integer; stdcall;
    /// <summary>
    /// Sets the identification written in the header.
    /// </summary>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT if AKind is not a WADDLL_KIND_* value.</returns>
    function SetKind(AKind: Integer): Integer; stdcall;
    /// <summary>
    /// Number of lumps in the builder.
    /// </summary>
    function GetCount: Integer; stdcall;
    /// <summary>
    /// Copies the upper-case name of a lump as zero-terminated UTF-8, with the buffer protocol of
    /// the sources.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the index does not exist.</returns>
    function GetLumpName(AIndex: Integer; ABuffer: PAnsiChar; ABufferSize: Cardinal;
      out ALength: Cardinal): Integer; stdcall;
    /// <summary>
    /// Size in bytes of a lump; use it to size the buffer for ReadLump.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if the index does not exist.</returns>
    function GetLumpSize(AIndex: Integer; out ASize: Integer): Integer; stdcall;
    /// <summary>
    /// Copies the bytes of a lump into the caller's buffer.
    /// </summary>
    /// <returns>WADDLL_ERR_BUFFER_TOO_SMALL if ADestinationSize is below the lump size, WADDLL_ERR_INVALID_ARGUMENT for a nil buffer with a non-empty lump.</returns>
    function ReadLump(AIndex: Integer; ADestination: Pointer; ADestinationSize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Appends a lump, copying ASize bytes from AData.
    /// </summary>
    /// <param name="AIndex">Receives the index of the new lump, -1 on failure.</param>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT for a nil name or a nil AData with ASize above 0, WADDLL_ERR_MALFORMED for an invalid lump name.</returns>
    function AddLump(AName: PAnsiChar; AData: Pointer; ASize: Cardinal; out AIndex: Integer): Integer; stdcall;
    /// <summary>
    /// Inserts a lump before AIndex (the count appends), copying the data.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE if AIndex is outside 0..Count, WADDLL_ERR_INVALID_ARGUMENT for a nil name, WADDLL_ERR_MALFORMED for an invalid lump name.</returns>
    function InsertLump(AIndex: Integer; AName: PAnsiChar; AData: Pointer; ASize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Replaces the bytes of a lump with a copy of AData.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE for a bad index, WADDLL_ERR_INVALID_ARGUMENT for a nil AData with ASize above 0.</returns>
    function ReplaceLump(AIndex: Integer; AData: Pointer; ASize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Renames a lump; the name is stored in upper case.
    /// </summary>
    /// <returns>WADDLL_ERR_RANGE for a bad index, WADDLL_ERR_INVALID_ARGUMENT for a nil name, WADDLL_ERR_MALFORMED for an invalid name.</returns>
    function RenameLump(AIndex: Integer; AName: PAnsiChar): Integer; stdcall;
    /// <summary>
    /// Removes a lump; WADDLL_ERR_RANGE if the index does not exist.
    /// </summary>
    function DeleteLump(AIndex: Integer): Integer; stdcall;
    /// <summary>
    /// Moves a lump to another position; WADDLL_ERR_RANGE if either index does not exist.
    /// </summary>
    function MoveLump(AFromIndex, AToIndex: Integer): Integer; stdcall;
    /// <summary>AIndex is -1 when there is none</summary>
    function IndexOf(AName: PAnsiChar; out AIndex: Integer): Integer; stdcall;
    /// <summary>ASource must come from this DLL</summary>
    function LoadFrom(const ASource: IWadDllSource): Integer; stdcall;
    /// <summary>
    /// Removes every lump.
    /// </summary>
    function Clear: Integer; stdcall;
    /// <summary>The size of the WAD that Serialize writes</summary>
    function GetSerializedSize(out ASize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Writes the WAD (header, 4-byte aligned lumps, directory) into the caller's buffer.
    /// </summary>
    /// <param name="AWritten">Bytes written; on WADDLL_ERR_BUFFER_TOO_SMALL it holds the size needed.</param>
    function Serialize(ADestination: Pointer; ADestinationSize: Cardinal; out AWritten: Cardinal): Integer; stdcall;
    /// <summary>
    /// Writes the WAD to a file whose path is zero-terminated UTF-8.
    /// </summary>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT for a nil path; other failures give an error code with a message in GetLastMessage.</returns>
    function SaveToFile(APath: PAnsiChar): Integer; stdcall;
  end;

  /// <summary>Contract of the WAD DLL</summary>
  /// <remarks>
  ///   Every object obtained from it must be released before the DLL is unloaded, because
  ///   its code lives inside the DLL
  /// </remarks>
  IWadDll = interface
    /// <summary>
    /// Zero-terminated identification string of the library, owned by the DLL; the caller must not
    /// free it.
    /// </summary>
    ['{2D6B90F4-E1A7-4C83-B5D2-8F3C7A04E619}']
    function GetVersion: PAnsiChar; stdcall;
    /// <summary>
    ///   The message of the last failure of this object, UTF-8 (same protocol of the texts);
    ///   it is not kept per thread
    /// </summary>
    function GetLastMessage(ABuffer: PAnsiChar; ABufferSize: Cardinal; out ALength: Cardinal): Integer; stdcall;
    /// <summary>A WAD, PAK, ZIP, WAD2/WAD3, a folder or any other file as one lump (UTF-8 path)</summary>
    function OpenPath(APath: PAnsiChar; out ASource: IWadDllSource): Integer; stdcall;
    /// <summary>A WAD, WAD2/WAD3 or PAK held in memory; the DLL copies the bytes</summary>
    function OpenMemory(AName: PAnsiChar; AData: Pointer; ASize: Cardinal;
      out ASource: IWadDllSource): Integer; stdcall;
    /// <summary>
    /// Creates an empty directory of lumps with its search by name and reading.
    /// </summary>
    function CreateDirectory(out ADirectory: IWadDllDirectory): Integer; stdcall;
    /// <summary>
    /// Creates an empty builder of the given WADDLL_KIND_*.
    /// </summary>
    /// <returns>WADDLL_ERR_INVALID_ARGUMENT if AKind is not a known kind.</returns>
    function CreateBuilder(AKind: Integer; out ABuilder: IWadDllBuilder): Integer; stdcall;
  end;

  /// <summary>Signature of the only export of the DLL</summary>
  TDDWadCreate = function(out AWad: IWadDll): Integer; stdcall;

implementation

{ EWadDllException }

constructor EWadDllException.CreateCode(ACode: Integer; const AMessage: string);
begin
  if AMessage <> '' then
    inherited Create(AMessage)
  else
    inherited CreateFmt('WAD DLL error %d', [ACode]);
  FCode := ACode;
end;

end.
