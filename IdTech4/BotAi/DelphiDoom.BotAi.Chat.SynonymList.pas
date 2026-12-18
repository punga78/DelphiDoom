{******************************************************************************}
{                                                                              }
{  DelphiDoom: bot AI - TBotSynonymList, a list of synonyms of a context       }
{                                                                              }
{  Port of Quake III Arena (id Software, GPL v2 or later): bot_synonymlist_t,  }
{  code\botlib\be_ai_chat.c. Based on the Quake III Arena GPL Source Code      }
{  (id Software). Copyright (C) 1999-2005 Id Software, Inc.                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.BotAi.Chat.SynonymList;

interface

uses
  System.Generics.Collections, DelphiDoom.BotAi.Chat.Types;

type
  /// <summary>
  ///   Words with the same meaning for the contexts (a bit mask); the first one is the replacement
  ///   of the others, the weights drive the random choice.
  /// </summary>
  TBotSynonymList = class
  strict private
    FContext: Cardinal;
    FTotalWeight: Single;
    FSynonyms: TList<TBotSynonym>;
  public
    /// <summary>Creates an empty list for the contexts (a bit mask).</summary>
    constructor Create(const AContext: Cardinal);
    destructor Destroy; override;
    /// <summary>Appends the synonym with its weight and adds the weight to <c>TotalWeight</c>.</summary>
    procedure Add(const AText: AnsiString; const AWeight: Single);
    /// <summary>The bit mask of the contexts the list applies to.</summary>
    property Context: Cardinal read FContext;
    /// <summary>The sum of the weights of the synonyms added so far.</summary>
    property TotalWeight: Single read FTotalWeight;
    /// <summary>The synonyms in the order they were added; the first one is the replacement of the others.</summary>
    property Synonyms: TList<TBotSynonym> read FSynonyms;
  end;

implementation

{ TBotSynonymList }

constructor TBotSynonymList.Create(const AContext: Cardinal);
begin
  inherited Create;
  FContext := AContext;
  FSynonyms := TList<TBotSynonym>.Create;
end;

destructor TBotSynonymList.Destroy;
begin
  FSynonyms.Free;
  inherited Destroy;
end;

procedure TBotSynonymList.Add(const AText: AnsiString; const AWeight: Single);
var
  LSynonym: TBotSynonym;
begin
  LSynonym.Text := AText;
  LSynonym.Weight := AWeight;
  FSynonyms.Add(LSynonym);
  FTotalWeight := FTotalWeight + AWeight;
end;

end.
