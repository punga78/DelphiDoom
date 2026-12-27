{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - search of words in the topics                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DocsSearcher;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Docs.Types;

type
  /// <summary>Finds the topics that have the words of a query</summary>
  TMcpDocsSearcher = class
  strict private
    class function Score(const ATopic: TMcpDocTopic; const AWords: TArray<string>): Integer; static;
  public
    /// <summary>
    ///   At most ACount topics with at least one of the words of AQuery (without case), the best
    ///   first: more words of the query, then words in the name or in the title, then the order of
    ///   the catalog
    /// </summary>
    class function Search(const ATopics: TArray<TMcpDocTopic>; const AQuery: string;
      ACount: Integer): TArray<TMcpDocTopic>; static;
  end;

implementation

const
  SCORE_WORD = 100;
  SCORE_HEADING = 10;

{ TMcpDocsSearcher }

class function TMcpDocsSearcher.Score(const ATopic: TMcpDocTopic; const AWords: TArray<string>): Integer;
var
  LWord: string;
  LHeading: string;
  LText: string;
begin
  Result := 0;
  LHeading := LowerCase(ATopic.Name + ' ' + ATopic.Title);
  LText := LowerCase(ATopic.Text);
  for LWord in AWords do
    if LHeading.Contains(LWord) then
      Inc(Result, SCORE_WORD + SCORE_HEADING)
    else if LText.Contains(LWord) then
      Inc(Result, SCORE_WORD);
end;

class function TMcpDocsSearcher.Search(const ATopics: TArray<TMcpDocTopic>; const AQuery: string;
  ACount: Integer): TArray<TMcpDocTopic>;
var
  LWords: TArray<string>;
  LScores: TArray<Integer>;
  LIndex: Integer;
  LBest: Integer;
begin
  Result := nil;
  LWords := LowerCase(AQuery).Split([' ', ',', #9, #13, #10], TStringSplitOptions.ExcludeEmpty);
  SetLength(LScores, Length(ATopics));
  for LIndex := 0 to High(ATopics) do
    LScores[LIndex] := Score(ATopics[LIndex], LWords);
  while Length(Result) < ACount do
  begin
    LBest := -1;
    for LIndex := 0 to High(ATopics) do
      if (LScores[LIndex] > 0) and ((LBest < 0) or (LScores[LIndex] > LScores[LBest])) then
        LBest := LIndex;
    if LBest < 0 then
      Break;
    Result := Result + [ATopics[LBest]];
    LScores[LBest] := 0;
  end;
end;

end.
