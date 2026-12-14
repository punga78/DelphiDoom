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

type
  PPointer = ^Pointer;

  PString = ^string;

  PBoolean = ^Boolean;

  PInteger = ^Integer;

  PLongWord = ^LongWord;

  PShortInt = ^ShortInt;

  TWordArray = packed array[0..$7FFF] of word;
  PWordArray = ^TWordArray;

  TIntegerArray = packed array[0..$7FFF] of integer;
  PIntegerArray = ^TIntegerArray;

  TLongWordArray = packed array[0..$7FFF] of LongWord;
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
    longword1, longword2: LongWord;
  end;

  TOutProc = procedure (const s: string);

var
  outproc: TOutProc = nil;

//==============================================================================
//
// sprintf
//
//==============================================================================
procedure sprintf(var s: string; const Fmt: string; const Args: array of const);

//==============================================================================
//
// sfmt
//
//==============================================================================
function sfmt(const Fmt: string; const Args: array of const): string;

//==============================================================================
//
// printf
//
//==============================================================================
procedure printf(const str: string); overload;

//==============================================================================
//
// printf
//
//==============================================================================
procedure printf(const Fmt: string; const Args: array of const); overload;

//==============================================================================
//
// itoa
//
//==============================================================================
function itoa(i: integer): string;

//==============================================================================
//
// uitoa
//
//==============================================================================
function uitoa(l: LongWord): string;

//==============================================================================
//
// ftoa
//
//==============================================================================
function ftoa(f: single): string;

//==============================================================================
//
// ftoafmt
//
//==============================================================================

//==============================================================================
//
// atoi
//
//==============================================================================
function atoi(const s: string): integer; overload;

//==============================================================================
//
// atoi
//
//==============================================================================
function atoi(const s: string; const default: integer): integer; overload;

//==============================================================================
//
// atoui
//
//==============================================================================
function atoui(const s: string): LongWord; overload;

//==============================================================================
//
// atoui
//
//==============================================================================
function atoui(const s: string; const default: LongWord): LongWord; overload;

//==============================================================================
//
// atof
//
//==============================================================================
function atof(const s: string): single; overload;

//==============================================================================
//
// atof
//
//==============================================================================
function atof(const s: string; const default: single): single; overload;

//==============================================================================
// memmove
//
// Memory functions
//
//==============================================================================
function memmove(const destination, source: pointer; count: integer): pointer;

//==============================================================================
//
// memcpy
//
//==============================================================================
procedure memcpy(const dest0: pointer; const src0: pointer; count0: integer);

//==============================================================================
//
// memset
//
//==============================================================================
function memset(const dest0: pointer; const val: integer; const count0: integer): pointer;

//==============================================================================
//
// memsetsi
//
//==============================================================================
function memsetsi(const dest0: pointer; const val: smallint; count0: integer): pointer;

//==============================================================================
//
// memseti
//
//==============================================================================
function memseti(const dest0: pointer; const val: integer; const count0: integer): pointer;

//==============================================================================
//
// malloc
//
//==============================================================================
function malloc(const size: integer): Pointer;

//==============================================================================
//
// mallocA
//
//==============================================================================
function mallocA(var Size: integer; const Align: integer; var original: pointer): pointer;

//==============================================================================
//
// mallocz
//
//==============================================================================
function mallocz(const size: integer): Pointer;

//==============================================================================
//
// realloc
//
//==============================================================================
procedure realloc(var p: pointer; const oldsize, newsize: integer);

//==============================================================================
//
// memfree
//
//==============================================================================
procedure memfree(var p: pointer; const size: integer);

var
  memoryusage: integer = 0;

//==============================================================================
//
// IntToStrZfill
//
//==============================================================================
function IntToStrZfill(const z: integer; const x: integer): string;

//==============================================================================
//
// intval
//
//==============================================================================
function intval(const b: boolean): integer;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: boolean;
  const iftrue: integer; const iffalse: integer): integer; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: boolean;
  const iftrue: boolean; const iffalse: boolean): boolean; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: boolean;
  const iftrue: string; const iffalse: string): string; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: boolean;
  const iftrue: pointer; const iffalse: pointer): pointer; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: integer;
  const iftrue: integer; const iffalse: integer): integer; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: integer;
  const iftrue: boolean; const iffalse: boolean): boolean; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: integer;
  const iftrue: string; const iffalse: string): string; overload;

//==============================================================================
//
// decide
//
//==============================================================================
function decide(const condition: integer;
  const iftrue: pointer; const iffalse: pointer): pointer; overload;

//==============================================================================
//
// incp
//
//==============================================================================
function incp(var p: pointer; const size: integer = 1): pointer;

//==============================================================================
//
// pDiff
//
//==============================================================================
function pDiff(const p1, p2: pointer; const size: integer): integer;

//==============================================================================
//
// getenv
//
//==============================================================================
function getenv(const env: string): string;

//==============================================================================
//
// fexists
//
//==============================================================================
function fexists(const filename: string): boolean;

//==============================================================================
//
// direxists
//
//==============================================================================
function direxists(const dirname: string): boolean;

//==============================================================================
//
// fexpand
//
//==============================================================================
function fexpand(const filename: string): string;

//==============================================================================
//
// fpath
//
//==============================================================================
function fpath(const filename: string): string;

//==============================================================================
//
// fdelete
//
//==============================================================================
procedure fdelete(const filename: string);

//==============================================================================
//
// frename
//
//==============================================================================
procedure frename(const src, dest: string);

//==============================================================================
//
// fext
//
//==============================================================================
function fext(const filename: string): string;

//==============================================================================
//
// fname
//
//==============================================================================
function fname(const filename: string): string;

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
    constructor Create;
    function Read(var Buffer; Count: Longint): Longint; virtual; abstract;
    function Write(const Buffer; Count: Longint): Longint; virtual; abstract;
    function Seek(Offset: Longint; Origin: Word): Longint; virtual; abstract;
    function Size: Longint; virtual; abstract;
    function Position: integer; virtual; abstract;
    function IOResult: integer;
  end;

  TDMemoryStream = class(TDStream)
  private
    FSize: integer;
    FRealSize: integer;
    FPosition: integer;
    FMemory: pointer;
  protected
    procedure Resize(newsize: integer); virtual;
  public
    OnBeginBusy: PProcedure;
    OnEndBusy: PProcedure;
    constructor Create;
    destructor Destroy; override;
    function Read(var Buffer; Count: Longint): Longint; override;
    function Write(const Buffer; Count: Longint): Longint; override;
    function Seek(Offset: Longint; Origin: Word): Longint; override;
    function Size: Longint; override;
    function Position: integer; override;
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
    constructor Create;
    destructor Destroy; override;
    procedure Attach(const amemory: pointer; const asize: integer); virtual;
    function Read(var Buffer; Count: Longint): Longint; override;
    function Write(const Buffer; Count: Longint): Longint; override;
    function Seek(Offset: Longint; Origin: Word): Longint; override;
    function Size: Longint; override;
    function Position: integer; override;
  end;

  TFile = class(TDStream)
  private
    f: file;
  public
    constructor Create(const FileName: string; const mode: integer);
    destructor Destroy; override;
    function Read(var Buffer; Count: Longint): Longint; override;
    function Write(const Buffer; Count: Longint): Longint; override;
    function Seek(Offset: Longint; Origin: Word): Longint; override;
    function Size: Longint; override;
    function Position: integer; override;
  end;

  TCachedFile = class(TFile)
  private
    fBufSize: integer;
    fBuffer: pointer;
    fPosition: integer;
    fBufferStart: integer;
    fBufferEnd: integer;
    fSize: integer;
    fInitialized: boolean;
  protected
    procedure SetSize(NewSize: Longint); virtual;
    procedure ResetBuffer; virtual;
  public
    constructor Create(const FileName: string; mode: word; ABufSize: integer = $FFFF); virtual;
    destructor Destroy; override;
    function Read(var Buffer; Count: Longint): Longint; override;
    function Write(const Buffer; Count: Longint): Longint; override;
    function Seek(Offset: Longint; Origin: Word): Longint; override;
    function Position: integer; override;
  end;

type
  TDByteList = class
  private
    fList: PByteArray;
    fNumItems: integer;
    fRealNumItems: integer;
  protected
    function Get(Index: Integer): byte; virtual;
    procedure Put(Index: Integer; const value: byte); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value: byte): integer; overload; virtual;
    function Delete(const Index: integer): boolean;
    function IndexOf(const value: byte): integer; virtual;
    procedure Clear;
    procedure FastClear;
    property Count: integer read fNumItems;
    property Bytes[Index: Integer]: byte read Get write Put; default;
    property List: PByteArray read fList;
  end;

  TDNumberList = class
  private
    fList: PIntegerArray;
    fNumItems: integer;
    fRealNumItems: integer;
  protected
    function Get(Index: Integer): integer; virtual;
    procedure Put(Index: Integer; const value: integer); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value: integer): integer; overload; virtual;
    procedure Add(const nlist: TDNumberList); overload; virtual;
    function Delete(const Index: integer): boolean;
    function IndexOf(const value: integer): integer; virtual;
    procedure Clear;
    procedure FastClear;
    procedure Sort; virtual;
    function Sum: integer;
    property Count: integer read fNumItems;
    property Numbers[Index: Integer]: integer read Get write Put; default;
    property List: PIntegerArray read fList;
  end;

type
  twointeger_t = record
    num1, num2: integer;
  end;
  twointeger_tArray = array[0..$FFFF] of twointeger_t;
  Ptwointeger_tArray = ^twointeger_tArray;

  T2DNumberList = class
  private
    fList: Ptwointeger_tArray;
    fNumItems: integer;
    fRealNumItems: integer;
  protected
    function Get(Index: Integer): twointeger_t; virtual;
    procedure Put(Index: Integer; const value: twointeger_t); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value1, value2: integer): integer; overload; virtual;
    function Add(const value: twointeger_t): integer; overload; virtual;
    procedure Add(const nlist: T2DNumberList); overload; virtual;
    function Delete(const Index: integer): boolean;
    function IndexOf(const value1, value2: integer): integer; virtual;
    procedure Clear;
    procedure FastClear;
    property Count: integer read fNumItems;
    property Numbers[Index: Integer]: twointeger_t read Get write Put; default;
    property List: Ptwointeger_tArray read fList;
  end;

  TDLimitNumberList = class(TDNumberList)
  private
    fLimit: integer;
  public
    constructor Create; override;
    constructor CreateLimited(const v: Integer); virtual;
    function Add(const value: integer): integer; overload; override;
  end;

  TDFloatList = class
  private
    fList: PFloatArray;
    fNumItems: integer;
  protected
    function Get(Index: Integer): float; virtual;
    procedure Put(Index: Integer; const value: float); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value: float): integer; overload; virtual;
    procedure Add(const nlist: TDFloatList); overload; virtual;
    function Delete(const Index: integer): boolean; virtual;
    function IndexOf(const value: float): integer; virtual;
    procedure Clear; virtual;
    procedure Sort; virtual;
    function Sum: float;
    property Count: integer read fNumItems;
    property Floats[Index: Integer]: float read Get write Put; default;
    property List: PFloatArray read fList;
  end;

  TDPointerList = class
  private
    fList: PPointerArray;
    fNumItems: integer;
    fRealNumItems: integer;
  protected
    function Get(Index: Integer): pointer; virtual;
    procedure Put(Index: Integer; const value: pointer); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value: pointer): integer; overload; virtual;
    procedure Add(const nlist: TDPointerList); overload; virtual;
    function Delete(const Index: integer): boolean;
    function IndexOf(const value: pointer): integer; virtual;
    procedure Clear;
    procedure FastClear;
    property Count: integer read fNumItems;
    property Pointers[Index: Integer]: pointer read Get write Put; default;
    property List: PPointerArray read fList;
  end;

const
  NLHASHSIZE = 2048;

type
  TDHashNumberList = class(TDNumberList)
  private
    fhash: array[0..NLHASHSIZE - 1] of integer;
    fsorted: boolean;
    procedure CreateHashTable;
  protected
    procedure Put(Index: Integer; const value: integer); override;
  public
    constructor Create; override;
    function IndexOf(const value: integer): integer; override;
    procedure Sort; override;
    property sorted: boolean read fsorted;
  end;

type
  TTextArray = array[0..$FFFF] of string[255];
  PTextArray = ^TTextArray;

type
  TDTextList = class
  private
    fList: PTextArray;
    fNumItems: integer;
  protected
    function Get(Index: Integer): string; virtual;
    procedure Put(Index: Integer; const value: string); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Add(const value: string): integer; overload; virtual;
    procedure Add(const nlist: TDTextList); overload; virtual;
    function Delete(const Index: integer): boolean;
    function IndexOf(const value: string): integer;
    procedure Clear;
    property Count: integer read fNumItems;
    property Strings[Index: Integer]: string read Get write Put; default;
  end;

const
{$IFDEF CPUX64}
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
    function GetName(Index: Integer): string;
    function GetValue(const Name: string): string;
    function GetValueIdx(const idx: integer): string;
    /// <summary>Turns the UTF-16 text after a byte order mark into 8 bit text (the low byte of each character).</summary>
    class procedure BufferUtf16ToAnsi(const AInput: PByteArray; const AInputSize: integer;
      var AOutput: PByteArray; var AOutputSize: integer); static;
    procedure SetCommaText(const Value: string);
    procedure SetValue(const Name, Value: string);
  protected
    function Get(Index: Integer): string; virtual; abstract;
    function GetCapacity: Integer; virtual;
    function GetCount: Integer; virtual; abstract;
    function GetObject(Index: Integer): TObject; virtual;
    function GetTextStr: string; virtual;
    procedure Put(Index: Integer; const S: string); virtual;
    procedure PutObject(Index: Integer; AObject: TObject); virtual;
    procedure SetCapacity(NewCapacity: Integer); virtual;
    procedure SetTextStr(const Value: string); virtual;
    procedure SetByteStr(const A: PByteArray; const Size: integer); virtual;
  public
    function Add(const S: string): Integer; overload; virtual;
    function Add(const Fmt: string; const Args: array of const): Integer; overload; virtual;
    function AddObject(const S: string; AObject: TObject): Integer; virtual;
    procedure Append(const S: string);
    procedure AddStrings(Strings: TDStrings); virtual;
    procedure Clear; virtual; abstract;
    procedure Delete(Index: Integer); virtual; abstract;
    function Equals(Strings: TDStrings): Boolean; reintroduce;
    procedure Exchange(Index1, Index2: Integer); virtual;
    function GetText: PChar; virtual;
    function IndexOf(const S: string): Integer; virtual;
    function IndexOfName(const Name: string): Integer;
    function IndexOfObject(AObject: TObject): Integer;
    procedure Insert(Index: Integer; const S: string); virtual; abstract;
    procedure InsertObject(Index: Integer; const S: string;
      AObject: TObject);
    function LoadFromFile(const FileName: string): boolean; virtual;
    function LoadFromStream(const strm: TDStream): boolean; virtual;
    procedure Move(CurIndex, NewIndex: Integer); virtual;
    function SaveToFile(const FileName: string): boolean; virtual;
    procedure SetText(Text: PChar); virtual;
    property Capacity: Integer read GetCapacity write SetCapacity;
    property CommaText: string read GetCommaText write SetCommaText;
    property Count: Integer read GetCount;
    property Names[Index: Integer]: string read GetName;
    property Objects[Index: Integer]: TObject read GetObject write PutObject;
    property Values[const Name: string]: string read GetValue write SetValue;
    property ValuesIdx[const idx: integer]: string read GetValueIdx;
    property Strings[Index: Integer]: string read Get write Put; default;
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
    procedure ExchangeItems(Index1, Index2: Integer);
    procedure Grow;
    procedure InsertItem(Index: Integer; const S: string);
  protected
    function Get(Index: Integer): string; override;
    function GetCapacity: Integer; override;
    function GetCount: Integer; override;
    function GetObject(Index: Integer): TObject; override;
    procedure Put(Index: Integer; const S: string); override;
    procedure PutObject(Index: Integer; AObject: TObject); override;
    procedure SetCapacity(NewCapacity: Integer); override;
  public
    destructor Destroy; override;
    function Add(const S: string): Integer; override;
    procedure Clear; override;
    procedure Delete(Index: Integer); override;
    procedure Exchange(Index1, Index2: Integer); override;
    procedure Insert(Index: Integer; const S: string); override;
    procedure Sort; virtual;
  end;

//==============================================================================
//
// findfile
//
//==============================================================================
function findfile(const mask: string): string;

//==============================================================================
//
// findfiles
//
//==============================================================================
function findfiles(const mask: string): TDStringList;

//==============================================================================
//
// fprintf
//
//==============================================================================
procedure fprintf(var f: file; const str: string); overload;

//==============================================================================
//
// fprintf
//
//==============================================================================
procedure fprintf(var f: file; const Fmt: string; const Args: array of const); overload;

//==============================================================================
//
// fprintf
//
//==============================================================================
procedure fprintf(const f: TFile; const str: string); overload;

//==============================================================================
//
// fprintf
//
//==============================================================================
procedure fprintf(const f: TFile; const Fmt: string; const Args: array of const); overload;

