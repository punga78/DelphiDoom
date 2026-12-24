//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//    Delphi specific routines
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit d_delphi;

interface

uses
  DelphiDoom.Text.ConsolePrinter,
  DelphiDoom.Text.Formatter;

type
  PPointer = ^Pointer;

  PString = ^string;

  PBoolean = ^Boolean;

  PInteger = ^Integer;

  PLongWord = PCardinal;

  PShortInt = ^ShortInt;

  TWordArray = packed array[0..$7FFF] of word;
  PWordArray = ^TWordArray;

  TIntegerArray = packed array[0..$7FFF] of integer;
  PIntegerArray = ^TIntegerArray;

  TLongWordArray = packed array[0..$7FFF] of Cardinal;
  PLongWordArray = ^TLongWordArray;

  TSmallintArray = packed array[0..$7FFF] of Smallint;
  PSmallintArray = ^TSmallintArray;

  TByteArray = packed array[0..$7FFF] of Byte;
  PByteArray = ^TByteArray;

  TShortIntArray = packed array[0..$7FFF] of ShortInt;

  TBooleanArray = packed array[0..$7FFF] of boolean;
  PBooleanArray = ^TBooleanArray;

  PProcedure = procedure;
  PPointerParmProcedure = procedure(const p: pointer);
  PIntFunction = function: integer;

  TStringArray = array[0..$7FFF] of string;

  TPointerArray = packed array[0..$7FFF] of pointer;
  PPointerArray = ^TPointerArray;

  PSmallInt = ^SmallInt;
  TSmallIntPArray = packed array[0..$7FFF] of PSmallIntArray;
  PSmallIntPArray = ^TSmallIntPArray;

  PWord = ^Word;
  TWordPArray = packed array[0..$7FFF] of PWordArray;

  TLongWordPArray = packed array[0..$7FFF] of PLongWordArray;
  PLongWordPArray = ^TLongWordPArray;

  TIntegerPArray = packed array[0..$7FFF] of PIntegerArray;
  PIntegerPArray = ^TIntegerPArray;

  PByte = ^Byte;
  TBytePArray = packed array[0..$7FFF] of PByteArray;
  PBytePArray = ^TBytePArray;

  float = single;
  Pfloat = ^float;
  TFloatArray = packed array[0..$7FFF] of float;
  PFloatArray = ^TFloatArray;

  TObjectArray = packed array[0..$7FFF] of TObject;

type
  charset_t = set of AnsiChar;

  twobytes_t = packed record
    byte1, byte2: byte;
  end;

  fourbytes_t = packed record
    byte1, byte2, byte3, byte4: byte;
  end;

  eightbytes_t = packed record
    byte1, byte2, byte3, byte4: byte;
    byte5, byte6, byte7, byte8: byte;
  end;

  twointegers_t = packed record
    int1, int2: integer;
  end;

  twolongwords_t = packed record
    longword1, longword2: Cardinal;
  end;

  TOutProc = TPrintOutputProc;

  // sprintf and printf have their own classes (issue #275); the units that use d_delphi see them here. fprintf
  // (TTextFileWriter, unit DelphiDoom.Text.FileWriter) takes a TFile, so it needs this unit: its callers name it
  TTextFormatter = DelphiDoom.Text.Formatter.TTextFormatter;
  TConsolePrinter = DelphiDoom.Text.ConsolePrinter.TConsolePrinter;

//==============================================================================
//
// ftoafmt
//
//==============================================================================

const
  fCreate = 0;
  fOpenReadOnly = 1;
  fOpenReadWrite = 2;

  sFromBeginning = 0;
  sFromCurrent = 1;
  sFromEnd = 2;

type
  TDStream = class
  protected
    FIOResult: integer;
  public
    OnBeginBusy: PProcedure;
    OnEndBusy: PProcedure;
    /// <summary>
    /// Resets the pending I/O error code to 0; the concrete stream classes set it after each operation.
    /// </summary>
    constructor Create;
    /// <summary>Reads up to Count bytes into Buffer and returns the number of bytes actually read.</summary>
    function Read(var ABuffer; ACount: Integer): Integer; virtual; abstract;
    /// <summary>Writes Count bytes from Buffer and returns the number of bytes actually written.</summary>
    function Write(const ABuffer; ACount: Integer): Integer; virtual; abstract;
    /// <summary>
    /// Moves the position (Origin is sFromBeginning, sFromCurrent or sFromEnd) and returns the new position.
    /// </summary>
    function Seek(AOffset: Integer; AOrigin: Word): Integer; virtual; abstract;
    /// <summary>Returns the size of the stream in bytes.</summary>
    function Size: Integer; virtual; abstract;
    /// <summary>Returns the current position in bytes from the start.</summary>
    function Position: integer; virtual; abstract;
    /// <summary>
    /// Returns the I/O error code of the last operation and resets it to 0, so a second call returns 0.
    /// </summary>
    function IOResult: integer;
  end;

  TDMemoryStream = class(TDStream)
  private
    FSize: integer;
    FRealSize: integer;
    FPosition: integer;
    FMemory: pointer;
  protected
    procedure Resize(ANewsize: integer); virtual;
  public
    OnBeginBusy: PProcedure;
    OnEndBusy: PProcedure;
    /// <summary>Starts an empty stream with no memory allocated, size 0 and position 0.</summary>
    constructor Create;
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(AOffset: Integer; AOrigin: Word): Integer; override;
    function Size: Integer; override;
    function Position: integer; override;
    /// <summary>
    /// Exposes the pointer to the internal buffer (nil while the stream is empty); it can move when the stream grows.
    /// </summary>
    property Memory: pointer read FMemory;
  end;

  TAttachableMemoryStream = class(TDStream)
  protected
    FSize: integer;
    FPosition: integer;
    FMemory: pointer;
  public
    OnBeginBusy: PProcedure;
    OnEndBusy: PProcedure;
    /// <summary>Starts a stream with no memory attached, size 0 and position 0.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Points the stream at an external block of asize bytes and rewinds to 0; the block is not copied and not owned.
    /// </summary>
    procedure Attach(const AAmemory: pointer; const AAsize: integer); virtual;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(AOffset: Integer; AOrigin: Word): Integer; override;
    function Size: Integer; override;
    function Position: integer; override;
  end;

  /// <summary>Pointer to an untyped file variable.</summary>
  PUntypedFile = ^file;

  TFile = class(TDStream)
  private
    FFile: file;
  public
    /// <summary>The file variable that the file stream wraps (fprintf writes through it).</summary>
    function FileVariable: PUntypedFile;
    /// <summary>
    /// Opens FileName with fCreate, fOpenReadOnly or fOpenReadWrite through TDelphiRoutines.fopen; failure shows in IOResult.
    /// </summary>
    constructor Create(const AFileName: string; const AMode: integer);
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(AOffset: Integer; AOrigin: Word): Integer; override;
    function Size: Integer; override;
    function Position: integer; override;
  end;

  TCachedFile = class(TFile)
  private
    FBufSize: integer;
    FBuffer: pointer;
    FPosition: integer;
    FBufferStart: integer;
    FBufferEnd: integer;
    FSize: integer;
    FInitialized: boolean;
  protected
    procedure SetSize(ANewSize: Integer); virtual;
    procedure ResetBuffer; virtual;
  public
    /// <summary>
    /// Opens the file and allocates a read buffer of ABufSize bytes (reduced to the file size when the file is smaller).
    /// </summary>
    constructor Create(const AFileName: string; AMode: word; ABufSize: integer = $FFFF); virtual;
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(AOffset: Integer; AOrigin: Word): Integer; override;
    function Position: integer; override;
  end;

type
  TDByteList = class
  private
    FList: PByteArray;
    FNumItems: integer;
    FRealNumItems: integer;
  protected
    function Get(AIndex: Integer): byte; virtual;
    procedure Put(AIndex: Integer; const AValue: byte); virtual;
  public
    /// <summary>Starts an empty list with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a value and returns its index.</summary>
    function Add(const AValue: byte): integer; overload; virtual;
    /// <summary>
    /// Removes the item at Index shifting the following ones down; returns False when the index is out of range.
    /// </summary>
    function Delete(const AIndex: integer): boolean;
    /// <summary>Returns the index of the first item equal to value, or -1 when it is not found.</summary>
    function IndexOf(const AValue: byte): integer; virtual;
    /// <summary>Removes every item and releases the storage.</summary>
    procedure Clear;
    /// <summary>Sets the count to 0 but keeps the allocated storage for reuse.</summary>
    procedure FastClear;
    /// <summary>Number of items in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>Default indexed access; reading an out of range index returns 0.</summary>
    property Bytes[Index: Integer]: byte read Get write Put; default;
    /// <summary>
    /// Direct pointer to the underlying array (nil while empty), for fast access without range checks.
    /// </summary>
    property List: PByteArray read FList;
  end;

  TDNumberList = class
  private
    FList: PIntegerArray;
    FNumItems: integer;
    FRealNumItems: integer;
  protected
    function Get(AIndex: Integer): integer; virtual;
    procedure Put(AIndex: Integer; const AValue: integer); virtual;
  public
    /// <summary>Starts an empty list with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a value and returns its index.</summary>
    function Add(const AValue: integer): integer; overload; virtual;
    /// <summary>Appends every number of another list, in order.</summary>
    procedure Add(const ANlist: TDNumberList); overload; virtual;
    /// <summary>
    /// Removes the item at Index shifting the following ones down; returns False when the index is out of range.
    /// </summary>
    function Delete(const AIndex: integer): boolean;
    /// <summary>Returns the index of the first item equal to value, or -1 when it is not found.</summary>
    function IndexOf(const AValue: integer): integer; virtual;
    /// <summary>Removes every item and releases the storage.</summary>
    procedure Clear;
    /// <summary>Sets the count to 0 but keeps the allocated storage for reuse.</summary>
    procedure FastClear;
    /// <summary>Sorts the numbers in ascending order (quick sort).</summary>
    procedure Sort; virtual;
    /// <summary>Returns the sum of all the numbers; 0 when the list is empty.</summary>
    function Sum: integer;
    /// <summary>Number of items in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>Default indexed access; reading an out of range index returns 0.</summary>
    property Numbers[Index: Integer]: integer read Get write Put; default;
    /// <summary>
    /// Direct pointer to the underlying array (nil while empty), for fast access without range checks.
    /// </summary>
    property List: PIntegerArray read FList;
  end;

type
  twointeger_t = record
    num1, num2: integer;
  end;
  twointeger_tArray = array[0..$FFFF] of twointeger_t;
  Ptwointeger_tArray = ^twointeger_tArray;

  T2DNumberList = class
  private
    FList: Ptwointeger_tArray;
    FNumItems: integer;
    FRealNumItems: integer;
  protected
    function Get(AIndex: Integer): twointeger_t; virtual;
    procedure Put(AIndex: Integer; const AValue: twointeger_t); virtual;
  public
    /// <summary>Starts an empty list of number pairs with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a pair of values and returns its index.</summary>
    function Add(const AValue1, AValue2: integer): integer; overload; virtual;
    /// <summary>Appends a pair given as a record and returns its index.</summary>
    function Add(const AValue: twointeger_t): integer; overload; virtual;
    /// <summary>Appends every pair of another list, in order.</summary>
    procedure Add(const ANlist: T2DNumberList); overload; virtual;
    /// <summary>
    /// Removes the pair at Index shifting the following ones down; returns False when the index is out of range.
    /// </summary>
    function Delete(const AIndex: integer): boolean;
    /// <summary>Returns the index of the first pair whose two numbers match, or -1 when it is not found.</summary>
    function IndexOf(const AValue1, AValue2: integer): integer; virtual;
    /// <summary>Removes every pair and releases the storage.</summary>
    procedure Clear;
    /// <summary>Sets the count to 0 but keeps the allocated storage for reuse.</summary>
    procedure FastClear;
    /// <summary>Number of pairs in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>Default indexed access; reading an out of range index returns a pair of zeros.</summary>
    property Numbers[Index: Integer]: twointeger_t read Get write Put; default;
    /// <summary>
    /// Direct pointer to the underlying array (nil while empty), for fast access without range checks.
    /// </summary>
    property List: Ptwointeger_tArray read FList;
  end;

  TDLimitNumberList = class(TDNumberList)
  private
    FLimit: integer;
  public
    constructor Create; override;
    /// <summary>
    /// Starts a list that keeps at most v items (when v is not positive the limit stays at MaxInt).
    /// </summary>
    constructor CreateLimited(const AV: Integer); virtual;
    function Add(const AValue: integer): integer; overload; override;
  end;

  TDFloatList = class
  private
    FList: PFloatArray;
    FNumItems: integer;
  protected
    function Get(AIndex: Integer): float; virtual;
    procedure Put(AIndex: Integer; const AValue: float); virtual;
  public
    /// <summary>Starts an empty list with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a value and returns its index.</summary>
    function Add(const AValue: float): integer; overload; virtual;
    /// <summary>Appends every value of another list, in order.</summary>
    procedure Add(const ANlist: TDFloatList); overload; virtual;
    /// <summary>Removes the item at AIndex; false when the index is out of range.</summary>
    function Delete(const AIndex: integer): boolean; virtual;
    /// <summary>Returns the index of the first item equal to value, or -1 when it is not found.</summary>
    function IndexOf(const AValue: float): integer; virtual;
    /// <summary>Removes every item and releases the storage.</summary>
    procedure Clear; virtual;
    /// <summary>Sorts the values in ascending order (quick sort).</summary>
    procedure Sort; virtual;
    /// <summary>Returns the sum of all the values; 0.0 when the list is empty.</summary>
    function Sum: float;
    /// <summary>Number of items in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>Default indexed access; reading an out of range index returns 0.</summary>
    property Floats[Index: Integer]: float read Get write Put; default;
    /// <summary>
    /// Direct pointer to the underlying array (nil while empty), for fast access without range checks.
    /// </summary>
    property List: PFloatArray read FList;
  end;

  TDPointerList = class
  private
    FList: PPointerArray;
    FNumItems: integer;
    FRealNumItems: integer;
  protected
    function Get(AIndex: Integer): pointer; virtual;
    procedure Put(AIndex: Integer; const AValue: pointer); virtual;
  public
    /// <summary>Starts an empty list with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a pointer and returns its index.</summary>
    function Add(const AValue: pointer): integer; overload; virtual;
    /// <summary>Appends every pointer of another list, in order.</summary>
    procedure Add(const ANlist: TDPointerList); overload; virtual;
    /// <summary>
    /// Removes the item at Index shifting the following ones down; returns False when the index is out of range.
    /// </summary>
    function Delete(const AIndex: integer): boolean;
    /// <summary>
    /// Returns the index of the first item equal to value (pointer comparison), or -1 when it is not found.
    /// </summary>
    function IndexOf(const AValue: pointer): integer; virtual;
    /// <summary>Removes every item and releases the storage; the pointed objects are not freed.</summary>
    procedure Clear;
    /// <summary>Sets the count to 0 but keeps the allocated storage for reuse.</summary>
    procedure FastClear;
    /// <summary>Number of items in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>Default indexed access to the stored pointers.</summary>
    property Pointers[Index: Integer]: pointer read Get write Put; default;
    /// <summary>
    /// Direct pointer to the underlying array (nil while empty), for fast access without range checks.
    /// </summary>
    property List: PPointerArray read FList;
  end;

const
  NLHASHSIZE = 2048;

type
  TDHashNumberList = class(TDNumberList)
  private
    FHash: array[0..NLHASHSIZE - 1] of integer;
    FSorted: boolean;
    procedure CreateHashTable;
  protected
    procedure Put(AIndex: Integer; const AValue: integer); override;
  public
    constructor Create; override;
    function IndexOf(const AValue: integer): integer; override;
    procedure Sort; override;
    /// <summary>
    /// True while the list is known to be in ascending order (enables binary search in IndexOf); cleared by an out of order Add.
    /// </summary>
    property sorted: boolean read FSorted;
  end;

type
  TTextArray = array[0..$FFFF] of string[255];
  PTextArray = ^TTextArray;

type
  TDTextList = class
  private
    FList: PTextArray;
    FNumItems: integer;
  protected
    function Get(AIndex: Integer): string; virtual;
    procedure Put(AIndex: Integer; const AValue: string); virtual;
  public
    /// <summary>Starts an empty text list with no storage allocated.</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends a text and returns its index.</summary>
    function Add(const AValue: string): integer; overload; virtual;
    /// <summary>Appends every text of another list, in order.</summary>
    procedure Add(const ANlist: TDTextList); overload; virtual;
    /// <summary>Removes the item at AIndex; false when the index is out of range.</summary>
    function Delete(const AIndex: integer): boolean;
    /// <summary>
    /// Returns the index of the first item equal to value (case sensitive), or -1 when it is not found.
    /// </summary>
    function IndexOf(const AValue: string): integer;
    /// <summary>Removes every item and releases the storage.</summary>
    procedure Clear;
    /// <summary>Number of items in the list.</summary>
    property Count: integer read FNumItems;
    /// <summary>
    /// Default indexed access; items are stored as short strings (255 characters at most) and an out of range read returns an empty string.
    /// </summary>
    property Strings[Index: Integer]: string read Get write Put; default;
  end;

const
{$IFDEF CPU64BITS}
  // TStringItem is 16 bytes on 64 bit: keep the array type under 2 GB
  MaxListSize = MAXINT div 32;
{$ELSE}
  MaxListSize = MAXINT div 16;
{$ENDIF}

