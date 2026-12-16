{******************************************************************************}
{                                                                              }
{  DelphiDoom: yaml library - scanning tags                                    }
{  Port of yaml-cpp 0.7.0 (MIT, Jesse Beder): see Framework\Base\Yaml\README.md }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.Yaml.ScanTag;

interface

uses
  DelphiDoom.Yaml.Types,
  DelphiDoom.Yaml.Stream,
  DelphiDoom.Yaml.Exp;

type
  /// <summary>ScanVerbatimTag, ScanTagHandle and ScanTagSuffix</summary>
  TYamlTagScanner = class
  public
    /// <summary>The URI of a verbatim tag, up to the closing '&gt;'</summary>
    class function ScanVerbatimTag(AStream: TYamlStream): TYamlText; static;
    /// <summary>The handle of a tag; ACanBeHandle is false when the chars read can only be a suffix</summary>
    class function ScanTagHandle(AStream: TYamlStream; out ACanBeHandle: Boolean): TYamlText; static;
    /// <summary>The suffix of a tag; an empty suffix is an error</summary>
    class function ScanTagSuffix(AStream: TYamlStream): TYamlText; static;
  end;

implementation

class function TYamlTagScanner.ScanVerbatimTag(AStream: TYamlStream): TYamlText;
var
  LMatchLength: Integer;
begin
  Result := '';
  AStream.Get;
  while AStream.IsOpen do
  begin
    if AStream.Peek = YAML_KEY_VERBATIM_TAG_END then
    begin
      AStream.Get;
      Exit;
    end;
    LMatchLength := TYamlExp.URI.Match(AStream);
    if LMatchLength <= 0 then
      Break;
    Result := Result + AStream.Get(LMatchLength);
  end;
  raise EYamlParserException.Create(AStream.Mark, SYamlEndOfVerbatimTag);
end;

class function TYamlTagScanner.ScanTagHandle(AStream: TYamlStream; out ACanBeHandle: Boolean): TYamlText;
var
  LFirstNonWordChar: TYamlMark;
  LMatchLength: Integer;
begin
  Result := '';
  ACanBeHandle := True;
  LFirstNonWordChar := TYamlMark.Zero;
  while AStream.IsOpen do
  begin
    if AStream.Peek = YAML_KEY_TAG then
    begin
      if not ACanBeHandle then
        raise EYamlParserException.Create(LFirstNonWordChar, SYamlCharInTagHandle);
      Break;
    end;
    LMatchLength := 0;
    if ACanBeHandle then
    begin
      LMatchLength := TYamlExp.Word.Match(AStream);
      if LMatchLength <= 0 then
      begin
        ACanBeHandle := False;
        LFirstNonWordChar := AStream.Mark;
      end;
    end;
    if not ACanBeHandle then
      LMatchLength := TYamlExp.Tag.Match(AStream);
    if LMatchLength <= 0 then
      Break;
    Result := Result + AStream.Get(LMatchLength);
  end;
end;

class function TYamlTagScanner.ScanTagSuffix(AStream: TYamlStream): TYamlText;
var
  LMatchLength: Integer;
begin
  Result := '';
  while AStream.IsOpen do
  begin
    LMatchLength := TYamlExp.Tag.Match(AStream);
    if LMatchLength <= 0 then
      Break;
    Result := Result + AStream.Get(LMatchLength);
  end;
  if Result = '' then
    raise EYamlParserException.Create(AStream.Mark, SYamlTagWithNoSuffix);
end;

end.