//==============================================================================
//
// tan
//
//==============================================================================
function tan(const x: extended): extended;

//==============================================================================
//
// strupper
//
//==============================================================================
function strupper(const S: string): string;

//==============================================================================
//
// strupperproc
//
//==============================================================================
procedure strupperproc(var S: string);

//==============================================================================
//
// strlower
//
//==============================================================================
function strlower(const S: string): string;

//==============================================================================
//
// toupper
//
//==============================================================================
function toupper(ch: Char): Char; overload;
function toupper(ch: AnsiChar): AnsiChar; overload;

//==============================================================================
//
// tolower
//
//==============================================================================
function tolower(ch: Char): Char; overload;
function tolower(ch: AnsiChar): AnsiChar; overload;

//==============================================================================
//
// strremovespaces
//
//==============================================================================
function strremovespaces(const s: string): string;

//==============================================================================
//
// _SHL
//
//==============================================================================
function _SHL(const x: integer; const bits: integer): integer;

//==============================================================================
//
// _SHLW
//
//==============================================================================
function _SHLW(const x: LongWord; const bits: LongWord): LongWord;

//==============================================================================
//
// _SHR
//
//==============================================================================
function _SHR(const x: integer; const bits: integer): integer;

//==============================================================================
//
// _SHR1
//
//==============================================================================
function _SHR1(const x: integer): integer;

//==============================================================================
//
// _SHR2
//
//==============================================================================
function _SHR2(const x: integer): integer;

//==============================================================================
//
// _SHR3
//
//==============================================================================
function _SHR3(const x: integer): integer;

//==============================================================================
//
// _SHR4
//
//==============================================================================
function _SHR4(const x: integer): integer;

//==============================================================================
//
// _SHR7
//
//==============================================================================
function _SHR7(const x: integer): integer;

//==============================================================================
//
// _SHR8
//
//==============================================================================
function _SHR8(const x: integer): integer;

//==============================================================================
//
// _SHR14
//
//==============================================================================
function _SHR14(const x: integer): integer;

//==============================================================================
//
// _SHRW
//
//==============================================================================
function _SHRW(const x: LongWord; const bits: LongWord): LongWord;

//==============================================================================
//
// StringVal
//
//==============================================================================
function StringVal(const Str: PChar): string; overload;

//==============================================================================
//
// StringVal (8 bit text)
//
//==============================================================================
function StringVal(const Str: PAnsiChar): string; overload;

//==============================================================================
//
// ZeroMemory
//
//==============================================================================
procedure ZeroMemory(const dest0: pointer; const count0: integer);

//==============================================================================
//
// fopen
//
//==============================================================================
function fopen(var f: file; const FileName: string; const mode: integer): boolean;

//==============================================================================
//
// fsize
//
//==============================================================================
function fsize(const FileName: string): integer;

//==============================================================================
//
// fshortname
//
//==============================================================================
function fshortname(const FileName: string): string;

//==============================================================================
//
// strtrim
//
//==============================================================================
function strtrim(const S: string): string;

//==============================================================================
//
// capitalizedstring
//
//==============================================================================

//==============================================================================
//
// splitstring
//
//==============================================================================
procedure splitstring(const inp: string; var out1, out2: string; const splitter: string = ' '); overload;

//==============================================================================
//
// splitstring
//
//==============================================================================
procedure splitstring(const inp: string; var out1, out2: string; const splitters: charset_t); overload;

//==============================================================================
//
// trimproc
//
//==============================================================================
procedure trimproc(var s: string);

//==============================================================================
//
// trimprocU
//
//==============================================================================
procedure trimprocU(var s: string);

//==============================================================================
//
// splitstring_ch
//
//==============================================================================
procedure splitstring_ch(const inp: string; var out1, out2: string; const splitter: char = ' ');

//==============================================================================
//
// firstword
//
//==============================================================================
function firstword(const inp: string; const splitter: string = ' '): string; overload;

//==============================================================================
//
// firstword_ch
//
//==============================================================================
function firstword_ch(const inp: string; const splitter: char = ' '): string;

//==============================================================================
//
// firstword
//
//==============================================================================
function firstword(const inp: string; const splitters: charset_t): string; overload;

//==============================================================================
//
// parsefirstword
//
//==============================================================================
function parsefirstword(const inp: string): string;

//==============================================================================
//
// secondword
//
//==============================================================================
function secondword(const inp: string; const splitter: string = ' '): string; overload;

//==============================================================================
//
// secondword
//
//==============================================================================
function secondword(const inp: string; const splitters: charset_t): string; overload;

//==============================================================================
//
// lastword
//
//==============================================================================
function lastword(const inp: string; const splitter: string = ' '): string; overload;

//==============================================================================
//
// lastword
//
//==============================================================================
function lastword(const inp: string; const splitters: charset_t): string; overload;

//==============================================================================
//
// FreeAndNil
//
//==============================================================================
procedure FreeAndNil(var Obj);

//==============================================================================
//
// StrLCopy
//
//==============================================================================
function StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;

//==============================================================================
//
// fabs
//
//==============================================================================
function fabs(const f: float): float;

//==============================================================================
//
// MakeDir
//
//==============================================================================
procedure MakeDir(const dir: string);

//==============================================================================
//
// PascalText
//
//==============================================================================
function PascalText(src: PChar): string; overload;

//==============================================================================
//
// PascalText
//
//==============================================================================
function PascalText(src: PChar; const maxsize: integer): string; overload;

//==============================================================================
//
// PascalText (8 bit text)
//
//==============================================================================
function PascalText(src: PAnsiChar): string; overload;

//==============================================================================
//
// PascalText (8 bit text)
//
//==============================================================================
function PascalText(src: PAnsiChar; const maxsize: integer): string; overload;

//==============================================================================
//
// CopyFile
//
//==============================================================================
procedure CopyFile(const sname, dname: string);

//==============================================================================
//
// CopyFile2
//
//==============================================================================
procedure CopyFile2(const FromN, ToN: string);

//==============================================================================
//
// IsIntegerInRange
//
//==============================================================================
function IsIntegerInRange(const test, f1, f2: integer): boolean;

//==============================================================================
//
// IsLongWordInRange
//
//==============================================================================
function IsLongWordInRange(const test, f1, f2: LongWord): boolean;

//==============================================================================
//
// IsFloatInRange
//
//==============================================================================
function IsFloatInRange(const test, f1, f2: float): boolean;

//==============================================================================
//
// IsDoubleInRange
//
//==============================================================================
function IsDoubleInRange(const test, f1, f2: double): boolean;

//==============================================================================
//
// IsExtendedInRange
//
//==============================================================================
function IsExtendedInRange(const test, f1, f2: Extended): boolean;

//==============================================================================
//
// GetIntegerInRange
//
//==============================================================================
function GetIntegerInRange(const val, f1, f2: integer): integer;

//==============================================================================
//
// GetInt64InRange
//
//==============================================================================
function GetInt64InRange(const val, f1, f2: int64): integer;

var
  mmxMachine: byte = 0;
  AMD3DNowMachine: byte = 0;

type
  union_8b = record
    case integer of
      1: (bytes: array[0..7] of byte);
      2: (words: array[0..3] of word);
      3: (dwords: array[0..1] of LongWord);
      4: (smallints: array[0..3] of word);
  end;

//==============================================================================
//
// GetAllocMemSize
//
//==============================================================================
function GetAllocMemSize: integer;

//==============================================================================
//
// MkDir
//
//==============================================================================
function MkDir(const d: string): boolean;

type
  TString = class
    str: string;
    constructor Create(const astring: string);
  end;

  TInteger = class
    intnum: integer;
    constructor Create(const aint: integer);
  end;

  TFloat = class
    floatnum: float;
    constructor Create(const aflt: float);
  end;

//==============================================================================
//
// MinI
//
//==============================================================================
function MinI(const a, b: integer): integer;

//==============================================================================
//
// MaxI
//
//==============================================================================
function MaxI(const a, b: integer): integer;

//==============================================================================
//
// NowTime
//
//==============================================================================
function NowTime: TDateTime;

//==============================================================================
//
// formatDateTimeAsString
//
//==============================================================================
function formatDateTimeAsString(const Format: string; DateTime: TDateTime): string;

//==============================================================================
//
// QSortIntegers
//
//==============================================================================
procedure QSortIntegers(const A: PIntegerArray; const Len: integer);

//==============================================================================
//
// QSortFloats
//
//==============================================================================
procedure QSortFloats(const A: PFloatArray; const Len: integer);

//==============================================================================
//
// StrIsInteger
//
//==============================================================================
function StrIsInteger(const s: string): Boolean;

//==============================================================================
//
// StrIsLongWord
//
//==============================================================================
function StrIsLongWord(const s: string): Boolean;

//==============================================================================
//
// StrIsFloat
//
//==============================================================================
function StrIsFloat(const s: string): Boolean;

//==============================================================================
//
// SaveStreamToFile
//
//==============================================================================
function SaveStreamToFile(const s: TDStream; const AFileName: string): boolean;

//==============================================================================
//
// ibetween
//
//==============================================================================
function ibetween(const x: integer; const x1, x2: integer): integer;

//==============================================================================
//
// RightStr
//
//==============================================================================
function RightStr(const s: string; const l: integer): string;

//==============================================================================
//
// fixpathname
//
//==============================================================================
function fixpathname(const s: string): string;

//==============================================================================
//
// wordstolist
//
//==============================================================================
function wordstolist(const inp: string; const splitters: charset_t): TDStringList;

//==============================================================================
//
// RemoveQuotesFromString
//
//==============================================================================
function RemoveQuotesFromString(const s: string): string;

//==============================================================================
//
// isdigit
//
//==============================================================================
function isdigit(const c: char): boolean;

//==============================================================================
//
// readablestring
//
//==============================================================================

/// <summary>
///   A name made only of capital letters and digits from 8 bit data (a digest): the letters
///   and the digits stay, in capitals, every other byte is written as two hexadecimal digits.
/// </summary>
function readablestring(const AText: AnsiString): string;

//==============================================================================
// CharPos
//
// Idea from "The Tomes of Delphi� Algorithms and Data Structures - Pg 18
//
//==============================================================================
function CharPos(const ch: Char; const s: string): integer;

//==============================================================================
//
// IsZeroes
//
//==============================================================================
function IsZeroes(const p: Pointer; const size: integer): boolean;

//==============================================================================
//
// FillDWord
//
//==============================================================================
procedure FillDWord(const dest: Pointer; Count: Integer; Value: LongWord); register;

//==============================================================================
//
// Pos1
//
//==============================================================================
function Pos1(const subs, s: string): boolean;

//==============================================================================
//
// Max3I
//
//==============================================================================
function Max3I(const x1, x2, x3: Integer): Integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TDelphiRoutines = class sealed
  public
    class procedure sprintf(var s: string; const Fmt: string; const Args: array of const); static;
    class function sfmt(const Fmt: string; const Args: array of const): string; static;
    class procedure printf(const str: string); overload; static;
    class procedure printf(const Fmt: string; const Args: array of const); overload; static;
    class function itoa(i: integer): string; static;
    class function uitoa(l: LongWord): string; static;
    class function ftoa(f: single): string; static;
    class function atoi(const s: string): integer; overload; static;
    class function atoi(const s: string; const default: integer): integer; overload; static;
    class function atoui(const s: string): LongWord; overload; static;
    class function atoui(const s: string; const default: LongWord): LongWord; overload; static;
    class function atof(const s: string): single; overload; static;
    class function atof(const s: string; const default: single): single; overload; static;
    class function memmove(const destination, source: pointer; count: integer): pointer; static;
    class procedure memcpy(const dest0: pointer; const src0: pointer; count0: integer); static;
    class function memset(const dest0: pointer; const val: integer; const count0: integer): pointer; static;
    class function memsetsi(const dest0: pointer; const val: smallint; count0: integer): pointer; static;
    class function memseti(const dest0: pointer; const val: integer; const count0: integer): pointer; static;
    class function malloc(const size: integer): Pointer; static;
    class function mallocA(var Size: integer; const Align: integer; var original: pointer): pointer; static;
    class function mallocz(const size: integer): Pointer; static;
    class procedure realloc(var p: pointer; const oldsize, newsize: integer); static;
    class procedure memfree(var p: pointer; const size: integer); static;
    class function IntToStrZfill(const z: integer; const x: integer): string; static;
    class function intval(const b: boolean): integer; static;
    class function decide(const condition: boolean;
      const iftrue: integer; const iffalse: integer): integer; overload; static;
    class function decide(const condition: boolean;
      const iftrue: boolean; const iffalse: boolean): boolean; overload; static;
    class function decide(const condition: boolean;
      const iftrue: string; const iffalse: string): string; overload; static;
    class function decide(const condition: boolean;
      const iftrue: pointer; const iffalse: pointer): pointer; overload; static;
    class function decide(const condition: integer;
      const iftrue: integer; const iffalse: integer): integer; overload; static;
    class function decide(const condition: integer;
      const iftrue: boolean; const iffalse: boolean): boolean; overload; static;
    class function decide(const condition: integer;
      const iftrue: string; const iffalse: string): string; overload; static;
    class function decide(const condition: integer;
      const iftrue: pointer; const iffalse: pointer): pointer; overload; static;
    class function incp(var p: pointer; const size: integer = 1): pointer; static;
    class function pDiff(const p1, p2: pointer; const size: integer): integer; static;
    class function getenv(const env: string): string; static;
    class function fexists(const filename: string): boolean; static;
    class function direxists(const dirname: string): boolean; static;
    class function fexpand(const filename: string): string; static;
    class function fpath(const filename: string): string; static;
    class procedure fdelete(const filename: string); static;
    class procedure frename(const src, dest: string); static;
    class function fext(const filename: string): string; static;
    class function fname(const filename: string): string; static;
    class function findfile(const mask: string): string; static;
    class function findfiles(const mask: string): TDStringList; static;
    class procedure fprintf(var f: file; const str: string); overload; static;
    class procedure fprintf(var f: file; const Fmt: string; const Args: array of const); overload; static;
    class procedure fprintf(const f: TFile; const str: string); overload; static;
    class procedure fprintf(const f: TFile; const Fmt: string; const Args: array of const); overload; static;
    class function tan(const x: extended): extended; static;
    class function strupper(const S: string): string; static;
    class procedure strupperproc(var S: string); static;
    class function strlower(const S: string): string; static;
    class function toupper(ch: Char): Char; overload; static;
    class function toupper(ch: AnsiChar): AnsiChar; overload; static;
    class function tolower(ch: Char): Char; overload; static;
    class function tolower(ch: AnsiChar): AnsiChar; overload; static;
    class function strremovespaces(const s: string): string; static;
    class function _SHL(const x: integer; const bits: integer): integer; static;
    class function _SHLW(const x: LongWord; const bits: LongWord): LongWord; static;
    class function _SHR(const x: integer; const bits: integer): integer; static;
    class function _SHR1(const x: integer): integer; static;
    class function _SHR2(const x: integer): integer; static;
    class function _SHR3(const x: integer): integer; static;
    class function _SHR4(const x: integer): integer; static;
    class function _SHR7(const x: integer): integer; static;
    class function _SHR8(const x: integer): integer; static;
    class function _SHR14(const x: integer): integer; static;
    class function _SHRW(const x: LongWord; const bits: LongWord): LongWord; static;
    class function StringVal(const Str: PChar): string; overload; static;
    class function StringVal(const Str: PAnsiChar): string; overload; static;
    class procedure ZeroMemory(const dest0: pointer; const count0: integer); static;
    class function fopen(var f: file; const FileName: string; const mode: integer): boolean; static;
    class function fsize(const FileName: string): integer; static;
    class function fshortname(const FileName: string): string; static;
    class function strtrim(const S: string): string; static;
    class procedure splitstring(const inp: string; var out1, out2: string; const splitter: string = ' '); overload; static;
    class procedure splitstring(const inp: string; var out1, out2: string; const splitters: charset_t); overload; static;
    class procedure trimproc(var s: string); static;
    class procedure trimprocU(var s: string); static;
    class procedure splitstring_ch(const inp: string; var out1, out2: string; const splitter: char = ' '); static;
    class function firstword(const inp: string; const splitter: string = ' '): string; overload; static;
    class function firstword_ch(const inp: string; const splitter: char = ' '): string; static;
    class function firstword(const inp: string; const splitters: charset_t): string; overload; static;
    class function parsefirstword(const inp: string): string; static;
    class function secondword(const inp: string; const splitter: string = ' '): string; overload; static;
    class function secondword(const inp: string; const splitters: charset_t): string; overload; static;
    class function lastword(const inp: string; const splitter: string = ' '): string; overload; static;
    class function lastword(const inp: string; const splitters: charset_t): string; overload; static;
    class procedure FreeAndNil(var Obj); static;
    class function StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar; static;
    class function fabs(const f: float): float; static;
    class procedure MakeDir(const dir: string); static;
    class function PascalText(src: PChar): string; overload; static;
    class function PascalText(src: PChar; const maxsize: integer): string; overload; static;
    class function PascalText(src: PAnsiChar): string; overload; static;
    class function PascalText(src: PAnsiChar; const maxsize: integer): string; overload; static;
    class procedure CopyFile(const sname, dname: string); static;
    class procedure CopyFile2(const FromN, ToN: string); static;
    class function IsIntegerInRange(const test, f1, f2: integer): boolean; static;
    class function IsLongWordInRange(const test, f1, f2: LongWord): boolean; static;
    class function IsFloatInRange(const test, f1, f2: float): boolean; static;
    class function IsDoubleInRange(const test, f1, f2: double): boolean; static;
    class function IsExtendedInRange(const test, f1, f2: Extended): boolean; static;
    class function GetIntegerInRange(const val, f1, f2: integer): integer; static;
    class function GetInt64InRange(const val, f1, f2: int64): integer; static;
    class function GetAllocMemSize: integer; static;
    class function MkDir(const d: string): boolean; static;
    class function MinI(const a, b: integer): integer; static;
    class function MaxI(const a, b: integer): integer; static;
    class function NowTime: TDateTime; static;
    class function formatDateTimeAsString(const Format: string; DateTime: TDateTime): string; static;
    class procedure QSortIntegers(const A: PIntegerArray; const Len: integer); static;
    class procedure QSortFloats(const A: PFloatArray; const Len: integer); static;
    class function StrIsInteger(const s: string): Boolean; static;
    class function StrIsLongWord(const s: string): Boolean; static;
    class function StrIsFloat(const s: string): Boolean; static;
    class function SaveStreamToFile(const s: TDStream; const AFileName: string): boolean; static;
    class function ibetween(const x: integer; const x1, x2: integer): integer; static;
    class function RightStr(const s: string; const l: integer): string; static;
    class function fixpathname(const s: string): string; static;
    class function wordstolist(const inp: string; const splitters: charset_t): TDStringList; static;
    class function RemoveQuotesFromString(const s: string): string; static;
    class function isdigit(const c: char): boolean; static;
    class function readablestring(const AText: AnsiString): string; static;
    class function CharPos(const ch: Char; const s: string): integer; static;
    class function IsZeroes(const p: Pointer; const size: integer): boolean; static;
    class procedure FillDWord(const dest: Pointer; Count: Integer; Value: LongWord); register; static;
    class function Pos1(const subs, s: string): boolean; static;
    class function Max3I(const x1, x2, x3: Integer): Integer; static;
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