type
{ TDStrings class }

  TDStrings = class
  private
    function GetCommaText: string;
    function GetName(AIndex: Integer): string;
    function GetValue(const AName: string): string;
    function GetValueIdx(const AIdx: integer): string;
    /// <summary>Turns the UTF-16 text after a byte order mark into 8 bit text (the low byte of each character).</summary>
    class procedure BufferUtf16ToAnsi(const AInput: PByteArray; const AInputSize: integer;
      var AOutput: PByteArray; var AOutputSize: integer); static;
    procedure SetCommaText(const AValue: string);
    procedure SetValue(const AName, AValue: string);
  protected
    function Get(AIndex: Integer): string; virtual; abstract;
    function GetCapacity: Integer; virtual;
    function GetCount: Integer; virtual; abstract;
    function GetObject(AIndex: Integer): TObject; virtual;
    function GetTextStr: string; virtual;
    procedure Put(AIndex: Integer; const AText: string); virtual;
    procedure PutObject(AIndex: Integer; AObject: TObject); virtual;
    procedure SetCapacity(ANewCapacity: Integer); virtual;
    procedure SetTextStr(const AValue: string); virtual;
    procedure SetByteStr(const AA: PByteArray; const ASize: integer); virtual;
  public
    /// <summary>Appends the line at the end by inserting it at index Count; returns its index.</summary>
    function Add(const AText: string): Integer; overload; virtual;
    /// <summary>Appends the text formatted with AFmt and returns its index.</summary>
    function Add(const AFmt: string; const AArgs: array of const): Integer; overload; virtual;
    /// <summary>Appends the line and attaches AObject to it; returns the index.</summary>
    function AddObject(const AText: string; AObject: TObject): Integer; virtual;
    /// <summary>Appends a line (same as Add, without a result).</summary>
    procedure Append(const AText: string);
    /// <summary>Appends every line of another list together with its object.</summary>
    procedure AddStrings(AStrings: TDStrings); virtual;
    /// <summary>Removes every line; implemented by the descendants.</summary>
    procedure Clear; virtual; abstract;
    /// <summary>Removes the line at Index; implemented by the descendants.</summary>
    procedure Delete(AIndex: Integer); virtual; abstract;
    /// <summary>
    /// True when both lists have the same number of lines and every line is identical (case sensitive); objects are ignored.
    /// </summary>
    function Equals(AStrings: TDStrings): Boolean; reintroduce;
    /// <summary>Swaps two lines together with their objects.</summary>
    procedure Exchange(AIndex1, AIndex2: Integer); virtual;
    /// <summary>
    /// Returns a newly allocated PChar copy of the whole text (lines joined by CR LF); the caller must free it with StrDispose.
    /// </summary>
    function GetText: PChar; virtual;
    /// <summary>Index of the first line equal to S, comparing without case; -1 when it is missing.</summary>
    function IndexOf(const AText: string): Integer; virtual;
    /// <summary>The index of the first "name=value" line with the name, -1 when it is missing.</summary>
    function IndexOfName(const AName: string): Integer;
    /// <summary>Index of the first line whose object is AObject; -1 when it is missing.</summary>
    function IndexOfObject(AObject: TObject): Integer;
    /// <summary>Inserts a line before Index; implemented by the descendants.</summary>
    procedure Insert(AIndex: Integer; const AText: string); virtual; abstract;
    /// <summary>Inserts a line before Index and attaches AObject to it.</summary>
    procedure InsertObject(AIndex: Integer; const AText: string;
      AObject: TObject);
    /// <summary>Replaces the lines with the content of a file; false when it cannot be read.</summary>
    function LoadFromFile(const AFileName: string): boolean; virtual;
    /// <summary>Replaces the lines with the content of a stream; false when it cannot be read.</summary>
    function LoadFromStream(const AStream: TDStream): boolean; virtual;
    /// <summary>
    /// Moves the line at CurIndex (with its object) to NewIndex; does nothing when they are equal.
    /// </summary>
    procedure Move(ACurIndex, ANewIndex: Integer); virtual;
    /// <summary>Writes the lines to a file; false when it fails.</summary>
    function SaveToFile(const AFileName: string): boolean; virtual;
    /// <summary>Replaces all the lines with the text of a PChar, splitting on CR, LF or CR LF.</summary>
    procedure SetText(AText: PChar); virtual;
    /// <summary>Number of lines the list can hold before growing; the base class reports Count.</summary>
    property Capacity: Integer read GetCapacity write SetCapacity;
    /// <summary>
    /// All the lines as one comma separated string, quoting a line that has spaces, commas or quotes; settable.
    /// </summary>
    property CommaText: string read GetCommaText write SetCommaText;
    /// <summary>Number of lines.</summary>
    property Count: Integer read GetCount;
    /// <summary>The part before the first = of the line at Index (empty when the line has no =).</summary>
    property Names[Index: Integer]: string read GetName;
    /// <summary>The object attached to each line (nil in the base class, which stores none).</summary>
    property Objects[Index: Integer]: TObject read GetObject write PutObject;
    /// <summary>
    /// The value of the "Name=Value" line with that name; empty when the line is missing. Assigning updates or adds the line.
    /// </summary>
    property Values[const Name: string]: string read GetValue write SetValue;
    /// <summary>The part after the = of the line at Index.</summary>
    property ValuesIdx[const idx: integer]: string read GetValueIdx;
    /// <summary>Default indexed access to the lines.</summary>
    property Strings[Index: Integer]: string read Get write Put; default;
    /// <summary>
    /// The whole content as one string with CR LF after every line; assigning replaces all the lines.
    /// </summary>
    property Text: string read GetTextStr write SetTextStr;
  end;

{ TDStringList class }

  TDStringList = class;

  PStringItem = ^TStringItem;
  TStringItem = record
    FString: string;
    FObject: TObject;
  end;

  PStringItemList = ^TStringItemList;
  TStringItemList = array[0..MaxListSize] of TStringItem;

  TDStringList = class(TDStrings)
  private
    FList: PStringItemList;
    FCount: Integer;
    FCapacity: Integer;
    procedure ExchangeItems(AIndex1, AIndex2: Integer);
    procedure Grow;
    procedure InsertItem(AIndex: Integer; const AText: string);
  protected
    function Get(AIndex: Integer): string; override;
    function GetCapacity: Integer; override;
    function GetCount: Integer; override;
    function GetObject(AIndex: Integer): TObject; override;
    procedure Put(AIndex: Integer; const AText: string); override;
    procedure PutObject(AIndex: Integer; AObject: TObject); override;
    procedure SetCapacity(ANewCapacity: Integer); override;
  public
    destructor Destroy; override;
    function Add(const AText: string): Integer; override;
    procedure Clear; override;
    procedure Delete(AIndex: Integer); override;
    procedure Exchange(AIndex1, AIndex2: Integer); override;
    procedure Insert(AIndex: Integer; const AText: string); override;
    /// <summary>
    /// Sorts the lines in ascending order with a quick sort on plain string comparison, moving the objects along.
    /// </summary>
    procedure Sort; virtual;
  end;

//==============================================================================
//
// tan
//
//==============================================================================
function tan(const AX: extended): extended;

//==============================================================================
//
// ZeroMemory
//
//==============================================================================
procedure ZeroMemory(const ADestination: pointer; const ACount: integer);

//==============================================================================
//
// capitalizedstring
//
//==============================================================================

//==============================================================================
//
// FreeAndNil
//
//==============================================================================
procedure FreeAndNil(var AObject);

type
  union_8b = record
    case integer of
      1: (bytes: array[0..7] of byte);
      2: (words: array[0..3] of word);
      3: (dwords: array[0..1] of Cardinal);
      4: (smallints: array[0..3] of word);
  end;

type
  TString = class
    str: string;
    /// <summary>Stores the string in the str field.</summary>
    constructor Create(const AAstring: string);
  end;

  TInteger = class
    intnum: integer;
    /// <summary>Stores the number in the intnum field.</summary>
    constructor Create(const AAint: integer);
  end;

  TFloat = class
    floatnum: float;
    /// <summary>Stores the value in the floatnum field.</summary>
    constructor Create(const AAflt: float);
  end;

