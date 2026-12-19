{******************************************************************************}
{                                                                              }
{  DelphiDoom: UDMF library - the contracts                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Udmf.Intf;

interface

uses
  System.SysUtils, DelphiDoom.Udmf.Types, DelphiDoom.Udmf.BinaryWriter;

type
  /// <summary>
  ///   The value after a key, as the formats read it. Reading is what tells the type: the text is
  ///   not typed
  /// </summary>
  IUdmfValueReader = interface
    ['{3E6A91C4-7D25-4B08-9F13-C5E2A0D84B76}']
    /// <summary>The next token in capital letters; empty at the end of the text</summary>
    function ReadToken: string;
    /// <summary>
    /// Reads the next word as a float; logs a warning and returns 0 when it is missing or not a number.
    /// </summary>
    function ReadFloat: Single;
    /// <summary>
    /// Reads the next word as an integer; logs a warning and returns 0 when it is missing or not a number.
    /// </summary>
    function ReadInteger: Integer;
    /// <summary>A string with integers inside, like the moreids of a line</summary>
    function ReadIntegerList: TArray<Integer>;
    /// <summary>The next token, and whether it is TRUE</summary>
    function ReadIsTrue: Boolean;
    /// <summary>
    ///   The namespace of the map is not the one of the game: the specials have to be
    ///   translated. It is known when the namespace has been read
    /// </summary>
    function GetLineTranslate: Boolean;
    /// <summary>Tells the log that something in the map is not right</summary>
    procedure Warn(const AText: string);
    /// <summary>
    /// True when the specials of the map have to be translated because its namespace is not the one of the game.
    /// </summary>
    property LineTranslate: Boolean read GetLineTranslate;
  end;

  /// <summary>The number that the game gives to a sound by its name</summary>
  IUdmfSoundResolver = interface
    /// <summary>Returns the number the game gives to the sound with the given name.</summary>
    ['{B02D7F58-1A94-4C3E-8E67-4D9B1F20C583}']
    function NumberOf(const AName: string): Integer;
  end;

  /// <summary>What a game does with the things of a map: how it reads them and what it writes</summary>
  IUdmfThingFormat = interface
    ['{5C81E3A9-62F0-4D17-A4B8-9E0F7D2C1B35}']
    /// <summary>The thing before its first key</summary>
    procedure Reset(var AThing: TUdmfThing);
    /// <summary>Reads the value of a key; false if the game does not know the key</summary>
    function Apply(const AKey: string; const AReader: IUdmfValueReader;
      var AThing: TUdmfThing): Boolean;
    /// <summary>Returns the size in bytes of one record of the lump THINGS.</summary>
    function GetBaseSize: Integer;
    /// <summary>Returns the size in bytes of one record of the lump THINGS2.</summary>
    function GetExtraSize: Integer;
    /// <summary>The record of the lump THINGS</summary>
    procedure WriteBase(const AThing: TUdmfThing; const AWriter: TUdmfBinaryWriter);
    /// <summary>The record of the lump THINGS2</summary>
    procedure WriteExtra(const AThing: TUdmfThing; const AWriter: TUdmfBinaryWriter);
    /// <summary>Size in bytes of one record of the lump THINGS.</summary>
    property BaseSize: Integer read GetBaseSize;
    /// <summary>Size in bytes of one record of the lump THINGS2.</summary>
    property ExtraSize: Integer read GetExtraSize;
  end;

  IUdmfLineFormat = interface
    /// <summary>Sets the line to its values before its first key.</summary>
    ['{A7F30B64-D81C-4E52-93A6-1C5E8D0F7A29}']
    procedure Reset(var ALine: TUdmfLine);
    /// <summary>Reads the value of a key into the line; returns False if the game does not know the key.</summary>
    function Apply(const AKey: string; const AReader: IUdmfValueReader;
      var ALine: TUdmfLine): Boolean;
    /// <summary>Returns the size in bytes of one record of the lump LINEDEFS.</summary>
    function GetBaseSize: Integer;
    /// <summary>Returns the size in bytes of one extra record of a line.</summary>
    function GetExtraSize: Integer;
    /// <summary>Writes the record of the lump LINEDEFS.</summary>
    procedure WriteBase(const ALine: TUdmfLine; const AWriter: TUdmfBinaryWriter);
    /// <summary>Writes the extra record of the line.</summary>
    procedure WriteExtra(const ALine: TUdmfLine; const AWriter: TUdmfBinaryWriter);
    /// <summary>Size in bytes of one record of the lump LINEDEFS.</summary>
    property BaseSize: Integer read GetBaseSize;
    /// <summary>Size in bytes of one extra record of a line.</summary>
    property ExtraSize: Integer read GetExtraSize;
  end;

  IUdmfSideFormat = interface
    /// <summary>Sets the side to its values before its first key.</summary>
    ['{19D4C7E2-8B30-4A65-B1F9-72A06E3D5C84}']
    procedure Reset(var ASide: TUdmfSide);
    /// <summary>Reads the value of a key into the side; returns False if the key is not known.</summary>
    function Apply(const AKey: string; const AReader: IUdmfValueReader;
      var ASide: TUdmfSide): Boolean;
    /// <summary>Returns the size in bytes of one record of the lump SIDEDEFS.</summary>
    function GetBaseSize: Integer;
    /// <summary>Returns the size in bytes of one extra record of a side.</summary>
    function GetExtraSize: Integer;
    /// <summary>Writes the record of the lump SIDEDEFS.</summary>
    procedure WriteBase(const ASide: TUdmfSide; const AWriter: TUdmfBinaryWriter);
    /// <summary>Writes the extra record of the side.</summary>
    procedure WriteExtra(const ASide: TUdmfSide; const AWriter: TUdmfBinaryWriter);
    /// <summary>Size in bytes of one record of the lump SIDEDEFS.</summary>
    property BaseSize: Integer read GetBaseSize;
    /// <summary>Size in bytes of one extra record of a side.</summary>
    property ExtraSize: Integer read GetExtraSize;
  end;

  IUdmfVertexFormat = interface
    /// <summary>Sets the vertex to its values before its first key.</summary>
    ['{E3B58A17-4C92-4F06-8D71-0A9C2E6F3B45}']
    procedure Reset(var AVertex: TUdmfVertex);
    /// <summary>Reads the value of a key into the vertex; returns False if the key is not known.</summary>
    function Apply(const AKey: string; const AReader: IUdmfValueReader;
      var AVertex: TUdmfVertex): Boolean;
    /// <summary>Returns the size in bytes of one record of the lump VERTEXES.</summary>
    function GetBaseSize: Integer;
    /// <summary>Returns the size in bytes of one extra record of a vertex.</summary>
    function GetExtraSize: Integer;
    /// <summary>Writes the record of the lump VERTEXES.</summary>
    procedure WriteBase(const AVertex: TUdmfVertex; const AWriter: TUdmfBinaryWriter);
    /// <summary>Writes the extra record of the vertex.</summary>
    procedure WriteExtra(const AVertex: TUdmfVertex; const AWriter: TUdmfBinaryWriter);
    /// <summary>Size in bytes of one record of the lump VERTEXES.</summary>
    property BaseSize: Integer read GetBaseSize;
    /// <summary>Size in bytes of one extra record of a vertex.</summary>
    property ExtraSize: Integer read GetExtraSize;
  end;

  IUdmfSectorFormat = interface
    /// <summary>Sets the sector to its values before its first key.</summary>
    ['{7D26F9B3-A501-4E48-9C82-5B1E03A7D694}']
    procedure Reset(var ASector: TUdmfSector);
    /// <summary>Reads the value of a key into the sector; returns False if the game does not know the key.</summary>
    function Apply(const AKey: string; const AReader: IUdmfValueReader;
      var ASector: TUdmfSector): Boolean;
    /// <summary>Returns the size in bytes of one record of the lump SECTORS.</summary>
    function GetBaseSize: Integer;
    /// <summary>Returns the size in bytes of one extra record of a sector, which depends on the game.</summary>
    function GetExtraSize: Integer;
    /// <summary>Writes the record of the lump SECTORS.</summary>
    procedure WriteBase(const ASector: TUdmfSector; const AWriter: TUdmfBinaryWriter);
    /// <summary>Writes the extra record of the sector.</summary>
    procedure WriteExtra(const ASector: TUdmfSector; const AWriter: TUdmfBinaryWriter);
    /// <summary>Size in bytes of one record of the lump SECTORS.</summary>
    property BaseSize: Integer read GetBaseSize;
    /// <summary>Size in bytes of one extra record of a sector, which depends on the game.</summary>
    property ExtraSize: Integer read GetExtraSize;
  end;

  /// <summary>Everything that changes from a game to another</summary>
  IUdmfProfile = interface
    ['{C4A17E80-35D9-4B26-A7F1-8E02B6D95C13}']
    /// <summary>The name of the game in capital letters: DOOM, HERETIC, HEXEN, STRIFE</summary>
    function GetGameName: string;
    /// <summary>Returns the format of the things of the game.</summary>
    function GetThings: IUdmfThingFormat;
    /// <summary>Returns the format of the lines of the game.</summary>
    function GetLines: IUdmfLineFormat;
    /// <summary>Returns the format of the sides of the game.</summary>
    function GetSides: IUdmfSideFormat;
    /// <summary>Returns the format of the vertexes of the game.</summary>
    function GetVertexes: IUdmfVertexFormat;
    /// <summary>Returns the format of the sectors of the game.</summary>
    function GetSectors: IUdmfSectorFormat;
    /// <summary>Name of the game in capital letters.</summary>
    property GameName: string read GetGameName;
    /// <summary>Format of the things of the game.</summary>
    property Things: IUdmfThingFormat read GetThings;
    /// <summary>Format of the lines of the game.</summary>
    property Lines: IUdmfLineFormat read GetLines;
    /// <summary>Format of the sides of the game.</summary>
    property Sides: IUdmfSideFormat read GetSides;
    /// <summary>Format of the vertexes of the game.</summary>
    property Vertexes: IUdmfVertexFormat read GetVertexes;
    /// <summary>Format of the sectors of the game.</summary>
    property Sectors: IUdmfSectorFormat read GetSectors;
  end;

  /// <summary>A text map that was converted: the lumps of a vanilla map and the extra ones</summary>
  IUdmfConvertedMap = interface
    /// <summary>Returns the namespace of the map, in capital letters.</summary>
    ['{2F90D5B8-6E13-4A74-81C6-D7A4E0B3F529}']
    function GetNamespace: string;
    /// <summary>
    /// Returns True when the namespace is not the one of the game and the specials have to be translated.
    /// </summary>
    function GetLineTranslate: Boolean;
    /// <summary>Returns the number of things of the map.</summary>
    function GetThingCount: Integer;
    /// <summary>Returns the number of lines of the map.</summary>
    function GetLineCount: Integer;
    /// <summary>Returns the number of sides of the map.</summary>
    function GetSideCount: Integer;
    /// <summary>Returns the number of vertexes of the map.</summary>
    function GetVertexCount: Integer;
    /// <summary>Returns the number of sectors of the map.</summary>
    function GetSectorCount: Integer;
    /// <summary>Returns the bytes of the extra records of the things.</summary>
    function GetExtraThings: TBytes;
    /// <summary>Returns the bytes of the extra records of the lines.</summary>
    function GetExtraLines: TBytes;
    /// <summary>Returns the bytes of the extra records of the sides.</summary>
    function GetExtraSides: TBytes;
    /// <summary>Returns the bytes of the extra records of the vertexes.</summary>
    function GetExtraVertexes: TBytes;
    /// <summary>Returns the bytes of the extra records of the sectors.</summary>
    function GetExtraSectors: TBytes;
    /// <summary>
    ///   The lumps of the map after its label, in the order of the vanilla maps (the ones that
    ///   the node builder fills are empty), then BEHAVIOR and SCRIPTS and the extra lumps
    /// </summary>
    function GetLumps(const AMapName: string; const ABehavior, AScripts: TBytes): TArray<TUdmfLump>;
    /// <summary>In capital letters, as it was written in the map</summary>
    property Namespace: string read GetNamespace;
    /// <summary>The namespace is not the one of the game</summary>
    property LineTranslate: Boolean read GetLineTranslate;
    /// <summary>Number of things of the map.</summary>
    property ThingCount: Integer read GetThingCount;
    /// <summary>Number of lines of the map.</summary>
    property LineCount: Integer read GetLineCount;
    /// <summary>Number of sides of the map.</summary>
    property SideCount: Integer read GetSideCount;
    /// <summary>Number of vertexes of the map.</summary>
    property VertexCount: Integer read GetVertexCount;
    /// <summary>Number of sectors of the map.</summary>
    property SectorCount: Integer read GetSectorCount;
    /// <summary>Bytes of the extra records of the things, one after the other.</summary>
    property ExtraThings: TBytes read GetExtraThings;
    /// <summary>Bytes of the extra records of the lines, one after the other.</summary>
    property ExtraLines: TBytes read GetExtraLines;
    /// <summary>Bytes of the extra records of the sides, one after the other.</summary>
    property ExtraSides: TBytes read GetExtraSides;
    /// <summary>Bytes of the extra records of the vertexes, one after the other.</summary>
    property ExtraVertexes: TBytes read GetExtraVertexes;
    /// <summary>Bytes of the extra records of the sectors, one after the other.</summary>
    property ExtraSectors: TBytes read GetExtraSectors;
  end;

  IUdmfConverter = interface
    /// <summary>Returns the profile of the game that the converter writes for.</summary>
    ['{8B05E2D7-9A41-4C63-B0F8-3E7D1A5C9264}']
    function GetProfile: IUdmfProfile;
    /// <summary>The text of a TEXTMAP lump becomes the records of the map</summary>
    function Convert(const AText: string): IUdmfConvertedMap;
    /// <summary>Profile of the game that the converter writes for.</summary>
    property Profile: IUdmfProfile read GetProfile;
  end;

implementation

end.