procedure sprintf(var s: string; const Fmt: string; const Args: array of const);
begin
  TDelphiRoutines.sprintf(s, Fmt, Args);
end;

function sfmt(const Fmt: string; const Args: array of const): string;
begin
  Result := TDelphiRoutines.sfmt(Fmt, Args);
end;

procedure printf(const str: string);
begin
  TDelphiRoutines.printf(str);
end;

procedure printf(const Fmt: string; const Args: array of const);
begin
  TDelphiRoutines.printf(Fmt, Args);
end;

function itoa(i: integer): string;
begin
  Result := TDelphiRoutines.itoa(i);
end;

function uitoa(l: LongWord): string;
begin
  Result := TDelphiRoutines.uitoa(l);
end;

function ftoa(f: single): string;
begin
  Result := TDelphiRoutines.ftoa(f);
end;

function atoi(const s: string): integer;
begin
  Result := TDelphiRoutines.atoi(s);
end;

function atoi(const s: string; const default: integer): integer;
begin
  Result := TDelphiRoutines.atoi(s, default);
end;

function atoui(const s: string): LongWord;
begin
  Result := TDelphiRoutines.atoui(s);
end;

function atoui(const s: string; const default: LongWord): LongWord;
begin
  Result := TDelphiRoutines.atoui(s, default);
end;

function atof(const s: string): single;
begin
  Result := TDelphiRoutines.atof(s);
end;

function atof(const s: string; const default: single): single;
begin
  Result := TDelphiRoutines.atof(s, default);
end;

function memmove(const destination, source: pointer; count: integer): pointer;
begin
  Result := TDelphiRoutines.memmove(destination, source, count);
end;

procedure memcpy(const dest0: pointer; const src0: pointer; count0: integer);
begin
  TDelphiRoutines.memcpy(dest0, src0, count0);
end;

function memset(const dest0: pointer; const val: integer; const count0: integer): pointer;
begin
  Result := TDelphiRoutines.memset(dest0, val, count0);
end;

function memsetsi(const dest0: pointer; const val: smallint; count0: integer): pointer;
begin
  Result := TDelphiRoutines.memsetsi(dest0, val, count0);
end;

function memseti(const dest0: pointer; const val: integer; const count0: integer): pointer;
begin
  Result := TDelphiRoutines.memseti(dest0, val, count0);
end;

function malloc(const size: integer): Pointer;
begin
  Result := TDelphiRoutines.malloc(size);
end;

function mallocA(var Size: integer; const Align: integer; var original: pointer): pointer;
begin
  Result := TDelphiRoutines.mallocA(Size, Align, original);
end;

function mallocz(const size: integer): Pointer;
begin
  Result := TDelphiRoutines.mallocz(size);
end;

procedure realloc(var p: pointer; const oldsize, newsize: integer);
begin
  TDelphiRoutines.realloc(p, oldsize, newsize);
end;

procedure memfree(var p: pointer; const size: integer);
begin
  TDelphiRoutines.memfree(p, size);
end;

function IntToStrZfill(const z: integer; const x: integer): string;
begin
  Result := TDelphiRoutines.IntToStrZfill(z, x);
end;

function intval(const b: boolean): integer;
begin
  Result := TDelphiRoutines.intval(b);
end;

function decide(const condition: boolean; const iftrue: integer; const iffalse: integer): integer;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: boolean; const iftrue: boolean; const iffalse: boolean): boolean;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: boolean; const iftrue: string; const iffalse: string): string;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: boolean; const iftrue: pointer; const iffalse: pointer): pointer;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: integer; const iftrue: integer; const iffalse: integer): integer;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: integer; const iftrue: boolean; const iffalse: boolean): boolean;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: integer; const iftrue: string; const iffalse: string): string;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function decide(const condition: integer; const iftrue: pointer; const iffalse: pointer): pointer;
begin
  Result := TDelphiRoutines.decide(condition, iftrue, iffalse);
end;

function incp(var p: pointer; const size: integer): pointer;
begin
  Result := TDelphiRoutines.incp(p, size);
end;

function pDiff(const p1, p2: pointer; const size: integer): integer;
begin
  Result := TDelphiRoutines.pDiff(p1, p2, size);
end;

function getenv(const env: string): string;
begin
  Result := TDelphiRoutines.getenv(env);
end;

function fexists(const filename: string): boolean;
begin
  Result := TDelphiRoutines.fexists(filename);
end;

function direxists(const dirname: string): boolean;
begin
  Result := TDelphiRoutines.direxists(dirname);
end;

function fexpand(const filename: string): string;
begin
  Result := TDelphiRoutines.fexpand(filename);
end;

function fpath(const filename: string): string;
begin
  Result := TDelphiRoutines.fpath(filename);
end;

procedure fdelete(const filename: string);
begin
  TDelphiRoutines.fdelete(filename);
end;

procedure frename(const src, dest: string);
begin
  TDelphiRoutines.frename(src, dest);
end;

function fext(const filename: string): string;
begin
  Result := TDelphiRoutines.fext(filename);
end;

function fname(const filename: string): string;
begin
  Result := TDelphiRoutines.fname(filename);
end;

function findfile(const mask: string): string;
begin
  Result := TDelphiRoutines.findfile(mask);
end;

function findfiles(const mask: string): TDStringList;
begin
  Result := TDelphiRoutines.findfiles(mask);
end;

procedure fprintf(var f: file; const str: string);
begin
  TDelphiRoutines.fprintf(f, str);
end;

procedure fprintf(var f: file; const Fmt: string; const Args: array of const);
begin
  TDelphiRoutines.fprintf(f, Fmt, Args);
end;

procedure fprintf(const f: TFile; const str: string);
begin
  TDelphiRoutines.fprintf(f, str);
end;

procedure fprintf(const f: TFile; const Fmt: string; const Args: array of const);
begin
  TDelphiRoutines.fprintf(f, Fmt, Args);
end;

function tan(const x: extended): extended;
begin
  Result := TDelphiRoutines.tan(x);
end;

function strupper(const S: string): string;
begin
  Result := TDelphiRoutines.strupper(S);
end;

procedure strupperproc(var S: string);
begin
  TDelphiRoutines.strupperproc(S);
end;

function strlower(const S: string): string;
begin
  Result := TDelphiRoutines.strlower(S);
end;

function toupper(ch: Char): Char;
begin
  Result := TDelphiRoutines.toupper(ch);
end;

function toupper(ch: AnsiChar): AnsiChar;
begin
  Result := TDelphiRoutines.toupper(ch);
end;

function tolower(ch: Char): Char;
begin
  Result := TDelphiRoutines.tolower(ch);
end;

function tolower(ch: AnsiChar): AnsiChar;
begin
  Result := TDelphiRoutines.tolower(ch);
end;

function strremovespaces(const s: string): string;
begin
  Result := TDelphiRoutines.strremovespaces(s);
end;

function _SHL(const x: integer; const bits: integer): integer;
begin
  Result := TDelphiRoutines._SHL(x, bits);
end;

function _SHLW(const x: LongWord; const bits: LongWord): LongWord;
begin
  Result := TDelphiRoutines._SHLW(x, bits);
end;

function _SHR(const x: integer; const bits: integer): integer;
begin
  Result := TDelphiRoutines._SHR(x, bits);
end;