//==============================================================================
//
// readablestring
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TDelphiRoutines = class sealed
  public
    class var
      memoryusage: integer;
      mmxMachine: byte;
      AMD3DNowMachine: byte;
  strict private
    /// <summary>The mask itself, or "*.*" when it is empty.</summary>
    class function fmask(const AMask: string): string; static;
    class function GetOutProc: TOutProc; static;
    class procedure SetOutProc(AValue: TOutProc); static;
  public
    /// <summary>The procedure that receives the text of printf (it lives in TConsolePrinter.OutputProc).</summary>
    class property outproc: TOutProc read GetOutProc write SetOutProc;
    /// <summary>Returns AArgs formatted with AFmt.</summary>
    class function sfmt(const AFmt: string; const AArgs: array of const): string; static;
    /// <summary>The decimal text of a signed integer.</summary>
    class function itoa(AValue: integer): string; static;
    /// <summary>The decimal text of an unsigned integer.</summary>
    class function uitoa(AValue: Cardinal): string; static;
    /// <summary>The text of a number with "." as decimal separator (it changes the global format settings).</summary>
    class function ftoa(AValue: single): string; static;
    /// <summary>The integer in a text: decimal, "0x", "-0x" or "#" hexadecimal; the default (or zero) when it is not a number.</summary>
    class function atoi(const AText: string): integer; overload; static;
    /// <summary>The integer in a text: decimal, "0x", "-0x" or "#" hexadecimal; the default (or zero) when it is not a number.</summary>
    class function atoi(const AText: string; const ADefault: integer): integer; overload; static;
    /// <summary>The unsigned integer in a text; the default (or zero) when it is not a number.</summary>
    class function atoui(const AText: string): Cardinal; overload; static;
    /// <summary>The unsigned integer in a text; the default (or zero) when it is not a number.</summary>
    class function atoui(const AText: string; const ADefault: Cardinal): Cardinal; overload; static;
    /// <summary>The floating point number in a text, with "." or "," as separator; the default (or zero) when it is not a number.</summary>
    class function atof(const AText: string): single; overload; static;
    /// <summary>The floating point number in a text, with "." or "," as separator; the default (or zero) when it is not a number.</summary>
    class function atof(const AText: string; const ADefault: single): single; overload; static;
    /// <summary>Copies ACount bytes, overlapping areas allowed, and returns the destination.</summary>
    class function memmove(const ADestination, ASource: pointer; ACount: integer): pointer; static;
    /// <summary>Copies ACount bytes.</summary>
    class procedure memcpy(const ADestination: pointer; const ASource: pointer; ACount: integer); static;
    /// <summary>Fills ACount bytes with a value and returns the destination.</summary>
    class function memset(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer; static;
    /// <summary>Fills ACount 16 bit words with a value and returns the destination.</summary>
    class function memsetsi(const ADestination: pointer; const AValue: smallint; ACount: integer): pointer; static;
    /// <summary>Fills ACount 32 bit integers with a value and returns the destination.</summary>
    class function memseti(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer; static;
    /// <summary>Allocates a block and counts it in memoryusage; nil for a size of zero.</summary>
    class function malloc(const ASize: integer): Pointer; static;
    /// <summary>Allocates an aligned block; AOriginal and the updated ASize are what memfree wants.</summary>
    class function mallocA(var ASize: integer; const AAlign: integer; var AOriginal: pointer): pointer; static;
    /// <summary>Allocates a block filled with zeroes.</summary>
    class function mallocz(const ASize: integer): Pointer; static;
    /// <summary>Resizes a block: allocates when the old size is zero, frees when the new one is zero.</summary>
    class procedure realloc(var APointer: pointer; const AOldSize, ANewSize: integer); static;
    /// <summary>Frees a block, takes it off memoryusage and clears the pointer.</summary>
    class procedure memfree(var APointer: pointer; const ASize: integer); static;
    /// <summary>The text of AValue padded on the left with zeroes to ADigits characters.</summary>
    class function IntToStrZfill(const ADigits: integer; const AValue: integer): string; static;
    /// <summary>One for true, zero for false.</summary>
    class function intval(const AValue: boolean): integer; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: boolean;
      const AIfTrue: integer; const AIfFalse: integer): integer; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: boolean;
      const AIfTrue: boolean; const AIfFalse: boolean): boolean; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: boolean;
      const AIfTrue: string; const AIfFalse: string): string; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: boolean;
      const AIfTrue: pointer; const AIfFalse: pointer): pointer; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: integer;
      const AIfTrue: integer; const AIfFalse: integer): integer; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: integer;
      const AIfTrue: boolean; const AIfFalse: boolean): boolean; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: integer;
      const AIfTrue: string; const AIfFalse: string): string; overload; static;
    /// <summary>AIfTrue when the condition holds (an integer condition holds when it is not zero), AIfFalse otherwise.</summary>
    class function decide(const ACondition: integer;
      const AIfTrue: pointer; const AIfFalse: pointer): pointer; overload; static;
    /// <summary>Moves a pointer forward by ASize bytes and returns it.</summary>
    class function incp(var APointer: pointer; const ASize: integer = 1): pointer; static;
    /// <summary>The distance between two pointers in elements of ASize bytes.</summary>
    class function pDiff(const APointer1, APointer2: pointer; const ASize: integer): integer; static;
    /// <summary>The value of an environment variable.</summary>
    class function getenv(const AName: string): string; static;
    /// <summary>True when the file exists.</summary>
    class function fexists(const AFileName: string): boolean; static;
    /// <summary>True when the folder exists.</summary>
    class function direxists(const ADirName: string): boolean; static;
    /// <summary>The full path of a file name.</summary>
    class function fexpand(const AFileName: string): string; static;
    /// <summary>The folder part of a file name, with the trailing separator.</summary>
    class function fpath(const AFileName: string): string; static;
    /// <summary>Deletes a file when it exists.</summary>
    class procedure fdelete(const AFileName: string); static;
    /// <summary>Renames a file when it exists.</summary>
    class procedure frename(const ASource, ADestination: string); static;
    /// <summary>The extension of a file name, dot included.</summary>
    class function fext(const AFileName: string): string; static;
    /// <summary>The name part of a file name, without the folder.</summary>
    class function fname(const AFileName: string): string; static;
    /// <summary>The name of the first file that matches a mask, or an empty text.</summary>
    class function findfile(const AMask: string): string; static;
    /// <summary>The names of the files that match a mask; the caller frees the list.</summary>
    class function findfiles(const AMask: string): TDStringList; static;
    /// <summary>The tangent, computed in single precision; zero where the cosine is zero.</summary>
    class function tan(const AX: extended): extended; static;
    /// <summary>The text in capitals (ASCII letters only).</summary>
    class function strupper(const AText: string): string; static;
    /// <summary>Puts a text in capitals in place (ASCII letters only).</summary>
    class procedure strupperproc(var AText: string); static;
    /// <summary>The text in small letters (ASCII letters only).</summary>
    class function strlower(const AText: string): string; static;
    /// <summary>A character in capital (ASCII letters only).</summary>
    class function toupper(ACh: Char): Char; overload; static;
    /// <summary>A character in capital (ASCII letters only).</summary>
    class function toupper(ACh: AnsiChar): AnsiChar; overload; static;
    /// <summary>A character in small letter (ASCII letters only).</summary>
    class function tolower(ACh: Char): Char; overload; static;
    /// <summary>A character in small letter (ASCII letters only).</summary>
    class function tolower(ACh: AnsiChar): AnsiChar; overload; static;
    /// <summary>The text without any space.</summary>
    class function strremovespaces(const AText: string): string; static;
    /// <summary>Arithmetic shift to the left.</summary>
    class function _SHL(const AX: integer; const ABits: integer): integer; static;
    /// <summary>Unsigned shift to the left.</summary>
    class function _SHLW(const AX: Cardinal; const ABits: Cardinal): Cardinal; static;
    /// <summary>Arithmetic shift to the right: the sign is kept.</summary>
    class function _SHR(const AX: integer; const ABits: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 1 bit.</summary>
    class function _SHR1(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 2 bits.</summary>
    class function _SHR2(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 3 bits.</summary>
    class function _SHR3(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 4 bits.</summary>
    class function _SHR4(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 7 bits.</summary>
    class function _SHR7(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 8 bits.</summary>
    class function _SHR8(const AX: integer): integer; static;
    /// <summary>Arithmetic shift to the right by 14 bits.</summary>
    class function _SHR14(const AX: integer): integer; static;
    /// <summary>Unsigned shift to the right.</summary>
    class function _SHRW(const AX: Cardinal; const ABits: Cardinal): Cardinal; static;
    /// <summary>The text of a zero terminated string.</summary>
    class function StringVal(const AText: PChar): string; overload; static;
    /// <summary>The text of a zero terminated string.</summary>
    class function StringVal(const AText: PAnsiChar): string; overload; static;
    /// <summary>Clears ACount bytes.</summary>
    class procedure ZeroMemory(const ADestination: pointer; const ACount: integer); static;
    /// <summary>Opens or creates a binary file with one of the fCreate and fOpen modes; false when it fails.</summary>
    class function fopen(var AFile: file; const AFileName: string; const AMode: integer): boolean; static;
    /// <summary>The size of a file, zero when it cannot be opened.</summary>
    class function fsize(const AFileName: string): integer; static;
    /// <summary>The part of a path after the last separator.</summary>
    class function fshortname(const AFileName: string): string; static;
    /// <summary>The text without leading and trailing blanks and control characters.</summary>
    class function strtrim(const AText: string): string; static;
    /// <summary>Splits a text at the first splitter; without one the first part is the whole text.</summary>
    class procedure splitstring(const AInput: string; var AOutput1, AOutput2: string; const ASplitter: string = ' '); overload; static;
    /// <summary>Splits a text at the first splitter; without one the first part is the whole text.</summary>
    class procedure splitstring(const AInput: string; var AOutput1, AOutput2: string; const ASplitters: charset_t); overload; static;
    /// <summary>Trims blanks and control characters in place.</summary>
    class procedure trimproc(var AText: string); static;
    /// <summary>Trims in place and puts the small letters in capitals.</summary>
    class procedure trimprocU(var AText: string); static;
    /// <summary>Splits a text at the first splitter character; without one the first part is the whole text.</summary>
    class procedure splitstring_ch(const AInput: string; var AOutput1, AOutput2: string; const ASplitter: char = ' '); static;
    /// <summary>The part of a text before the first splitter.</summary>
    class function firstword(const AInput: string; const ASplitter: string = ' '): string; overload; static;
    /// <summary>The part of a text before the first splitter character.</summary>
    class function firstword_ch(const AInput: string; const ASplitter: char = ' '): string; static;
    /// <summary>The part of a text before the first splitter.</summary>
    class function firstword(const AInput: string; const ASplitters: charset_t): string; overload; static;
    /// <summary>The first word of a text, or the text between quotes when it starts with one.</summary>
    class function parsefirstword(const AInput: string): string; static;
    /// <summary>The part of a text after the first splitter.</summary>
    class function secondword(const AInput: string; const ASplitter: string = ' '): string; overload; static;
    /// <summary>The part of a text after the first splitter.</summary>
    class function secondword(const AInput: string; const ASplitters: charset_t): string; overload; static;
    /// <summary>The part of a text after the last splitter.</summary>
    class function lastword(const AInput: string; const ASplitter: string = ' '): string; overload; static;
    /// <summary>The part of a text after the last splitter.</summary>
    class function lastword(const AInput: string; const ASplitters: charset_t): string; overload; static;
    /// <summary>Clears an object reference and frees the object.</summary>
    class procedure FreeAndNil(var AObject); static;
    /// <summary>Copies at most AMaxLength characters of a zero terminated string.</summary>
    class function StrLCopy(ADestination: PChar; const ASource: PChar; AMaxLength: Cardinal): PChar; static;
    /// <summary>The absolute value.</summary>
    class function fabs(const AValue: float): float; static;
    /// <summary>Creates a folder.</summary>
    class procedure MakeDir(const ADir: string); static;
    /// <summary>The text of a zero terminated string with its line breaks turned into CR LF.</summary>
    class function PascalText(ASource: PChar): string; overload; static;
    /// <summary>The text of a zero terminated string with its line breaks turned into CR LF.</summary>
    class function PascalText(ASource: PChar; const AMaxSize: integer): string; overload; static;
    /// <summary>The text of a zero terminated string with its line breaks turned into CR LF.</summary>
    class function PascalText(ASource: PAnsiChar): string; overload; static;
    /// <summary>The text of a zero terminated string with its line breaks turned into CR LF.</summary>
    class function PascalText(ASource: PAnsiChar; const AMaxSize: integer): string; overload; static;
    /// <summary>Copies a file; when the source is missing it creates an empty destination.</summary>
    class procedure CopyFile(const ASourceName, ADestinationName: string); static;
    /// <summary>Copies a file when the source exists.</summary>
    class procedure CopyFile2(const AFromName, AToName: string); static;
    /// <summary>True when ATest lies between the two bounds, given in any order.</summary>
    class function IsIntegerInRange(const ATest, ABound1, ABound2: integer): boolean; static;
    /// <summary>True when ATest lies between the two bounds, given in any order.</summary>
    class function IsLongWordInRange(const ATest, ABound1, ABound2: Cardinal): boolean; static;
    /// <summary>True when ATest lies between the two bounds, given in any order.</summary>
    class function IsFloatInRange(const ATest, ABound1, ABound2: float): boolean; static;
    /// <summary>True when ATest lies between the two bounds, given in any order.</summary>
    class function IsDoubleInRange(const ATest, ABound1, ABound2: double): boolean; static;
    /// <summary>True when ATest lies between the two bounds, given in any order.</summary>
    class function IsExtendedInRange(const ATest, ABound1, ABound2: Extended): boolean; static;
    /// <summary>AValue limited to the two bounds.</summary>
    class function GetIntegerInRange(const AValue, ABound1, ABound2: integer): integer; static;
    /// <summary>AValue limited to the two bounds.</summary>
    class function GetInt64InRange(const AValue, ABound1, ABound2: int64): integer; static;
    /// <summary>The bytes allocated by the memory manager.</summary>
    class function GetAllocMemSize: integer; static;
    /// <summary>Creates a folder and its parents when missing; false when it fails.</summary>
    class function MkDir(const ADir: string): boolean; static;
    /// <summary>The smaller of two integers.</summary>
    class function MinI(const AFirst, ASecond: integer): integer; static;
    /// <summary>The larger of two integers.</summary>
    class function MaxI(const AFirst, ASecond: integer): integer; static;
    /// <summary>The current date and time.</summary>
    class function NowTime: TDateTime; static;
    /// <summary>A date and time formatted as text.</summary>
    class function formatDateTimeAsString(const AFormat: string; ADateTime: TDateTime): string; static;
    /// <summary>Sorts an array of integers in ascending order.</summary>
    class procedure QSortIntegers(const AItems: PIntegerArray; const ALength: integer); static;
    /// <summary>Sorts an array of numbers in ascending order.</summary>
    class procedure QSortFloats(const AItems: PFloatArray; const ALength: integer); static;
    /// <summary>True when the text is a signed integer.</summary>
    class function StrIsInteger(const AText: string): Boolean; static;
    /// <summary>True when the text is an unsigned integer.</summary>
    class function StrIsLongWord(const AText: string): Boolean; static;
    /// <summary>True when the text is a floating point number.</summary>
    class function StrIsFloat(const AText: string): Boolean; static;
    /// <summary>Writes the whole content of a stream to a file, keeping its position; false when it fails.</summary>
    class function SaveStreamToFile(const AStream: TDStream; const AFileName: string): boolean; static;
    /// <summary>AX limited to the range from AX1 to AX2.</summary>
    class function ibetween(const AX: integer; const AX1, AX2: integer): integer; static;
    /// <summary>The last ALength characters of a text.</summary>
    class function RightStr(const AText: string; const ALength: integer): string; static;
    /// <summary>A path with "\" separators and without doubled ones.</summary>
    class function fixpathname(const AText: string): string; static;
    /// <summary>The words of a text divided by the splitters; the caller frees the list.</summary>
    class function wordstolist(const AInput: string; const ASplitters: charset_t): TDStringList; static;
    /// <summary>The text without a leading and a trailing double quote.</summary>
    class function RemoveQuotesFromString(const AText: string): string; static;
    /// <summary>True for the digits from 0 to 9.</summary>
    class function isdigit(const ACh: char): boolean; static;
    /// <summary>A name made only of capital letters and digits from 8 bit data: every other byte is written in hexadecimal.</summary>
    class function readablestring(const AText: AnsiString): string; static;
    /// <summary>The position of the first occurrence of a character, zero when it is missing.</summary>
    class function CharPos(const ACh: Char; const AText: string): integer; static;
    /// <summary>True when all the bytes are zero.</summary>
    class function IsZeroes(const APointer: Pointer; const ASize: integer): boolean; static;
    /// <summary>Fills ACount 32 bit words with a value.</summary>
    class procedure FillDWord(const ADestination: Pointer; ACount: Integer; AValue: Cardinal); register; static;
    /// <summary>True when the text starts with ASubstring.</summary>
    class function Pos1(const ASubstring, AText: string): boolean; static;
    /// <summary>The largest of three integers.</summary>
    class function Max3I(const AX1, AX2, AX3: Integer): Integer; static;
  end;


implementation

uses
  Windows,
  SysUtils
{$IFDEF FPC}
  ,d_fpc
{$ENDIF}
{$IFNDEF CPUX86}
  ,DelphiDoom.MathCore.FixedMath
  ,DelphiDoom.MathCore.MemoryFill
{$ENDIF}
  ;

function tan(const AX: extended): extended;
begin
  Result := TDelphiRoutines.tan(AX);
end;

procedure ZeroMemory(const ADestination: pointer; const ACount: integer);
begin
  TDelphiRoutines.ZeroMemory(ADestination, ACount);
end;

procedure FreeAndNil(var AObject);
begin
  TDelphiRoutines.FreeAndNil(AObject);
end;

//==============================================================================
//
// sfmt
//
//==============================================================================
class function TDelphiRoutines.sfmt(const AFmt: string; const AArgs: array of const): string;
begin
  result := TTextFormatter.Format(AFmt, AArgs);
end;

//==============================================================================
//
// outproc
//
//==============================================================================
class function TDelphiRoutines.GetOutProc: TOutProc;
begin
  result := TConsolePrinter.OutputProc;
end;

//==============================================================================
//
// outproc
//
//==============================================================================
class procedure TDelphiRoutines.SetOutProc(AValue: TOutProc);
begin
  TConsolePrinter.OutputProc := AValue;
end;

//==============================================================================
//
// itoa
//
//==============================================================================
class function TDelphiRoutines.itoa(AValue: integer): string;
begin
  TTextFormatter.Sprintf(result, '%d', [AValue]);
end;

//==============================================================================
//
// uitoa
//
//==============================================================================
class function TDelphiRoutines.uitoa(AValue: Cardinal): string;
begin
  TTextFormatter.Sprintf(result, '%u', [AValue]);
end;

//==============================================================================
//
// ftoa
//
//==============================================================================
class function TDelphiRoutines.ftoa(AValue: single): string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  result := FloatToStr(AValue);
end;

//==============================================================================
//
// atoi
//
//==============================================================================
class function TDelphiRoutines.atoi(const AText: string): integer;
var
  LCode: integer;
  LParsed: integer;
begin
  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LParsed := 0;
    if Pos1('0x', AText) then
      val('$' + Copy(AText, 3, Length(AText) - 2), LParsed, LCode)
    else if Pos1('-0x', AText) then
    begin
      val('$' + Copy(AText, 4, Length(AText) - 3), LParsed, LCode);
      LParsed := -LParsed;
    end
    else if CharPos('#', AText) = 1 then
      val(Copy(AText, 2, Length(AText) - 1), LParsed, LCode);
    if LCode = 0 then
      result := LParsed
    else
      result := 0;
  end;
end;

//==============================================================================
//
// atoi
//
//==============================================================================
class function TDelphiRoutines.atoi(const AText: string; const ADefault: integer): integer;
var
  LCode: integer;
  LParsed: integer;
begin
  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LParsed := ADefault;
    if Pos1('0x', AText) then
      val('$' + Copy(AText, 3, Length(AText) - 2), LParsed, LCode)
    else if Pos1('-0x', AText) then
    begin
      val('$' + Copy(AText, 4, Length(AText) - 3), LParsed, LCode);
      LParsed := -LParsed;
    end
    else if CharPos('#', AText) = 1 then
      val(Copy(AText, 2, Length(AText) - 1), LParsed, LCode);
    if LCode = 0 then
      result := LParsed
    else
      result := ADefault;
  end;
end;

//==============================================================================
//
// atoui
//
//==============================================================================
class function TDelphiRoutines.atoui(const AText: string): Cardinal;
var
  LCode: integer;
  LParsed: Cardinal;
begin
  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LParsed := 0;
    if Pos1('0x', AText) then
      val('$' + Copy(AText, 3, Length(AText) - 2), LParsed, LCode)
    else if CharPos('#', AText) = 1 then
      val(Copy(AText, 2, Length(AText) - 1), LParsed, LCode);
    if LCode = 0 then
      result := LParsed
    else
      result := 0;
  end;
end;

//==============================================================================
//
// atoui
//
//==============================================================================
class function TDelphiRoutines.atoui(const AText: string; const ADefault: Cardinal): Cardinal;
var
  LCode: integer;
  LParsed: Cardinal;
begin
  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LParsed := ADefault;
    if Pos1('0x', AText) then
      val('$' + Copy(AText, 3, Length(AText) - 2), LParsed, LCode)
    else if CharPos('#', AText) = 1 then
      val(Copy(AText, 2, Length(AText) - 1), LParsed, LCode);
    if LCode = 0 then
      result := LParsed
    else
      result := ADefault;
  end;
end;

//==============================================================================
//
// atof
//
//==============================================================================
class function TDelphiRoutines.atof(const AText: string): single;
var
  LCode: integer;
  LIndex: integer;
  LStr: string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LStr := AText;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := FormatSettings.DecimalSeparator;
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := '.';
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := ',';
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    result := 0.0;
  end;
end;

//==============================================================================
//
// atof
//
//==============================================================================
class function TDelphiRoutines.atof(const AText: string; const ADefault: single): single;
var
  LCode: integer;
  LIndex: integer;
  LStr: string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  val(AText, result, LCode);
  if LCode <> 0 then
  begin
    LStr := AText;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := FormatSettings.DecimalSeparator;
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := '.';
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    for LIndex := 1 to Length(LStr) do
      if CharInSet(LStr[LIndex], ['.', ',']) then
        LStr[LIndex] := ',';
    val(LStr, result, LCode);
    if LCode = 0 then
      exit;
    result := ADefault;
  end;
end;


//==============================================================================
//
// memmove
//
//==============================================================================
class function TDelphiRoutines.memmove(const ADestination, ASource: pointer; ACount: integer): pointer;
begin
  Move(ASource^, ADestination^, ACount);
  result := ADestination;
end;

//==============================================================================
//
// memcpy
//
//==============================================================================
class procedure TDelphiRoutines.memcpy(const ADestination: pointer; const ASource: pointer; ACount: integer);
begin
  Move(ASource^, ADestination^, ACount);
end;


//==============================================================================
//
// memset
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memset(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer;
begin
  TMemoryFill.FillBytes(ADestination, AValue, ACount);
  result := ADestination;
end;
{$ELSE}
class function TDelphiRoutines.memset(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer;
{$IFNDEF FPC}
var
  LData: union_8b;
  LDataPointer: pointer;
  LDestination: PByte;
  LCount: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if TDelphiRoutines.mmxMachine = 0 then
  begin
{$ENDIF}
    FillChar(ADestination^, ACount, AValue);
    result := ADestination;
{$IFNDEF FPC}
    exit;
  end;

  LDestination := PByte(ADestination);
  LCount := ACount;

  while (LCount > 0) and (NativeInt(LDestination) and 7 <> 0) do
  begin
    LDestination^ := AValue;
    inc(LDestination);
    dec(LCount);
  end;

  if LCount = 0 then
  begin
    result := ADestination;
    exit;
  end;

  LData.bytes[0] := AValue;
  LData.bytes[1] := AValue;
  LData.words[1] := LData.words[0];
  LData.dwords[1] := LData.dwords[0];
  LDataPointer := @LData;

  if LCount >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 64 bytes per iteration
      shr ecx, 6
      // Read in source data
      movq mm1, [esi]
      movq mm2, mm1
      movq mm3, mm1
      movq mm4, mm1
      movq mm5, mm1
      movq mm6, mm1
      movq mm7, mm1
      movq mm0, mm1
@@loop1:
      movntq [edi], mm1
      movntq [edi + 8], mm2
      movntq [edi + 16], mm3
      movntq [edi + 24], mm4
      movntq [edi + 32], mm5
      movntq [edi + 40], mm6
      movntq [edi + 48], mm7
      movntq [edi + 56], mm0

      add edi, 64
      dec ecx
      jnz @@loop1

      pop edi
      pop esi
    end;

    inc(LDestination, LCount and not 63);
    LCount := LCount and 63;
  end;

  if LCount >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 8 bytes per iteration
      shr ecx, 3
      // Read in source data
      movq mm1, [esi]
@@loop2:
      movntq  [edi], mm1

      add edi, 8
      dec ecx
      jnz @@loop2

      pop edi
      pop esi
    end;
    inc(LDestination, LCount and not 7);
    LCount := LCount and 7;
  end;

  while LCount > 0 do
  begin
    LDestination^ := AValue;
    inc(LDestination);
    dec(LCount);
  end;

  asm
    emms
  end;

  result := ADestination;
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
//
// memsetsi
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memsetsi(const ADestination: pointer; const AValue: smallint; ACount: integer): pointer;
begin
  TMemoryFill.FillWords(ADestination, AValue, ACount);
  result := ADestination;
end;
{$ELSE}
class function TDelphiRoutines.memsetsi(const ADestination: pointer; const AValue: smallint; ACount: integer): pointer;
{$IFNDEF FPC}
var
  LData: union_8b;
  LDataPointer: pointer;
  LDestination: PByte;
  LCount: integer;
  LIndex: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if TDelphiRoutines.mmxMachine = 0 then
  begin
{$ENDIF}
    for LIndex := 0 to ACount - 1 do
      PSmallIntArray(ADestination)[LIndex] := AValue;
    result := ADestination;
{$IFNDEF FPC}
    exit;
  end;

  LDestination := PByte(ADestination);
  LCount := ACount * 2;

  while (LCount > 0) and (NativeInt(LDestination) and 7 <> 0) do
  begin
    PSmallInt(LDestination)^ := AValue;
    inc(LDestination, 2);
    dec(LCount, 2);
  end;

  if LCount = 0 then
  begin
    result := ADestination;
    exit;
  end;

  LData.smallints[0] := AValue;
  LData.smallints[1] := LData.smallints[0];
  LData.dwords[1] := LData.dwords[0];
  LDataPointer := @LData;

  if LCount >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 64 bytes per iteration
      shr ecx, 6
      // Read in source data
      movq mm1, [esi]
      movq mm2, mm1
      movq mm3, mm1
      movq mm4, mm1
      movq mm5, mm1
      movq mm6, mm1
      movq mm7, mm1
      movq mm0, mm1
@@loop1:
      movntq [edi], mm1
      movntq [edi + 8], mm2
      movntq [edi + 16], mm3
      movntq [edi + 24], mm4
      movntq [edi + 32], mm5
      movntq [edi + 40], mm6
      movntq [edi + 48], mm7
      movntq [edi + 56], mm0

      add edi, 64
      dec ecx
      jnz @@loop1

      pop edi
      pop esi
    end;

    inc(LDestination, LCount and not 63);
    LCount := LCount and 63;
  end;

  if LCount >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 8 bytes per iteration
      shr ecx, 3
      // Read in source data
      movq mm1, [esi]
@@loop2:
      movntq  [edi], mm1

      add edi, 8
      dec ecx
      jnz @@loop2

      pop edi
      pop esi
    end;
    inc(LDestination, LCount and not 7);
    LCount := LCount and 7;
  end;

  while LCount > 0 do
  begin
    PSmallInt(LDestination)^ := AValue;
    inc(LDestination, 2);
    dec(LCount, 2);
  end;

  asm
    emms
  end;

  result := ADestination;
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
//
// memseti
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memseti(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer;
begin
  TMemoryFill.FillDWords(ADestination, ACount, Cardinal(AValue));
  result := ADestination;
end;
{$ELSE}
class function TDelphiRoutines.memseti(const ADestination: pointer; const AValue: integer; const ACount: integer): pointer;
var
  LData: union_8b;
  LDataPointer: pointer;
  LDestination: PByte;
  LCount: integer;
  LIndex: integer;
begin
  LDestination := PByte(ADestination);
  LCount := ACount;

  if TDelphiRoutines.mmxMachine = 0 then
  begin
    for LIndex := 0 to LCount - 1 do
      PIntegerArray(LDestination)[LIndex] := AValue;
    result := LDestination;
    exit;
  end;

  if NativeInt(LDestination) and 7 <> 0 then
  begin
    for LIndex := 0 to LCount - 1 do
      PIntegerArray(LDestination)[LIndex] := AValue;
    result := LDestination;
    exit;
  end;

  if LCount <= 0 then
  begin
    result := ADestination;
    exit;
  end;

  LCount := LCount * 4;

  LData.dwords[0] := PInteger(@AValue)^;
  LData.dwords[1] := PInteger(@AValue)^;
  LDataPointer := @LData;

  if LCount >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 64 bytes per iteration
      shr ecx, 6
      // Read in source data
      movq mm1, [esi]
      movq mm2, mm1
      movq mm3, mm1
      movq mm4, mm1
      movq mm5, mm1
      movq mm6, mm1
      movq mm7, mm1
      movq mm0, mm1
@@loop1:
      movntq [edi], mm1
      movntq [edi + 8], mm2
      movntq [edi + 16], mm3
      movntq [edi + 24], mm4
      movntq [edi + 32], mm5
      movntq [edi + 40], mm6
      movntq [edi + 48], mm7
      movntq [edi + 56], mm0

      add edi, 64
      dec ecx
      jnz @@loop1

      pop edi
      pop esi
    end;

    inc(LDestination, LCount and not 63);
    LCount := LCount and 63;
  end;

  if LCount >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 8 bytes per iteration
      shr ecx, 3
      // Read in source data
      movq mm1, [esi]
@@loop2:
      movntq  [edi], mm1

      add edi, 8
      dec ecx
      jnz @@loop2

      pop edi
      pop esi
    end;
    inc(LDestination, LCount and not 7);
    LCount := LCount and 7;
  end;

  // the last 32 bit value was skipped when the count was odd (count > 4 instead of >= 4)
  while LCount >= 4 do
  begin
    PInteger(LDestination)^ := AValue;
    inc(LDestination, 4);
    dec(LCount, 4);
  end;

  asm
    emms
  end;

  result := ADestination;
end;
{$ENDIF}

//==============================================================================
//
// malloc
//
//==============================================================================
class function TDelphiRoutines.malloc(const ASize: integer): Pointer;
begin
  if ASize = 0 then
    result := nil
  else
  begin
    GetMem(result, ASize);
    TDelphiRoutines.memoryusage := TDelphiRoutines.memoryusage + ASize;
  end;
end;

//==============================================================================
//
// mallocA
//
//==============================================================================
class function TDelphiRoutines.mallocA(var ASize: integer; const AAlign: integer; var AOriginal: pointer): pointer;
begin
  ASize := ASize + AAlign;
  result := malloc(ASize);
  AOriginal := result;
  if Assigned(result) then
    result := pointer(NativeInt(result) and (1 - AAlign) + AAlign);
end;

//==============================================================================
//
// mallocz
//
//==============================================================================
class function TDelphiRoutines.mallocz(const ASize: integer): Pointer;
begin
  result := malloc(ASize);
  if Assigned(result) then
    ZeroMemory(result, ASize);
end;

//==============================================================================
//
// realloc
//
//==============================================================================
class procedure TDelphiRoutines.realloc(var APointer: pointer; const AOldSize, ANewSize: integer);
begin
  if ANewSize = 0 then
    memfree(APointer, AOldSize)
  else if ANewSize <> AOldSize then
  begin
    reallocmem(APointer, ANewSize);
    TDelphiRoutines.memoryusage := TDelphiRoutines.memoryusage - AOldSize + ANewSize;
  end;
end;

//==============================================================================
//
// memfree
//
//==============================================================================
class procedure TDelphiRoutines.memfree(var APointer: pointer; const ASize: integer);
begin
  if Assigned(APointer) then
  begin
    FreeMem(APointer, ASize);
    APointer := nil;
    TDelphiRoutines.memoryusage := TDelphiRoutines.memoryusage - ASize;
  end;
end;

//==============================================================================
//
// IntToStrZfill
//
//==============================================================================
class function TDelphiRoutines.IntToStrZfill(const ADigits: integer; const AValue: integer): string;
var
  LIndex: integer;
  LLength: integer;
begin
  result := itoa(AValue);
  LLength := Length(result);
  for LIndex := LLength + 1 to ADigits do
    result := '0' + result;
end;

//==============================================================================
//
// intval
//
//==============================================================================
class function TDelphiRoutines.intval(const AValue: boolean): integer;
begin
  if AValue then
    result := 1
  else
    result := 0;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: boolean;
  const AIfTrue: integer; const AIfFalse: integer): integer;
begin
  if ACondition then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: boolean;
  const AIfTrue: boolean; const AIfFalse: boolean): boolean;
begin
  if ACondition then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: boolean;
  const AIfTrue: string; const AIfFalse: string): string;
begin
  if ACondition then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: boolean;
  const AIfTrue: pointer; const AIfFalse: pointer): pointer;
begin
  if ACondition then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: integer;
  const AIfTrue: integer; const AIfFalse: integer): integer;
begin
  if ACondition <> 0 then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: integer;
  const AIfTrue: boolean; const AIfFalse: boolean): boolean;
begin
  if ACondition <> 0 then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: integer;
  const AIfTrue: string; const AIfFalse: string): string;
begin
  if ACondition <> 0 then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const ACondition: integer;
  const AIfTrue: pointer; const AIfFalse: pointer): pointer;
begin
  if ACondition <> 0 then
    result := AIfTrue
  else
    result := AIfFalse;
end;

//==============================================================================
//
// incp
//
//==============================================================================
class function TDelphiRoutines.incp(var APointer: pointer; const ASize: integer = 1): pointer;
begin
  result := Pointer(NativeInt(APointer) + ASize);
  APointer := result;
end;

//==============================================================================
//
// pDiff
//
//==============================================================================
class function TDelphiRoutines.pDiff(const APointer1, APointer2: pointer; const ASize: integer): integer;
begin
  result := (NativeInt(APointer1) - NativeInt(APointer2)) div ASize;
end;

//==============================================================================
// TDStream.Create
//
////////////////////////////////////////////////////////////////////////////////
// TStream
//
//==============================================================================
constructor TDStream.Create;
begin
  FIOResult := 0;
end;

//==============================================================================
//
// TDStream.IOResult
//
//==============================================================================
function TDStream.IOResult: integer;
begin
  result := FIOResult;
  FIOResult := 0;
end;

//==============================================================================
// TDMemoryStream.Create
//
////////////////////////////////////////////////////////////////////////////////
// TMemoryStream
//
//==============================================================================
constructor TDMemoryStream.Create;
begin
  Inherited Create;
  FSize := 0;
  FRealSize := 0;
  FPosition := 0;
  FMemory := nil;
end;

//==============================================================================
//
// TDMemoryStream.Destroy
//
//==============================================================================
destructor TDMemoryStream.Destroy;
begin
  Resize(0);
  Inherited Destroy;
end;

//==============================================================================
//
// TDMemoryStream.Resize
//
//==============================================================================
procedure TDMemoryStream.Resize(ANewsize: integer);
var
  LNewrealsize: integer;
begin
  if FSize <> ANewsize then
  begin
    if ANewsize = 0 then
      LNewrealsize := 0
    else if ANewsize < 64 then
      LNewrealsize := 64
    else
      LNewrealsize := ANewsize and not $FF + $100;
    if LNewrealsize <> FRealSize then
    begin
      TDelphiRoutines.realloc(FMemory, FRealSize, LNewrealsize);
      FRealSize := LNewrealsize;
    end;
    FSize := ANewsize;
    if FPosition > FSize then
      FPosition := FSize;
  end;
end;

//==============================================================================
//
// TDMemoryStream.Read
//
//==============================================================================
function TDMemoryStream.Read(var ABuffer; ACount: Integer): Integer;
begin
  if ACount + FPosition > FSize then
    result := FSize - FPosition
  else
    result := ACount;

  TDelphiRoutines.memcpy(@ABuffer, pointer(NativeInt(FMemory) + FPosition), result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TDMemoryStream.Write
//
//==============================================================================
function TDMemoryStream.Write(const ABuffer; ACount: Integer): Integer;
begin
  if ACount + FPosition > FSize then
    resize(ACount + FPosition);
  TDelphiRoutines.memcpy(pointer(NativeInt(FMemory) + FPosition), @ABuffer, ACount);
  FPosition := FPosition + ACount;
  result := ACount;
end;

//==============================================================================
//
// TDMemoryStream.Seek
//
//==============================================================================
function TDMemoryStream.Seek(AOffset: Integer; AOrigin: Word): Integer;
begin
  case AOrigin of
    sFromBeginning:
      result := AOffset;
    sFromCurrent:
      result := FPosition + AOffset;
    sFromEnd:
      result := FSize - AOffset;
  else
    result := 0;
  end;
  FPosition := result;
end;

//==============================================================================
//
// TDMemoryStream.Size
//
//==============================================================================
function TDMemoryStream.Size: Integer;
begin
  result := FSize;
end;

//==============================================================================
//
// TDMemoryStream.Position
//
//==============================================================================
function TDMemoryStream.Position: integer;
begin
  result := FPosition;
end;

//==============================================================================
// TAttachableMemoryStream.Create
//
////////////////////////////////////////////////////////////////////////////////
// TAttachableMemoryStream
//
//==============================================================================
constructor TAttachableMemoryStream.Create;
begin
  Inherited Create;
  FSize := 0;
  FPosition := 0;
  FMemory := nil;
end;

//==============================================================================
//
// TAttachableMemoryStream.Destroy
//
//==============================================================================
destructor TAttachableMemoryStream.Destroy;
begin
  Inherited Destroy;
end;

//==============================================================================
//
// TAttachableMemoryStream.Attach
//
//==============================================================================
procedure TAttachableMemoryStream.Attach(const AAmemory: pointer; const AAsize: integer);
begin
  FMemory := AAmemory;
  FSize := AAsize;
  FPosition := 0;
end;

//==============================================================================
//
// TAttachableMemoryStream.Read
//
//==============================================================================
function TAttachableMemoryStream.Read(var ABuffer; ACount: Integer): Integer;
begin
  if ACount + FPosition > FSize then
    result := FSize - FPosition
  else
    result := ACount;

  TDelphiRoutines.memcpy(@ABuffer, pointer(NativeInt(FMemory) + FPosition), result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TAttachableMemoryStream.Write
//
//==============================================================================
function TAttachableMemoryStream.Write(const ABuffer; ACount: Integer): Integer;
begin
  if ACount + FPosition > FSize then
    result := FSize - FPosition
  else
    result := ACount;

  if result <= 0 then
    Exit;

  TDelphiRoutines.memcpy(pointer(NativeInt(FMemory) + FPosition), @ABuffer, result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TAttachableMemoryStream.Seek
//
//==============================================================================
function TAttachableMemoryStream.Seek(AOffset: Integer; AOrigin: Word): Integer;
begin
  case AOrigin of
    sFromBeginning:
      result := AOffset;
    sFromCurrent:
      result := FPosition + AOffset;
    sFromEnd:
      result := FSize - AOffset;
  else
    result := 0;
  end;
  FPosition := result;
end;

//==============================================================================
//
// TAttachableMemoryStream.Size
//
//==============================================================================
function TAttachableMemoryStream.Size: Integer;
begin
  result := FSize;
end;

//==============================================================================
//
// TAttachableMemoryStream.Position
//
//==============================================================================
function TAttachableMemoryStream.Position: integer;
begin
  result := FPosition;
end;

//==============================================================================
// TFile.Create
//
////////////////////////////////////////////////////////////////////////////////
// TFile
// File class
//
//==============================================================================
constructor TFile.Create(const AFileName: string; const AMode: integer);
begin
  Inherited Create;
  OnBeginBusy := nil;
  OnEndBusy := nil;

  TDelphiRoutines.fopen(FFile, AFileName, AMode);
end;

//==============================================================================
//
// TFile.Destroy
//
//==============================================================================
destructor TFile.Destroy;
begin
  close(FFile);
  Inherited;
end;

//==============================================================================
//
// TFile.Read
//
//==============================================================================
function TFile.Read(var ABuffer; ACount: Integer): Integer;
begin
  if Assigned(OnBeginBusy) then OnBeginBusy;

  {$I-}
  BlockRead(FFile, ABuffer, ACount, result);
  {$I+}
  FIOResult := IOResult;

  if Assigned(OnEndBusy) then OnEndBusy;
end;

//==============================================================================
//
// TFile.Write
//
//==============================================================================
function TFile.Write(const ABuffer; ACount: Integer): Integer;
begin
  if Assigned(OnBeginBusy) then OnBeginBusy;

  {$I-}
  BlockWrite(FFile, ABuffer, ACount, result);
  {$I+}
  FIOResult := IOResult;

  if Assigned(OnEndBusy) then OnEndBusy;
end;

//==============================================================================
//
// TFile.FileVariable
//
//==============================================================================
function TFile.FileVariable: PUntypedFile;
begin
  result := @FFile;
end;

//==============================================================================
//
// TFile.Seek
//
//==============================================================================
function TFile.Seek(AOffset: Integer; AOrigin: Word): Integer;
begin
  case AOrigin of
    sFromBeginning:
      result := AOffset;
    sFromCurrent:
      result := FilePos(FFile) + AOffset;
    sFromEnd:
      result := FileSize(FFile) - AOffset;
  else
    result := 0;
  end;
  {$I-}
  system.Seek(FFile, result);
  {$I+}
  FIOResult := IOResult;
end;

//==============================================================================
//
// TFile.Size
//
//==============================================================================
function TFile.Size: Integer;
begin
  {$I-}
  result := FileSize(FFile);
  {$I+}
  FIOResult := IOResult;
end;

//==============================================================================
//
// TFile.Position
//
//==============================================================================
function TFile.Position: integer;
begin
  {$I-}
  result := FilePos(FFile);
  {$I+}
  FIOResult := IOResult;
end;

//==============================================================================
// TCachedFile.Create
//
////////////////////////////////////////////////////////////////////////////////
// TCachedFile
// Cache read file class
//
//==============================================================================
constructor TCachedFile.Create(const AFileName: string; AMode: word; ABufSize: integer = $FFFF);
begin
  FInitialized := false;
  Inherited Create(AFileName, AMode);
  if ABufSize > Size then
    FBufSize := Size
  else
    FBufSize := ABufSize;
  FBuffer := TDelphiRoutines.malloc(FBufSize);
  FPosition := 0;
  ResetBuffer;
  FSize := Inherited Size;
  FInitialized := true;
end;

//==============================================================================
//
// TCachedFile.ResetBuffer
//
//==============================================================================
procedure TCachedFile.ResetBuffer;
begin
  FBufferStart := -1;
  FBufferEnd := -1;
end;

//==============================================================================
//
// TCachedFile.Destroy
//
//==============================================================================
destructor TCachedFile.Destroy;
begin
  TDelphiRoutines.memfree(FBuffer, FBufSize);
  Inherited;
end;

//==============================================================================
//
// TCachedFile.Read
//
//==============================================================================
function TCachedFile.Read(var ABuffer; ACount: Integer): Integer;
var
  LSrc: System.PByte;
  LX: Integer;
begin
// Buffer hit
  if (FPosition >= FBufferStart) and (FPosition + ACount <= FBufferEnd) then
  begin
    LSrc := System.PByte(FBuffer) + (FPosition - FBufferStart);
    Move(LSrc^, ABuffer, ACount);
    FPosition := FPosition + ACount;
    result := ACount;
  end
// Non Buffer hit, cache buffer
  else if ACount <= FBufSize then
  begin
    FPosition := Inherited Seek(FPosition, sFromBeginning);
    LX := Inherited Read(FBuffer^, FBufSize);
    if LX < ACount then
      result := LX
    else
      result := ACount;
    Move(FBuffer^, ABuffer, ACount);
    FBufferStart := FPosition;
    FBufferEnd := FPosition + LX;
    FPosition := FPosition + result;
  end
// Keep old buffer
  else
  begin
    FPosition := Inherited Seek(FPosition, sFromBeginning);
    result := Inherited Read(ABuffer, ACount);
    FPosition := FPosition + result;
  end;
end;

//==============================================================================
//
// TCachedFile.Write
//
//==============================================================================
function TCachedFile.Write(const ABuffer; ACount: Integer): Integer;
begin
  FPosition := Inherited Seek(FPosition, sFromBeginning);
  result := Inherited Write(ABuffer, ACount);
  // the bytes of the read buffer may be the ones just overwritten
  ResetBuffer;
  FPosition := FPosition + result;
  if FSize < FPosition then
    FSize := FPosition;
end;

//==============================================================================
//
// TCachedFile.Seek
//
//==============================================================================
function TCachedFile.Seek(AOffset: Integer; AOrigin: Word): Integer;
begin
  if FInitialized then
  begin
    case AOrigin of
      sFromBeginning: FPosition := AOffset;
      sFromCurrent: inc(FPosition, AOffset);
      sFromEnd: FPosition := FSize - AOffset;
    end;
    result := FPosition;
  end
  else
    result := Inherited Seek(AOffset, AOrigin);
end;

//==============================================================================
//
// TCachedFile.SetSize
//
//==============================================================================
procedure TCachedFile.SetSize(ANewSize: Integer);
begin
  Inherited;
  FSize := ANewSize;
end;

//==============================================================================
//
// TCachedFile.Position
//
//==============================================================================
function TCachedFile.Position: integer;
begin
  result := FPosition;
end;

//==============================================================================
// TDByteList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDByteList
//
//==============================================================================
constructor TDByteList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDByteList.Destroy
//
//==============================================================================
destructor TDByteList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// TDByteList.Get
//
//==============================================================================
function TDByteList.Get(AIndex: Integer): byte;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
    result := 0
  else
    result := FList[AIndex];
end;

//==============================================================================
//
// TDByteList.Put
//
//==============================================================================
procedure TDByteList.Put(AIndex: Integer; const AValue: byte);
begin
  FList[AIndex] := AValue;
end;

//==============================================================================
//
// TDByteList.Add
//
//==============================================================================
function TDByteList.Add(const AValue: byte): integer;
var
  LNewrealitems: integer;
begin
  if FNumItems >= FRealNumItems then
  begin
    if FRealNumItems < 8 then
      LNewrealitems := 8
    else if FRealNumItems < 32 then
      LNewrealitems := 32
    else if FRealNumItems < 128 then
      LNewrealitems := FRealNumItems + 32
    else
      LNewrealitems := FRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(byte), LNewrealitems * SizeOf(byte));
    FRealNumItems := LNewrealitems;
  end;
  Put(FNumItems, AValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// TDByteList.Delete
//
//==============================================================================
function TDByteList.Delete(const AIndex: integer): boolean;
var
  LI: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LI := AIndex + 1 to FNumItems - 1 do
    FList[LI - 1] := FList[LI];

  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// TDByteList.IndexOf
//
//==============================================================================
function TDByteList.IndexOf(const AValue: byte): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AValue then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// TDByteList.Clear
//
//==============================================================================
procedure TDByteList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(byte), 0);
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDByteList.FastClear
//
//==============================================================================
procedure TDByteList.FastClear;
begin
  FNumItems := 0;
end;

//==============================================================================
// TDNumberList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDNumberList
//
//==============================================================================
constructor TDNumberList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDNumberList.Destroy
//
//==============================================================================
destructor TDNumberList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// TDNumberList.Get
//
//==============================================================================
function TDNumberList.Get(AIndex: Integer): integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
    result := 0
  else
    result := FList[AIndex];
end;

//==============================================================================
//
// TDNumberList.Put
//
//==============================================================================
procedure TDNumberList.Put(AIndex: Integer; const AValue: integer);
begin
  FList[AIndex] := AValue;
end;

//==============================================================================
//
// TDNumberList.Add
//
//==============================================================================
function TDNumberList.Add(const AValue: integer): integer;
var
  LNewrealitems: integer;
begin
  if FNumItems >= FRealNumItems then
  begin
    if FRealNumItems < 8 then
      LNewrealitems := 8
    else if FRealNumItems < 32 then
      LNewrealitems := 32
    else if FRealNumItems < 128 then
      LNewrealitems := FRealNumItems + 32
    else
      LNewrealitems := FRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(integer), LNewrealitems * SizeOf(integer));
    FRealNumItems := LNewrealitems;
  end;
  Put(FNumItems, AValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// TDNumberList.Add
//
//==============================================================================
procedure TDNumberList.Add(const ANlist: TDNumberList);
var
  LI: integer;
begin
  for LI := 0 to ANlist.Count - 1 do
    Add(ANlist[LI]);
end;

//==============================================================================
//
// TDNumberList.Delete
//
//==============================================================================
function TDNumberList.Delete(const AIndex: integer): boolean;
var
  LI: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LI := AIndex + 1 to FNumItems - 1 do
    FList[LI - 1] := FList[LI];

  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// TDNumberList.IndexOf
//
//==============================================================================
function TDNumberList.IndexOf(const AValue: integer): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AValue then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// TDNumberList.Clear
//
//==============================================================================
procedure TDNumberList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(integer), 0);
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDNumberList.FastClear
//
//==============================================================================
procedure TDNumberList.FastClear;
begin
  FNumItems := 0;
end;

//==============================================================================
//
// TDNumberList.Sort
//
//==============================================================================
procedure TDNumberList.Sort;
begin
  TDelphiRoutines.QSortIntegers(FList, FNumItems);
end;

//==============================================================================
//
// TDNumberList.Sum
//
//==============================================================================
function TDNumberList.Sum: integer;
var
  LI: integer;
begin
  result := 0;
  for LI := 0 to FNumItems - 1 do
    result := result + FList[LI];
end;

//==============================================================================
// T2DNumberList.Create
//
////////////////////////////////////////////////////////////////////////////////
// T2DNumberList
//
//==============================================================================
constructor T2DNumberList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// T2DNumberList.Destroy
//
//==============================================================================
destructor T2DNumberList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// T2DNumberList.Get
//
//==============================================================================
function T2DNumberList.Get(AIndex: Integer): twointeger_t;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result.num1 := 0;
    result.num2 := 0;
  end
  else
    result := FList[AIndex];
end;

//==============================================================================
//
// T2DNumberList.Put
//
//==============================================================================
procedure T2DNumberList.Put(AIndex: Integer; const AValue: twointeger_t);
begin
  FList[AIndex] := AValue;
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
function T2DNumberList.Add(const AValue1, AValue2: integer): integer;
var
  LNewrealitems: integer;
  LValue: twointeger_t;
begin
  if FNumItems >= FRealNumItems then
  begin
    if FRealNumItems < 4 then
      LNewrealitems := 4
    else if FRealNumItems < 8 then
      LNewrealitems := 8
    else if FRealNumItems < 32 then
      LNewrealitems := 32
    else if FRealNumItems < 128 then
      LNewrealitems := FRealNumItems + 32
    else
      LNewrealitems := FRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(twointeger_t), LNewrealitems * SizeOf(twointeger_t));
    FRealNumItems := LNewrealitems;
  end;
  LValue.num1 := AValue1;
  LValue.num2 := AValue2;
  Put(FNumItems, LValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
function T2DNumberList.Add(const AValue: twointeger_t): integer;
begin
  result := Add(AValue.num1, AValue.num2);
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
procedure T2DNumberList.Add(const ANlist: T2DNumberList);
var
  LI: integer;
begin
  for LI := 0 to ANlist.Count - 1 do
    Add(ANlist[LI]);
end;

//==============================================================================
//
// T2DNumberList.Delete
//
//==============================================================================
function T2DNumberList.Delete(const AIndex: integer): boolean;
var
  LI: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LI := AIndex + 1 to FNumItems - 1 do
    FList[LI - 1] := FList[LI];

  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// T2DNumberList.IndexOf
//
//==============================================================================
function T2DNumberList.IndexOf(const AValue1, AValue2: integer): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if (FList[LI].num1 = AValue1) and (FList[LI].num2 = AValue2) then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// T2DNumberList.Clear
//
//==============================================================================
procedure T2DNumberList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(twointeger_t), 0);
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// T2DNumberList.FastClear
//
//==============================================================================
procedure T2DNumberList.FastClear;
begin
  FNumItems := 0;
end;

//==============================================================================
// TDLimitNumberList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDLimitNumberList
//
//==============================================================================
constructor TDLimitNumberList.Create;
begin
  inherited Create;
  FLimit := MAXINT;
end;

//==============================================================================
//
// TDLimitNumberList.CreateLimited
//
//==============================================================================
constructor TDLimitNumberList.CreateLimited(const AV: Integer);
begin
  inherited Create;
  // the inherited constructor is the one of TDNumberList: the limit is set here in both cases
  if AV > 0 then
    FLimit := AV
  else
    FLimit := MAXINT;
end;

//==============================================================================
//
// TDLimitNumberList.Add
//
//==============================================================================
function TDLimitNumberList.Add(const AValue: integer): integer;
var
  LI: integer;
begin
  if Count >= FLimit then
  begin
    for LI := 1 to Count - 1 do
      Numbers[LI - 1] := Numbers[LI];
    Numbers[Count - 1] := AValue;
    Result := Count - 1;
  end
  else
    Result := inherited Add(AValue);
end;

//==============================================================================
// TDFloatList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDFloatList
//
//==============================================================================
constructor TDFloatList.Create;
begin
  FList := nil;
  FNumItems := 0;
end;

//==============================================================================
//
// TDFloatList.Destroy
//
//==============================================================================
destructor TDFloatList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// TDFloatList.Get
//
//==============================================================================
function TDFloatList.Get(AIndex: Integer): float;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
    result := 0
  else
    result := FList[AIndex];
end;

//==============================================================================
//
// TDFloatList.Put
//
//==============================================================================
procedure TDFloatList.Put(AIndex: Integer; const AValue: float);
begin
  FList[AIndex] := AValue;
end;

//==============================================================================
//
// TDFloatList.Add
//
//==============================================================================
function TDFloatList.Add(const AValue: float): integer;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(float), (FNumItems + 1) * SizeOf(float));
  Put(FNumItems, AValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// TDFloatList.Add
//
//==============================================================================
procedure TDFloatList.Add(const ANlist: TDFloatList);
var
  LI: integer;
begin
  for LI := 0 to ANlist.Count - 1 do
    Add(ANlist[LI]);
end;

//==============================================================================
//
// TDFloatList.Delete
//
//==============================================================================
function TDFloatList.Delete(const AIndex: integer): boolean;
var
  LIndex: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LIndex := AIndex + 1 to FNumItems - 1 do
    FList[LIndex - 1] := FList[LIndex];

  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(float), (FNumItems - 1) * SizeOf(float));
  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// TDFloatList.IndexOf
