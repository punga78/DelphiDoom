{******************************************************************************}
{                                                                              }
{  DelphiDoom: yaml library - the directives of a document and tag handles     }
{  Port of yaml-cpp 0.7.0 (MIT, Jesse Beder): see Framework\Base\Yaml\README.md }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.Yaml.Directives;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Yaml.Types,
  DelphiDoom.Yaml.Token;

type
  /// <summary>Tag::TYPE</summary>
  TYamlTagKind = (tkVerbatim, tkPrimaryHandle, tkSecondaryHandle, tkNamedHandle, tkNonSpecific);

  /// <summary>Directives: the %YAML version and the %TAG prefixes of the document</summary>
  TYamlDirectives = class
  strict private
    type
      TTagPair = record
        Handle: TYamlText;
        Prefix: TYamlText;
      end;
  strict private
    FTags: TList<TTagPair>;
    function IndexOfHandle(const AHandle: TYamlText): Integer;
  public
    VersionIsDefault: Boolean;
    VersionMajor: Integer;
    VersionMinor: Integer;
    /// <summary>No %YAML directive read yet (version 1.2 by default) and no %TAG prefix</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The prefix declared for a tag handle; the default one if the document did not declare it</summary>
    function TranslateTagHandle(const AHandle: TYamlText): TYamlText;
    /// <summary>True if a %TAG directive already declared this handle</summary>
    function HasTag(const AHandle: TYamlText): Boolean;
    /// <summary>Declares (or replaces) the prefix of a tag handle</summary>
    procedure SetTag(const AHandle, APrefix: TYamlText);
  end;

  /// <summary>YAML::Tag: the tag of a tag token and what it means</summary>
  TYamlTag = record // stile-ok: S05 Tag is the companion of Directives
  public
    Kind: TYamlTagKind;
    Handle: TYamlText;
    Value: TYamlText;
    /// <summary>The tag described by a tag token</summary>
    class function FromToken(AToken: TYamlToken): TYamlTag; static;
    /// <summary>The full tag text, with the handle replaced by its prefix</summary>
    function Translate(ADirectives: TYamlDirectives): TYamlText;
  end;

implementation

{ TYamlDirectives }

constructor TYamlDirectives.Create;
begin
  inherited Create;
  FTags := TList<TTagPair>.Create;
  VersionIsDefault := True;
  VersionMajor := 1;
  VersionMinor := 2;
end;

destructor TYamlDirectives.Destroy;
begin
  FTags.Free;
  inherited Destroy;
end;

function TYamlDirectives.IndexOfHandle(const AHandle: TYamlText): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FTags.Count - 1 do
    if FTags[LIndex].Handle = AHandle then
      Exit(LIndex);
  Result := -1;
end;

function TYamlDirectives.HasTag(const AHandle: TYamlText): Boolean;
begin
  Result := IndexOfHandle(AHandle) >= 0;
end;

procedure TYamlDirectives.SetTag(const AHandle, APrefix: TYamlText);
var
  LPair: TTagPair;
  LIndex: Integer;
begin
  LPair.Handle := AHandle;
  LPair.Prefix := APrefix;
  LIndex := IndexOfHandle(AHandle);
  if LIndex >= 0 then
    FTags[LIndex] := LPair
  else
    FTags.Add(LPair);
end;

function TYamlDirectives.TranslateTagHandle(const AHandle: TYamlText): TYamlText;
var
  LIndex: Integer;
begin
  LIndex := IndexOfHandle(AHandle);
  if LIndex < 0 then
  begin
    if AHandle = '!!' then
      Exit('tag:yaml.org,2002:');
    Exit(AHandle);
  end;
  Result := FTags[LIndex].Prefix;
end;

{ TYamlTag }

class function TYamlTag.FromToken(AToken: TYamlToken): TYamlTag;
begin
  Result.Kind := TYamlTagKind(AToken.Data);
  Result.Handle := '';
  Result.Value := '';
  case Result.Kind of
    tkVerbatim, tkPrimaryHandle, tkSecondaryHandle:
      Result.Value := AToken.Value;
    tkNamedHandle:
      begin
        Result.Handle := AToken.Value;
        Result.Value := AToken.Params[0];
      end;
    tkNonSpecific:
      ;
  end;
end;

function TYamlTag.Translate(ADirectives: TYamlDirectives): TYamlText;
begin
  case Kind of
    tkVerbatim: Result := Value;
    tkPrimaryHandle: Result := ADirectives.TranslateTagHandle('!') + Value;
    tkSecondaryHandle: Result := ADirectives.TranslateTagHandle('!!') + Value;
    tkNamedHandle: Result := ADirectives.TranslateTagHandle('!' + Handle + '!') + Value;
  else
    Result := '!';
  end;
end;

end.