function _SHR1(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR1(x);
end;

function _SHR2(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR2(x);
end;

function _SHR3(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR3(x);
end;

function _SHR4(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR4(x);
end;

function _SHR7(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR7(x);
end;

function _SHR8(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR8(x);
end;

function _SHR14(const x: integer): integer;
begin
  Result := TDelphiRoutines._SHR14(x);
end;

function _SHRW(const x: LongWord; const bits: LongWord): LongWord;
begin
  Result := TDelphiRoutines._SHRW(x, bits);
end;

function StringVal(const Str: PChar): string;
begin
  Result := TDelphiRoutines.StringVal(Str);
end;

function StringVal(const Str: PAnsiChar): string;
begin
  Result := TDelphiRoutines.StringVal(Str);
end;

procedure ZeroMemory(const dest0: pointer; const count0: integer);
begin
  TDelphiRoutines.ZeroMemory(dest0, count0);
end;

function fopen(var f: file; const FileName: string; const mode: integer): boolean;
begin
  Result := TDelphiRoutines.fopen(f, FileName, mode);
end;

function fsize(const FileName: string): integer;
begin
  Result := TDelphiRoutines.fsize(FileName);
end;

function fshortname(const FileName: string): string;
begin
  Result := TDelphiRoutines.fshortname(FileName);
end;

function strtrim(const S: string): string;
begin
  Result := TDelphiRoutines.strtrim(S);
end;

procedure splitstring(const inp: string; var out1, out2: string; const splitter: string);
begin
  TDelphiRoutines.splitstring(inp, out1, out2, splitter);
end;

procedure splitstring(const inp: string; var out1, out2: string; const splitters: charset_t);
begin
  TDelphiRoutines.splitstring(inp, out1, out2, splitters);
end;

procedure trimproc(var s: string);
begin
  TDelphiRoutines.trimproc(s);
end;

procedure trimprocU(var s: string);
begin
  TDelphiRoutines.trimprocU(s);
end;

procedure splitstring_ch(const inp: string; var out1, out2: string; const splitter: char);
begin
  TDelphiRoutines.splitstring_ch(inp, out1, out2, splitter);
end;

function firstword(const inp: string; const splitter: string): string;
begin
  Result := TDelphiRoutines.firstword(inp, splitter);
end;

function firstword_ch(const inp: string; const splitter: char): string;
begin
  Result := TDelphiRoutines.firstword_ch(inp, splitter);
end;

function firstword(const inp: string; const splitters: charset_t): string;
begin
  Result := TDelphiRoutines.firstword(inp, splitters);
end;

function parsefirstword(const inp: string): string;
begin
  Result := TDelphiRoutines.parsefirstword(inp);
end;

function secondword(const inp: string; const splitter: string): string;
begin
  Result := TDelphiRoutines.secondword(inp, splitter);
end;

function secondword(const inp: string; const splitters: charset_t): string;
begin
  Result := TDelphiRoutines.secondword(inp, splitters);
end;

function lastword(const inp: string; const splitter: string): string;
begin
  Result := TDelphiRoutines.lastword(inp, splitter);
end;

function lastword(const inp: string; const splitters: charset_t): string;
begin
  Result := TDelphiRoutines.lastword(inp, splitters);
end;

procedure FreeAndNil(var Obj);
begin
  TDelphiRoutines.FreeAndNil(Obj);
end;

function StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
begin
  Result := TDelphiRoutines.StrLCopy(Dest, Source, MaxLen);
end;

function fabs(const f: float): float;
begin
  Result := TDelphiRoutines.fabs(f);
end;

procedure MakeDir(const dir: string);
begin
  TDelphiRoutines.MakeDir(dir);
end;

function PascalText(src: PChar): string;
begin
  Result := TDelphiRoutines.PascalText(src);
end;

function PascalText(src: PChar; const maxsize: integer): string;
begin
  Result := TDelphiRoutines.PascalText(src, maxsize);
end;

function PascalText(src: PAnsiChar): string;
begin
  Result := TDelphiRoutines.PascalText(src);
end;

function PascalText(src: PAnsiChar; const maxsize: integer): string;
begin
  Result := TDelphiRoutines.PascalText(src, maxsize);
end;

procedure CopyFile(const sname, dname: string);
begin
  TDelphiRoutines.CopyFile(sname, dname);
end;

procedure CopyFile2(const FromN, ToN: string);
begin
  TDelphiRoutines.CopyFile2(FromN, ToN);
end;

function IsIntegerInRange(const test, f1, f2: integer): boolean;
begin
  Result := TDelphiRoutines.IsIntegerInRange(test, f1, f2);
end;

function IsLongWordInRange(const test, f1, f2: LongWord): boolean;
begin
  Result := TDelphiRoutines.IsLongWordInRange(test, f1, f2);
end;

function IsFloatInRange(const test, f1, f2: float): boolean;
begin
  Result := TDelphiRoutines.IsFloatInRange(test, f1, f2);
end;

function IsDoubleInRange(const test, f1, f2: double): boolean;
begin
  Result := TDelphiRoutines.IsDoubleInRange(test, f1, f2);
end;

function IsExtendedInRange(const test, f1, f2: Extended): boolean;
begin
  Result := TDelphiRoutines.IsExtendedInRange(test, f1, f2);
end;

function GetIntegerInRange(const val, f1, f2: integer): integer;
begin
  Result := TDelphiRoutines.GetIntegerInRange(val, f1, f2);
end;

function GetInt64InRange(const val, f1, f2: int64): integer;
begin
  Result := TDelphiRoutines.GetInt64InRange(val, f1, f2);
end;

function GetAllocMemSize: integer;
begin
  Result := TDelphiRoutines.GetAllocMemSize;
end;

function MkDir(const d: string): boolean;
begin
  Result := TDelphiRoutines.MkDir(d);
end;

function MinI(const a, b: integer): integer;
begin
  Result := TDelphiRoutines.MinI(a, b);
end;

function MaxI(const a, b: integer): integer;
begin
  Result := TDelphiRoutines.MaxI(a, b);
end;

function NowTime: TDateTime;
begin
  Result := TDelphiRoutines.NowTime;
end;

function formatDateTimeAsString(const Format: string; DateTime: TDateTime): string;
begin
  Result := TDelphiRoutines.formatDateTimeAsString(Format, DateTime);
end;

procedure QSortIntegers(const A: PIntegerArray; const Len: integer);
begin
  TDelphiRoutines.QSortIntegers(A, Len);
end;

procedure QSortFloats(const A: PFloatArray; const Len: integer);
begin
  TDelphiRoutines.QSortFloats(A, Len);
end;

function StrIsInteger(const s: string): Boolean;
begin
  Result := TDelphiRoutines.StrIsInteger(s);
end;

function StrIsLongWord(const s: string): Boolean;
begin
  Result := TDelphiRoutines.StrIsLongWord(s);
end;

function StrIsFloat(const s: string): Boolean;
begin
  Result := TDelphiRoutines.StrIsFloat(s);
end;

function SaveStreamToFile(const s: TDStream; const AFileName: string): boolean;
begin
  Result := TDelphiRoutines.SaveStreamToFile(s, AFileName);
end;

function ibetween(const x: integer; const x1, x2: integer): integer;
begin
  Result := TDelphiRoutines.ibetween(x, x1, x2);
end;

function RightStr(const s: string; const l: integer): string;
begin
  Result := TDelphiRoutines.RightStr(s, l);
end;

function fixpathname(const s: string): string;
begin
  Result := TDelphiRoutines.fixpathname(s);
end;

function wordstolist(const inp: string; const splitters: charset_t): TDStringList;
begin
  Result := TDelphiRoutines.wordstolist(inp, splitters);
end;

function RemoveQuotesFromString(const s: string): string;
begin
  Result := TDelphiRoutines.RemoveQuotesFromString(s);
end;

function isdigit(const c: char): boolean;
begin
  Result := TDelphiRoutines.isdigit(c);
end;

function readablestring(const AText: AnsiString): string;
begin
  Result := TDelphiRoutines.readablestring(AText);
end;

function CharPos(const ch: Char; const s: string): integer;
begin
  Result := TDelphiRoutines.CharPos(ch, s);
end;

function IsZeroes(const p: Pointer; const size: integer): boolean;
begin
  Result := TDelphiRoutines.IsZeroes(p, size);
end;

procedure FillDWord(const dest: Pointer; Count: Integer; Value: LongWord);
begin
  TDelphiRoutines.FillDWord(dest, Count, Value);
end;

function Pos1(const subs, s: string): boolean;
begin
  Result := TDelphiRoutines.Pos1(subs, s);
end;

function Max3I(const x1, x2, x3: Integer): Integer;
begin
  Result := TDelphiRoutines.Max3I(x1, x2, x3);
end;

//==============================================================================
//
// sprintf
//
//==============================================================================
class procedure TDelphiRoutines.sprintf(var s: string; const Fmt: string; const Args: array of const);
begin
  FmtStr(s, Fmt, Args);
end;

//==============================================================================
//
// sfmt
//
//==============================================================================
class function TDelphiRoutines.sfmt(const Fmt: string; const Args: array of const): string;
begin
  FmtStr(result, Fmt, Args);
end;

//==============================================================================
//
// printf
//
//==============================================================================
class procedure TDelphiRoutines.printf(const str: string);
begin
  if Assigned(outproc) then
    outproc(str)
  else if IsConsole then
    write(str);
end;

//==============================================================================
//
// printf
//
//==============================================================================
class procedure TDelphiRoutines.printf(const Fmt: string; const Args: array of const);
var
  s: string;
begin
  sprintf(s, Fmt, Args);
  printf(s);
end;

//==============================================================================
//
// fprintf
//
//==============================================================================
class procedure TDelphiRoutines.fprintf(var f: file; const str: string);
var
  a: AnsiString;
begin
  a := AnsiString(str); // files are written as 8 bit text
  if Length(a) = 0 then
    exit;
  {$I-}
  BlockWrite(f, (@a[1])^, Length(a));
  {$I+}
end;

//==============================================================================
//
// fprintf
//
//==============================================================================
class procedure TDelphiRoutines.fprintf(var f: file; const Fmt: string; const Args: array of const);
var
  s: string;
begin
  sprintf(s, Fmt, Args);
  fprintf(f, s);
end;

//==============================================================================
//
// fprintf
//
//==============================================================================
class procedure TDelphiRoutines.fprintf(const f: TFile; const str: string);
begin
  if f <> nil then
    fprintf(f.f, str);
end;

//==============================================================================
//
// fprintf
//
//==============================================================================
class procedure TDelphiRoutines.fprintf(const f: TFile; const Fmt: string; const Args: array of const);
begin
  if f <> nil then
    fprintf(f.f, Fmt, Args);
end;

//==============================================================================
//
// itoa
//
//==============================================================================
class function TDelphiRoutines.itoa(i: integer): string;
begin
  sprintf(result, '%d', [i]);
end;

//==============================================================================
//
// uitoa
//
//==============================================================================
class function TDelphiRoutines.uitoa(l: LongWord): string;
begin
  sprintf(result, '%u', [l]);
end;

//==============================================================================
//
// ftoa
//
//==============================================================================
class function TDelphiRoutines.ftoa(f: single): string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  result := FloatToStr(f);
end;

//==============================================================================
//
// atoi
//
//==============================================================================
class function TDelphiRoutines.atoi(const s: string): integer;
var
  code: integer;
  ret2: integer;
begin
  val(s, result, code);
  if code <> 0 then
  begin
    ret2 := 0;
    if Pos1('0x', s) then
      val('$' + Copy(s, 3, Length(s) - 2), ret2, code)
    else if Pos1('-0x', s) then
    begin
      val('$' + Copy(s, 4, Length(s) - 3), ret2, code);
      ret2 := -ret2;
    end
    else if CharPos('#', s) = 1 then
      val(Copy(s, 2, Length(s) - 1), ret2, code);
    if code = 0 then
      result := ret2
    else
      result := 0;
  end;
end;

//==============================================================================
//
// atoi
//
//==============================================================================
class function TDelphiRoutines.atoi(const s: string; const default: integer): integer;
var
  code: integer;
  ret2: integer;
begin
  val(s, result, code);
  if code <> 0 then
  begin
    ret2 := default;
    if Pos1('0x', s) then
      val('$' + Copy(s, 3, Length(s) - 2), ret2, code)
    else if Pos1('-0x', s) then
    begin
      val('$' + Copy(s, 4, Length(s) - 3), ret2, code);
      ret2 := -ret2;
    end
    else if CharPos('#', s) = 1 then
      val(Copy(s, 2, Length(s) - 1), ret2, code);
    if code = 0 then
      result := ret2
    else
      result := default;
  end;
end;

//==============================================================================
//
// atoui
//
//==============================================================================
class function TDelphiRoutines.atoui(const s: string): LongWord;
var
  code: integer;
  ret2: LongWord;
begin
  val(s, result, code);
  if code <> 0 then
  begin
    ret2 := 0;
    if Pos1('0x', s) then
      val('$' + Copy(s, 3, Length(s) - 2), ret2, code)
    else if CharPos('#', s) = 1 then
      val(Copy(s, 2, Length(s) - 1), ret2, code);
    if code = 0 then
      result := ret2
    else
      result := 0;
  end;
end;

//==============================================================================
//
// atoui
//
//==============================================================================
class function TDelphiRoutines.atoui(const s: string; const default: LongWord): LongWord;
var
  code: integer;
  ret2: LongWord;
begin
  val(s, result, code);
  if code <> 0 then
  begin
    ret2 := default;
    if Pos1('0x', s) then
      val('$' + Copy(s, 3, Length(s) - 2), ret2, code)
    else if CharPos('#', s) = 1 then
      val(Copy(s, 2, Length(s) - 1), ret2, code);
    if code = 0 then
      result := ret2
    else
      result := default;
  end;
end;

//==============================================================================
//
// atof
//
//==============================================================================
class function TDelphiRoutines.atof(const s: string): single;
var
  code: integer;
  i: integer;
  str: string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  val(s, result, code);
  if code <> 0 then
  begin
    str := s;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := FormatSettings.DecimalSeparator;
    val(str, result, code);
    if code = 0 then
      exit;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := '.';
    val(str, result, code);
    if code = 0 then
      exit;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := ',';
    val(str, result, code);
    if code = 0 then
      exit;
    result := 0.0;
  end;
end;

//==============================================================================
//
// atof
//
//==============================================================================
class function TDelphiRoutines.atof(const s: string; const default: single): single;
var
  code: integer;
  i: integer;
  str: string;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  val(s, result, code);
  if code <> 0 then
  begin
    str := s;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := FormatSettings.DecimalSeparator;
    val(str, result, code);
    if code = 0 then
      exit;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := '.';
    val(str, result, code);
    if code = 0 then
      exit;
    for i := 1 to Length(str) do
      if CharInSet(str[i], ['.', ',']) then
        str[i] := ',';
    val(str, result, code);
    if code = 0 then
      exit;
    result := default;
  end;
end;


//==============================================================================
//
// memmove
//
//==============================================================================
class function TDelphiRoutines.memmove(const destination, source: pointer; count: integer): pointer;
begin
  Move(source^, destination^, count);
  result := destination;
end;

//==============================================================================
//
// memcpy
//
//==============================================================================
class procedure TDelphiRoutines.memcpy(const dest0: pointer; const src0: pointer; count0: integer);
begin
  Move(src0^, dest0^, count0);
end;


//==============================================================================
//
// memset
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memset(const dest0: pointer; const val: integer; const count0: integer): pointer;
begin
  TMemoryFill.FillBytes(dest0, val, count0);
  result := dest0;
end;
{$ELSE}
class function TDelphiRoutines.memset(const dest0: pointer; const val: integer; const count0: integer): pointer;
{$IFNDEF FPC}
var
  data: union_8b;
  pdat: pointer;
  dest: PByte;
  count: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if mmxMachine = 0 then
  begin
{$ENDIF}
    FillChar(dest0^, count0, val);
    result := dest0;
{$IFNDEF FPC}
    exit;
  end;

  dest := PByte(dest0);
  count := count0;

  while (count > 0) and (NativeInt(dest) and 7 <> 0) do
  begin
    dest^ := val;
    inc(dest);
    dec(count);
  end;

  if count = 0 then
  begin
    result := dest0;
    exit;
  end;

  data.bytes[0] := val;
  data.bytes[1] := val;
  data.words[1] := data.words[0];
  data.dwords[1] := data.dwords[0];
  pdat := @data;

  if count >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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

    inc(dest, count and not 63);
    count := count and 63;
  end;

  if count >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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
    inc(dest, count and not 7);
    count := count and 7;
  end;

  while count > 0 do
  begin
    dest^ := val;
    inc(dest);
    dec(count);
  end;

  asm
    emms
  end;

  result := dest0;
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
//
// memsetsi
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memsetsi(const dest0: pointer; const val: smallint; count0: integer): pointer;
begin
  TMemoryFill.FillWords(dest0, val, count0);
  result := dest0;
end;
{$ELSE}
class function TDelphiRoutines.memsetsi(const dest0: pointer; const val: smallint; count0: integer): pointer;
{$IFNDEF FPC}
var
  data: union_8b;
  pdat: pointer;
  dest: PByte;
  count: integer;
  i: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if mmxMachine = 0 then
  begin
{$ENDIF}
    for i := 0 to count0 - 1 do
      PSmallIntArray(dest0)[i] := val;
    result := dest0;
{$IFNDEF FPC}
    exit;
  end;

  dest := PByte(dest0);
  count := count0 * 2;

  while (count > 0) and (NativeInt(dest) and 7 <> 0) do
  begin
    PSmallInt(dest)^ := val;
    inc(dest, 2);
    dec(count, 2);
  end;

  if count = 0 then
  begin
    result := dest0;
    exit;
  end;

  data.smallints[0] := val;
  data.smallints[1] := data.smallints[0];
  data.dwords[1] := data.dwords[0];
  pdat := @data;

  if count >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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

    inc(dest, count and not 63);
    count := count and 63;
  end;

  if count >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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
    inc(dest, count and not 7);
    count := count and 7;
  end;

  while count > 0 do
  begin
    PSmallInt(dest)^ := val;
    inc(dest, 2);
    dec(count, 2);
  end;

  asm
    emms
  end;

  result := dest0;
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
//
// memseti
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines.memseti(const dest0: pointer; const val: integer; const count0: integer): pointer;
begin
  TMemoryFill.FillDWords(dest0, count0, Cardinal(val));
  result := dest0;
end;
{$ELSE}
class function TDelphiRoutines.memseti(const dest0: pointer; const val: integer; const count0: integer): pointer;
var
  data: union_8b;
  pdat: pointer;
  dest: PByte;
  count: integer;
  i: integer;
begin
  dest := PByte(dest0);
  count := count0;

  if mmxMachine = 0 then
  begin
    for i := 0 to count - 1 do
      PIntegerArray(dest)[i] := val;
    result := dest;
    exit;
  end;

  if NativeInt(dest) and 7 <> 0 then
  begin
    for i := 0 to count - 1 do
      PIntegerArray(dest)[i] := val;
    result := dest;
    exit;
  end;

  if count <= 0 then
  begin
    result := dest0;
    exit;
  end;

  count := count * 4;

  data.dwords[0] := PInteger(@val)^;
  data.dwords[1] := PInteger(@val)^;
  pdat := @data;

  if count >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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

    inc(dest, count and not 63);
    count := count and 63;
  end;

  if count >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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
    inc(dest, count and not 7);
    count := count and 7;
  end;

  // the last 32 bit value was skipped when the count was odd (count > 4 instead of >= 4)
  while count >= 4 do
  begin
    PInteger(dest)^ := val;
    inc(dest, 4);
    dec(count, 4);
  end;

  asm
    emms
  end;

  result := dest0;
end;
{$ENDIF}

//==============================================================================
//
// malloc
//
//==============================================================================
class function TDelphiRoutines.malloc(const size: integer): Pointer;
begin
  if size = 0 then
    result := nil
  else
  begin
    GetMem(result, size);
    memoryusage := memoryusage + size;
  end;
end;

//==============================================================================
//
// mallocA
//
//==============================================================================
class function TDelphiRoutines.mallocA(var Size: integer; const Align: integer; var original: pointer): pointer;
begin
  Size := Size + Align;
  result := malloc(Size);
  original := result;
  if result <> nil then
    result := pointer(NativeInt(result) and (1 - Align) + Align);
end;

//==============================================================================
//
// mallocz
//
//==============================================================================
class function TDelphiRoutines.mallocz(const size: integer): Pointer;
begin
  result := malloc(size);
  if result <> nil then
    ZeroMemory(result, size);
end;

//==============================================================================
//
// realloc
//
//==============================================================================
class procedure TDelphiRoutines.realloc(var p: pointer; const oldsize, newsize: integer);
begin
  if newsize = 0 then
    memfree(p, oldsize)
  else if newsize <> oldsize then
  begin
    reallocmem(p, newsize);
    memoryusage := memoryusage - oldsize + newsize;
  end;
end;

//==============================================================================
//
// memfree
//
//==============================================================================
class procedure TDelphiRoutines.memfree(var p: pointer; const size: integer);
begin
  if p <> nil then
  begin
    FreeMem(p, size);
    p := nil;
    memoryusage := memoryusage - size;
  end;
end;

//==============================================================================
//
// IntToStrZfill
//
//==============================================================================
class function TDelphiRoutines.IntToStrZfill(const z: integer; const x: integer): string;
var
  i: integer;
  len: integer;
begin
  result := itoa(x);
  len := Length(result);
  for i := len + 1 to z do
    result := '0' + result;
end;

//==============================================================================
//
// intval
//
//==============================================================================
class function TDelphiRoutines.intval(const b: boolean): integer;
begin
  if b then
    result := 1
  else
    result := 0;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: boolean;
  const iftrue: integer; const iffalse: integer): integer;
begin
  if condition then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: boolean;
  const iftrue: boolean; const iffalse: boolean): boolean;
begin
  if condition then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: boolean;
  const iftrue: string; const iffalse: string): string;
begin
  if condition then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: boolean;
  const iftrue: pointer; const iffalse: pointer): pointer;
begin
  if condition then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: integer;
  const iftrue: integer; const iffalse: integer): integer;
begin
  if condition <> 0 then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: integer;
  const iftrue: boolean; const iffalse: boolean): boolean;
begin
  if condition <> 0 then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: integer;
  const iftrue: string; const iffalse: string): string;
begin
  if condition <> 0 then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// decide
//
//==============================================================================
class function TDelphiRoutines.decide(const condition: integer;
  const iftrue: pointer; const iffalse: pointer): pointer;
begin
  if condition <> 0 then
    result := iftrue
  else
    result := iffalse;
end;

//==============================================================================
//
// incp
//
//==============================================================================
class function TDelphiRoutines.incp(var p: pointer; const size: integer = 1): pointer;
begin
  result := Pointer(NativeInt(p) + size);
  p := result;
end;

//==============================================================================
//
// pDiff
//
//==============================================================================
class function TDelphiRoutines.pDiff(const p1, p2: pointer; const size: integer): integer;
begin
  result := (NativeInt(p1) - NativeInt(p2)) div size;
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
procedure TDMemoryStream.Resize(newsize: integer);
var
  newrealsize: integer;
begin
  if FSize <> newsize then
  begin
    if newsize = 0 then
      newrealsize := 0
    else if newsize < 64 then
      newrealsize := 64
    else
      newrealsize := newsize and not $FF + $100;
    if newrealsize <> FRealSize then
    begin
      TDelphiRoutines.realloc(FMemory, FRealSize, newrealsize);
      FRealSize := newrealsize;
    end;
    FSize := newsize;
    if FPosition > FSize then
      FPosition := FSize;
  end;
end;