//
//==============================================================================
function TDFloatList.IndexOf(const AValue: float): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AValue then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// TDFloatList.Clear
//
//==============================================================================
procedure TDFloatList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(float), 0);
  FList := nil;
  FNumItems := 0;
end;

//==============================================================================
//
// TDFloatList.Sort
//
//==============================================================================
procedure TDFloatList.Sort;
begin
  TDelphiRoutines.QSortFloats(FList, FNumItems);
end;

//==============================================================================
//
// TDFloatList.Sum
//
//==============================================================================
function TDFloatList.Sum: float;
var
  LI: integer;
begin
  result := 0.0;
  for LI := 0 to FNumItems - 1 do
    result := result + FList[LI];
end;

//==============================================================================
// TDPointerList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDPointerList
//
//==============================================================================
constructor TDPointerList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDPointerList.Destroy
//
//==============================================================================
destructor TDPointerList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// TDPointerList.Get
//
//==============================================================================
function TDPointerList.Get(AIndex: Integer): pointer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
    result := nil
  else
    result := FList[AIndex];
end;

//==============================================================================
//
// TDPointerList.Put
//
//==============================================================================
procedure TDPointerList.Put(AIndex: Integer; const AValue: pointer);
begin
  FList[AIndex] := AValue;
end;

//==============================================================================
//
// TDPointerList.Add
//
//==============================================================================
function TDPointerList.Add(const AValue: pointer): integer;
var
  LNewrealitems: integer;
