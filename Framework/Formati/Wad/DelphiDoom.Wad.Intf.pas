{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - contracts                                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Intf;

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Wad.Types;

type
  /// <summary>
  ///   Something that has lumps: a WAD, a PAK, a ZIP (PK3), a folder or a
  ///   single file. Opened once, then read by index
  /// </summary>
  IWadSource = interface
    ['{6B1F2E0A-4C3D-4B8E-9A57-2D6F0C1E7A31}']
    /// <summary>
    ///   Getter of Name: the path the source was opened from.
    /// </summary>
    function GetName: string;
    /// <summary>
    ///   Getter of Kind.
    /// </summary>
    function GetKind: TWadSourceKind;
    /// <summary>
    ///   Getter of Count: the number of lumps of the source.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    ///   Getter of Entries: the file sources raise EWadException for an index that does not exist.
    /// </summary>
    function GetEntry(AIndex: Integer): TWadEntry;
    /// <summary>The bytes of the lump; raises EWadException when it lies outside the file</summary>
    function ReadEntry(AIndex: Integer): TBytes;
    /// <summary>
    ///   Reads the lump straight into ADestination, which must hold Size bytes: no copy in between
    ///   (the engine reads into its own memory). Same errors as ReadEntry
    /// </summary>
    procedure ReadEntryInto(AIndex: Integer; ADestination: Pointer);
    /// <summary>
    /// File or folder path the source was opened from.
    /// </summary>
    property Name: string read GetName;
    /// <summary>
    /// What the source is made of: WAD, PAK, ZIP, folder or single file.
    /// </summary>
    property Kind: TWadSourceKind read GetKind;
    /// <summary>
    /// Number of lumps in the source.
    /// </summary>
    property Count: Integer read GetCount;
    /// <summary>
    /// Name, offset and size of the lump at a zero-based index; the name is upper case.
    /// </summary>
    property Entries[AIndex: Integer]: TWadEntry read GetEntry;
  end;

  /// <summary>
  ///   The lumps of several sources one after the other: the last loaded
  ///   takes precedence when names repeat
  /// </summary>
  IWadDirectory = interface
    ['{0E8D3C54-7A21-4F6B-8B19-5C4A9D2E6F70}']
    /// <summary>
    ///   Getter of Count: the lumps of all the sources.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    ///   Getter of SourceCount.
    /// </summary>
    function GetSourceCount: Integer;
    /// <summary>
    ///   Getter of Sources, by zero-based index in the order of addition.
    /// </summary>
    function GetSource(AIndex: Integer): IWadSource;
    /// <summary>
    /// Appends a source; its lumps get the numbers after all the current ones.
    /// </summary>
    /// <remarks>Raises EWadException if ASource is nil.</remarks>
    procedure AddSource(const ASource: IWadSource);
    /// <summary>Forgets the sources after the first ASourceCount (reload of a runtime WAD)</summary>
    procedure Truncate(ASourceCount: Integer);
    /// <summary>
    ///   Puts ASource in the place of the source AIndex (a file read again); it must have as many
    ///   lumps as the one it replaces, so that the lump numbers stay the same
    /// </summary>
    procedure ReplaceSource(AIndex: Integer; const ASource: IWadSource);
    /// <summary>
    /// Upper-case name of a lump of the whole directory.
    /// </summary>
    /// <remarks>Raises EWadException if the lump number does not exist.</remarks>
    function LumpName(ALump: Integer): string;
    /// <summary>
    /// Size in bytes of a lump of the whole directory.
    /// </summary>
    /// <remarks>Raises EWadException if the lump number does not exist.</remarks>
    function LumpSize(ALump: Integer): Integer;
    /// <summary>Where the lump starts in its source (0 for the sources that are not one file)</summary>
    function LumpOffset(ALump: Integer): Integer;
    /// <summary>TYPE_* bits of the marker pairs that enclose the lump</summary>
    function LumpFlags(ALump: Integer): Cardinal;
    /// <summary>
    /// Index in Sources of the source that holds the lump.
    /// </summary>
    /// <remarks>Raises EWadException if the lump number does not exist.</remarks>
    function LumpSourceIndex(ALump: Integer): Integer;
    /// <summary>
    /// Total number of lumps across all sources.
    /// </summary>
    property Count: Integer read GetCount;
    /// <summary>
    /// Number of sources added so far.
    /// </summary>
    property SourceCount: Integer read GetSourceCount;
    /// <summary>
    /// The source at a zero-based index, in the order they were added.
    /// </summary>
    property Sources[AIndex: Integer]: IWadSource read GetSource;
  end;

  /// <summary>Searches by name, as W_CheckNumForName and friends</summary>
  IWadFinder = interface
    ['{9C7A5D13-2E48-4B0F-A6D1-8E3B1F4C0A52}']
    /// <summary>
    ///   The last lump with that name (-1 when none); AFlags limits it to the
    ///   lumps between marker pairs of those TYPE_* kinds (0 means any)
    /// </summary>
    function CheckNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Finds the first (lowest numbered) lump with that name, ignoring case.
    /// </summary>
    /// <returns>The lump number, or -1 if there is none.</returns>
    function CheckFirstNumForName(const AName: string): Integer;
    /// <summary>The last lump with that name between AFirst and ALast (included)</summary>
    function CheckNumForNameInRange(const AName: string; AFirst, ALast: Integer): Integer;
    /// <summary>Like CheckNumForName but raises EWadException when there is none</summary>
    function GetNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Like CheckFirstNumForName but raises EWadException when no lump has that name.
    /// </summary>
    function GetFirstNumForName(const AName: string): Integer;
  end;

  /// <summary>Reads the bytes of the lumps of a directory</summary>
  ILumpReader = interface
    /// <summary>
    /// Reads the bytes of a lump into a new array.
    /// </summary>
    /// <remarks>Raises EWadException if the lump does not exist or lies outside its file.</remarks>
    ['{3F6E9B20-8D17-4A5C-B4E2-7A0C5D1E9F63}']
    function ReadLump(ALump: Integer): TBytes;
    /// <summary>Copies the lump into ADestination, which must hold LumpSize bytes</summary>
    procedure ReadLumpInto(ALump: Integer; ADestination: Pointer);
    /// <summary>The lump as text (one byte per character)</summary>
    function TextLump(ALump: Integer): string;
  end;

  /// <summary>How long a cached lump has to stay</summary>
  TLumpCacheLevel = (Static, Cache);

  /// <summary>Keeps the lumps already read, apart from reading them</summary>
  ILumpCache = interface
    ['{5A2C8E71-1B94-4D3F-9E60-4F7D2A8B3C15}']
    /// <summary>
    ///   Getter of CachedCount: the Static and Cache entries together.
    /// </summary>
    function GetCachedCount: Integer;
    /// <summary>The lump, read the first time; Static stays until Release, Cache until Purge</summary>
    function Lump(ALump: Integer; ALevel: TLumpCacheLevel): TBytes;
    /// <summary>
    /// Drops a lump from the cache, at either level; does nothing if it is not cached.
    /// </summary>
    procedure Release(ALump: Integer);
    /// <summary>Drops every lump cached with the Cache level</summary>
    procedure Purge;
    /// <summary>
    /// Drops every cached lump, Static ones included.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Number of lumps currently cached, Static and Cache levels together.
    /// </summary>
    property CachedCount: Integer read GetCachedCount;
  end;

  /// <summary>Makes a new WAD, or changes one read from a source</summary>
  IWadBuilder = interface
    ['{B4D07F3C-6E92-4A18-8C5B-0D2E7A91F346}']
    /// <summary>
    ///   Getter of Kind: the identification of the header.
    /// </summary>
    function GetKind: TWadKind;
    /// <summary>
    ///   Setter of Kind: the identification written by the next save.
    /// </summary>
    procedure SetKind(AValue: TWadKind);
    /// <summary>
    ///   Getter of Count: the lumps in the builder.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    ///   Getter of LumpNames; EWadException if the index does not exist.
    /// </summary>
    function GetLumpName(AIndex: Integer): string;
    /// <summary>
    ///   Getter of LumpData: a copy of the bytes; EWadException if the index does not exist.
    /// </summary>
    function GetLumpData(AIndex: Integer): TBytes;
    /// <summary>Appends a lump; returns its index</summary>
    function AddLump(const AName: string; const AData: TBytes): Integer;
    /// <summary>
    /// Inserts a lump before AIndex; AIndex equal to Count appends.
    /// </summary>
    /// <param name="AName">1 to 8 characters, stored in upper case.</param>
    /// <param name="AData">Bytes of the lump; copied.</param>
    /// <remarks>Raises EWadException for an invalid name or index.</remarks>
    procedure InsertLump(AIndex: Integer; const AName: string; const AData: TBytes);
    /// <summary>
    /// Replaces the bytes of the lump at AIndex, keeping its name.
    /// </summary>
    /// <remarks>Raises EWadException if the index does not exist.</remarks>
    procedure ReplaceLump(AIndex: Integer; const AData: TBytes);
    /// <summary>
    /// Renames the lump at AIndex; the new name is stored in upper case.
    /// </summary>
    /// <remarks>Raises EWadException for an invalid name or index.</remarks>
    procedure RenameLump(AIndex: Integer; const AName: string);
    /// <summary>
    /// Removes the lump at AIndex; the following ones shift down by one.
    /// </summary>
    /// <remarks>Raises EWadException if the index does not exist.</remarks>
    procedure DeleteLump(AIndex: Integer);
    /// <summary>
    /// Moves a lump from AFromIndex to AToIndex, shifting the lumps in between.
    /// </summary>
    /// <remarks>Raises EWadException if either index does not exist.</remarks>
    procedure MoveLump(AFromIndex, AToIndex: Integer);
    /// <summary>
    /// Finds a lump by name, ignoring case.
    /// </summary>
    /// <returns>Index of the first lump with that name, or -1.</returns>
    function IndexOf(const AName: string): Integer;
    /// <summary>Replaces what is in the builder with the lumps of ASource</summary>
    procedure LoadFrom(const ASource: IWadSource);
    /// <summary>
    /// Removes every lump; Kind is kept.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Serializes the WAD to memory in the layout of SaveToStream.
    /// </summary>
    function ToBytes: TBytes;
    /// <summary>
    /// Writes the WAD: header, lump data aligned to 4 bytes, directory at the end.
    /// </summary>
    /// <param name="AStream">Receives the bytes at its current position.</param>
    procedure SaveToStream(AStream: TStream);
    /// <summary>
    /// Writes the WAD to a file, replacing it if it exists.
    /// </summary>
    procedure SaveToFile(const AFileName: string);
    /// <summary>
    /// Identification written in the header: IWAD, PWAD or DWAD.
    /// </summary>
    property Kind: TWadKind read GetKind write SetKind;
    /// <summary>
    /// Number of lumps in the builder.
    /// </summary>
    property Count: Integer read GetCount;
    /// <summary>
    /// Upper-case name of the lump at a zero-based index.
    /// </summary>
    property LumpNames[AIndex: Integer]: string read GetLumpName;
    /// <summary>
    /// Copy of the bytes of the lump at a zero-based index.
    /// </summary>
    property LumpData[AIndex: Integer]: TBytes read GetLumpData;
  end;

implementation

end.