//==============================================================================
//
// TDMemoryStream.Read
//
//==============================================================================
function TDMemoryStream.Read(var Buffer; Count: Longint): Longint;
begin
  if Count + FPosition > FSize then
    result := FSize - FPosition
  else
    result := Count;

  TDelphiRoutines.memcpy(@Buffer, pointer(NativeInt(FMemory) + FPosition), result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TDMemoryStream.Write
//
//==============================================================================
function TDMemoryStream.Write(const Buffer; Count: Longint): Longint;
begin
  if Count + FPosition > FSize then
    resize(Count + FPosition);
  TDelphiRoutines.memcpy(pointer(NativeInt(FMemory) + FPosition), @Buffer, Count);
  FPosition := FPosition + Count;
  result := Count;
end;

//==============================================================================
//
// TDMemoryStream.Seek
//
//==============================================================================
function TDMemoryStream.Seek(Offset: Longint; Origin: Word): Longint;
begin
  case Origin of
    sFromBeginning:
      result := Offset;
    sFromCurrent:
      result := FPosition + Offset;
    sFromEnd:
      result := FSize - Offset;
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
function TDMemoryStream.Size: Longint;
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
procedure TAttachableMemoryStream.Attach(const amemory: pointer; const asize: integer);
begin
  FMemory := amemory;
  FSize := asize;
  FPosition := 0;
end;

//==============================================================================
//
// TAttachableMemoryStream.Read
//
//==============================================================================
function TAttachableMemoryStream.Read(var Buffer; Count: Longint): Longint;
begin
  if Count + FPosition > FSize then
    result := FSize - FPosition
  else
    result := Count;

  TDelphiRoutines.memcpy(@Buffer, pointer(NativeInt(FMemory) + FPosition), result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TAttachableMemoryStream.Write
//
//==============================================================================
function TAttachableMemoryStream.Write(const Buffer; Count: Longint): Longint;
begin
  if Count + FPosition > FSize then
    result := FSize - FPosition
  else
    result := Count;

  if result <= 0 then
    Exit;

  TDelphiRoutines.memcpy(pointer(NativeInt(FMemory) + FPosition), @Buffer, result);
  FPosition := FPosition + result;
end;

//==============================================================================
//
// TAttachableMemoryStream.Seek
//
//==============================================================================
function TAttachableMemoryStream.Seek(Offset: Longint; Origin: Word): Longint;
begin
  case Origin of
    sFromBeginning:
      result := Offset;
    sFromCurrent:
      result := FPosition + Offset;
    sFromEnd:
      result := FSize - Offset;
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
function TAttachableMemoryStream.Size: Longint;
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
constructor TFile.Create(const FileName: string; const mode: integer);
begin
  Inherited Create;
  OnBeginBusy := nil;
  OnEndBusy := nil;

  TDelphiRoutines.fopen(f, FileName, mode);
end;

//==============================================================================
//
// TFile.Destroy
//
//==============================================================================
destructor TFile.Destroy;
begin
  close(f);
  Inherited;
end;

//==============================================================================
//
// TFile.Read
//
//==============================================================================
function TFile.Read(var Buffer; Count: Longint): Longint;
begin
  if Assigned(OnBeginBusy) then OnBeginBusy;

  {$I-}
  BlockRead(f, Buffer, Count, result);
  {$I+}
  FIOResult := IOResult;

  if Assigned(OnEndBusy) then OnEndBusy;
end;

//==============================================================================
//
// TFile.Write
//
//==============================================================================
function TFile.Write(const Buffer; Count: Longint): Longint;
begin
  if Assigned(OnBeginBusy) then OnBeginBusy;

  {$I-}
  BlockWrite(f, Buffer, Count, result);
  {$I+}
  FIOResult := IOResult;

  if Assigned(OnEndBusy) then OnEndBusy;
end;

//==============================================================================
//
// TFile.Seek
//
//==============================================================================
function TFile.Seek(Offset: Longint; Origin: Word): Longint;
begin
  case Origin of
    sFromBeginning:
      result := Offset;
    sFromCurrent:
      result := FilePos(f) + Offset;
    sFromEnd:
      result := FileSize(f) - Offset;
  else
    result := 0;
  end;
  {$I-}
  system.Seek(f, result);
  {$I+}
  FIOResult := IOResult;
end;

//==============================================================================
//
// TFile.Size
//
//==============================================================================
function TFile.Size: Longint;
begin
  {$I-}
  result := FileSize(f);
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
  result := FilePos(f);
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
constructor TCachedFile.Create(const FileName: string; mode: word; ABufSize: integer = $FFFF);
begin
  fInitialized := false;
  Inherited Create(FileName, mode);
  if ABufSize > Size then
    fBufSize := Size
  else
    fBufSize := ABufSize;
  fBuffer := TDelphiRoutines.malloc(fBufSize);
  fPosition := 0;
  ResetBuffer;
  fSize := Inherited Size;
  fInitialized := true;
end;

//==============================================================================
//
// TCachedFile.ResetBuffer
//
//==============================================================================
procedure TCachedFile.ResetBuffer;
begin
  fBufferStart := -1;
  fBufferEnd := -1;
end;

//==============================================================================
//
// TCachedFile.Destroy
//
//==============================================================================
destructor TCachedFile.Destroy;
begin
  TDelphiRoutines.memfree(fBuffer, fBufSize);
  Inherited;
end;

//==============================================================================
//
// TCachedFile.Read
//
//==============================================================================
function TCachedFile.Read(var Buffer; Count: Longint): Longint;
var
  src: System.PByte;
  x: Longint;
begin
// Buffer hit
  if (fPosition >= fBufferStart) and (fPosition + Count <= fBufferEnd) then
  begin
    src := System.PByte(fBuffer) + (fPosition - fBufferStart);
    Move(src^, Buffer, Count);
    fPosition := fPosition + Count;
    result := Count;
  end
// Non Buffer hit, cache buffer
  else if Count <= fBufSize then
  begin
    fPosition := Inherited Seek(fPosition, sFromBeginning);
    x := Inherited Read(fBuffer^, fBufSize);
    if x < Count then
      result := x
    else
      result := Count;
    Move(fBuffer^, Buffer, Count);
    fBufferStart := fPosition;
    fBufferEnd := fPosition + x;
    fPosition := fPosition + result;
  end
// Keep old buffer
  else
  begin
    fPosition := Inherited Seek(fPosition, sFromBeginning);
    result := Inherited Read(Buffer, Count);
    fPosition := fPosition + result;
  end;
end;

//==============================================================================
//
// TCachedFile.Write
//
//==============================================================================
function TCachedFile.Write(const Buffer; Count: Longint): Longint;
begin
  fPosition := Inherited Seek(fPosition, sFromBeginning);
  result := Inherited Write(Buffer, Count);
  fPosition := fPosition + result;
  if fSize < fPosition then
    fSize := fPosition;
end;

//==============================================================================
//
// TCachedFile.Seek
//
//==============================================================================
function TCachedFile.Seek(Offset: Longint; Origin: Word): Longint;
begin
  if fInitialized then
  begin
    case Origin of
      sFromBeginning: fPosition := Offset;
      sFromCurrent: inc(fPosition, Offset);
      sFromEnd: fPosition := fSize - Offset;
    end;
    result := fPosition;
  end
  else
    result := Inherited Seek(Offset, Origin);
end;

//==============================================================================
//
// TCachedFile.SetSize
//
//==============================================================================
procedure TCachedFile.SetSize(NewSize: Longint);
begin
  Inherited;
  fSize := NewSize;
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
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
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
function TDByteList.Get(Index: Integer): byte;
begin
  if (Index < 0) or (Index >= fNumItems) then
    result := 0
  else
    result := fList[Index];
end;

//==============================================================================
//
// TDByteList.Put
//
//==============================================================================
procedure TDByteList.Put(Index: Integer; const value: byte);
begin
  fList[Index] := value;
end;

//==============================================================================
//
// TDByteList.Add
//
//==============================================================================
function TDByteList.Add(const value: byte): integer;
var
  newrealitems: integer;
begin
  if fNumItems >= fRealNumItems then
  begin
    if fRealNumItems < 8 then
      newrealitems := 8
    else if fRealNumItems < 32 then
      newrealitems := 32
    else if fRealNumItems < 128 then
      newrealitems := fRealNumItems + 32
    else
      newrealitems := fRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(byte), newrealitems * SizeOf(byte));
    fRealNumItems := newrealitems;
  end;
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// TDByteList.Delete
//
//==============================================================================
function TDByteList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// TDByteList.IndexOf
//
//==============================================================================
function TDByteList.IndexOf(const value: byte): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if fList[i] = value then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(byte), 0);
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
end;

//==============================================================================
//
// TDByteList.FastClear
//
//==============================================================================
procedure TDByteList.FastClear;
begin
  fNumItems := 0;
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
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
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
function TDNumberList.Get(Index: Integer): integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
    result := 0
  else
    result := fList[Index];
end;

//==============================================================================
//
// TDNumberList.Put
//
//==============================================================================
procedure TDNumberList.Put(Index: Integer; const value: integer);
begin
  fList[Index] := value;
end;

//==============================================================================
//
// TDNumberList.Add
//
//==============================================================================
function TDNumberList.Add(const value: integer): integer;
var
  newrealitems: integer;
begin
  if fNumItems >= fRealNumItems then
  begin
    if fRealNumItems < 8 then
      newrealitems := 8
    else if fRealNumItems < 32 then
      newrealitems := 32
    else if fRealNumItems < 128 then
      newrealitems := fRealNumItems + 32
    else
      newrealitems := fRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(integer), newrealitems * SizeOf(integer));
    fRealNumItems := newrealitems;
  end;
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// TDNumberList.Add
//
//==============================================================================
procedure TDNumberList.Add(const nlist: TDNumberList);
var
  i: integer;
begin
  for i := 0 to nlist.Count - 1 do
    Add(nlist[i]);
end;

//==============================================================================
//
// TDNumberList.Delete
//
//==============================================================================
function TDNumberList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// TDNumberList.IndexOf
//
//==============================================================================
function TDNumberList.IndexOf(const value: integer): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if fList[i] = value then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(integer), 0);
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
end;

//==============================================================================
//
// TDNumberList.FastClear
//
//==============================================================================
procedure TDNumberList.FastClear;
begin
  fNumItems := 0;
end;

//==============================================================================
//
// TDNumberList.Sort
//
//==============================================================================
procedure TDNumberList.Sort;
begin
  TDelphiRoutines.QSortIntegers(fList, fNumItems);
end;

//==============================================================================
//
// TDNumberList.Sum
//
//==============================================================================
function TDNumberList.Sum: integer;
var
  i: integer;
begin
  result := 0;
  for i := 0 to fNumItems - 1 do
    result := result + fList[i];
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
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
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
function T2DNumberList.Get(Index: Integer): twointeger_t;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result.num1 := 0;
    result.num2 := 0;
  end
  else
    result := fList[Index];
end;

//==============================================================================
//
// T2DNumberList.Put
//
//==============================================================================
procedure T2DNumberList.Put(Index: Integer; const value: twointeger_t);
begin
  fList[Index] := value;
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
function T2DNumberList.Add(const value1, value2: integer): integer;
var
  newrealitems: integer;
  value: twointeger_t;
begin
  if fNumItems >= fRealNumItems then
  begin
    if fRealNumItems < 4 then
      newrealitems := 4
    else if fRealNumItems < 8 then
      newrealitems := 8
    else if fRealNumItems < 32 then
      newrealitems := 32
    else if fRealNumItems < 128 then
      newrealitems := fRealNumItems + 32
    else
      newrealitems := fRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(twointeger_t), newrealitems * SizeOf(twointeger_t));
    fRealNumItems := newrealitems;
  end;
  value.num1 := value1;
  value.num2 := value2;
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
function T2DNumberList.Add(const value: twointeger_t): integer;
begin
  result := Add(value.num1, value.num2);
end;

//==============================================================================
//
// T2DNumberList.Add
//
//==============================================================================
procedure T2DNumberList.Add(const nlist: T2DNumberList);
var
  i: integer;
begin
  for i := 0 to nlist.Count - 1 do
    Add(nlist[i]);
end;

//==============================================================================
//
// T2DNumberList.Delete
//
//==============================================================================
function T2DNumberList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// T2DNumberList.IndexOf
//
//==============================================================================
function T2DNumberList.IndexOf(const value1, value2: integer): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if (fList[i].num1 = value1) and (fList[i].num2 = value2) then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(twointeger_t), 0);
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
end;

//==============================================================================
//
// T2DNumberList.FastClear
//
//==============================================================================
procedure T2DNumberList.FastClear;
begin
  fNumItems := 0;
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
  fLimit := MAXINT;
end;

//==============================================================================
//
// TDLimitNumberList.CreateLimited
//
//==============================================================================
constructor TDLimitNumberList.CreateLimited(const v: Integer);
begin
  inherited Create;
  if v > 0 then // ?
    fLimit := v;
end;

//==============================================================================
//
// TDLimitNumberList.Add
//
//==============================================================================
function TDLimitNumberList.Add(const value: integer): integer;
var
  i: integer;
begin
  if Count >= fLimit then
  begin
    for i := 1 to Count - 1 do
      Numbers[i - 1] := Numbers[i];
    Numbers[Count - 1] := value;
    Result := Count - 1;
  end
  else
    Result := inherited Add(value);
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
  fList := nil;
  fNumItems := 0;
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
function TDFloatList.Get(Index: Integer): float;
begin
  if (Index < 0) or (Index >= fNumItems) then
    result := 0
  else
    result := fList[Index];
end;

//==============================================================================
//
// TDFloatList.Put
//
//==============================================================================
procedure TDFloatList.Put(Index: Integer; const value: float);
begin
  fList[Index] := value;
end;

//==============================================================================
//
// TDFloatList.Add
//
//==============================================================================
function TDFloatList.Add(const value: float): integer;
begin
  TDelphiRoutines.realloc(pointer(fList), fNumItems * SizeOf(float), (fNumItems + 1) * SizeOf(float));
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// TDFloatList.Add
//
//==============================================================================
procedure TDFloatList.Add(const nlist: TDFloatList);
var
  i: integer;
begin
  for i := 0 to nlist.Count - 1 do
    Add(nlist[i]);
end;

//==============================================================================
//
// TDFloatList.Delete
//
//==============================================================================
function TDFloatList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  TDelphiRoutines.realloc(pointer(fList), fNumItems * SizeOf(float), (fNumItems - 1) * SizeOf(float));
  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// TDFloatList.IndexOf
//
//==============================================================================
function TDFloatList.IndexOf(const value: float): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if fList[i] = value then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fNumItems * SizeOf(float), 0);
  fList := nil;
  fNumItems := 0;
end;

//==============================================================================
//
// TDFloatList.Sort
//
//==============================================================================
procedure TDFloatList.Sort;
begin
  TDelphiRoutines.QSortFloats(fList, fNumItems);
end;

//==============================================================================
//
// TDFloatList.Sum
//
//==============================================================================
function TDFloatList.Sum: float;
var
  i: integer;
begin
  result := 0.0;
  for i := 0 to fNumItems - 1 do
    result := result + fList[i];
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
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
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
function TDPointerList.Get(Index: Integer): pointer;
begin
  if (Index < 0) or (Index >= fNumItems) then
    result := nil
  else
    result := fList[Index];
end;

//==============================================================================
//
// TDPointerList.Put
//
//==============================================================================
procedure TDPointerList.Put(Index: Integer; const value: pointer);
begin
  fList[Index] := value;
end;

//==============================================================================
//
// TDPointerList.Add
//
//==============================================================================
function TDPointerList.Add(const value: pointer): integer;
var
  newrealitems: integer;
begin
  if fNumItems >= fRealNumItems then
  begin
    if fRealNumItems < 8 then
      newrealitems := 8
    else if fRealNumItems < 32 then
      newrealitems := 32
    else if fRealNumItems < 128 then
      newrealitems := fRealNumItems + 32
    else
      newrealitems := fRealNumItems + 64;
    TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(pointer), newrealitems * SizeOf(pointer));
    fRealNumItems := newrealitems;
  end;
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// TDPointerList.Add
//
//==============================================================================
procedure TDPointerList.Add(const nlist: TDPointerList);
var
  i: integer;
begin
  for i := 0 to nlist.Count - 1 do
    Add(nlist[i]);
end;

//==============================================================================
//
// TDPointerList.Delete
//
//==============================================================================
function TDPointerList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// TDPointerList.IndexOf
//
//==============================================================================
function TDPointerList.IndexOf(const value: pointer): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if fList[i] = value then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fRealNumItems * SizeOf(pointer), 0);
  fList := nil;
  fNumItems := 0;
  fRealNumItems := 0;
end;

//==============================================================================
//
// TDPointerList.FastClear
//
//==============================================================================
procedure TDPointerList.FastClear;
begin
  fNumItems := 0;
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
  TDelphiRoutines.memset(@fhash, SizeOf(fhash), 0);
  fsorted := True;
end;

//==============================================================================
//
// TDHashNumberList.Put
//
//==============================================================================
procedure TDHashNumberList.Put(Index: Integer; const value: integer);
begin
  Inherited Put(Index, value);
  if fsorted then
    if fnumitems > 1 then
      fsorted := fList[fNumItems - 1] >= fList[fNumItems - 2];
  fhash[value and (NLHASHSIZE - 1)] := Index;
end;

//==============================================================================
//
// TDHashNumberList.IndexOf
//
//==============================================================================
function TDHashNumberList.IndexOf(const value: integer): integer;
var
  idx: integer;
  l, h: integer;
begin
  idx := fhash[value and (NLHASHSIZE - 1)];
  if (idx >= 0) and (idx < fNumItems) then
    if fList[idx] = value then
    begin
      result := idx;
      exit;
    end;

  if fsorted then
  begin
    l := 0;
    h := fNumItems - 1;
    while l <= h do
    begin
      idx := (l + h) div 2;
      if fList[idx] > value then
      begin
        h := idx - 1;
      end
      else if fList[idx] < value then
      begin
        l := idx + 1;
      end
      else
      begin
        Result := idx;
        fhash[value and (NLHASHSIZE - 1)] := Result;
        Exit;
      end;
    end;
    Result := -1;
    Exit;
  end;

  result := Inherited IndexOf(value);
  if result >= 0 then
    fhash[value and (NLHASHSIZE - 1)] := result;
