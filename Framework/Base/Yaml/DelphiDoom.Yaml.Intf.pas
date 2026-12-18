{******************************************************************************}
{                                                                              }
{  DelphiDoom: yaml library - the interfaces                                   }
{  Port of yaml-cpp 0.7.0 (MIT, Jesse Beder): see Framework\Base\Yaml\README.md }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Yaml.Intf;

{$I DelphiDoom.Yaml.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Yaml.Types;

type
  IYamlNode = interface;

  /// <summary>A key and a value of a map (the value of the iterators over a map)</summary>
  TYamlPair = record
    Key: IYamlNode;
    Value: IYamlNode;
  end;

  /// <summary>EventHandler: what the parser tells while it reads a document</summary>
  IYamlEventHandler = interface
    ['{6F4B4E0C-3A52-4C4D-8E0B-2B6A5D1B9C01}']
    /// <summary>A document begins; the mark is where it starts in the text</summary>
    procedure OnDocumentStart(const AMark: TYamlMark);
    /// <summary>The document ended</summary>
    procedure OnDocumentEnd;
    /// <summary>An empty node (an anchored null or a missing value)</summary>
    procedure OnNull(const AMark: TYamlMark; AAnchor: TYamlAnchor);
    /// <summary>A reference (<c>*name</c>) to a node that has an anchor</summary>
    procedure OnAlias(const AMark: TYamlMark; AAnchor: TYamlAnchor);
    /// <summary>A scalar with its tag, anchor and text (anchor 0 means none)</summary>
    procedure OnScalar(const AMark: TYamlMark; const ATag: TYamlText; AAnchor: TYamlAnchor;
      const AValue: TYamlText);
    /// <summary>A sequence begins (block or flow, see <c>AStyle</c>)</summary>
    procedure OnSequenceStart(const AMark: TYamlMark; const ATag: TYamlText; AAnchor: TYamlAnchor;
      AStyle: TYamlEmitterStyle);
    /// <summary>The sequence that began last ended</summary>
    procedure OnSequenceEnd;
    /// <summary>A map begins (block or flow, see <c>AStyle</c>)</summary>
    procedure OnMapStart(const AMark: TYamlMark; const ATag: TYamlText; AAnchor: TYamlAnchor;
      AStyle: TYamlEmitterStyle);
    /// <summary>The map that began last ended</summary>
    procedure OnMapEnd;
    /// <summary>The name of an anchor (the default implementations do nothing)</summary>
    procedure OnAnchor(const AMark: TYamlMark; const AAnchorName: TYamlText);
  end;

  /// <summary>
  ///   YAML::Node. A handle with the reference semantics of yaml-cpp: two handles can be the same node (an
  ///   alias, or after Assign), and a node can contain itself through an anchor. The memory of a node tree is
  ///   shared by the handles that can reach it (and freed with the last one), so a document that contains itself
  ///   is fine as long as nobody walks it blindly. A handle made by Find on a missing key is "invalid": every
  ///   call except IsDefined raises EYamlInvalidNode. Text values are UTF-8 bytes (TYamlText)
  /// </summary>
  IYamlNode = interface
    ['{6F4B4E0C-3A52-4C4D-8E0B-2B6A5D1B9C02}']
    /// <summary>The node is defined (it is not a placeholder made by Child that nobody assigned yet)</summary>
    function IsDefined: Boolean;
    /// <summary>Undefined, null, scalar, sequence or map</summary>
    function NodeType: TYamlNodeType;
    /// <summary>True if the node is a null</summary>
    function IsNull: Boolean;
    /// <summary>True if the node is a scalar</summary>
    function IsScalar: Boolean;
    /// <summary>True if the node is a sequence</summary>
    function IsSequence: Boolean;
    /// <summary>True if the node is a map</summary>
    function IsMap: Boolean;
    /// <summary>Where the node was read (the null mark if it was not read from a text)</summary>
    function Mark: TYamlMark;
    /// <summary>The text of a scalar ('' for the others)</summary>
    function Scalar: TYamlText;
    /// <summary>The scalar as a Delphi string (UTF-8 decoded)</summary>
    function ScalarString: string;
    /// <summary>The tag of the node ('' if none)</summary>
    function Tag: TYamlText;
    /// <summary>Sets the tag the emitter writes for the node</summary>
    procedure SetTag(const ATag: TYamlText);
    /// <summary>The emitter style of a sequence or map (block or flow)</summary>
    function Style: TYamlEmitterStyle;
    /// <summary>Sets the style the emitter uses for a sequence or map</summary>
    procedure SetStyle(AStyle: TYamlEmitterStyle);
    /// <summary>Number of defined elements of a sequence or defined pairs of a map; 0 for the other types</summary>
    function Size: Integer;
    /// <summary>The two handles are the same node</summary>
    function SameNode(const AOther: IYamlNode): Boolean;
    /// <summary>The elements of a sequence (including not yet defined ones, as the iterator does)</summary>
    function Items: TArray<IYamlNode>;
    /// <summary>The defined pairs of a map</summary>
    function Pairs: TArray<TYamlPair>;
    /// <summary>
    ///   node[key] on a node that can change: the entry is created undefined when it is not there (and defined
    ///   when something is assigned to it); a sequence indexed with a text becomes a map, and so on
    /// </summary>
    function Child(const AKey: TYamlText): IYamlNode; overload;
    /// <summary>The entry of a map for the text key, created undefined if missing</summary>
    function Child(AIndex: Integer): IYamlNode; overload;
    /// <summary>The element of a sequence at an index, created undefined if missing</summary>
    function Child(const AKey: IYamlNode): IYamlNode; overload;
    /// <summary>node[key] on a const node: an invalid handle when the key is not there</summary>
    function Find(const AKey: TYamlText): IYamlNode; overload;
    /// <summary>The element of a sequence at an index; an invalid handle if there is none</summary>
    function Find(AIndex: Integer): IYamlNode; overload;
    /// <summary>The entry of a map whose key is another node; an invalid handle if there is none</summary>
    function Find(const AKey: IYamlNode): IYamlNode; overload;
    /// <summary>push_back</summary>
    procedure Add(const AValue: IYamlNode); overload;
    /// <summary>Appends a scalar to a sequence (a null node becomes a sequence)</summary>
    procedure Add(const AValue: TYamlText); overload;
    /// <summary>Removes the map entry with a text key; false if it was not there</summary>
    function Remove(const AKey: TYamlText): Boolean; overload;
    /// <summary>Removes the element of a sequence at an index; false if it was not there</summary>
    function Remove(AIndex: Integer): Boolean; overload;
    /// <summary>Removes the map entry whose key is another node; false if it was not there</summary>
    function Remove(const AKey: IYamlNode): Boolean; overload;
    /// <summary>operator=(Node): this handle becomes the same node as AValue</summary>
    procedure Assign(const AValue: IYamlNode);
    /// <summary>operator=(string): the node becomes a scalar</summary>
    procedure AssignScalar(const AValue: TYamlText);
    /// <summary>operator=(int) and the other numbers: convert&lt;T&gt;::encode, a scalar with the text of the number</summary>
    procedure AssignInteger(AValue: Integer);
    /// <summary>Like <c>AssignInteger</c> for a 64 bit number</summary>
    procedure AssignInt64(AValue: Int64);
    /// <summary>Like <c>AssignInteger</c> for an unsigned 64 bit number</summary>
    procedure AssignUInt64(AValue: UInt64);
    /// <summary>A double is written with 17 significant digits, .inf, -.inf and .nan like convert&lt;double&gt;</summary>
    procedure AssignDouble(AValue: Double);
    /// <summary>A float is written with 9 significant digits</summary>
    procedure AssignSingle(AValue: Single);
    /// <summary>true or false</summary>
    procedure AssignBoolean(AValue: Boolean);
    /// <summary>operator=(Null)</summary>
    procedure AssignNull;
    /// <summary>The node takes the data (type, scalar, children) of AValue and stays another node</summary>
    procedure AssignData(const AValue: IYamlNode);
    /// <summary>reset(): the handle points to the node of AValue (no sharing of data with the old one)</summary>
    procedure Reset(const AValue: IYamlNode);
    /// <summary>force_insert(key, value): adds a pair without looking for the key</summary>
    procedure ForceInsert(const AKey, AValue: TYamlText);
    // as<T>(): bad conversions raise EYamlBadConversion
    /// <summary>The text of the scalar; <c>EYamlBadConversion</c> if the node is not a scalar</summary>
    function AsString: TYamlText; overload;
    /// <summary>The text of the scalar, or the default if there is no scalar to read</summary>
    function AsString(const ADefault: TYamlText): TYamlText; overload;
    /// <summary>
    ///   The scalar as a 32 bit number; <c>EYamlBadConversion</c> if the node is not a valid scalar holding a number
    /// </summary>
    function AsInteger: Integer; overload;
    /// <summary>The scalar as a 32 bit number, or the default if it cannot be converted</summary>
    function AsInteger(ADefault: Integer): Integer; overload;
    /// <summary>The scalar as an unsigned 32 bit number; <c>EYamlBadConversion</c> if it is not one</summary>
    function AsCardinal: Cardinal; overload;
    /// <summary>The scalar as an unsigned 32 bit number, or the default if it cannot be converted</summary>
    function AsCardinal(ADefault: Cardinal): Cardinal; overload;
    /// <summary>The scalar as a 64 bit number; <c>EYamlBadConversion</c> if it is not one</summary>
    function AsInt64: Int64; overload;
    /// <summary>The scalar as a 64 bit number, or the default if it cannot be converted</summary>
    function AsInt64(ADefault: Int64): Int64; overload;
    /// <summary>The scalar as an unsigned 64 bit number; <c>EYamlBadConversion</c> if it is not one</summary>
    function AsUInt64: UInt64; overload;
    /// <summary>The scalar as an unsigned 64 bit number, or the default if it cannot be converted</summary>
    function AsUInt64(ADefault: UInt64): UInt64; overload;
    /// <summary>The scalar as a 16 bit number; <c>EYamlBadConversion</c> if it is not one or does not fit</summary>
    function AsSmallInt: SmallInt; overload;
    /// <summary>The scalar as a 16 bit number, or the default if it cannot be converted</summary>
    function AsSmallInt(ADefault: SmallInt): SmallInt; overload;
    /// <summary>
    ///   The scalar as an unsigned 16 bit number; <c>EYamlBadConversion</c> if it is not one or does not fit
    /// </summary>
    function AsWord: Word; overload;
    /// <summary>The scalar as an unsigned 16 bit number, or the default if it cannot be converted</summary>
    function AsWord(ADefault: Word): Word; overload;
    /// <summary>The scalar as an 8 bit number; <c>EYamlBadConversion</c> if it is not one or does not fit</summary>
    function AsShortInt: ShortInt; overload;
    /// <summary>The scalar as an 8 bit number, or the default if it cannot be converted</summary>
    function AsShortInt(ADefault: ShortInt): ShortInt; overload;
    /// <summary>
    ///   The scalar as an unsigned 8 bit number; <c>EYamlBadConversion</c> if it is not one or does not fit
    /// </summary>
    function AsByte: Byte; overload;
    /// <summary>The scalar as an unsigned 8 bit number, or the default if it cannot be converted</summary>
    function AsByte(ADefault: Byte): Byte; overload;
    /// <summary>as&lt;char&gt;: a one char scalar</summary>
    function AsChar: AnsiChar; overload;
    /// <summary>The one character scalar, or the default if the scalar has more or less than one character</summary>
    function AsChar(ADefault: AnsiChar): AnsiChar; overload;
    /// <summary>The scalar as a double; <c>EYamlBadConversion</c> if it is not a number</summary>
    function AsDouble: Double; overload;
    /// <summary>The scalar as a double, or the default if it cannot be converted</summary>
    function AsDouble(ADefault: Double): Double; overload;
    /// <summary>The scalar as a single; <c>EYamlBadConversion</c> if it is not a number</summary>
    function AsSingle: Single; overload;
    /// <summary>The scalar as a single, or the default if it cannot be converted</summary>
    function AsSingle(ADefault: Single): Single; overload;
    /// <summary>
    ///   The scalar as a boolean (y, yes, true, on and n, no, false, off); <c>EYamlBadConversion</c> if it is none
    ///   of them
    /// </summary>
    function AsBoolean: Boolean; overload;
    /// <summary>The scalar as a boolean, or the default if it is none of the words <c>AsBoolean</c> accepts</summary>
    function AsBoolean(ADefault: Boolean): Boolean; overload;
    /// <summary>True and the value if the scalar converts to a 32 bit number; no exception</summary>
    function TryAsInteger(out AValue: Integer): Boolean;
    /// <summary>True and the value if the scalar converts to an unsigned 32 bit number; no exception</summary>
    function TryAsCardinal(out AValue: Cardinal): Boolean;
    /// <summary>True and the value if the scalar converts to a 64 bit number; no exception</summary>
    function TryAsInt64(out AValue: Int64): Boolean;
    /// <summary>True and the value if the scalar converts to an unsigned 64 bit number; no exception</summary>
    function TryAsUInt64(out AValue: UInt64): Boolean;
    /// <summary>True and the value if the scalar converts to a 16 bit number; no exception</summary>
    function TryAsSmallInt(out AValue: SmallInt): Boolean;
    /// <summary>True and the value if the scalar converts to an unsigned 16 bit number; no exception</summary>
    function TryAsWord(out AValue: Word): Boolean;
    /// <summary>True and the value if the scalar is one character; no exception</summary>
    function TryAsChar(out AValue: AnsiChar): Boolean;
    /// <summary>True and the value if the scalar converts to a double; no exception</summary>
    function TryAsDouble(out AValue: Double): Boolean;
    /// <summary>True and the value if the scalar converts to a single; no exception</summary>
    function TryAsSingle(out AValue: Single): Boolean;
    /// <summary>True and the value if the scalar is a boolean word; no exception</summary>
    function TryAsBoolean(out AValue: Boolean): Boolean;
  end;

  /// <summary>Where the bytes of a file come from (so that the library does not touch the disk itself)</summary>
  IYamlFileSource = interface
    ['{6F4B4E0C-3A52-4C4D-8E0B-2B6A5D1B9C03}']
    /// <summary>False if the file cannot be read</summary>
    function TryReadAllBytes(const AFileName: string; out ABytes: TBytes): Boolean;
  end;

  /// <summary>YAML::Load, LoadAll, LoadFile and LoadAllFromFile</summary>
  IYamlParser = interface
    ['{6F4B4E0C-3A52-4C4D-8E0B-2B6A5D1B9C04}']
    /// <summary>The first document (an undefined null node for an empty text); EYamlParserException on errors</summary>
    function Load(const AText: TYamlText): IYamlNode; overload;
    /// <summary>The first document of a block of bytes (UTF-8, UTF-16 or UTF-32 with a byte order mark)</summary>
    function Load(const ABytes: TBytes): IYamlNode; overload;
    /// <summary>Every document of a text, in order</summary>
    function LoadAll(const AText: TYamlText): TArray<IYamlNode>; overload;
    /// <summary>Every document of a block of bytes, in order</summary>
    function LoadAll(const ABytes: TBytes): TArray<IYamlNode>; overload;
    /// <summary>EYamlBadFile when the file cannot be read</summary>
    function LoadFile(const AFileName: string): IYamlNode;
    /// <summary>Every document of a file; <c>EYamlBadFile</c> if it cannot be read</summary>
    function LoadAllFromFile(const AFileName: string): TArray<IYamlNode>;
  end;

  /// <summary>The kind of a tag written by the emitter (_Tag::Type)</summary>
  TYamlEmitterTagKind = (etVerbatim, etPrimaryHandle, etNamedHandle);

  /// <summary>YAML::Emitter: writes YAML text (UTF-8 bytes). The operations are the ones of the C++ class</summary>
  IYamlEmitter = interface
    ['{6F4B4E0C-3A52-4C4D-8E0B-2B6A5D1B9C05}']
    /// <summary>All the text written (c_str() cuts it at the first zero byte, this does not)</summary>
    function Text: TYamlText;
    /// <summary>The number of bytes written so far</summary>
    function Size: Integer;
    /// <summary>False once the emitter has met an error; later writes are ignored</summary>
    function Good: Boolean;
    /// <summary>The text of the error that made <c>Good</c> false ('' if none)</summary>
    function LastError: TYamlText;
    /// <summary>
    ///   Sets how non ASCII characters are written (as they are, escaped, or escaped as JSON does); false if the
    ///   value is not one of these manipulators. The setting stays until <c>RestoreGlobalModifiedSettings</c>
    /// </summary>
    function SetOutputCharset(AValue: TYamlManip): Boolean;
    /// <summary>
    ///   Sets how strings are quoted (single, double, literal); false if the value is not a string format
    ///   manipulator
    /// </summary>
    function SetStringFormat(AValue: TYamlManip): Boolean;
    /// <summary>
    ///   Sets the words used for booleans (on/off, true/false or yes/no); false if the value is not one of these
    ///   manipulators
    /// </summary>
    function SetBoolFormat(AValue: TYamlManip): Boolean;
    /// <summary>
    ///   Sets how a null is written (the word in lower, upper or camel case, or a tilde); false if the value is not
    ///   one of these manipulators
    /// </summary>
    function SetNullFormat(AValue: TYamlManip): Boolean;
    /// <summary>
    ///   Sets the base of integers (decimal, hex, octal); false if the value is not an int base manipulator
    /// </summary>
    function SetIntBase(AValue: TYamlManip): Boolean;
    /// <summary>Sets block or flow style for sequences; false if the value is not a style manipulator</summary>
    function SetSeqFormat(AValue: TYamlManip): Boolean;
    /// <summary>Sets block or flow style for maps; false if the value is neither</summary>
    function SetMapFormat(AValue: TYamlManip): Boolean;
    /// <summary>Sets the number of spaces per level (2 or more); false otherwise</summary>
    function SetIndent(AValue: NativeUInt): Boolean;
    /// <summary>Sets the spaces before a trailing comment (at least 1); false otherwise</summary>
    function SetPreCommentIndent(AValue: NativeUInt): Boolean;
    /// <summary>Sets the spaces after the comment mark (at least 1); false otherwise</summary>
    function SetPostCommentIndent(AValue: NativeUInt): Boolean;
    /// <summary>Sets the significant digits of a single (up to 9); false if larger</summary>
    function SetFloatPrecision(AValue: NativeUInt): Boolean;
    /// <summary>Sets the significant digits of a double (up to 17); false if larger</summary>
    function SetDoublePrecision(AValue: NativeUInt): Boolean;
    /// <summary>Puts back the defaults of every setting changed by the <c>Set*</c> calls</summary>
    procedure RestoreGlobalModifiedSettings;
    /// <summary>emitter &lt;&lt; manipulator (local effect; BeginSeq, EndMap, Newline... too)</summary>
    procedure Manip(AValue: TYamlManip);
    /// <summary>emitter &lt;&lt; Indent(n)</summary>
    procedure LocalIndent(AValue: Integer);
    /// <summary>emitter &lt;&lt; FloatPrecision(n), DoublePrecision(n) or Precision(n): a negative one is left alone</summary>
    procedure LocalPrecision(AFloatPrecision, ADoublePrecision: Integer);
    /// <summary>Writes a string scalar, quoted as the string format and the content require</summary>
    procedure WriteString(const AValue: TYamlText);
    /// <summary>Writes a boolean in the current bool format</summary>
    procedure WriteBool(AValue: Boolean);
    /// <summary>Writes one character as a string scalar</summary>
    procedure WriteChar(AValue: Byte);
    /// <summary>Writes <c>*content</c> to refer to an anchored node</summary>
    procedure WriteAlias(const AContent: TYamlText);
    /// <summary>Writes <c>&amp;content</c> to give the next node an anchor</summary>
    procedure WriteAnchor(const AContent: TYamlText);
    /// <summary>
    ///   Writes a tag in front of the next node: verbatim (<c>!&lt;prefix&gt;</c>), primary (<c>!content</c>) or
    ///   named handle (<c>prefix!content</c>)
    /// </summary>
    procedure WriteTag(AKind: TYamlEmitterTagKind; const APrefix, AContent: TYamlText);
    /// <summary>Writes a comment (a <c>#</c> followed by the text)</summary>
    procedure WriteComment(const AContent: TYamlText);
    /// <summary>Writes a null in the current null format</summary>
    procedure WriteNull;
    /// <summary>Writes the bytes as a base 64 string tagged <c>!!binary</c></summary>
    procedure WriteBinary(const AData: TBytes);
    /// <summary>Writes a 32 bit number in the current integer base</summary>
    procedure WriteInteger(AValue: Integer);
    /// <summary>Writes an unsigned 32 bit number in the current integer base</summary>
    procedure WriteCardinal(AValue: Cardinal);
    /// <summary>Writes a 16 bit number in the current integer base</summary>
    procedure WriteSmallInt(AValue: SmallInt);
    /// <summary>Writes an unsigned 16 bit number in the current integer base</summary>
    procedure WriteWord(AValue: Word);
    /// <summary>Writes a 64 bit number in the current integer base</summary>
    procedure WriteInt64(AValue: Int64);
    /// <summary>Writes an unsigned 64 bit number in the current integer base</summary>
    procedure WriteUInt64(AValue: UInt64);
    /// <summary>
    ///   Writes a double with the current double precision (.inf, -.inf, .nan for the special values)
    /// </summary>
    procedure WriteDouble(AValue: Double);
    /// <summary>Writes a single with the current float precision (.inf, -.inf, .nan for the special values)</summary>
    procedure WriteSingle(AValue: Single);
    /// <summary>emitter &lt;&lt; node (anchors and aliases are made for the nodes shared in the tree)</summary>
    procedure WriteNode(const ANode: IYamlNode);
  end;

implementation

end.
