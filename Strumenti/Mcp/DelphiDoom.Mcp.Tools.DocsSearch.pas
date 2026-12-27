{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool docs_search                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.DocsSearch;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Docs.Types,
  DelphiDoom.Mcp.Docs.Intf;

type
  /// <summary>
  ///   docs_search: the documentation of the formats and of the other tools that is inside the
  ///   server (no file and no network)
  /// </summary>
  TMcpDocsSearchTool = class(TInterfacedObject, IMcpTool)
  strict private
    FCatalog: IMcpDocsCatalog;
    class procedure AddTopic(const AArray: TJSONArray; const ATopic: TMcpDocTopic; AWithText: Boolean); static;
  public
    /// <summary>ACatalog gives the topics</summary>
    /// <exception cref="EArgumentNilException">ACatalog is nil</exception>
    constructor Create(const ACatalog: IMcpDocsCatalog);
    /// <summary>docs_search</summary>
    function GetName: string;
    /// <summary>What docs_search does</summary>
    function GetDescription: string;
    /// <summary>{ query, topic, max }</summary>
    function GetInputSchema: string;
    /// <summary>The topic asked, the topics found, or the list of the topics</summary>
    function Execute(const AArguments: TJSONObject): string;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.DocsSearcher;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"query":{"type":"string","description":"Words to look for, e.g. \"door key special\""},' +
    '"topic":{"type":"string","description":"The name of a topic: its whole text"},' +
    '"max":{"type":"integer","minimum":1,"maximum":20,"description":"Topics found by a query, 3 when not ' +
    'given"}},"additionalProperties":false}';

resourcestring
  SDescription = 'The documentation included in the server: WAD and lump formats, level_create, line ' +
    'specials and thing numbers, the script of the pilot, demos, images and sounds, definitions, scripts, ' +
    'and a worked example. With "query" the topics with those words (with their text), with "topic" one ' +
    'topic, with neither the list of the topics. Read it before guessing a number or a format.';
  SNoTopic = 'No topic "%s"; the topics are: %s';

{ TMcpDocsSearchTool }

constructor TMcpDocsSearchTool.Create(const ACatalog: IMcpDocsCatalog);
begin
  inherited Create;
  if not Assigned(ACatalog) then
    raise EArgumentNilException.Create('ACatalog');
  FCatalog := ACatalog;
end;

function TMcpDocsSearchTool.GetName: string;
begin
  Result := 'docs_search';
end;

function TMcpDocsSearchTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpDocsSearchTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

class procedure TMcpDocsSearchTool.AddTopic(const AArray: TJSONArray; const ATopic: TMcpDocTopic;
  AWithText: Boolean);
var
  LObject: TJSONObject;
begin
  LObject := TJSONObject.Create;
  AArray.AddElement(LObject);
  LObject.AddPair('topic', ATopic.Name);
  LObject.AddPair('title', ATopic.Title);
  if AWithText then
    LObject.AddPair('text', ATopic.Text);
end;

function TMcpDocsSearchTool.Execute(const AArguments: TJSONObject): string;
var
  LName: string;
  LQuery: string;
  LCount: Integer;
  LTopic: TMcpDocTopic;
  LNames: TArray<string>;
  LResult: TJSONObject;
  LArray: TJSONArray;
begin
  LName := TMcpArguments.OptionalString(AArguments, 'topic', '');
  LQuery := TMcpArguments.OptionalString(AArguments, 'query', '');
  LCount := TMcpArguments.OptionalInteger(AArguments, 'max', MCP_DEFAULT_DOC_RESULTS, 1, 20);
  LResult := TJSONObject.Create;
  try
    LArray := TJSONArray.Create;
    LResult.AddPair('topics', LArray);
    if LName <> '' then
    begin
      LNames := nil;
      for LTopic in FCatalog.Topics do
      begin
        LNames := LNames + [LTopic.Name];
        if SameText(LTopic.Name, LName) then
          AddTopic(LArray, LTopic, True);
      end;
      if LArray.Count = 0 then
        raise EMcpToolException.CreateFmt(SNoTopic, [LName, string.Join(', ', LNames)]);
    end
    else if LQuery <> '' then
      for LTopic in TMcpDocsSearcher.Search(FCatalog.Topics, LQuery, LCount) do
        AddTopic(LArray, LTopic, True)
    else
      for LTopic in FCatalog.Topics do
        AddTopic(LArray, LTopic, False);
    Result := LResult.ToJSON;
  finally
    LResult.Free;
  end;
end;

end.