begin
  if FNumItems >= FRealNumItems then
  begin
    if FRealNumItems < 8 then
      LNewrealitems := 8
    else if FRealNumItems < 32 then
      LNewrealitems := 32
    else if FRealNumItems < 128 then
      LNewrealitems := FRealNumItems + 32
    else
      LNewrealitems := FRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(pointer), LNewrealitems * SizeOf(pointer));
    FRealNumItems := LNewrealitems;
  end;
  Put(FNumItems, AValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// TDPointerList.Add
//
//==============================================================================
procedure TDPointerList.Add(const ANlist: TDPointerList);
var
  LI: integer;
begin
  for LI := 0 to ANlist.Count - 1 do
    Add(ANlist[LI]);
end;

//==============================================================================
//
// TDPointerList.Delete
//
//==============================================================================
function TDPointerList.Delete(const AIndex: integer): boolean;
var
  LI: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LI := AIndex + 1 to FNumItems - 1 do
    FList[LI - 1] := FList[LI];

  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// TDPointerList.IndexOf
//
//==============================================================================
function TDPointerList.IndexOf(const AValue: pointer): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AValue then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// TDPointerList.Clear
//
//==============================================================================
procedure TDPointerList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FRealNumItems * SizeOf(pointer), 0);
  FList := nil;
  FNumItems := 0;
  FRealNumItems := 0;
end;

//==============================================================================
//
// TDPointerList.FastClear
//
//==============================================================================
procedure TDPointerList.FastClear;
begin
  FNumItems := 0;
end;

//==============================================================================
// TDHashNumberList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDHashNumberList
//
//==============================================================================
constructor TDHashNumberList.Create;
begin
  Inherited Create;
  TDelphiRoutines.memset(@FHash, SizeOf(FHash), 0);
  FSorted := True;
end;

//==============================================================================
//
// TDHashNumberList.Put
//
//==============================================================================
procedure TDHashNumberList.Put(AIndex: Integer; const AValue: integer);
begin
  Inherited Put(AIndex, AValue);
  // Add calls Put before the count grows: the neighbours are the ones of AIndex, not the last two items
  if FSorted then
  begin
    if AIndex > 0 then
      FSorted := FList[AIndex] >= FList[AIndex - 1];
    if FSorted and (AIndex < FNumItems - 1) then
      FSorted := FList[AIndex] <= FList[AIndex + 1];
  end;
  FHash[AValue and (NLHASHSIZE - 1)] := AIndex;
end;

//==============================================================================
//
// TDHashNumberList.IndexOf
//
//==============================================================================
function TDHashNumberList.IndexOf(const AValue: integer): integer;
var
  LIdx: integer;
  LL, LH: integer;
begin
  LIdx := FHash[AValue and (NLHASHSIZE - 1)];
  if (LIdx >= 0) and (LIdx < fNumItems) then
    if fList[LIdx] = AValue then
    begin
      result := LIdx;
      exit;
    end;

  if FSorted then
  begin
    LL := 0;
    LH := fNumItems - 1;
    while LL <= LH do
    begin
      LIdx := (LL + LH) div 2;
      if fList[LIdx] > AValue then
      begin
        LH := LIdx - 1;
      end
      else if fList[LIdx] < AValue then
      begin
        LL := LIdx + 1;
      end
      else
      begin
        Result := LIdx;
        FHash[AValue and (NLHASHSIZE - 1)] := Result;
        Exit;
      end;
    end;
    Result := -1;
    Exit;
  end;

  result := Inherited IndexOf(AValue);
  if result >= 0 then
    FHash[AValue and (NLHASHSIZE - 1)] := result;
end;

//==============================================================================
//
// TDHashNumberList.Sort
//
//==============================================================================
procedure TDHashNumberList.Sort;
begin
  if not FSorted then
  begin
    Inherited Sort;
    FSorted := True;
    CreateHashTable;
  end;
end;

//==============================================================================
//
// TDHashNumberList.CreateHashTable
//
//==============================================================================
procedure TDHashNumberList.CreateHashTable;
var
  LI: integer;
begin
  for LI := 0 to fNumItems - 1 do
    FHash[fList[LI] and (NLHASHSIZE - 1)] := LI;
end;

//==============================================================================
// TDTextList.Create
//
////////////////////////////////////////////////////////////////////////////////
// TDTextList
//
//==============================================================================
constructor TDTextList.Create;
begin
  FList := nil;
  FNumItems := 0;
end;

//==============================================================================
//
// TDTextList.Destroy
//
//==============================================================================
destructor TDTextList.Destroy;
begin
  Clear;
end;

//==============================================================================
//
// TDTextList.Get
//
//==============================================================================
function TDTextList.Get(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
    result := ''
  else
    result := string(FList[AIndex]);
end;

//==============================================================================
//
// TDTextList.Put
//
//==============================================================================
procedure TDTextList.Put(AIndex: Integer; const AValue: string);
begin
  FList[AIndex] := ShortString(AValue);
end;

//==============================================================================
//
// TDTextList.Add
//
//==============================================================================
function TDTextList.Add(const AValue: string): integer;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * 256, (FNumItems + 1) * 256);
  Put(FNumItems, AValue);
  result := FNumItems;
  inc(FNumItems);
end;

//==============================================================================
//
// TDTextList.Add
//
//==============================================================================
procedure TDTextList.Add(const ANlist: TDTextList);
var
  LI: integer;
begin
  for LI := 0 to ANlist.Count - 1 do
    Add(ANlist[LI]);
end;

//==============================================================================
//
// TDTextList.Delete
//
//==============================================================================
function TDTextList.Delete(const AIndex: integer): boolean;
var
  LIndex: integer;
begin
  if (AIndex < 0) or (AIndex >= FNumItems) then
  begin
    result := false;
    exit;
  end;

  for LIndex := AIndex + 1 to FNumItems - 1 do
    FList[LIndex - 1] := FList[LIndex];

  TDelphiRoutines.realloc(pointer(FList), FNumItems * 256, (FNumItems - 1) * 256);
  dec(FNumItems);

  result := true;
end;

//==============================================================================
//
// TDTextList.IndexOf
//
//==============================================================================
function TDTextList.IndexOf(const AValue: string): integer;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if string(FList[LI]) = AValue then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// TDTextList.Clear
//
//==============================================================================
procedure TDTextList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * 256, 0);
  FList := nil;
  FNumItems := 0;
end;

//==============================================================================
// TDStrings.Add
//
////////////////////////////////////////////////////////////////////////////////
// TDStrings
//
//==============================================================================
function TDStrings.Add(const AText: string): Integer;
begin
  result := GetCount;
  Insert(result, AText);
end;

//==============================================================================
//
// TDStrings.Add
//
//==============================================================================
function TDStrings.Add(const AFmt: string; const AArgs: array of const): integer;
var
  LText: string;
begin
  TTextFormatter.Sprintf(LText, AFmt, AArgs);
  result := Add(LText);
end;

//==============================================================================
//
// TDStrings.AddObject
//
//==============================================================================
function TDStrings.AddObject(const AText: string; AObject: TObject): Integer;
begin
  result := Add(AText);
  PutObject(result, AObject);
end;

//==============================================================================
//
// TDStrings.Append
//
//==============================================================================
procedure TDStrings.Append(const AText: string);
begin
  Add(AText);
end;

//==============================================================================
//
// TDStrings.AddStrings
//
//==============================================================================
procedure TDStrings.AddStrings(AStrings: TDStrings);
var
  LI: Integer;
begin
  for LI := 0 to AStrings.Count - 1 do
    AddObject(AStrings[LI], AStrings.Objects[LI]);
end;

//==============================================================================
//
// TDStrings.Equals
//
//==============================================================================
function TDStrings.Equals(AStrings: TDStrings): Boolean;
var
  LI, LICount: Integer;
begin
  result := false;
  LICount := GetCount;
  if LICount <> AStrings.GetCount then
    Exit;
  for LI := 0 to LICount - 1 do
    if Get(LI) <> AStrings.Get(LI) then
      Exit;
  result := true;
end;

//==============================================================================
//
// TDStrings.Exchange
//
//==============================================================================
procedure TDStrings.Exchange(AIndex1, AIndex2: Integer);
var
  LTempObject: TObject;
  LTempString: string;
begin
  LTempString := Strings[AIndex1];
  LTempObject := Objects[AIndex1];
  Strings[AIndex1] := Strings[AIndex2];
  Objects[AIndex1] := Objects[AIndex2];
  Strings[AIndex2] := LTempString;
  Objects[AIndex2] := LTempObject;
end;

//==============================================================================
//
// TDStrings.GetCapacity
//
//==============================================================================
function TDStrings.GetCapacity: Integer;
begin  // descendants may optionally override/replace this default implementation
  result := Count;
end;

//==============================================================================
//
// TDStrings.GetCommaText
//
//==============================================================================
function TDStrings.GetCommaText: string;
var
  LS: string;
  LP: PChar;
  LI, LICount: Integer;
