{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the XML of an SVG read into elements     }
{  (issue 217), without an XML library                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgXmlReader;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.SvgElement;

type
  /// <summary>
  ///   Reads the XML of an SVG: elements, attributes between single or double quotes, the entities of XML (named and
  ///   numbered), comments, the declaration, a DOCTYPE without an internal subset and CDATA (skipped). Text between
  ///   the tags is skipped. Not an XML parser that checks the document: it reads what a drawing program writes, and
  ///   raises EXcomSvgException where the tags do not close
  /// </summary>
  TXcomSvgXmlReader = class
  strict private
    FText: string;
    FPosition: Integer;
    function AtEnd: Boolean;
    function Peek(AOffset: Integer = 0): Char;
    function StartsWith(const AText: string): Boolean;
    procedure SkipPast(const AText: string);
    procedure SkipSpaces;
    function ReadName: string;
    function ReadElement: TXcomSvgElement;
    procedure ReadAttributes(AElement: TXcomSvgElement; out AClosed: Boolean);
    procedure SkipMarkup;
    class function Decode(const AText: string): string; static;
    constructor Create(const AText: string);
  public
    /// <summary>The root element of the document (the caller owns it)</summary>
    class function Parse(const AText: string): TXcomSvgElement; overload; static;
    /// <summary>The root element of a document in UTF-8 (a byte order mark is skipped)</summary>
    class function Parse(const AData: TBytes): TXcomSvgElement; overload; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgTypes;

const
  SNoRoot = 'Svg: the document has no element';
  SNotClosed = 'Svg: the element "%s" is not closed';
  SBadTag = 'Svg: a tag that is not one at %d';
  SUnterminated = 'Svg: "%s" without its end';

constructor TXcomSvgXmlReader.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FPosition := 1;
end;

class function TXcomSvgXmlReader.Parse(const AData: TBytes): TXcomSvgElement;
begin
  Result := Parse(TEncoding.UTF8.GetString(AData));
end;

class function TXcomSvgXmlReader.Parse(const AText: string): TXcomSvgElement;
var
  LReader: TXcomSvgXmlReader;
begin
  LReader := TXcomSvgXmlReader.Create(AText);
  try
    Result := nil;
    while not LReader.AtEnd do
    begin
      if LReader.Peek = #$FEFF then
      begin
        Inc(LReader.FPosition);
        Continue;
      end;
      if LReader.Peek <> '<' then
      begin
        Inc(LReader.FPosition);
        Continue;
      end;
      if CharInSet(LReader.Peek(1), ['?', '!']) then
      begin
        LReader.SkipMarkup;
        Continue;
      end;
      Result := LReader.ReadElement;
      Break;
    end;
    if not Assigned(Result) then
      raise EXcomSvgException.Create(SNoRoot);
  finally
    LReader.Free;
  end;
end;

function TXcomSvgXmlReader.AtEnd: Boolean;
begin
  Result := FPosition > Length(FText);
end;

function TXcomSvgXmlReader.Peek(AOffset: Integer): Char;
begin
  if FPosition + AOffset <= Length(FText) then
    Result := FText[FPosition + AOffset]
  else
    Result := #0;
end;

function TXcomSvgXmlReader.StartsWith(const AText: string): Boolean;
begin
  Result := Copy(FText, FPosition, Length(AText)) = AText;
end;

procedure TXcomSvgXmlReader.SkipPast(const AText: string);
var
  LFound: Integer;
begin
  LFound := Pos(AText, FText, FPosition);
  if LFound = 0 then
    raise EXcomSvgException.CreateFmt(SUnterminated, [AText]);
  FPosition := LFound + Length(AText);
end;

procedure TXcomSvgXmlReader.SkipSpaces;
begin
  while (not AtEnd) and CharInSet(Peek, [' ', #9, #10, #13]) do
    Inc(FPosition);
end;

procedure TXcomSvgXmlReader.SkipMarkup;
begin
  // at '<?' or '<!': a declaration, a comment, CDATA or a DOCTYPE
  if StartsWith('<!--') then
    SkipPast('-->')
  else if StartsWith('<![CDATA[') then
    SkipPast(']]>')
  else if StartsWith('<?') then
    SkipPast('?>')
  else
    SkipPast('>');
end;

function TXcomSvgXmlReader.ReadName: string;
var
  LStart: Integer;
begin
  LStart := FPosition;
  while (not AtEnd) and not CharInSet(Peek, [' ', #9, #10, #13, '>', '/', '=', '"', '''']) do
    Inc(FPosition);
  Result := Copy(FText, LStart, FPosition - LStart);
end;

class function TXcomSvgXmlReader.Decode(const AText: string): string;
var
  LIndex: Integer;
  LEnd: Integer;
  LEntity: string;
  LCode: Integer;
begin
  if Pos('&', AText) = 0 then
    Exit(AText);
  Result := '';
  LIndex := 1;
  while LIndex <= Length(AText) do
  begin
    LEnd := 0;
    if AText[LIndex] = '&' then
      LEnd := Pos(';', AText, LIndex);
    if LEnd = 0 then
    begin
      Result := Result + AText[LIndex];
      Inc(LIndex);
      Continue;
    end;
    LEntity := Copy(AText, LIndex + 1, LEnd - LIndex - 1);
    if LEntity = 'amp' then
      Result := Result + '&'
    else if LEntity = 'lt' then
      Result := Result + '<'
    else if LEntity = 'gt' then
      Result := Result + '>'
    else if LEntity = 'quot' then
      Result := Result + '"'
    else if LEntity = 'apos' then
      Result := Result + ''''
    else if (Length(LEntity) > 2) and (LEntity[1] = '#') and CharInSet(LEntity[2], ['x', 'X'])
      and TryStrToInt('$' + Copy(LEntity, 3, MaxInt), LCode) and (LCode >= 0) and (LCode <= $FFFF) then
      Result := Result + Char(LCode)
    else if (Length(LEntity) > 1) and (LEntity[1] = '#') and TryStrToInt(Copy(LEntity, 2, MaxInt), LCode)
      and (LCode >= 0) and (LCode <= $FFFF) then
      Result := Result + Char(LCode)
    else
      // an entity XML does not know stays as it is written
      Result := Result + '&' + LEntity + ';';
    LIndex := LEnd + 1;
  end;
end;

procedure TXcomSvgXmlReader.ReadAttributes(AElement: TXcomSvgElement; out AClosed: Boolean);
var
  LName: string;
  LQuote: Char;
  LStart: Integer;
begin
  AClosed := False;
  while True do
  begin
    SkipSpaces;
    if AtEnd then
      raise EXcomSvgException.CreateFmt(SNotClosed, [AElement.Name]);
    if StartsWith('/>') then
    begin
      Inc(FPosition, 2);
      AClosed := True;
      Exit;
    end;
    if Peek = '>' then
    begin
      Inc(FPosition);
      Exit;
    end;
    LName := ReadName;
    if LName = '' then
      raise EXcomSvgException.CreateFmt(SBadTag, [FPosition]);
    SkipSpaces;
    // an attribute without a value (not XML, but harmless): it has an empty one
    if Peek <> '=' then
    begin
      AElement.SetAttribute(LName, '');
      Continue;
    end;
    Inc(FPosition);
    SkipSpaces;
    LQuote := Peek;
    if not CharInSet(LQuote, ['"', '''']) then
      raise EXcomSvgException.CreateFmt(SBadTag, [FPosition]);
    Inc(FPosition);
    LStart := FPosition;
    while (not AtEnd) and (Peek <> LQuote) do
      Inc(FPosition);
    if AtEnd then
      raise EXcomSvgException.CreateFmt(SNotClosed, [AElement.Name]);
    AElement.SetAttribute(LName, Decode(Copy(FText, LStart, FPosition - LStart)));
    Inc(FPosition);
  end;
end;

function TXcomSvgXmlReader.ReadElement: TXcomSvgElement;
var
  LClosed: Boolean;
  LName: string;
  LEnd: string;
begin
  // at '<' of a start tag
  Inc(FPosition);
  LName := ReadName;
  if LName = '' then
    raise EXcomSvgException.CreateFmt(SBadTag, [FPosition]);
  Result := TXcomSvgElement.Create(LName);
  try
    ReadAttributes(Result, LClosed);
    if LClosed then
      Exit;
    while True do
    begin
      if AtEnd then
        raise EXcomSvgException.CreateFmt(SNotClosed, [LName]);
      if Peek <> '<' then
      begin
        Inc(FPosition);
        Continue;
      end;
      if Peek(1) = '/' then
      begin
        Inc(FPosition, 2);
        LEnd := ReadName;
        if LEnd <> LName then
          raise EXcomSvgException.CreateFmt(SNotClosed, [LName]);
        SkipPast('>');
        Exit;
      end;
      if CharInSet(Peek(1), ['?', '!']) then
      begin
        SkipMarkup;
        Continue;
      end;
      Result.AddChild(ReadElement);
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