end;

//==============================================================================
//
// TDHashNumberList.Sort
//
//==============================================================================
procedure TDHashNumberList.Sort;
begin
  if not fsorted then
  begin
    Inherited Sort;
    fsorted := True;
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
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    fhash[fList[i] and (NLHASHSIZE - 1)] := i;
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
  fList := nil;
  fNumItems := 0;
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
function TDTextList.Get(Index: Integer): string;
begin
  if (Index < 0) or (Index >= fNumItems) then
    result := ''
  else
    result := string(fList[Index]);
end;

//==============================================================================
//
// TDTextList.Put
//
//==============================================================================
procedure TDTextList.Put(Index: Integer; const value: string);
begin
  fList[Index] := ShortString(value);
end;

//==============================================================================
//
// TDTextList.Add
//
//==============================================================================
function TDTextList.Add(const value: string): integer;
begin
  TDelphiRoutines.realloc(pointer(fList), fNumItems * 256, (fNumItems + 1) * 256);
  Put(fNumItems, value);
  result := fNumItems;
  inc(fNumItems);
end;

//==============================================================================
//
// TDTextList.Add
//
//==============================================================================
procedure TDTextList.Add(const nlist: TDTextList);
var
  i: integer;
begin
  for i := 0 to nlist.Count - 1 do
    Add(nlist[i]);
end;

//==============================================================================
//
// TDTextList.Delete
//
//==============================================================================
function TDTextList.Delete(const Index: integer): boolean;
var
  i: integer;
begin
  if (Index < 0) or (Index >= fNumItems) then
  begin
    result := false;
    exit;
  end;

  for i := Index + 1 to fNumItems - 1 do
    fList[i - 1] := fList[i];

  TDelphiRoutines.realloc(pointer(fList), fNumItems * 256, (fNumItems - 1) * 256);
  dec(fNumItems);

  result := true;
end;

//==============================================================================
//
// TDTextList.IndexOf
//
//==============================================================================
function TDTextList.IndexOf(const value: string): integer;
var
  i: integer;
begin
  for i := 0 to fNumItems - 1 do
    if string(fList[i]) = value then
    begin
      result := i;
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
  TDelphiRoutines.realloc(pointer(fList), fNumItems * 256, 0);
  fList := nil;
  fNumItems := 0;
end;

//==============================================================================
// TDStrings.Add
//
////////////////////////////////////////////////////////////////////////////////
// TDStrings
//
//==============================================================================
function TDStrings.Add(const S: string): Integer;
begin
  result := GetCount;
  Insert(result, S);
end;

//==============================================================================
//
// TDStrings.Add
//
//==============================================================================
function TDStrings.Add(const Fmt: string; const Args: array of const): integer;
var
  str: string;
begin
  TDelphiRoutines.sprintf(str, Fmt, Args);
  result := Add(str);
end;

//==============================================================================
//
// TDStrings.AddObject
//
//==============================================================================
function TDStrings.AddObject(const S: string; AObject: TObject): Integer;
begin
  result := Add(S);
  PutObject(result, AObject);
end;

//==============================================================================
//
// TDStrings.Append
//
//==============================================================================
procedure TDStrings.Append(const S: string);
begin
  Add(S);
end;

//==============================================================================
//
// TDStrings.AddStrings
//
//==============================================================================
procedure TDStrings.AddStrings(Strings: TDStrings);
var
  I: Integer;
begin
  for I := 0 to Strings.Count - 1 do
    AddObject(Strings[I], Strings.Objects[I]);
end;

//==============================================================================
//
// TDStrings.Equals
//
//==============================================================================
function TDStrings.Equals(Strings: TDStrings): Boolean;
var
  I, iCount: Integer;
begin
  result := false;
  iCount := GetCount;
  if iCount <> Strings.GetCount then
    Exit;
  for I := 0 to iCount - 1 do
    if Get(I) <> Strings.Get(I) then
      Exit;
  result := true;
end;

//==============================================================================
//
// TDStrings.Exchange
//
//==============================================================================
procedure TDStrings.Exchange(Index1, Index2: Integer);
var
  TempObject: TObject;
  TempString: string;
begin
  TempString := Strings[Index1];
  TempObject := Objects[Index1];
  Strings[Index1] := Strings[Index2];
  Objects[Index1] := Objects[Index2];
  Strings[Index2] := TempString;
  Objects[Index2] := TempObject;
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
  S: string;
  P: PChar;
  I, iCount: Integer;