begin
  LICount := GetCount;
  if (LICount = 1) and (Get(0) = '') then
    result := '""'
  else
  begin
    result := '';
    for LI := 0 to LICount - 1 do
    begin
      LS := Get(LI);
      LP := PChar(LS);
      while not (CharInSet(LP^, [#0..' ','"',','])) do LP := CharNext(LP);
      if (LP^ <> #0) then LS := AnsiQuotedStr(LS, '"');
      result := result + LS + ',';
    end;
    System.Delete(result, Length(result), 1);
  end;
end;

//==============================================================================
//
// TDStrings.GetName
//
//==============================================================================
function TDStrings.GetName(AIndex: Integer): string;
var
  LPosition: Integer;
begin
  result := Get(AIndex);
  LPosition := TDelphiRoutines.CharPos('=', result);
  if LPosition <> 0 then
    SetLength(result, LPosition - 1)
  else
    SetLength(result, 0);
end;

//==============================================================================
//
// TDStrings.GetObject
//
//==============================================================================
function TDStrings.GetObject(AIndex: Integer): TObject;
begin
  result := nil;
end;

//==============================================================================
//
// TDStrings.GetText
//
//==============================================================================
function TDStrings.GetText: PChar;
begin
  result := StrNew(PChar(GetTextStr));
end;

//==============================================================================
//
// TDStrings.GetTextStr
//
//==============================================================================
function TDStrings.GetTextStr: string;
var
  LI, LL, LSize, LICount: Integer;
  LP: PChar;
  LS: string;
begin
  LICount := GetCount;
  LSize := 0;
  for LI := 0 to LICount - 1 do inc(LSize, Length(Get(LI)) + 2);
  SetString(result, nil, LSize);
  LP := Pointer(result);
  for LI := 0 to LICount - 1 do
  begin
    LS := Get(LI);
    LL := Length(LS);
    if LL <> 0 then
    begin
      System.Move(Pointer(LS)^, LP^, LL * SizeOf(Char));
      inc(LP, LL);
    end;
    LP^ := #13;
    inc(LP);
    LP^ := #10;
    inc(LP);
  end;
end;

//==============================================================================
//
// TDStrings.GetValue
//
//==============================================================================
function TDStrings.GetValue(const AName: string): string;
var
  LI: Integer;
begin
  LI := IndexOfName(AName);
  if LI >= 0 then
    result := Copy(Get(LI), Length(AName) + 2, MaxInt) else
    result := '';
end;

//==============================================================================
//
// TDStrings.GetValueIdx
//
//==============================================================================
function TDStrings.GetValueIdx(const AIdx: integer): string;
var
  LTmp: string;
begin
  TDelphiRoutines.splitstring_ch(Get(AIdx), LTmp, result, '=');
end;

//==============================================================================
//
// TDStrings.IndexOf
//
//==============================================================================
function TDStrings.IndexOf(const AText: string): Integer;
begin
  for result := 0 to GetCount - 1 do
    if AnsiCompareText(Get(result), AText) = 0 then
      Exit;
  result := -1;
end;

//==============================================================================
//
// TDStrings.IndexOfName
//
//==============================================================================
function TDStrings.IndexOfName(const AName: string): Integer;
var
  LText: string;
  LCheck: string;
begin
  LCheck := AName + '=';
  for result := 0 to GetCount - 1 do
  begin
    LText := Get(result);
    if TDelphiRoutines.Pos1(LCheck, LText) then
      Exit;
  end;
  result := -1;
end;

//==============================================================================
//
// TDStrings.IndexOfObject
//
//==============================================================================
function TDStrings.IndexOfObject(AObject: TObject): Integer;
begin
  for result := 0 to GetCount - 1 do
    if GetObject(result) = AObject then
      Exit;
  result := -1;
end;

//==============================================================================
//
// TDStrings.InsertObject
//
//==============================================================================
procedure TDStrings.InsertObject(AIndex: Integer; const AText: string;
  AObject: TObject);
begin
  Insert(AIndex, AText);
  PutObject(AIndex, AObject);
end;

//==============================================================================
//
// BufferUtf16ToAnsi
//
//==============================================================================
class procedure TDStrings.BufferUtf16ToAnsi(const AInput: PByteArray; const AInputSize: integer;
  var AOutput: PByteArray; var AOutputSize: integer);
var
  LIndex: integer;
begin
  AOutputSize := (AInputSize - 2) div 2;
  if AOutputSize > 0 then
  begin
    AOutput := TDelphiRoutines.malloc(AOutputSize + 1);
    for LIndex := 0 to AOutputSize - 1 do
      AOutput[LIndex] := AInput[LIndex * 2 + 2];
    AOutput[AOutputSize] := 0;
  end
  else
  begin
    AOutputSize := 0;
    AOutput := nil;
  end;
end;

//==============================================================================
//
// TDStrings.LoadFromFile
//
//==============================================================================
function TDStrings.LoadFromFile(const AFileName: string): boolean;
var
  LFile: file;
  LSize: Integer;
  LText, LText2: AnsiString; // file contents are 8 bit text
  LPosition: integer;
begin
  if TDelphiRoutines.fopen(LFile, AFileName, fOpenReadOnly) then
  begin
    {$I-}
    LSize := FileSize(LFile);
    SetLength(LText, LSize);
    if LSize > 0 then
      BlockRead(LFile, Pointer(LText)^, LSize);
    if LSize > 1 then
      if LText[1] = AnsiChar($FF) then
        if LText[2] = AnsiChar($FE) then
        begin
          LText2 := '';
          LPosition := 3;
          while LPosition < LSize do
          begin
            LText2 := LText2 + LText[LPosition];
            inc(LPosition, 2);
          end;
          LText := LText2;
        end;

    SetTextStr(string(LText));
    close(LFile);
    {$I+}
    result := IOresult = 0;
  end
  else
    result := false;
end;

//==============================================================================
//
// TDStrings.LoadFromStream
//
//==============================================================================
function TDStrings.LoadFromStream(const AStream: TDStream): boolean;
var
  LSizeA, LSizeB: Integer;
  LBytesA, LBytesB: PByteArray;

  LIsUTF16: boolean;
begin
  {$I-}
  AStream.Seek(0, sFromBeginning);
  LSizeA := AStream.Size;
  {$I+}
  if LSizeA = 0 then
  begin
    Clear;
    result := IOresult = 0;
    Exit;
  end;
  {$I-}
  LBytesA := TDelphiRoutines.malloc(LSizeA + 1);
  LBytesA[LSizeA] := 0;
  AStream.Read(LBytesA^, LSizeA);
  LIsUTF16 := False;
  if LSizeA > 1 then
    LIsUTF16 := (LBytesA[0] = $FF) and (LBytesA[1] = $FE);

  if LIsUTF16 then
  begin
    BufferUtf16ToAnsi(LBytesA, LSizeA, LBytesB, LSizeB);
    TDelphiRoutines.memfree(pointer(LBytesA), LSizeA + 1);
    LBytesA := LBytesB;
    LSizeA := LSizeB;
  end;

  SetByteStr(LBytesA, LSizeA);
  TDelphiRoutines.memfree(pointer(LBytesA), LSizeA + 1);
  {$I+}
  result := IOresult = 0;
end;

//==============================================================================
//
// TDStrings.Move
//
//==============================================================================
procedure TDStrings.Move(ACurIndex, ANewIndex: Integer);
var
  LTempObject: TObject;
  LTempString: string;
begin
  if ACurIndex <> ANewIndex then
  begin
    LTempString := Get(ACurIndex);
    LTempObject := GetObject(ACurIndex);
    Delete(ACurIndex);
    InsertObject(ANewIndex, LTempString, LTempObject);
  end;
end;

//==============================================================================
//
// TDStrings.Put
//
//==============================================================================
procedure TDStrings.Put(AIndex: Integer; const AText: string);
var
  LTempObject: TObject;
begin
  LTempObject := GetObject(AIndex);
  Delete(AIndex);
  InsertObject(AIndex, AText, LTempObject);
end;

//==============================================================================
//
// TDStrings.PutObject
//
//==============================================================================
procedure TDStrings.PutObject(AIndex: Integer; AObject: TObject);
begin
end;

//==============================================================================
//
// TDStrings.SaveToFile
//
//==============================================================================
function TDStrings.SaveToFile(const AFileName: string): boolean;
var
  LFile: file;
  LText: AnsiString; // files are written as 8 bit text
begin
  if TDelphiRoutines.fopen(LFile, AFileName, fCreate) then
  begin
    {$I-}
    LText := AnsiString(GetTextStr);
    if Length(LText) > 0 then
      BlockWrite(LFile, Pointer(LText)^, Length(LText));
    close(LFile);
    {$I+}
    result := IOresult = 0;
  end
  else
    result := false;
end;

//==============================================================================
//
// TDStrings.SetCapacity
//
//==============================================================================
procedure TDStrings.SetCapacity(ANewCapacity: Integer);
begin
  // do nothing - descendants may optionally implement this method
end;

//==============================================================================
//
// TDStrings.SetCommaText
//
//==============================================================================
procedure TDStrings.SetCommaText(const AValue: string);
var
  LP, LP1: PChar;
  LS: string;
begin
  Clear;
  LP := PChar(AValue);
  while CharInSet(LP^, [#1..' ']) do LP := CharNext(LP);
  while LP^ <> #0 do
  begin
    if LP^ = '"' then
      LS := AnsiExtractQuotedStr(LP, '"')
    else
    begin
      LP1 := LP;
      while (LP^ > ' ') and (LP^ <> ',') do LP := CharNext(LP);
      SetString(LS, LP1, LP - LP1);
    end;
    Add(LS);
    while CharInSet(LP^, [#1..' ']) do LP := CharNext(LP);
    if LP^ = ',' then
      repeat
        LP := CharNext(LP);
      until not (CharInSet(LP^, [#1..' ']));
  end;
end;

//==============================================================================
//
// TDStrings.SetText
//
//==============================================================================
procedure TDStrings.SetText(AText: PChar);
begin
  SetTextStr(AText);
end;

//==============================================================================
//
// TDStrings.SetTextStr
//
//==============================================================================
procedure TDStrings.SetTextStr(const AValue: string);
var
  LP, LStart: PChar;
  LS: string;
begin
  Clear;
  LP := Pointer(AValue);
  if Assigned(LP) then
    while LP^ <> #0 do
    begin
      LStart := LP;
      while not (CharInSet(LP^, [#0, #10, #13])) do inc(LP);
      SetString(LS, LStart, LP - LStart);
      Add(LS);
      if LP^ = #13 then inc(LP);
      if LP^ = #10 then inc(LP);
    end;
end;

//==============================================================================
//
// TDStrings.SetByteStr
//
//==============================================================================
procedure TDStrings.SetByteStr(const AA: PByteArray; const ASize: integer);
var
  LP, LStart: PAnsiChar;
  LS: AnsiString;
begin
  Clear;
  LP := PAnsiChar(@AA[0]);
  if Assigned(LP) then
    while (LP^ <> #0) and (NativeUInt(LP) <> NativeUInt(@AA[ASize])) do
    begin
      LStart := LP;
      while (not (LP^ in [#0, #10, #13])) and (NativeUInt(LP) <> NativeUInt(@AA[ASize])) do inc(LP);
      SetString(LS, LStart, LP - LStart);
      Add(string(LS));
      if LP^ = #13 then inc(LP);
      if LP^ = #10 then inc(LP);
    end;
end;

//==============================================================================
//
// TDStrings.SetValue
//
//==============================================================================
procedure TDStrings.SetValue(const AName, AValue: string);
var
  LI: Integer;
begin
  LI := IndexOfName(AName);
  if AValue <> '' then
  begin
    if LI < 0 then LI := Add('');
    Put(LI, AName + '=' + AValue);
  end
  else
  begin
    if LI >= 0 then Delete(LI);
  end;
end;

//==============================================================================
// TDStringList.Destroy
//
////////////////////////////////////////////////////////////////////////////////
// TStringList
//
//==============================================================================
destructor TDStringList.Destroy;
begin
  inherited Destroy;
  if FCount <> 0 then
    Finalize(FList[0], FCount);
  FCount := 0;
  SetCapacity(0);
end;

//==============================================================================
//
// TDStringList.Add
//
//==============================================================================
function TDStringList.Add(const AText: string): Integer;
begin
  result := FCount;
  InsertItem(result, AText);
end;

//==============================================================================
//
// TDStringList.Clear
//
//==============================================================================
procedure TDStringList.Clear;
begin
  if FCount <> 0 then
  begin
    Finalize(FList[0], FCount);
    FCount := 0;
    SetCapacity(0);
  end;
end;

//==============================================================================
//
// TDStringList.Delete
//
//==============================================================================
procedure TDStringList.Delete(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FCount) then
  begin
    Finalize(FList[AIndex]);
    dec(FCount);
    if AIndex < FCount then
      System.Move(FList[AIndex + 1], FList[AIndex],
        (FCount - AIndex) * SizeOf(TStringItem));
  end;
end;

//==============================================================================
//
// TDStringList.Exchange
//
//==============================================================================
procedure TDStringList.Exchange(AIndex1, AIndex2: Integer);
begin
  if (AIndex1 < 0) or (AIndex1 >= FCount) then
    exit;
  if (AIndex2 < 0) or (AIndex2 >= FCount) then
    exit;
  ExchangeItems(AIndex1, AIndex2);
end;

//==============================================================================
//
// TDStringList.ExchangeItems
//
//==============================================================================
procedure TDStringList.ExchangeItems(AIndex1, AIndex2: Integer);
var
  LTemp: Pointer;
  LItem1, LItem2: PStringItem;
begin
  LItem1 := @FList[AIndex1];
  LItem2 := @FList[AIndex2];
  LTemp := Pointer(LItem1.FString);
  Pointer(LItem1.FString) := Pointer(LItem2.FString);
  Pointer(LItem2.FString) := LTemp;
  LTemp := Pointer(LItem1.FObject);
  Pointer(LItem1.FObject) := Pointer(LItem2.FObject);
  Pointer(LItem2.FObject) := LTemp;
end;

//==============================================================================
//
// TDStringList.Get
//
//==============================================================================
function TDStringList.Get(AIndex: Integer): string;
begin
  if (AIndex >= 0) and (AIndex < FCount) then
    result := FList[AIndex].FString
  else
    result := '';
end;

//==============================================================================
//
// TDStringList.GetCapacity
//
//==============================================================================
function TDStringList.GetCapacity: Integer;
begin
  result := FCapacity;
end;

//==============================================================================
//
// TDStringList.GetCount
//
//==============================================================================
function TDStringList.GetCount: Integer;
begin
  result := FCount;
end;

//==============================================================================
//
// TDStringList.GetObject
//
//==============================================================================
function TDStringList.GetObject(AIndex: Integer): TObject;
begin
  if (AIndex >= 0) and (AIndex < FCount) then
    result := FList[AIndex].FObject
  else
    result := nil;
end;

//==============================================================================
//
// TDStringList.Grow
//
//==============================================================================
procedure TDStringList.Grow;
var
  LDelta: Integer;
begin
  if FCapacity > 64 then LDelta := FCapacity div 4 else
    if FCapacity > 8 then LDelta := 16 else
      LDelta := 4;
  SetCapacity(FCapacity + LDelta);
end;

//==============================================================================
//
// TDStringList.Insert
//
//==============================================================================
procedure TDStringList.Insert(AIndex: Integer; const AText: string);
begin
  if (AIndex >= 0) and (AIndex <= FCount) then
    InsertItem(AIndex, AText);
end;

//==============================================================================
//
// TDStringList.InsertItem
//
//==============================================================================
procedure TDStringList.InsertItem(AIndex: Integer; const AText: string);
begin
  if FCount = FCapacity then Grow;
  if AIndex < FCount then
    System.Move(FList[AIndex], FList[AIndex + 1],
      (FCount - AIndex) * SizeOf(TStringItem));
  with FList[AIndex] do
  begin
    Pointer(FString) := nil;
    FObject := nil;
    FString := AText;
  end;
  inc(FCount);
end;

//==============================================================================
//
// TDStringList.Put
//
//==============================================================================
procedure TDStringList.Put(AIndex: Integer; const AText: string);
begin
  if (AIndex > 0) and (AIndex < FCount) then
    FList[AIndex].FString := AText;
end;

//==============================================================================
//
// TDStringList.PutObject
//
//==============================================================================
procedure TDStringList.PutObject(AIndex: Integer; AObject: TObject);
begin
  if (AIndex >= 0) and (AIndex < FCount) then
    FList[AIndex].FObject := AObject;
end;

//==============================================================================
//
// TDStringList.SetCapacity
//
//==============================================================================
procedure TDStringList.SetCapacity(ANewCapacity: Integer);
begin
  TDelphiRoutines.realloc(pointer(FList), FCapacity * SizeOf(TStringItem), ANewCapacity * SizeOf(TStringItem));
  FCapacity := ANewCapacity;
end;

//==============================================================================
//
// TDStringList.Sort
//
//==============================================================================
procedure TDStringList.Sort;

  procedure qsortSL(AL, AR: Integer);
  var
    LI, LJ: integer;
    LD: string;
  begin
    repeat
      LI := AL;
      LJ := AR;
      LD := fList[(AL + AR) shr 1].FString;
      repeat
        while fList[LI].FString < LD do
          inc(LI);
        while fList[LJ].FString > LD do
          dec(LJ);
        if LI <= LJ then
        begin
          ExchangeItems(LI, LJ);
          inc(LI);
          dec(LJ);
        end;
      until LI > LJ;
      if AL < LJ then
        qsortSL(AL, LJ);
      AL := LI;
    until LI >= AR;
  end;

begin
  if FCount > 1 then
    qsortSL(0, FCount - 1);
end;

//==============================================================================
// getenv
//
////////////////////////////////////////////////////////////////////////////////
//
//==============================================================================
class function TDelphiRoutines.getenv(const AName: string): string;
var
  LBuffer: array[0..2047] of char;
begin
  ZeroMemory(@LBuffer, SizeOf(LBuffer));
  GetEnvironmentVariable(PChar(AName), LBuffer, 2047);
  result := Trim(StringVal(LBuffer));
end;

//==============================================================================
//
// fexists
//
//==============================================================================
class function TDelphiRoutines.fexists(const AFileName: string): boolean;
begin
  result := FileExists(AFileName);
end;

//==============================================================================
//
// direxists
//
//==============================================================================
class function TDelphiRoutines.direxists(const ADirName: string): boolean;
begin
  result := DirectoryExists(ADirName);
end;

//==============================================================================
//
// fexpand
//
//==============================================================================
class function TDelphiRoutines.fexpand(const AFileName: string): string;
begin
  result := ExpandFileName(AFileName);
end;

//==============================================================================
//
// fpath
//
//==============================================================================
class function TDelphiRoutines.fpath(const AFileName: string): string;
begin
  result := ExtractFilePath(AFileName);
end;

//==============================================================================
//
// fdelete
//
//==============================================================================
class procedure TDelphiRoutines.fdelete(const AFileName: string);
begin
  if fexists(AFileName) then
    DeleteFile(AFileName);
end;

//==============================================================================
//
// frename
//
//==============================================================================
class procedure TDelphiRoutines.frename(const ASource, ADestination: string);
begin
  if fexists(ASource) then
  begin
    fdelete(ADestination);
    RenameFile(ASource, ADestination);
  end;
end;

//==============================================================================
//
// fext
//
//==============================================================================
class function TDelphiRoutines.fext(const AFileName: string): string;
begin
  result := ExtractFileExt(AFileName);
end;

//==============================================================================
//
// fname
//
//==============================================================================
class function TDelphiRoutines.fname(const AFileName: string): string;
begin
  result := ExtractFileName(AFileName);
end;

//==============================================================================
//
// fmask
//
//==============================================================================
class function TDelphiRoutines.fmask(const AMask: string): string;
begin
  result := AMask;
  if result = '' then
    result := '*.*';
end;

//==============================================================================
//
// findfile
//
//==============================================================================
class function TDelphiRoutines.findfile(const AMask: string): string;
var
  LSearch: TSearchRec;
  LMask: string;
begin
  LMask := fmask(AMask);
  if FindFirst(LMask, faAnyFile, LSearch) = 0 then
  begin
    result := LSearch.Name;
    FindClose(LSearch);
  end
  else
    result := '';
end;

//==============================================================================
//
// findfiles
//
//==============================================================================
class function TDelphiRoutines.findfiles(const AMask: string): TDStringList;
var
  LSearch: TSearchRec;
  LMask: string;
begin
  result := TDStringList.Create;
  LMask := fmask(AMask);
  if FindFirst(LMask, faAnyFile, LSearch) = 0 then
  begin
    result.Add(LSearch.Name);
    while FindNext(LSearch) = 0 do
      result.Add(LSearch.Name);
    FindClose(LSearch);
  end;
end;

//==============================================================================
//
// tan
//
//==============================================================================
class function TDelphiRoutines.tan(const AX: extended): extended;
var
  LSine: single;
  LCosine: single;
begin
  LCosine := cos(AX);
  if LCosine <> 0 then
  begin
    LSine := sin(AX);
    result := LSine / LCosine;
  end
  else
    result := 0.0;
end;

//==============================================================================
//
// strupper
//
//==============================================================================
class function TDelphiRoutines.strupper(const AText: string): string;
var
  LCh: Char;
  LLast: Integer;
  LSource, LDestination: PChar;
begin
  LLast := Length(AText);
  SetLength(result, LLast);
  LSource := Pointer(AText);
  LDestination := Pointer(result);
  while LLast <> 0 do
  begin
    LCh := LSource^;
    if (LCh >= 'a') and (LCh <= 'z') then dec(LCh, 32);
    LDestination^ := LCh;
    inc(LSource);
    inc(LDestination);
    dec(LLast);
  end;
end;

//==============================================================================
//
// strupperproc
//
//==============================================================================
class procedure TDelphiRoutines.strupperproc(var AText: string);
var
  LCh: Char;
  LIndex, LLast: Integer;
begin
  LLast := Length(AText);
  for LIndex := 1 to LLast do
  begin
    LCh := AText[LIndex];
    if (LCh >= 'a') and (LCh <= 'z') then
    begin
      dec(LCh, 32);
      AText[LIndex] := LCh;
    end;
  end;
end;

//==============================================================================
//
// strlower
//
//==============================================================================
class function TDelphiRoutines.strlower(const AText: string): string;
var
  LCh: Char;
  LLast: Integer;
  LSource, LDestination: PChar;
begin
  LLast := Length(AText);
  SetLength(result, LLast);
  LSource := Pointer(AText);
  LDestination := Pointer(result);
  while LLast <> 0 do
  begin
    LCh := LSource^;
    if (LCh >= 'A') and (LCh <= 'Z') then inc(LCh, 32);
    LDestination^ := LCh;
    inc(LSource);
    inc(LDestination);
    dec(LLast);
  end;
end;

//==============================================================================
//
// toupper
//
//==============================================================================
class function TDelphiRoutines.toupper(ACh: Char): Char;
begin
  if (ACh >= 'a') and (ACh <= 'z') then
    result := Char(Ord(ACh) - 32)
  else
    result := ACh;
end;

//==============================================================================
//
// toupper (AnsiChar)
//
//==============================================================================
class function TDelphiRoutines.toupper(ACh: AnsiChar): AnsiChar;
begin
  if (ACh >= 'a') and (ACh <= 'z') then
    result := AnsiChar(Ord(ACh) - 32)
  else
    result := ACh;
end;

//==============================================================================
//
// tolower
//
//==============================================================================
class function TDelphiRoutines.tolower(ACh: Char): Char;
begin
  if (ACh >= 'A') and (ACh <= 'Z') then
    result := Char(Ord(ACh) + 32)
  else
    result := ACh;
end;

//==============================================================================
//
// tolower (AnsiChar)
//
//==============================================================================
class function TDelphiRoutines.tolower(ACh: AnsiChar): AnsiChar;
begin
  if (ACh >= 'A') and (ACh <= 'Z') then
    result := AnsiChar(Ord(ACh) + 32)
  else
    result := ACh;
end;

//==============================================================================
//
// strremovespaces
//
//==============================================================================
class function TDelphiRoutines.strremovespaces(const AText: string): string;
var
  LIndex: integer;
begin
  result := '';
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] <> ' ' then
      result := result + AText[LIndex];
end;

//==============================================================================
//
// _SHL
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHL(const AX: integer; const ABits: integer): integer;
begin
  result := AX shl (ABits and 31);
end;
{$ELSE}
class function TDelphiRoutines._SHL(const AX: integer; const ABits: integer): integer; assembler;
asm
  mov ecx, edx
  sal eax, cl
end;
{$ENDIF}

//==============================================================================
//
// _SHLW
//
//==============================================================================
class function TDelphiRoutines._SHLW(const AX: Cardinal; const ABits: Cardinal): Cardinal;
begin
  result := AX shl ABits;
end;

//==============================================================================
//
// _SHR
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR(const AX: integer; const ABits: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, ABits and 31);
end;
{$ELSE}
class function TDelphiRoutines._SHR(const AX: integer; const ABits: integer): integer; assembler;
asm
  mov ecx, edx
  sar eax, cl
end;
{$ENDIF}

//==============================================================================
//
// _SHR1
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR1(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 1);
end;
{$ELSE}
class function TDelphiRoutines._SHR1(const AX: integer): integer; assembler;
asm
  sar eax, 1
end;
{$ENDIF}

//==============================================================================
//
// _SHR2
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR2(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 2);
end;
{$ELSE}
class function TDelphiRoutines._SHR2(const AX: integer): integer; assembler;
asm
  sar eax, 2
end;
{$ENDIF}

//==============================================================================
//
// _SHR3
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR3(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 3);
end;
{$ELSE}
class function TDelphiRoutines._SHR3(const AX: integer): integer; assembler;
asm
  sar eax, 3
end;
{$ENDIF}

//==============================================================================
//
// _SHR4
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR4(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 4);
end;
{$ELSE}
class function TDelphiRoutines._SHR4(const AX: integer): integer; assembler;
asm
  sar eax, 4
end;
{$ENDIF}

//==============================================================================
//
// _SHR7
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR7(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 7);
end;
{$ELSE}
class function TDelphiRoutines._SHR7(const AX: integer): integer; assembler;
asm
  sar eax, 7
end;
{$ENDIF}

//==============================================================================
//
// _SHR8
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR8(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 8);
end;
{$ELSE}
class function TDelphiRoutines._SHR8(const AX: integer): integer; assembler;
asm
  sar eax, 8
end;
{$ENDIF}

//==============================================================================
//
// _SHR14
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR14(const AX: integer): integer;
begin
  result := TFixedMath.ShiftRight(AX, 14);
end;
{$ELSE}
class function TDelphiRoutines._SHR14(const AX: integer): integer; assembler;
asm
  sar eax, 14
end;
{$ENDIF}

//==============================================================================
//
// _SHRW
//
//==============================================================================
class function TDelphiRoutines._SHRW(const AX: Cardinal; const ABits: Cardinal): Cardinal;
begin
  result := AX shr ABits;
end;

//==============================================================================
//
// StringVal
//
//==============================================================================
class function TDelphiRoutines.StringVal(const AText: PChar): string;
begin
  TTextFormatter.Sprintf(result, '%s', [AText]);
end;

//==============================================================================
//
// StringVal (8 bit text)
//
//==============================================================================
class function TDelphiRoutines.StringVal(const AText: PAnsiChar): string;
begin
  if not Assigned(AText) then
    Result := ''
  else
    Result := string(AnsiString(AText));
end;

//==============================================================================
//
// ZeroMemory
//
//==============================================================================
{$IFNDEF CPUX86}
class procedure TDelphiRoutines.ZeroMemory(const ADestination: pointer; const ACount: integer);
begin
  TMemoryFill.FillBytes(ADestination, 0, ACount);
end;
{$ELSE}
class procedure TDelphiRoutines.ZeroMemory(const ADestination: pointer; const ACount: integer);
{$IFNDEF FPC}
var
  LData: union_8b;
  LDataPointer: pointer;
  LDestination: PByte;
  LCount: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if TDelphiRoutines.mmxMachine = 0 then
  begin
{$ENDIF}
    FillChar(ADestination^, ACount, 0);
{$IFNDEF FPC}
    exit;
  end;

  LDestination := PByte(ADestination);
  LCount := ACount;

  while (LCount > 0) and (NativeInt(LDestination) and 7 <> 0) do
  begin
    LDestination^ := 0;
    inc(LDestination);
    dec(LCount);
  end;

  if LCount = 0 then
  begin
    exit;
  end;

  LData.dwords[0] := 0;
  LData.dwords[1] := 0;
  LDataPointer := @LData;

  if LCount >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 64 bytes per iteration
      shr ecx, 6
      // Read in source data
      movq mm1, [esi]
      movq mm2, mm1
      movq mm3, mm1
      movq mm4, mm1
      movq mm5, mm1
      movq mm6, mm1
      movq mm7, mm1
      movq mm0, mm1
@@loop1:
      // Non-temporal stores
      movntq [edi], mm1
      movntq [edi + 8], mm2
      movntq [edi + 16], mm3
      movntq [edi + 24], mm4
      movntq [edi + 32], mm5
      movntq [edi + 40], mm6
      movntq [edi + 48], mm7
      movntq [edi + 56], mm0

      add edi, 64
      dec ecx
      jnz @@loop1

      pop edi
      pop esi
    end;

    inc(LDestination, LCount and not 63);
    LCount := LCount and 63;
  end;

  if LCount >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, LDestination
      mov esi, LDataPointer

      mov ecx, LCount
      // 8 bytes per iteration
      shr ecx, 3
      // Read in source data
      movq mm1, [esi]
@@loop2:
      // Non-temporal stores
      movntq  [edi], mm1

      add edi, 8
      dec ecx
      jnz @@loop2

      pop edi
      pop esi
    end;
    inc(LDestination, LCount and not 7);
    LCount := LCount and 7;
  end;

  while LCount > 0 do
  begin
    LDestination^ := 0;
    inc(LDestination);
    dec(LCount);
  end;

  asm
    emms
  end;
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
//
// fopen
//
//==============================================================================
class function TDelphiRoutines.fopen(var AFile: file; const AFileName: string; const AMode: integer): boolean;
begin
  assign(AFile, AFileName);
  {$I-}
  if AMode = fCreate then
  begin
    FileMode := 2;
    rewrite(AFile, 1);
  end
  else if AMode = fOpenReadOnly then
  begin
    FileMode := 0;
    reset(AFile, 1);
  end
  else if AMode = fOpenReadWrite then
  begin
    FileMode := 2;
    reset(AFile, 1);
  end
  else
  begin
    result := false;
    exit;
  end;
  {$I+}
  result := IOresult = 0;
end;

//==============================================================================
//
// fsize
//
//==============================================================================
class function TDelphiRoutines.fsize(const AFileName: string): integer;
var
  LFile: file;
begin
  if fopen(LFile, AFileName, fOpenReadOnly) then
  begin
  {$I-}
    result := FileSize(LFile);
    close(LFile);
  {$I+}
  end
  else
    result := 0;
end;

//==============================================================================
//
// fshortname
//
//==============================================================================
class function TDelphiRoutines.fshortname(const AFileName: string): string;
var
  LIndex: integer;
begin
  result := '';
  for LIndex := Length(AFileName) downto 1 do
  begin
    if CharInSet(AFileName[LIndex], ['\', '/']) then
      break;
    result := AFileName[LIndex] + result;
  end;
end;

//==============================================================================
//
// strtrim
//
//==============================================================================
class function TDelphiRoutines.strtrim(const AText: string): string;
var
  LIndex, LLast: Integer;
  LLength: integer;
begin
  LLength := Length(AText);
  LLast := LLength;
  LIndex := 1;
  while (LIndex <= LLast) and (AText[LIndex] <= ' ') do inc(LIndex);
  if LIndex > LLast then
    result := ''
  else
  begin
    while AText[LLast] <= ' ' do dec(LLast);
    if (LIndex = 1) and (LLast = LLength) then
      result := AText
    else
      result := Copy(AText, LIndex, LLast - LIndex + 1);
  end;
end;

//==============================================================================
//
// splitstring
//
//==============================================================================
class procedure TDelphiRoutines.splitstring(const AInput: string; var AOutput1, AOutput2: string; const ASplitter: string = ' ');
var
  LPosition: integer;
begin
  LPosition := Pos(ASplitter, AInput);
  if LPosition = 0 then
  begin
    AOutput1 := AInput;
    AOutput2 := '';
  end
  else
  begin
    AOutput1 := strtrim(Copy(AInput, 1, LPosition - 1));
    AOutput2 := strtrim(Copy(AInput, LPosition + 1, Length(AInput) - LPosition));
  end;
end;

//==============================================================================
//
// splitstring
//
//==============================================================================
class procedure TDelphiRoutines.splitstring(const AInput: string; var AOutput1, AOutput2: string; const ASplitters: charset_t);
var
  LIndex: integer;
  LPosition: integer;
  LInp1: string;
begin
  LInp1 := AInput;
  LPosition := 0;
  for LIndex := 1 to Length(LInp1) do
    if CharInSet(LInp1[LIndex], ASplitters) then
    begin
      LPosition := LIndex;
      break;
    end;
  if LPosition = 0 then
  begin
    AOutput1 := LInp1;
    AOutput2 := '';
  end
  else
  begin
    AOutput1 := strtrim(Copy(LInp1, 1, LPosition - 1));
    AOutput2 := strtrim(Copy(LInp1, LPosition + 1, Length(AInput) - LPosition));
  end;
end;

//==============================================================================
//
// trimproc
//
//==============================================================================
class procedure TDelphiRoutines.trimproc(var AText: string);
var
  LIndex, LLast: Integer;
  LLength: integer;
  LOther: integer;
begin
  LLength := Length(AText);
  LLast := LLength;
  LIndex := 1;
  while (LIndex <= LLast) and (AText[LIndex] <= ' ') do inc(LIndex);
  if LIndex > LLast then
    AText := ''
  else
  begin
    while AText[LLast] <= ' ' do dec(LLast);
    if (LIndex = 1) and (LLast = LLength) then
    else
    begin
      LLength := LLast - LIndex + 1;
      if LIndex <> 1 then
        for LOther := 1 to LLast do
        begin
          AText[LOther] := AText[LIndex];
          Inc(LIndex);
        end;
      SetLength(AText, LLength);
    end;
  end;
end;

//==============================================================================
//
// trimprocU
//
//==============================================================================
class procedure TDelphiRoutines.trimprocU(var AText: string);
var
  LIndex, LLast: Integer;
  LLength: integer;
  LOther: integer;
  LCh: char;
begin
  LLength := Length(AText);
  LLast := LLength;
  LIndex := 1;
  while (LIndex <= LLast) and (AText[LIndex] <= ' ') do inc(LIndex);
  if LIndex > LLast then
    AText := ''
  else
  begin
    while AText[LLast] <= ' ' do dec(LLast);
    if LIndex = 1 then
    begin
      for LOther := 1 to LLast do
      begin
        LCh := AText[LOther];
        if (LCh >= 'a') and (LCh <= 'z') then
          Dec(AText[LOther], 32);
      end;
      SetLength(AText, LLast);
    end
    else
    begin
      LLength := LLast - LIndex + 1;
      if LIndex <> 1 then
        for LOther := 1 to LLast do
        begin
          LCh := AText[LIndex];
          if (LCh >= 'a') and (LCh <= 'z') then
            Dec(LCh, 32);
          AText[LOther] := LCh;
          Inc(LIndex);
        end;
      SetLength(AText, LLength);
    end;
  end;
end;

//==============================================================================
//
// splitstring_ch
//
//==============================================================================
class procedure TDelphiRoutines.splitstring_ch(const AInput: string; var AOutput1, AOutput2: string; const ASplitter: char = ' ');
var
  LPosition, LLength: integer;
  LIndex: integer;
begin
  LPosition := 1;
  LLength := Length(AInput);
  while LPosition <= LLength do
  begin
    if AInput[LPosition] = ASplitter then
      break;
    Inc(LPosition);
  end;
  if LPosition > LLength then
  begin
    AOutput1 := AInput;
    AOutput2 := '';
  end
  else
  begin
    SetLength(AOutput1, LPosition - 1);
    for LIndex := 1 to LPosition - 1 do
      AOutput1[LIndex] := AInput[LIndex];
    trimproc(AOutput1);

    SetLength(AOutput2, LLength - LPosition);
    for LIndex := LPosition + 1 to LLength do
      AOutput2[LIndex - LPosition] := AInput[LIndex];
    trimproc(AOutput2);
  end;
end;

//==============================================================================
//
// firstword
//
//==============================================================================
class function TDelphiRoutines.firstword(const AInput: string; const ASplitter: string = ' '): string;
var
  LTmp: string;
begin
  splitstring(AInput, result, LTmp, ASplitter);
end;

//==============================================================================
//
// firstword_ch
//
//==============================================================================
class function TDelphiRoutines.firstword_ch(const AInput: string; const ASplitter: char = ' '): string;
var
  LPosition, LLength: integer;
begin
  LPosition := 1;
  LLength := Length(AInput);
  SetLength(result, LLength);
  while LPosition <= LLength do
  begin
    if AInput[LPosition] = ASplitter then
      break;
    result[LPosition] := AInput[LPosition];
    Inc(LPosition);
  end;
  SetLength(result, LPosition - 1);
end;

//==============================================================================
//
// firstword
//
//==============================================================================
class function TDelphiRoutines.firstword(const AInput: string; const ASplitters: charset_t): string;
var
  LTmp: string;
begin
  splitstring(AInput, result, LTmp, ASplitters);
end;

//==============================================================================
//
// parsefirstword
//
//==============================================================================
class function TDelphiRoutines.parsefirstword(const AInput: string): string;
var
  LTrimmed: string;
  LTmp: string;
  LIndex: integer;
begin
  LTrimmed := strtrim(AInput);
  if LTrimmed = '' then
  begin
    result := '';
    exit;
  end;

  if LTrimmed[1] = '"' then
  begin
    result := '';
    for LIndex := 2 to Length(LTrimmed) do
    begin
      if LTrimmed[LIndex] = '"' then
        break;
      result := result + LTrimmed[LIndex];
    end;
    exit;
  end;

  splitstring_ch(LTrimmed, result, LTmp, ' ');
end;

//==============================================================================
//
// secondword
//
//==============================================================================
class function TDelphiRoutines.secondword(const AInput: string; const ASplitter: string = ' '): string;
var
  LTmp: string;
begin
  splitstring(AInput, LTmp, result, ASplitter);
end;

//==============================================================================
//
// secondword
//
//==============================================================================
class function TDelphiRoutines.secondword(const AInput: string; const ASplitters: charset_t): string;
var
  LTmp: string;
begin
  splitstring(AInput, LTmp, result, ASplitters);
end;

//==============================================================================
//
// lastword
//
//==============================================================================
class function TDelphiRoutines.lastword(const AInput: string; const ASplitter: string = ' '): string;
var
  LIndex: integer;
begin
  result := '';
  LIndex := length(AInput);
  while LIndex > 0 do
  begin
    if AInput[LIndex] = ASplitter then
      exit
    else
    begin
      result := AInput[LIndex] + result;
      dec(LIndex);
    end;
  end;
end;

//==============================================================================
//
// lastword
//
//==============================================================================
class function TDelphiRoutines.lastword(const AInput: string; const ASplitters: charset_t): string;
var
  LIndex: integer;
begin
  result := '';
  LIndex := length(AInput);
  while LIndex > 0 do
  begin
    if CharInSet(AInput[LIndex], ASplitters) then
      exit
    else
    begin
      result := AInput[LIndex] + result;
      dec(LIndex);
    end;
  end;
end;

//==============================================================================
//
// FreeAndNil
//
//==============================================================================
class procedure TDelphiRoutines.FreeAndNil(var AObject);
var
  LTemp: TObject;
begin
  LTemp := TObject(AObject);
  Pointer(AObject) := nil;
  LTemp.Free;
end;

//==============================================================================
//
// StrLCopy
//
//==============================================================================
class function TDelphiRoutines.StrLCopy(ADestination: PChar; const ASource: PChar; AMaxLength: Cardinal): PChar;
begin
  result := SysUtils.StrLCopy(ADestination, ASource, AMaxLength);
end;

//==============================================================================
//
// fabs
//
//==============================================================================
class function TDelphiRoutines.fabs(const AValue: float): float;
begin
  if AValue >= 0 then
    result := AValue
  else
    result := -AValue;
end;

//==============================================================================
//
// MakeDir
//
//==============================================================================
class procedure TDelphiRoutines.MakeDir(const ADir: string);
begin
  CreateDir(ADir);
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(ASource: PChar): string;
var
  LPrev: char;
begin
  result := '';
  if ASource^ = #0 then
    exit;
  repeat
    LPrev := ASource^;
    inc(ASource);
    if (ASource^ = #10) and (LPrev <> #13) then
      result := result + LPrev + #13#10
    else if not (CharInSet(LPrev, [#10, #13])) then
      result := result + LPrev;
  until ASource^ = #0;
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(ASource: PChar; const AMaxSize: integer): string;
var
  LPrev: char;
  LCnt: integer;
begin
  result := '';
  if ASource^ = #0 then
    exit;
  LCnt := 0;
  repeat
    LPrev := ASource^;
    inc(ASource);
    inc(LCnt);
    if (ASource^ = #10) and (LPrev <> #13) then
      result := result + LPrev + #13#10
    else if not (CharInSet(LPrev, [#10, #13])) then
      result := result + LPrev;
  until (LCnt = AMaxSize) or (ASource^ = #0);
end;

//==============================================================================
//
// PascalText (8 bit text)
//
//==============================================================================
class function TDelphiRoutines.PascalText(ASource: PAnsiChar): string;
var
  LPrev: AnsiChar;
begin
  result := '';
  if ASource^ = #0 then
    exit;
  repeat
    LPrev := ASource^;
    inc(ASource);
    if (ASource^ = #10) and (LPrev <> #13) then
      result := result + Char(LPrev) + #13#10
    else if not (LPrev in [#10, #13]) then
      result := result + Char(LPrev);
  until ASource^ = #0;
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(ASource: PAnsiChar; const AMaxSize: integer): string;
var
  LPrev: AnsiChar;
  LCnt: integer;
begin
  result := '';
  if ASource^ = #0 then
    exit;
  LCnt := 0;
  repeat
    LPrev := ASource^;
    inc(ASource);
    inc(LCnt);
    if (ASource^ = #10) and (LPrev <> #13) then
      result := result + Char(LPrev) + #13#10
    else if not (LPrev in [#10, #13]) then
      result := result + Char(LPrev);
  until (LCnt = AMaxSize) or (ASource^ = #0);
end;

//==============================================================================
//
// CopyFile
//
//==============================================================================
class procedure TDelphiRoutines.CopyFile(const ASourceName, ADestinationName: string);
var
  LFromFile, LToFile: file;
  LNumRead, LNumWritten: Integer;
  LBuffer: array[1..8192] of Char;
begin
  if fexists(ASourceName) then
  begin
    AssignFile(LFromFile, ASourceName);
    Reset(LFromFile, 1);
    AssignFile(LToFile, ADestinationName);
    Rewrite(LToFile, 1);
    repeat
      BlockRead(LFromFile, LBuffer, SizeOf(LBuffer), LNumRead);
      BlockWrite(LToFile, LBuffer, LNumRead, LNumWritten);
    until (LNumRead = 0) or (LNumWritten <> LNumRead);
    CloseFile(LFromFile);
    CloseFile(LToFile);
  end
  else
  begin
    AssignFile(LToFile, ADestinationName);
    Rewrite(LToFile, 1);
    CloseFile(LToFile);
  end;
end;

//==============================================================================
//
// CopyFile2
//
//==============================================================================
class procedure TDelphiRoutines.CopyFile2(const AFromName, AToName: string);
var
  LFromFile, LToFile: file;
  LNumRead, LNumWritten: Integer;
  LBuffer: array[1..8192] of Char;
begin
  if fexists(AFromName) then
  begin
    AssignFile(LFromFile, AFromName);
    Reset(LFromFile, 1);
    AssignFile(LToFile, AToName);
    Rewrite(LToFile, 1);
    repeat
      BlockRead(LFromFile, LBuffer, SizeOf(LBuffer), LNumRead);
      BlockWrite(LToFile, LBuffer, LNumRead, LNumWritten);
    until (LNumRead = 0) or (LNumWritten <> LNumRead);
    CloseFile(LFromFile);
    CloseFile(LToFile);
  end;
end;

//==============================================================================
//
// IsIntegerInRange
//
//==============================================================================
class function TDelphiRoutines.IsIntegerInRange(const ATest, ABound1, ABound2: integer): boolean;
begin
  if ABound1 < ABound2 then
    result := (ATest >= ABound1) and (ATest <= ABound2)
  else
    result := (ATest >= ABound2) and (ATest <= ABound1)
end;

//==============================================================================
//
// IsLongWordInRange
//
//==============================================================================
class function TDelphiRoutines.IsLongWordInRange(const ATest, ABound1, ABound2: Cardinal): boolean;
begin
  if ABound1 < ABound2 then
    result := (ATest >= ABound1) and (ATest <= ABound2)
  else
    result := (ATest >= ABound2) and (ATest <= ABound1)
end;

//==============================================================================
//
// IsFloatInRange
//
//==============================================================================
class function TDelphiRoutines.IsFloatInRange(const ATest, ABound1, ABound2: float): boolean;
begin
  if ABound1 < ABound2 then
    result := (ATest >= ABound1) and (ATest <= ABound2)
  else
    result := (ATest >= ABound2) and (ATest <= ABound1)
end;

//==============================================================================
//
// IsDoubleInRange
//
//==============================================================================
class function TDelphiRoutines.IsDoubleInRange(const ATest, ABound1, ABound2: double): boolean;
begin
  if ABound1 < ABound2 then
    result := (ATest >= ABound1) and (ATest <= ABound2)
  else
    result := (ATest >= ABound2) and (ATest <= ABound1)
end;

//==============================================================================
//
// IsExtendedInRange
//
//==============================================================================
class function TDelphiRoutines.IsExtendedInRange(const ATest, ABound1, ABound2: Extended): boolean;
begin
  if ABound1 < ABound2 then
    result := (ATest >= ABound1) and (ATest <= ABound2)
  else
    result := (ATest >= ABound2) and (ATest <= ABound1)
end;

//==============================================================================
//
// GetAllocMemSize
//
//==============================================================================
class function TDelphiRoutines.GetAllocMemSize: integer;
{$IF CompilerVersion >= 18}
var
  LIndex: Integer;
  LMemMgrState: TMemoryManagerState;
{$IFEND}
begin
{$IF CompilerVersion < 18}
  Result := AllocMemSize;
{$ELSE}
  {$WARN SYMBOL_PLATFORM OFF}
  GetMemoryManagerState(LMemMgrState);
  {$WARN SYMBOL_PLATFORM ON}
  Result := LMemMgrState.TotalAllocatedMediumBlockSize +
    LMemMgrState.TotalAllocatedLargeBlockSize;
  for LIndex := 0 to High(LMemMgrState.SmallBlockTypeStates) do
  begin
    inc(result, LMemMgrState.SmallBlockTypeStates[LIndex].InternalBlockSize);
    inc(result, LMemMgrState.SmallBlockTypeStates[LIndex].UseableBlockSize);
  end;
{$IFEND}
end;

//==============================================================================
//
// MkDir
//
//==============================================================================
class function TDelphiRoutines.MkDir(const ADir: string): boolean;
begin
  try
    if direxists(ADir) then
    begin
      result := true;
      exit;
    end;

    result := CreateDir(ADir);
    if not result then
      result := ForceDirectories(ADir);
  except
    result := false;
  end;
end;

//==============================================================================
//
// TString.Create
//
//==============================================================================
constructor TString.Create(const AAstring: string);
begin
  str := AAstring;
end;

//==============================================================================
//
// TInteger.Create
//
//==============================================================================
constructor TInteger.Create(const AAint: integer);
begin
  intnum := AAint;
end;

//==============================================================================
//
// TFloat.Create
//
//==============================================================================
constructor TFloat.Create(const AAflt: float);
begin
  floatnum := AAflt;
end;

//==============================================================================
//
// MinI
//
//==============================================================================
class function TDelphiRoutines.MinI(const AFirst, ASecond: integer): integer;
begin
  if AFirst > ASecond then
    result := ASecond
  else
    result := AFirst;
end;

//==============================================================================
//
// MaxI
//
//==============================================================================
class function TDelphiRoutines.MaxI(const AFirst, ASecond: integer): integer;
begin
  if AFirst > ASecond then
    result := AFirst
  else
    result := ASecond;
end;

//==============================================================================
//
// NowTime
//
//==============================================================================
class function TDelphiRoutines.NowTime: TDateTime;
begin
  result := Now;
end;

//==============================================================================
//
// formatDateTimeAsString
//
//==============================================================================
class function TDelphiRoutines.formatDateTimeAsString(const AFormat: string; ADateTime: TDateTime): string;
begin
  DateTimeToString(Result, AFormat, ADateTime);
end;

//==============================================================================
//
// QSortIntegers
//
//==============================================================================
class procedure TDelphiRoutines.QSortIntegers(const AItems: PIntegerArray; const ALength: integer);

  procedure qsortI(AValue, AR: Integer);
  var
    LIndex, LOther: integer;
    LT: integer;
    LD: integer;
  begin
    repeat
      LIndex := AValue;
      LOther := AR;
      LD := AItems[(AValue + AR) shr 1];
      repeat
        while AItems[LIndex] < LD do
          inc(LIndex);
        while AItems[LOther] > LD do
          dec(LOther);
        if LIndex <= LOther then
        begin
          LT := AItems[LIndex];
          AItems[LIndex] := AItems[LOther];
          AItems[LOther] := LT;
          inc(LIndex);
          dec(LOther);
        end;
      until LIndex > LOther;
      if AValue < LOther then
        qsortI(AValue, LOther);
      AValue := LIndex;
    until LIndex >= AR;
  end;

begin
  if ALength > 1 then
    qsortI(0, ALength - 1);
end;

//==============================================================================
//
// QSortFloats
//
//==============================================================================
class procedure TDelphiRoutines.QSortFloats(const AItems: PFloatArray; const ALength: integer);

  procedure qsortF(AValue, AR: Integer);
  var
    LIndex, LOther: integer;
    LT: float;
    LF: float;
  begin
    repeat
      LIndex := AValue;
      LOther := AR;
      LF := AItems[(AValue + AR) shr 1];
      repeat
        while AItems[LIndex] < LF do
          inc(LIndex);
        while AItems[LOther] > LF do
          dec(LOther);
        if LIndex <= LOther then
        begin
          LT := AItems[LIndex];
          AItems[LIndex] := AItems[LOther];
          AItems[LOther] := LT;
          inc(LIndex);
          dec(LOther);
        end;
      until LIndex > LOther;
      if AValue < LOther then
        qsortF(AValue, LOther);
      AValue := LIndex;
    until LIndex >= AR;
  end;

begin
  if ALength > 1 then
    qsortF(0, ALength - 1);
end;

//==============================================================================
//
// StrIsInteger
//
//==============================================================================
class function TDelphiRoutines.StrIsInteger(const AText: string): Boolean;
var
  LCheck: string;
begin
  if CharPos('-', AText) = 1 then
  begin
    LCheck := AText;
    delete(LCheck, 1, 1);
    result := StrIsLongWord(LCheck)
  end
  else
    result := StrIsLongWord(AText);
end;

//==============================================================================
//
// StrIsLongWord
//
//==============================================================================
class function TDelphiRoutines.StrIsLongWord(const AText: string): Boolean;
var
  LIndex: integer;
begin
  Result := False;
  for LIndex := 1 to Length(AText) do
  begin
    if CharInSet(AText[LIndex], ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
      Result := True
    else
    begin
      Result := False;
      Exit;
    end;
  end;
end;

//==============================================================================
//
// StrIsFloat
//
//==============================================================================
class function TDelphiRoutines.StrIsFloat(const AText: string): Boolean;
var
  LIndex: integer;
  LCheck: string;
  LDot: Boolean;
begin
  Result := False;
  LDot := False;
  LCheck := AText;
  if LCheck = '' then
    exit;
  if LCheck[1] = '-' then
    delete(LCheck, 1, 1);
  for LIndex := 1 to Length(LCheck) do
  begin
    if CharInSet(LCheck[LIndex], ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
      Result := True
    else if (LCheck[LIndex] = '.') or (LCheck[LIndex] = ',') or (LCheck[LIndex] = FormatSettings.DecimalSeparator) then
    begin
      if LDot then
      begin
        Result := False;
        Exit;
      end
      else
        LDot := True;
    end
    else
    begin
      Result := False;
      Exit;
    end;
  end;
end;

//==============================================================================
//
// SaveStreamToFile
//
//==============================================================================
class function TDelphiRoutines.SaveStreamToFile(const AStream: TDStream; const AFileName: string): boolean;
var
  LPosition: integer;
  LSize: integer;
  LBuffer: PByteArray;
  LFile: TFile;
begin
  result := true;
  try
    LPosition := AStream.Position;
    LSize := AStream.Size;
    AStream.Seek(0, sFromBeginning);
    LBuffer := malloc(LSize);
    AStream.Read(LBuffer^, LSize);
    AStream.Seek(LPosition, sFromBeginning);

    LFile := TFile.Create(AFileName, fcreate);
    try
      LFile.Write(LBuffer^, LSize);
    finally
      LFile.Free;
    end;

    memfree(Pointer(LBuffer), LSize);
  except
    result := false;
  end;
end;

//==============================================================================
//
// GetIntegerInRange
//
//==============================================================================
class function TDelphiRoutines.GetIntegerInRange(const AValue, ABound1, ABound2: integer): integer;
begin
  if AValue < ABound1 then
    result := ABound1
  else if AValue > ABound2 then
    result := ABound2
  else
    result := AValue;
end;

//==============================================================================
//
// GetInt64InRange
//
//==============================================================================
class function TDelphiRoutines.GetInt64InRange(const AValue, ABound1, ABound2: int64): integer;
begin
  if AValue < ABound1 then
    result := ABound1
  else if AValue > ABound2 then
    result := ABound2
  else
    result := AValue;
end;

//==============================================================================
//
// ibetween
//
//==============================================================================
class function TDelphiRoutines.ibetween(const AX: integer; const AX1, AX2: integer): integer;
begin
  if AX <= AX1 then
    result := AX1
  else if AX >= AX2 then
    result := AX2
  else
    result := AX;
end;

//==============================================================================
//
// RightStr
//
//==============================================================================
class function TDelphiRoutines.RightStr(const AText: string; const ALength: integer): string;
var
  LIndex: integer;
  LInplen: integer;
begin
  result := '';
  LInplen := Length(AText);
  for LIndex := LInplen downto LInplen - ALength + 1 do
  begin
    if LIndex < 1 then
      Break;
    result := AText[LIndex] + result;
  end;
end;

//==============================================================================
//
// fixpathname
//
//==============================================================================
class function TDelphiRoutines.fixpathname(const AText: string): string;
var
  LIndex: integer;
  LTmp: string;
  LLast: char;
begin
  LTmp := AText;
  for LIndex := 1 to Length(LTmp) do
    if LTmp[LIndex] = '/' then
      LTmp[LIndex] := '\';

  result := '';
  LLast := Chr(0);
  for LIndex := 1 to Length(LTmp) do
  begin
    if (LLast <> '\') or (LTmp[LIndex] <> '\') then
      result := result + LTmp[LIndex];
    LLast := LTmp[LIndex];
  end;
end;

//==============================================================================
//
// wordstolist
//
//==============================================================================
class function TDelphiRoutines.wordstolist(const AInput: string; const ASplitters: charset_t): TDStringList;
var
  LIndex: integer;
  LWord: string;
begin
  result := TDStringList.Create;
  LWord := '';
  for LIndex := 1 to length(AInput) do
  begin
    if CharInSet(AInput[LIndex], ASplitters) then
    begin
      trimproc(LWord);
      if LWord <> '' then
      begin
        result.Add(LWord);
        LWord := '';
      end;
    end
    else
      LWord := LWord + AInput[LIndex];
  end;
  if LWord <> '' then
  begin
    result.Add(LWord);
    LWord := '';
  end;
end;

//==============================================================================
//
// RemoveQuotesFromString
//
//==============================================================================
class function TDelphiRoutines.RemoveQuotesFromString(const AText: string): string;
begin
  Result := AText;
  if Result = '' then
    Exit;
  if Result[1] = '"' then
    Delete(Result, 1, 1);
  if (Result <> '') and (Result[Length(Result)] = '"') then
    Delete(Result, Length(Result), 1);
end;

//==============================================================================
//
// isdigit
//
//==============================================================================
class function TDelphiRoutines.isdigit(const ACh: char): boolean;
begin
  result := CharInSet(ACh, ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);
end;

//==============================================================================
//
// readablestring
//
//==============================================================================
class function TDelphiRoutines.readablestring(const AText: AnsiString): string;
const
  HEX_DIGITS = '0123456789ABCDEF';
var
  LIndex: Integer;
  LChar: AnsiChar;
begin
  result := '';
  for LIndex := 1 to Length(AText) do
  begin
    // byte by byte: a Unicode conversion turns some bytes of a digest into characters above 255
    LChar := toupper(AText[LIndex]);
    if CharInSet(LChar, ['A'..'Z', '0'..'9']) then
      result := result + Char(LChar)
    else
      result := result + HEX_DIGITS[Ord(AText[LIndex]) div 16 + 1] +
        HEX_DIGITS[Ord(AText[LIndex]) mod 16 + 1];
  end;
end;

//==============================================================================
//
// CharPos
//
//==============================================================================
class function TDelphiRoutines.CharPos(const ACh: Char; const AText: string): integer;
var
  LIndex: integer;
begin
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] = ACh then
    begin
      result := LIndex;
      exit;
    end;
  result := 0;
end;

//==============================================================================
//
// IsZeroes
//
//==============================================================================
class function TDelphiRoutines.IsZeroes(const APointer: Pointer; const ASize: integer): boolean;
var
  LBytes: PByteArray;
  LIndex: integer;
begin
  LBytes := APointer;
  for LIndex := 0 to ASize - 1 do
    if LBytes[LIndex] <> 0 then
    begin
      result := false;
      exit;
    end;
  result := true;
end;

//==============================================================================
//
// FillDWord
//
//==============================================================================
{$IFNDEF CPUX86}
class procedure TDelphiRoutines.FillDWord(const ADestination: Pointer; ACount: Integer; AValue: Cardinal); register;
begin
  TMemoryFill.FillDWords(ADestination, ACount, AValue);
end;
{$ELSE}
class procedure TDelphiRoutines.FillDWord(const ADestination: Pointer; ACount: Integer; AValue: Cardinal); assembler; register;
asm
  push edi
  mov  edi, eax  // assign Destination
  mov  eax, ecx  // assign Value
  mov  ecx, edx
  rep  stosd
  pop edi
end;
{$ENDIF}

//==============================================================================
//
// Pos1
//
//==============================================================================
class function TDelphiRoutines.Pos1(const ASubstring, AText: string): boolean;
var
  LLength: integer;
begin
  LLength := Length(ASubstring);
  if Length(AText) < LLength then
  begin
    Result := False;
    Exit;
  end;

  // all the characters of the prefix, whatever its length (an earlier version compared two
  // characters out of every four)
  Result := CompareMem(PChar(ASubstring), PChar(AText), LLength * SizeOf(Char));
end;

//==============================================================================
//
// Max3I
//
//==============================================================================
class function TDelphiRoutines.Max3I(const AX1, AX2, AX3: Integer): Integer;
begin
  Result := AX1;
  if AX2 > Result then
    Result := AX2;
  if AX3 > Result then
    Result := AX3;
end;

end.