begin
  iCount := GetCount;
  if (iCount = 1) and (Get(0) = '') then
    result := '""'
  else
  begin
    result := '';
    for I := 0 to iCount - 1 do
    begin
      S := Get(I);
      P := PChar(S);
      while not (CharInSet(P^, [#0..' ','"',','])) do P := CharNext(P);
      if (P^ <> #0) then S := AnsiQuotedStr(S, '"');
      result := result + S + ',';
    end;
    System.Delete(result, Length(result), 1);
  end;
end;

//==============================================================================
//
// TDStrings.GetName
//
//==============================================================================
function TDStrings.GetName(Index: Integer): string;
var
  P: Integer;
begin
  result := Get(Index);
  P := TDelphiRoutines.CharPos('=', result);
  if P <> 0 then
    SetLength(result, P - 1)
  else
    SetLength(result, 0);
end;

//==============================================================================
//
// TDStrings.GetObject
//
//==============================================================================
function TDStrings.GetObject(Index: Integer): TObject;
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
  I, L, Size, iCount: Integer;
  P: PChar;
  S: string;
begin
  iCount := GetCount;
  Size := 0;
  for I := 0 to iCount - 1 do inc(Size, Length(Get(I)) + 2);
  SetString(result, nil, Size);
  P := Pointer(result);
  for I := 0 to iCount - 1 do
  begin
    S := Get(I);
    L := Length(S);
    if L <> 0 then
    begin
      System.Move(Pointer(S)^, P^, L * SizeOf(Char));
      inc(P, L);
    end;
    P^ := #13;
    inc(P);
    P^ := #10;
    inc(P);
  end;
end;

//==============================================================================
//
// TDStrings.GetValue
//
//==============================================================================
function TDStrings.GetValue(const Name: string): string;
var
  I: Integer;
begin
  I := IndexOfName(Name);
  if I >= 0 then
    result := Copy(Get(I), Length(Name) + 2, MaxInt) else
    result := '';
end;

//==============================================================================
//
// TDStrings.GetValueIdx
//
//==============================================================================
function TDStrings.GetValueIdx(const idx: integer): string;
var
  tmp: string;
begin
  TDelphiRoutines.splitstring_ch(Get(idx), tmp, result, '=');
end;

//==============================================================================
//
// TDStrings.IndexOf
//
//==============================================================================
function TDStrings.IndexOf(const S: string): Integer;
begin
  for result := 0 to GetCount - 1 do
    if AnsiCompareText(Get(result), S) = 0 then
      Exit;
  result := -1;
end;

//==============================================================================
//
// TDStrings.IndexOfName
//
//==============================================================================
function TDStrings.IndexOfName(const Name: string): Integer;
var
  s: string;
  check: string;
begin
  check := name + '=';
  for result := 0 to GetCount - 1 do
  begin
    s := Get(result);
    if TDelphiRoutines.Pos1(check, s) then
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
procedure TDStrings.InsertObject(Index: Integer; const S: string;
  AObject: TObject);
begin
  Insert(Index, S);
  PutObject(Index, AObject);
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
function TDStrings.LoadFromFile(const FileName: string): boolean;
var
  f: file;
  Size: Integer;
  S, S2: AnsiString; // file contents are 8 bit text
  p: integer;
begin
  if TDelphiRoutines.fopen(f, FileName, fOpenReadOnly) then
  begin
    {$I-}
    Size := FileSize(f);
    SetLength(S, Size);
    if Size > 0 then
      BlockRead(f, Pointer(S)^, Size);
    if Size > 1 then
      if S[1] = AnsiChar($FF) then
        if S[2] = AnsiChar($FE) then
        begin
          S2 := '';
          p := 3;
          while p < Size do
          begin
            S2 := S2 + S[p];
            inc(p, 2);
          end;
          S := S2;
        end;

    SetTextStr(string(S));
    close(f);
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
function TDStrings.LoadFromStream(const strm: TDStream): boolean;
var
  SizeA, SizeB: Integer;
  A, B: PByteArray;

  isUTF16: boolean;
begin
  {$I-}
  strm.Seek(0, sFromBeginning);
  SizeA := strm.Size;
  {$I+}
  if SizeA = 0 then
  begin
    Clear;
    result := IOresult = 0;
    Exit;
  end;
  {$I-}
  A := TDelphiRoutines.malloc(SizeA + 1);
  A[SizeA] := 0;
  strm.Read(A^, SizeA);
  isUTF16 := False;
  if SizeA > 1 then
    isUTF16 := (A[0] = $FF) and (A[1] = $FE);

  if isUTF16 then
  begin
    BufferUtf16ToAnsi(A, SizeA, B, SizeB);
    TDelphiRoutines.memfree(pointer(A), SizeA + 1);
    A := B;
    SizeA := SizeB;
  end;

  SetByteStr(A, SizeA);
  TDelphiRoutines.memfree(pointer(A), SizeA + 1);
  {$I+}
  result := IOresult = 0;
end;

//==============================================================================
//
// TDStrings.Move
//
//==============================================================================
procedure TDStrings.Move(CurIndex, NewIndex: Integer);
var
  TempObject: TObject;
  TempString: string;
begin
  if CurIndex <> NewIndex then
  begin
    TempString := Get(CurIndex);
    TempObject := GetObject(CurIndex);
    Delete(CurIndex);
    InsertObject(NewIndex, TempString, TempObject);
  end;
end;

//==============================================================================
//
// TDStrings.Put
//
//==============================================================================
procedure TDStrings.Put(Index: Integer; const S: string);
var
  TempObject: TObject;
begin
  TempObject := GetObject(Index);
  Delete(Index);
  InsertObject(Index, S, TempObject);
end;

//==============================================================================
//
// TDStrings.PutObject
//
//==============================================================================
procedure TDStrings.PutObject(Index: Integer; AObject: TObject);
begin
end;

//==============================================================================
//
// TDStrings.SaveToFile
//
//==============================================================================
function TDStrings.SaveToFile(const FileName: string): boolean;
var
  f: file;
  S: AnsiString; // files are written as 8 bit text
begin
  if TDelphiRoutines.fopen(f, FileName, fCreate) then
  begin
    {$I-}
    S := AnsiString(GetTextStr);
    if Length(S) > 0 then
      BlockWrite(f, Pointer(S)^, Length(S));
    close(f);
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
procedure TDStrings.SetCapacity(NewCapacity: Integer);
begin
  // do nothing - descendants may optionally implement this method
end;

//==============================================================================
//
// TDStrings.SetCommaText
//
//==============================================================================
procedure TDStrings.SetCommaText(const Value: string);
var
  P, P1: PChar;
  S: string;
begin
  Clear;
  P := PChar(Value);
  while CharInSet(P^, [#1..' ']) do P := CharNext(P);
  while P^ <> #0 do
  begin
    if P^ = '"' then
      S := AnsiExtractQuotedStr(P, '"')
    else
    begin
      P1 := P;
      while (P^ > ' ') and (P^ <> ',') do P := CharNext(P);
      SetString(S, P1, P - P1);
    end;
    Add(S);
    while CharInSet(P^, [#1..' ']) do P := CharNext(P);
    if P^ = ',' then
      repeat
        P := CharNext(P);
      until not (CharInSet(P^, [#1..' ']));
  end;
end;

//==============================================================================
//
// TDStrings.SetText
//
//==============================================================================
procedure TDStrings.SetText(Text: PChar);
begin
  SetTextStr(Text);
end;

//==============================================================================
//
// TDStrings.SetTextStr
//
//==============================================================================
procedure TDStrings.SetTextStr(const Value: string);
var
  P, Start: PChar;
  S: string;
begin
  Clear;
  P := Pointer(Value);
  if P <> nil then
    while P^ <> #0 do
    begin
      Start := P;
      while not (CharInSet(P^, [#0, #10, #13])) do inc(P);
      SetString(S, Start, P - Start);
      Add(S);
      if P^ = #13 then inc(P);
      if P^ = #10 then inc(P);
    end;
end;

//==============================================================================
//
// TDStrings.SetByteStr
//
//==============================================================================
procedure TDStrings.SetByteStr(const A: PByteArray; const Size: integer);
var
  P, Start: PAnsiChar;
  S: AnsiString;
begin
  Clear;
  P := PAnsiChar(@A[0]);
  if P <> nil then
    while (P^ <> #0) and (NativeUInt(P) <> NativeUInt(@A[Size])) do
    begin
      Start := P;
      while (not (P^ in [#0, #10, #13])) and (NativeUInt(P) <> NativeUInt(@A[Size])) do inc(P);
      SetString(S, Start, P - Start);
      Add(string(S));
      if P^ = #13 then inc(P);
      if P^ = #10 then inc(P);
    end;
end;

//==============================================================================
//
// TDStrings.SetValue
//
//==============================================================================
procedure TDStrings.SetValue(const Name, Value: string);
var
  I: Integer;
begin
  I := IndexOfName(Name);
  if Value <> '' then
  begin
    if I < 0 then I := Add('');
    Put(I, Name + '=' + Value);
  end
  else
  begin
    if I >= 0 then Delete(I);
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
function TDStringList.Add(const S: string): Integer;
begin
  result := FCount;
  InsertItem(result, S);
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
procedure TDStringList.Delete(Index: Integer);
begin
  if (Index >= 0) and (Index < FCount) then
  begin
    Finalize(FList[Index]);
    dec(FCount);
    if Index < FCount then
      System.Move(FList[Index + 1], FList[Index],
        (FCount - Index) * SizeOf(TStringItem));
  end;
end;

//==============================================================================
//
// TDStringList.Exchange
//
//==============================================================================
procedure TDStringList.Exchange(Index1, Index2: Integer);
begin
  if (Index1 < 0) or (Index1 >= FCount) then
    exit;
  if (Index2 < 0) or (Index2 >= FCount) then
    exit;
  ExchangeItems(Index1, Index2);
end;

//==============================================================================
//
// TDStringList.ExchangeItems
//
//==============================================================================
procedure TDStringList.ExchangeItems(Index1, Index2: Integer);
var
  Temp: Pointer;
  Item1, Item2: PStringItem;
begin
  Item1 := @FList[Index1];
  Item2 := @FList[Index2];
  Temp := Pointer(Item1.FString);
  Pointer(Item1.FString) := Pointer(Item2.FString);
  Pointer(Item2.FString) := Temp;
  Temp := Pointer(Item1.FObject);
  Pointer(Item1.FObject) := Pointer(Item2.FObject);
  Pointer(Item2.FObject) := Temp;
end;

//==============================================================================
//
// TDStringList.Get
//
//==============================================================================
function TDStringList.Get(Index: Integer): string;
begin
  if (Index >= 0) and (Index < FCount) then
    result := FList[Index].FString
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
function TDStringList.GetObject(Index: Integer): TObject;
begin
  if (Index >= 0) and (Index < FCount) then
    result := FList[Index].FObject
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
  Delta: Integer;
begin
  if FCapacity > 64 then Delta := FCapacity div 4 else
    if FCapacity > 8 then Delta := 16 else
      Delta := 4;
  SetCapacity(FCapacity + Delta);
end;

//==============================================================================
//
// TDStringList.Insert
//
//==============================================================================
procedure TDStringList.Insert(Index: Integer; const S: string);
begin
  if (Index >= 0) and (Index <= FCount) then
    InsertItem(Index, S);
end;

//==============================================================================
//
// TDStringList.InsertItem
//
//==============================================================================
procedure TDStringList.InsertItem(Index: Integer; const S: string);
begin
  if FCount = FCapacity then Grow;
  if Index < FCount then
    System.Move(FList[Index], FList[Index + 1],
      (FCount - Index) * SizeOf(TStringItem));
  with FList[Index] do
  begin
    Pointer(FString) := nil;
    FObject := nil;
    FString := S;
  end;
  inc(FCount);
end;

//==============================================================================
//
// TDStringList.Put
//
//==============================================================================
procedure TDStringList.Put(Index: Integer; const S: string);
begin
  if (Index > 0) and (Index < FCount) then
    FList[Index].FString := S;
end;

//==============================================================================
//
// TDStringList.PutObject
//
//==============================================================================
procedure TDStringList.PutObject(Index: Integer; AObject: TObject);
begin
  if (Index >= 0) and (Index < FCount) then
    FList[Index].FObject := AObject;
end;

//==============================================================================
//
// TDStringList.SetCapacity
//
//==============================================================================
procedure TDStringList.SetCapacity(NewCapacity: Integer);
begin
  TDelphiRoutines.realloc(pointer(FList), FCapacity * SizeOf(TStringItem), NewCapacity * SizeOf(TStringItem));
  FCapacity := NewCapacity;
end;

//==============================================================================
//
// TDStringList.Sort
//
//==============================================================================
procedure TDStringList.Sort;

  procedure qsortSL(l, r: Integer);
  var
    i, j: integer;
    d: string;
  begin
    repeat
      i := l;
      j := r;
      d := fList[(l + r) shr 1].FString;
      repeat
        while fList[i].FString < d do
          inc(i);
        while fList[j].FString > d do
          dec(j);
        if i <= j then
        begin
          ExchangeItems(i, j);
          inc(i);
          dec(j);
        end;
      until i > j;
      if l < j then
        qsortSL(l, j);
      l := i;
    until i >= r;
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
class function TDelphiRoutines.getenv(const env: string): string;
var
  buf: array[0..2047] of char;
begin
  ZeroMemory(@buf, SizeOf(buf));
  GetEnvironmentVariable(PChar(env), buf, 2047);
  result := Trim(StringVal(buf));
end;

//==============================================================================
//
// fexists
//
//==============================================================================
class function TDelphiRoutines.fexists(const filename: string): boolean;
begin
  result := FileExists(filename);
end;

//==============================================================================
//
// direxists
//
//==============================================================================
class function TDelphiRoutines.direxists(const dirname: string): boolean;
begin
  result := DirectoryExists(dirname);
end;

//==============================================================================
//
// fexpand
//
//==============================================================================
class function TDelphiRoutines.fexpand(const filename: string): string;
begin
  result := ExpandFileName(filename);
end;

//==============================================================================
//
// fpath
//
//==============================================================================
class function TDelphiRoutines.fpath(const filename: string): string;
begin
  result := ExtractFilePath(filename);
end;

//==============================================================================
//
// fdelete
//
//==============================================================================
class procedure TDelphiRoutines.fdelete(const filename: string);
begin
  if fexists(filename) then
    DeleteFile(filename);
end;

//==============================================================================
//
// frename
//
//==============================================================================
class procedure TDelphiRoutines.frename(const src, dest: string);
begin
  if fexists(src) then
  begin
    fdelete(dest);
    RenameFile(src, dest);
  end;
end;

//==============================================================================
//
// fext
//
//==============================================================================
class function TDelphiRoutines.fext(const filename: string): string;
begin
  result := ExtractFileExt(filename);
end;

//==============================================================================
//
// fname
//
//==============================================================================
class function TDelphiRoutines.fname(const filename: string): string;
begin
  result := ExtractFileName(filename);
end;

//==============================================================================
//
// fmask
//
//==============================================================================
function fmask(const mask: string): string;
begin
  result := mask;
  if result = '' then
    result := '*.*';
end;

//==============================================================================
//
// findfile
//
//==============================================================================
class function TDelphiRoutines.findfile(const mask: string): string;
var
  sr: TSearchRec;
  mask1: string;
begin
  mask1 := fmask(mask);
  if FindFirst(mask1, faAnyFile, sr) = 0 then
  begin
    result := sr.Name;
    FindClose(sr);
  end
  else
    result := '';
end;

//==============================================================================
//
// findfiles
//
//==============================================================================
class function TDelphiRoutines.findfiles(const mask: string): TDStringList;
var
  sr: TSearchRec;
  mask1: string;
begin
  result := TDStringList.Create;
  mask1 := fmask(mask);
  if FindFirst(mask1, faAnyFile, sr) = 0 then
  begin
    result.Add(sr.Name);
    while FindNext(sr) = 0 do
      result.Add(sr.Name);
    FindClose(sr);
  end;
end;

//==============================================================================
//
// tan
//
//==============================================================================
class function TDelphiRoutines.tan(const x: extended): extended;
var
  a: single;
  b: single;
begin
  b := cos(x);
  if b <> 0 then
  begin
    a := sin(x);
    result := a / b;
  end
  else
    result := 0.0;
end;

//==============================================================================
//
// strupper
//
//==============================================================================
class function TDelphiRoutines.strupper(const S: string): string;
var
  Ch: Char;
  L: Integer;
  Source, Dest: PChar;
begin
  L := Length(S);
  SetLength(result, L);
  Source := Pointer(S);
  Dest := Pointer(result);
  while L <> 0 do
  begin
    Ch := Source^;
    if (Ch >= 'a') and (Ch <= 'z') then dec(Ch, 32);
    Dest^ := Ch;
    inc(Source);
    inc(Dest);
    dec(L);
  end;
end;

//==============================================================================
//
// strupperproc
//
//==============================================================================
class procedure TDelphiRoutines.strupperproc(var S: string);
var
  Ch: Char;
  i, L: Integer;
begin
  L := Length(S);
  for i := 1 to L do
  begin
    Ch := S[i];
    if (Ch >= 'a') and (Ch <= 'z') then
    begin
      dec(Ch, 32);
      S[i] := Ch;
    end;
  end;
end;

//==============================================================================
//
// strlower
//
//==============================================================================
class function TDelphiRoutines.strlower(const S: string): string;
var
  Ch: Char;
  L: Integer;
  Source, Dest: PChar;
begin
  L := Length(S);
  SetLength(result, L);
  Source := Pointer(S);
  Dest := Pointer(result);
  while L <> 0 do
  begin
    Ch := Source^;
    if (Ch >= 'A') and (Ch <= 'Z') then inc(Ch, 32);
    Dest^ := Ch;
    inc(Source);
    inc(Dest);
    dec(L);
  end;
end;

//==============================================================================
//
// toupper
//
//==============================================================================
class function TDelphiRoutines.toupper(ch: Char): Char;
begin
  if (ch >= 'a') and (ch <= 'z') then
    result := Char(Ord(ch) - 32)
  else
    result := ch;
end;

//==============================================================================
//
// toupper (AnsiChar)
//
//==============================================================================
class function TDelphiRoutines.toupper(ch: AnsiChar): AnsiChar;
begin
  if (ch >= 'a') and (ch <= 'z') then
    result := AnsiChar(Ord(ch) - 32)
  else
    result := ch;
end;

//==============================================================================
//
// tolower
//
//==============================================================================
class function TDelphiRoutines.tolower(ch: Char): Char;
begin
  if (ch >= 'A') and (ch <= 'Z') then
    result := Char(Ord(ch) + 32)
  else
    result := ch;
end;

//==============================================================================
//
// tolower (AnsiChar)
//
//==============================================================================
class function TDelphiRoutines.tolower(ch: AnsiChar): AnsiChar;
begin
  if (ch >= 'A') and (ch <= 'Z') then
    result := AnsiChar(Ord(ch) + 32)
  else
    result := ch;
end;

//==============================================================================
//
// strremovespaces
//
//==============================================================================
class function TDelphiRoutines.strremovespaces(const s: string): string;
var
  i: integer;
begin
  result := '';
  for i := 1 to Length(s) do
    if s[i] <> ' ' then
      result := result + s[i];
end;

//==============================================================================
//
// _SHL
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHL(const x: integer; const bits: integer): integer;
begin
  result := x shl (bits and 31);
end;
{$ELSE}
class function TDelphiRoutines._SHL(const x: integer; const bits: integer): integer; assembler;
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
class function TDelphiRoutines._SHLW(const x: LongWord; const bits: LongWord): LongWord;
begin
  result := x shl bits;
end;

//==============================================================================
//
// _SHR
//
//==============================================================================
{$IFNDEF CPUX86}
class function TDelphiRoutines._SHR(const x: integer; const bits: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, bits and 31);
end;
{$ELSE}
class function TDelphiRoutines._SHR(const x: integer; const bits: integer): integer; assembler;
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
class function TDelphiRoutines._SHR1(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 1);
end;
{$ELSE}
class function TDelphiRoutines._SHR1(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR2(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 2);
end;
{$ELSE}
class function TDelphiRoutines._SHR2(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR3(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 3);
end;
{$ELSE}
class function TDelphiRoutines._SHR3(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR4(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 4);
end;
{$ELSE}
class function TDelphiRoutines._SHR4(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR7(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 7);
end;
{$ELSE}
class function TDelphiRoutines._SHR7(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR8(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 8);
end;
{$ELSE}
class function TDelphiRoutines._SHR8(const x: integer): integer; assembler;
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
class function TDelphiRoutines._SHR14(const x: integer): integer;
begin
  result := TFixedMath.ShiftRight(x, 14);
end;
{$ELSE}
class function TDelphiRoutines._SHR14(const x: integer): integer; assembler;
asm
  sar eax, 14
end;
{$ENDIF}

//==============================================================================
//
// _SHRW
//
//==============================================================================
class function TDelphiRoutines._SHRW(const x: LongWord; const bits: LongWord): LongWord;
begin
  result := x shr bits;
end;

//==============================================================================
//
// StringVal
//
//==============================================================================
class function TDelphiRoutines.StringVal(const Str: PChar): string;
begin
  sprintf(result, '%s', [Str]);
end;

//==============================================================================
//
// StringVal (8 bit text)
//
//==============================================================================
class function TDelphiRoutines.StringVal(const Str: PAnsiChar): string;
begin
  if Str = nil then
    Result := ''
  else
    Result := string(AnsiString(Str));
end;

//==============================================================================
//
// ZeroMemory
//
//==============================================================================
{$IFNDEF CPUX86}
class procedure TDelphiRoutines.ZeroMemory(const dest0: pointer; const count0: integer);
begin
  TMemoryFill.FillBytes(dest0, 0, count0);
end;
{$ELSE}
class procedure TDelphiRoutines.ZeroMemory(const dest0: pointer; const count0: integer);
{$IFNDEF FPC}
var
  data: union_8b;
  pdat: pointer;
  dest: PByte;
  count: integer;
{$ENDIF}
begin
{$IFNDEF FPC}
  if mmxMachine = 0 then
  begin
{$ENDIF}
    FillChar(dest0^, count0, 0);
{$IFNDEF FPC}
    exit;
  end;

  dest := PByte(dest0);
  count := count0;

  while (count > 0) and (NativeInt(dest) and 7 <> 0) do
  begin
    dest^ := 0;
    inc(dest);
    dec(count);
  end;

  if count = 0 then
  begin
    exit;
  end;

  data.dwords[0] := 0;
  data.dwords[1] := 0;
  pdat := @data;

  if count >= 64 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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

    inc(dest, count and not 63);
    count := count and 63;
  end;

  if count >= 8 then
  begin
    asm
      push esi
      push edi

      mov edi, dest
      mov esi, pdat

      mov ecx, count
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
    inc(dest, count and not 7);
    count := count and 7;
  end;

  while count > 0 do
  begin
    dest^ := 0;
    inc(dest);
    dec(count);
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
class function TDelphiRoutines.fopen(var f: file; const FileName: string; const mode: integer): boolean;
begin
  assign(f, FileName);
  {$I-}
  if mode = fCreate then
  begin
    FileMode := 2;
    rewrite(f, 1);
  end
  else if mode = fOpenReadOnly then
  begin
    FileMode := 0;
    reset(f, 1);
  end
  else if mode = fOpenReadWrite then
  begin
    FileMode := 2;
    reset(f, 1);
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
class function TDelphiRoutines.fsize(const FileName: string): integer;
var
  f: file;
begin
  if fopen(f, FileName, fOpenReadOnly) then
  begin
  {$I-}
    result := FileSize(f);
    close(f);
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
class function TDelphiRoutines.fshortname(const FileName: string): string;
var
  i: integer;
begin
  result := '';
  for i := Length(FileName) downto 1 do
  begin
    if CharInSet(FileName[i], ['\', '/']) then
      break;
    result := FileName[i] + result;
  end;
end;

//==============================================================================
//
// strtrim
//
//==============================================================================
class function TDelphiRoutines.strtrim(const S: string): string;
var
  I, L: Integer;
  len: integer;
begin
  len := Length(S);
  L := len;
  I := 1;
  while (I <= L) and (S[I] <= ' ') do inc(I);
  if I > L then
    result := ''
  else
  begin
    while S[L] <= ' ' do dec(L);
    if (I = 1) and (L = len) then
      result := S
    else
      result := Copy(S, I, L - I + 1);
  end;
end;

//==============================================================================
//
// splitstring
//
//==============================================================================
class procedure TDelphiRoutines.splitstring(const inp: string; var out1, out2: string; const splitter: string = ' ');
var
  p: integer;
begin
  p := Pos(splitter, inp);
  if p = 0 then
  begin
    out1 := inp;
    out2 := '';
  end
  else
  begin
    out1 := strtrim(Copy(inp, 1, p - 1));
    out2 := strtrim(Copy(inp, p + 1, Length(inp) - p));
  end;
end;

//==============================================================================
//
// splitstring
//
//==============================================================================
class procedure TDelphiRoutines.splitstring(const inp: string; var out1, out2: string; const splitters: charset_t);
var
  i: integer;
  p: integer;
  inp1: string;
begin
  inp1 := inp;
  p := 0;
  for i := 1 to Length(inp1) do
    if CharInSet(inp1[i], splitters) then
    begin
      p := i;
      break;
    end;
  if p = 0 then
  begin
    out1 := inp1;
    out2 := '';
  end
  else
  begin
    out1 := strtrim(Copy(inp1, 1, p - 1));
    out2 := strtrim(Copy(inp1, p + 1, Length(inp) - p));
  end;
end;

//==============================================================================
//
// trimproc
//
//==============================================================================
class procedure TDelphiRoutines.trimproc(var s: string);
var
  I, L: Integer;
  len: integer;
  j: integer;
begin
  len := Length(S);
  L := len;
  I := 1;
  while (I <= L) and (S[I] <= ' ') do inc(I);
  if I > L then
    S := ''
  else
  begin
    while S[L] <= ' ' do dec(L);
    if (I = 1) and (L = len) then
    else
    begin
      len := L - I + 1;
      if i <> 1 then
        for j := 1 to L do
        begin
          s[j] := s[i];
          Inc(i);
        end;
      SetLength(s, len);
    end;
  end;
end;

//==============================================================================
//
// trimprocU
//
//==============================================================================
class procedure TDelphiRoutines.trimprocU(var s: string);
var
  I, L: Integer;
  len: integer;
  j: integer;
  Ch: char;
begin
  len := Length(S);
  L := len;
  I := 1;
  while (I <= L) and (S[I] <= ' ') do inc(I);
  if I > L then
    S := ''
  else
  begin
    while S[L] <= ' ' do dec(L);
    if I = 1 then
    begin
      for j := 1 to L do
      begin
        Ch := s[j];
        if (Ch >= 'a') and (Ch <= 'z') then
          Dec(s[j], 32);
      end;
      SetLength(s, L);
    end
    else
    begin
      len := L - I + 1;
      if i <> 1 then
        for j := 1 to L do
        begin
          Ch := s[i];
          if (Ch >= 'a') and (Ch <= 'z') then
            Dec(Ch, 32);
          s[j] := Ch;
          Inc(i);
        end;
      SetLength(s, len);
    end;
  end;
end;

//==============================================================================
//
// splitstring_ch
//
//==============================================================================
class procedure TDelphiRoutines.splitstring_ch(const inp: string; var out1, out2: string; const splitter: char = ' ');
var
  p, len: integer;
  i: integer;
begin
  p := 1;
  len := Length(inp);
  while p <= len do
  begin
    if inp[p] = splitter then
      break;
    Inc(p);
  end;
  if p > len then
  begin
    out1 := inp;
    out2 := '';
  end
  else
  begin
    SetLength(out1, p - 1);
    for i := 1 to p - 1 do
      out1[i] := inp[i];
    trimproc(out1);

    SetLength(out2, len - p);
    for i := p + 1 to len do
      out2[i - p] := inp[i];
    trimproc(out2);
  end;
end;

//==============================================================================
//
// firstword
//
//==============================================================================
class function TDelphiRoutines.firstword(const inp: string; const splitter: string = ' '): string;
var
  tmp: string;
begin
  splitstring(inp, result, tmp, splitter);
end;

//==============================================================================
//
// firstword_ch
//
//==============================================================================
class function TDelphiRoutines.firstword_ch(const inp: string; const splitter: char = ' '): string;
var
  p, len: integer;
begin
  p := 1;
  len := Length(inp);
  SetLength(result, len);
  while p <= len do
  begin
    if inp[p] = splitter then
      break;
    result[p] := inp[p];
    Inc(p);
  end;
  SetLength(result, p - 1);
end;

//==============================================================================
//
// firstword
//
//==============================================================================
class function TDelphiRoutines.firstword(const inp: string; const splitters: charset_t): string;
var
  tmp: string;
begin
  splitstring(inp, result, tmp, splitters);
end;

//==============================================================================
//
// parsefirstword
//
//==============================================================================
class function TDelphiRoutines.parsefirstword(const inp: string): string;
var
  st: string;
  tmp: string;
  i: integer;
begin
  st := strtrim(inp);
  if st = '' then
  begin
    result := '';
    exit;
  end;

  if st[1] = '"' then
  begin
    result := '';
    for i := 2 to Length(st) do
    begin
      if st[i] = '"' then
        break;
      result := result + st[i];
    end;
    exit;
  end;

  splitstring_ch(st, result, tmp, ' ');
end;

//==============================================================================
//
// secondword
//
//==============================================================================
class function TDelphiRoutines.secondword(const inp: string; const splitter: string = ' '): string;
var
  tmp: string;
begin
  splitstring(inp, tmp, result, splitter);
end;

//==============================================================================
//
// secondword
//
//==============================================================================
class function TDelphiRoutines.secondword(const inp: string; const splitters: charset_t): string;
var
  tmp: string;
begin
  splitstring(inp, tmp, result, splitters);
end;

//==============================================================================
//
// lastword
//
//==============================================================================
class function TDelphiRoutines.lastword(const inp: string; const splitter: string = ' '): string;
var
  i: integer;
begin
  result := '';
  i := length(inp);
  while i > 0 do
  begin
    if inp[i] = splitter then
      exit
    else
    begin
      result := inp[i] + result;
      dec(i);
    end;
  end;
end;

//==============================================================================
//
// lastword
//
//==============================================================================
class function TDelphiRoutines.lastword(const inp: string; const splitters: charset_t): string;
var
  i: integer;
begin
  result := '';
  i := length(inp);
  while i > 0 do
  begin
    if CharInSet(inp[i], splitters) then
      exit
    else
    begin
      result := inp[i] + result;
      dec(i);
    end;
  end;
end;

//==============================================================================
//
// FreeAndNil
//
//==============================================================================
class procedure TDelphiRoutines.FreeAndNil(var Obj);
var
  Temp: TObject;
begin
  Temp := TObject(Obj);
  Pointer(Obj) := nil;
  Temp.Free;
end;

//==============================================================================
//
// StrLCopy
//
//==============================================================================
class function TDelphiRoutines.StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
begin
  result := SysUtils.StrLCopy(Dest, Source, MaxLen);
end;

//==============================================================================
//
// fabs
//
//==============================================================================
class function TDelphiRoutines.fabs(const f: float): float;
begin
  if f >= 0 then
    result := f
  else
    result := -f;
end;

//==============================================================================
//
// MakeDir
//
//==============================================================================
class procedure TDelphiRoutines.MakeDir(const dir: string);
begin
  CreateDir(dir);
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(src: PChar): string;
var
  prev: char;
begin
  result := '';
  if src^ = #0 then
    exit;
  repeat
    prev := src^;
    inc(src);
    if (src^ = #10) and (prev <> #13) then
      result := result + prev + #13#10
    else if not (CharInSet(prev, [#10, #13])) then
      result := result + prev;
  until src^ = #0;
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(src: PChar; const maxsize: integer): string;
var
  prev: char;
  cnt: integer;
begin
  result := '';
  if src^ = #0 then
    exit;
  cnt := 0;
  repeat
    prev := src^;
    inc(src);
    inc(cnt);
    if (src^ = #10) and (prev <> #13) then
      result := result + prev + #13#10
    else if not (CharInSet(prev, [#10, #13])) then
      result := result + prev;
  until (cnt = maxsize) or (src^ = #0);
end;

//==============================================================================
//
// PascalText (8 bit text)
//
//==============================================================================
class function TDelphiRoutines.PascalText(src: PAnsiChar): string;
var
  prev: AnsiChar;
begin
  result := '';
  if src^ = #0 then
    exit;
  repeat
    prev := src^;
    inc(src);
    if (src^ = #10) and (prev <> #13) then
      result := result + Char(prev) + #13#10
    else if not (prev in [#10, #13]) then
      result := result + Char(prev);
  until src^ = #0;
end;

//==============================================================================
//
// PascalText
//
//==============================================================================
class function TDelphiRoutines.PascalText(src: PAnsiChar; const maxsize: integer): string;
var
  prev: AnsiChar;
  cnt: integer;
begin
  result := '';
  if src^ = #0 then
    exit;
  cnt := 0;
  repeat
    prev := src^;
    inc(src);
    inc(cnt);
    if (src^ = #10) and (prev <> #13) then
      result := result + Char(prev) + #13#10
    else if not (prev in [#10, #13]) then
      result := result + Char(prev);
  until (cnt = maxsize) or (src^ = #0);
end;

//==============================================================================
//
// CopyFile
//
//==============================================================================
class procedure TDelphiRoutines.CopyFile(const sname, dname: string);
var
  FromF, ToF: file;
  NumRead, NumWritten: Integer;
  Buf: array[1..8192] of Char;
begin
  if fexists(sname) then
  begin
    AssignFile(FromF, sname);
    Reset(FromF, 1);
    AssignFile(ToF, dname);
    Rewrite(ToF, 1);
    repeat
      BlockRead(FromF, Buf, SizeOf(Buf), NumRead);
      BlockWrite(ToF, Buf, NumRead, NumWritten);
    until (NumRead = 0) or (NumWritten <> NumRead);
    CloseFile(FromF);
    CloseFile(ToF);
  end
  else
  begin
    AssignFile(ToF, dname);
    Rewrite(ToF, 1);
    CloseFile(ToF);
  end;
end;

//==============================================================================
//
// CopyFile2
//
//==============================================================================
class procedure TDelphiRoutines.CopyFile2(const FromN, ToN: string);
var
  FromF, ToF: file;
  NumRead, NumWritten: Integer;
  Buf: array[1..8192] of Char;
begin
  if fexists(FromN) then
  begin
    AssignFile(FromF, FromN);
    Reset(FromF, 1);
    AssignFile(ToF, ToN);
    Rewrite(ToF, 1);
    repeat
      BlockRead(FromF, Buf, SizeOf(Buf), NumRead);
      BlockWrite(ToF, Buf, NumRead, NumWritten);
    until (NumRead = 0) or (NumWritten <> NumRead);
    CloseFile(FromF);
    CloseFile(ToF);
  end;
end;

//==============================================================================
//
// IsIntegerInRange
//
//==============================================================================
class function TDelphiRoutines.IsIntegerInRange(const test, f1, f2: integer): boolean;
begin
  if f1 < f2 then
    result := (test >= f1) and (test <= f2)
  else
    result := (test >= f2) and (test <= f1)
end;

//==============================================================================
//
// IsLongWordInRange
//
//==============================================================================
class function TDelphiRoutines.IsLongWordInRange(const test, f1, f2: LongWord): boolean;
begin
  if f1 < f2 then
    result := (test >= f1) and (test <= f2)
  else
    result := (test >= f2) and (test <= f1)
end;

//==============================================================================
//
// IsFloatInRange
//
//==============================================================================
class function TDelphiRoutines.IsFloatInRange(const test, f1, f2: float): boolean;
begin
  if f1 < f2 then
    result := (test >= f1) and (test <= f2)
  else
    result := (test >= f2) and (test <= f1)
end;

//==============================================================================
//
// IsDoubleInRange
//
//==============================================================================
class function TDelphiRoutines.IsDoubleInRange(const test, f1, f2: double): boolean;
begin
  if f1 < f2 then
    result := (test >= f1) and (test <= f2)
  else
    result := (test >= f2) and (test <= f1)
end;

//==============================================================================
//
// IsExtendedInRange
//
//==============================================================================
class function TDelphiRoutines.IsExtendedInRange(const test, f1, f2: Extended): boolean;
begin
  if f1 < f2 then
    result := (test >= f1) and (test <= f2)
  else
    result := (test >= f2) and (test <= f1)
end;

//==============================================================================
//
// GetAllocMemSize
//
//==============================================================================
class function TDelphiRoutines.GetAllocMemSize: integer;
{$IF CompilerVersion >= 18}
var
  I: Integer;
  MemMgrState: TMemoryManagerState;
{$IFEND}
begin
{$IF CompilerVersion < 18}
  Result := AllocMemSize;
{$ELSE}
  {$WARN SYMBOL_PLATFORM OFF}
  GetMemoryManagerState(MemMgrState);
  {$WARN SYMBOL_PLATFORM ON}
  Result := MemMgrState.TotalAllocatedMediumBlockSize +
    MemMgrState.TotalAllocatedLargeBlockSize;
  for I := 0 to High(MemMgrState.SmallBlockTypeStates) do
  begin
    inc(result, MemMgrState.SmallBlockTypeStates[I].InternalBlockSize);
    inc(result, MemMgrState.SmallBlockTypeStates[I].UseableBlockSize);
  end;
{$IFEND}
end;

//==============================================================================
//
// MkDir
//
//==============================================================================
class function TDelphiRoutines.MkDir(const d: string): boolean;
begin
  try
    if direxists(d) then
    begin
      result := true;
      exit;
    end;

    result := CreateDir(d);
    if not result then
      result := ForceDirectories(d);
  except
    result := false;
  end;
end;

//==============================================================================
//
// TString.Create
//
//==============================================================================
constructor TString.Create(const astring: string);
begin
  str := astring;
end;

//==============================================================================
//
// TInteger.Create
//
//==============================================================================
constructor TInteger.Create(const aint: integer);
begin
  intnum := aint;
end;

//==============================================================================
//
// TFloat.Create
//
//==============================================================================
constructor TFloat.Create(const aflt: float);
begin
  floatnum := aflt;
end;

//==============================================================================
//
// MinI
//
//==============================================================================
class function TDelphiRoutines.MinI(const a, b: integer): integer;
begin
  if a > b then
    result := b
  else
    result := a;
end;

//==============================================================================
//
// MaxI
//
//==============================================================================
class function TDelphiRoutines.MaxI(const a, b: integer): integer;
begin
  if a > b then
    result := a
  else
    result := b;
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
class function TDelphiRoutines.formatDateTimeAsString(const Format: string; DateTime: TDateTime): string;
begin
  DateTimeToString(Result, Format, DateTime);
end;

//==============================================================================
//
// QSortIntegers
//
//==============================================================================
class procedure TDelphiRoutines.QSortIntegers(const A: PIntegerArray; const Len: integer);

  procedure qsortI(l, r: Integer);
  var
    i, j: integer;
    t: integer;
    d: integer;
  begin
    repeat
      i := l;
      j := r;
      d := A[(l + r) shr 1];
      repeat
        while A[i] < d do
          inc(i);
        while A[j] > d do
          dec(j);
        if i <= j then
        begin
          t := A[i];
          A[i] := A[j];
          A[j] := t;
          inc(i);
          dec(j);
        end;
      until i > j;
      if l < j then
        qsortI(l, j);
      l := i;
    until i >= r;
  end;

begin
  if Len > 1 then
    qsortI(0, Len - 1);
end;

//==============================================================================
//
// QSortFloats
//
//==============================================================================
class procedure TDelphiRoutines.QSortFloats(const A: PFloatArray; const Len: integer);

  procedure qsortF(l, r: Integer);
  var
    i, j: integer;
    t: float;
    f: float;
  begin
    repeat
      i := l;
      j := r;
      f := A[(l + r) shr 1];
      repeat
        while A[i] < f do
          inc(i);
        while A[j] > f do
          dec(j);
        if i <= j then
        begin
          t := A[i];
          A[i] := A[j];
          A[j] := t;
          inc(i);
          dec(j);
        end;
      until i > j;
      if l < j then
        qsortF(l, j);
      l := i;
    until i >= r;
  end;

begin
  if Len > 1 then
    qsortF(0, Len - 1);
end;

//==============================================================================
//
// StrIsInteger
//
//==============================================================================
class function TDelphiRoutines.StrIsInteger(const s: string): Boolean;
var
  check: string;
begin
  if CharPos('-', s) = 1 then
  begin
    check := s;
    delete(check, 1, 1);
    result := StrIsLongWord(check)
  end
  else
    result := StrIsLongWord(s);
end;

//==============================================================================
//
// StrIsLongWord
//
//==============================================================================
class function TDelphiRoutines.StrIsLongWord(const s: string): Boolean;
var
  i: integer;
begin
  Result := False;
  for i := 1 to Length(s) do
  begin
    if CharInSet(s[i], ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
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
class function TDelphiRoutines.StrIsFloat(const s: string): Boolean;
var
  i: integer;
  check: string;
  dot: Boolean;
begin
  Result := False;
  dot := False;
  check := s;
  if check = '' then
    exit;
  if check[1] = '-' then
    delete(check, 1, 1);
  for i := 1 to Length(check) do
  begin
    if CharInSet(check[i], ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) then
      Result := True
    else if (check[i] = '.') or (check[i] = ',') or (check[i] = FormatSettings.DecimalSeparator) then
    begin
      if dot then
      begin
        Result := False;
        Exit;
      end
      else
        dot := True;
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
class function TDelphiRoutines.SaveStreamToFile(const s: TDStream; const AFileName: string): boolean;
var
  p: integer;
  sz: integer;
  buf: PByteArray;
  fs: TFile;
begin
  result := true;
  try
    p := s.Position;
    sz := s.Size;
    s.Seek(0, sFromBeginning);
    buf := malloc(sz);
    s.Read(buf^, sz);
    s.Seek(p, sFromBeginning);

    fs := TFile.Create(AFileName, fcreate);
    try
      fs.Write(buf^, sz);
    finally
      fs.Free;
    end;

    memfree(Pointer(buf), sz);
  except
    result := false;
  end;
end;

//==============================================================================
//
// GetIntegerInRange
//
//==============================================================================
class function TDelphiRoutines.GetIntegerInRange(const val, f1, f2: integer): integer;
begin
  if val < f1 then
    result := f1
  else if val > f2 then
    result := f2
  else
    result := val;
end;

//==============================================================================
//
// GetInt64InRange
//
//==============================================================================
class function TDelphiRoutines.GetInt64InRange(const val, f1, f2: int64): integer;
begin
  if val < f1 then
    result := f1
  else if val > f2 then
    result := f2
  else
    result := val;
end;

//==============================================================================
//
// ibetween
//
//==============================================================================
class function TDelphiRoutines.ibetween(const x: integer; const x1, x2: integer): integer;
begin
  if x <= x1 then
    result := x1
  else if x >= x2 then
    result := x2
  else
    result := x;
end;

//==============================================================================
//
// RightStr
//
//==============================================================================
class function TDelphiRoutines.RightStr(const s: string; const l: integer): string;
var
  i: integer;
  inplen: integer;
begin
  result := '';
  inplen := Length(s);
  for i := inplen downto inplen - l + 1 do
  begin
    if i < 1 then
      Break;
    result := s[i] + result;
  end;
end;

//==============================================================================
//
// fixpathname
//
//==============================================================================
class function TDelphiRoutines.fixpathname(const s: string): string;
var
  i: integer;
  tmp: string;
  last: char;
begin
  tmp := s;
  for i := 1 to Length(tmp) do
    if tmp[i] = '/' then
      tmp[i] := '\';

  result := '';
  last := Chr(0);
  for i := 1 to Length(tmp) do
  begin
    if (last <> '\') or (tmp[i] <> '\') then
      result := result + tmp[i];
    last := tmp[i];
  end;
end;

//==============================================================================
//
// wordstolist
//
//==============================================================================
class function TDelphiRoutines.wordstolist(const inp: string; const splitters: charset_t): TDStringList;
var
  i: integer;
  stmp: string;
begin
  result := TDStringList.Create;
  stmp := '';
  for i := 1 to length(inp) do
  begin
    if CharInSet(inp[i], splitters) then
    begin
      trimproc(stmp);
      if stmp <> '' then
      begin
        result.Add(stmp);
        stmp := '';
      end;
    end
    else
      stmp := stmp + inp[i];
  end;
  if stmp <> '' then
  begin
    result.Add(stmp);
    stmp := '';
  end;
end;

//==============================================================================
//
// RemoveQuotesFromString
//
//==============================================================================
class function TDelphiRoutines.RemoveQuotesFromString(const s: string): string;
begin
  Result := s;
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
class function TDelphiRoutines.isdigit(const c: char): boolean;
begin
  result := CharInSet(c, ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);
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
class function TDelphiRoutines.CharPos(const ch: Char; const s: string): integer;
var
  i: integer;
begin
  for i := 1 to Length(s) do
    if s[i] = ch then
    begin
      result := i;
      exit;
    end;
  result := 0;
end;

//==============================================================================
//
// IsZeroes
//
//==============================================================================
class function TDelphiRoutines.IsZeroes(const p: Pointer; const size: integer): boolean;
var
  pb: PByteArray;
  i: integer;
begin
  pb := p;
  for i := 0 to size - 1 do
    if pb[i] <> 0 then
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
class procedure TDelphiRoutines.FillDWord(const dest: Pointer; Count: Integer; Value: LongWord); register;
begin
  TMemoryFill.FillDWords(dest, Count, Value);
end;
{$ELSE}
class procedure TDelphiRoutines.FillDWord(const dest: Pointer; Count: Integer; Value: LongWord); assembler; register;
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
class function TDelphiRoutines.Pos1(const subs, s: string): boolean;
var
  len1: integer;
begin
  len1 := Length(subs);
  if Length(s) < len1 then
  begin
    Result := False;
    Exit;
  end;

  // all the characters of the prefix, whatever its length (an earlier version compared two
  // characters out of every four)
  Result := CompareMem(PChar(subs), PChar(s), len1 * SizeOf(Char));
end;

//==============================================================================
//
// Max3I
//
//==============================================================================
class function TDelphiRoutines.Max3I(const x1, x2, x3: Integer): Integer;
begin
  Result := x1;
  if x2 > Result then
    Result := x2;
  if x3 > Result then
    Result := x3;
end;

end.

